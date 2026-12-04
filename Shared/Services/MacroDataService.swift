import Foundation

public enum MacroDataError: Error, LocalizedError, Sendable {
    case invalidURL
    case httpStatus(Int)
    case emptyPayload
    case invalidPrice

    public var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid market endpoint URL."
        case .httpStatus(let code): return "Market endpoint returned HTTP \(code)."
        case .emptyPayload: return "Market feed returned empty chart payload."
        case .invalidPrice: return "Market feed contained non-finite or zero price."
        }
    }
}

// MARK: - Yahoo Finance v8 Codable Schema

public struct YahooChartResponse: Decodable, Sendable {
    public let chart: YahooChartContainer
}

public struct YahooChartContainer: Decodable, Sendable {
    public let result: [YahooChartResult]?
    public let error: YahooChartAPIError?
}

public struct YahooChartAPIError: Decodable, Sendable {
    public let code: String?
    public let description: String?
}

public struct YahooChartResult: Decodable, Sendable {
    public let meta: YahooChartMeta
    public let timestamp: [TimeInterval]?
    public let indicators: YahooIndicators
}

public struct YahooChartMeta: Decodable, Sendable {
    public let currency: String?
    public let symbol: String?
    public let regularMarketPrice: Double?
    public let chartPreviousClose: Double?
    public let previousClose: Double?
    public let regularMarketTime: TimeInterval?
    public let regularMarketDayHigh: Double?
    public let regularMarketDayLow: Double?
}

public struct YahooIndicators: Decodable, Sendable {
    public let quote: [YahooQuoteSeries]?
}

public struct YahooQuoteSeries: Decodable, Sendable {
    public let close: [Double?]?
    public let high: [Double?]?
    public let low: [Double?]?
}

// MARK: - Secondary US-Safe BTC Fallbacks (Coinbase & Kraken — NEVER binance.com)

public struct CoinbaseSpotResponse: Decodable, Sendable {
    public let data: CoinbaseSpotData
}

public struct CoinbaseSpotData: Decodable, Sendable {
    public let amount: String
    public let base: String?
    public let currency: String?
}

public struct KrakenTickerResponse: Decodable, Sendable {
    public let error: [String]
    public let result: [String: KrakenPairTicker]?
}

public struct KrakenPairTicker: Decodable, Sendable {
    /// Last trade closed array: [price, lotVolume]
    public let c: [String]
    /// Today's opening price
    public let o: String?
    /// High array: [today, last24Hours]
    public let h: [String]?
    /// Low array: [today, last24Hours]
    public let l: [String]?
}

// MARK: - Dual-Source US-Safe Live Market Data Engine

public actor MacroDataService {
    private let session: URLSession

    private static let primaryHost = "query1.finance.yahoo.com"
    private static let secondaryHost = "query2.finance.yahoo.com"
    private static let primaryUserAgent = "Mozilla/5.0"
    private static let safariUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1"

    public init(session: URLSession? = nil) {
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.ephemeral
            config.timeoutIntervalForRequest = 10
            config.timeoutIntervalForResource = 18
            config.waitsForConnectivity = false
            config.httpMaximumConnectionsPerHost = 4
            self.session = URLSession(configuration: config)
        }
    }

    public func fetchLiveSnapshot(
        assets: [MacroAssetID] = MacroAssetID.allCases,
        fallbackSnapshot: MarketSnapshot? = nil
    ) async -> MarketSnapshot {
        let now = Date()
        let fallback = fallbackSnapshot ?? SnapshotStore.loadInitialSnapshot(now: now)
        let fallbackMap = fallback.quoteMap

        let fetchedQuotes: [MacroAssetID: AssetQuote] = await withTaskGroup(
            of: (MacroAssetID, AssetQuote?).self
        ) { group in
            for asset in assets {
                let existingFallback = fallbackMap[asset] ?? SnapshotStore.baselineQuote(for: asset, now: now)
                group.addTask {
                    let quote = await self.fetchAsset(asset, fallback: existingFallback, now: now)
                    return (asset, quote)
                }
            }

            var results: [MacroAssetID: AssetQuote] = [:]
            for await (asset, quote) in group {
                if let quote {
                    results[asset] = quote
                }
            }
            return results
        }

        var mergedQuotes: [AssetQuote] = []
        var liveCount = 0

        for asset in assets {
            if let live = fetchedQuotes[asset] {
                mergedQuotes.append(live)
                if live.source.isLive {
                    liveCount += 1
                }
            } else if let existing = fallbackMap[asset] {
                let preservedSource: QuoteSource = existing.source == .embeddedBaseline ? .embeddedBaseline : .cached
                mergedQuotes.append(AssetQuote(
                    asset: existing.asset,
                    price: existing.price,
                    previousClose: existing.previousClose,
                    change1D: existing.change1D,
                    change1DPercent: existing.change1DPercent,
                    change30DPercent: existing.change30DPercent,
                    high30D: existing.high30D,
                    low30D: existing.low30D,
                    history: existing.history,
                    source: preservedSource,
                    marketTimestamp: existing.marketTimestamp
                ))
            } else {
                mergedQuotes.append(SnapshotStore.baselineQuote(for: asset, now: now))
            }
        }

        let freshness: DataFreshness
        if liveCount == assets.count || (assets.count >= 8 && liveCount >= assets.count - 2) {
            freshness = .live
        } else if liveCount > 0 {
            freshness = .partialLive
        } else if SnapshotStore.loadCached() != nil {
            freshness = .cached
        } else {
            freshness = .baseline
        }

        let snapshot = MarketSnapshot(
            quotes: mergedQuotes,
            updatedAt: now,
            freshness: freshness,
            liveCount: liveCount,
            totalCount: assets.count
        )

        if liveCount > 0 {
            SnapshotStore.save(snapshot)
        }
        return snapshot
    }

    private func fetchAsset(_ asset: MacroAssetID, fallback: AssetQuote, now: Date) async -> AssetQuote? {
        // Primary: Yahoo Finance v8 (query1 -> query2 fallback with dual UA resilience)
        if let yahooQuote = await fetchYahooQuote(for: asset, now: now) {
            return yahooQuote
        }

        // Secondary US-safe live fallbacks for BTC: Coinbase -> Kraken
        if asset == .btc {
            if let coinbaseQuote = await fetchCoinbaseBTC(fallback: fallback, now: now) {
                return coinbaseQuote
            }
            if let krakenQuote = await fetchKrakenBTC(fallback: fallback, now: now) {
                return krakenQuote
            }
        }

        return nil
    }

    private func fetchYahooQuote(for asset: MacroAssetID, now: Date) async -> AssetQuote? {
        let attempts: [(String, String)] = [
            (Self.primaryHost, Self.primaryUserAgent),
            (Self.secondaryHost, Self.safariUserAgent),
            (Self.secondaryHost, Self.primaryUserAgent)
        ]

        for (index, attempt) in attempts.enumerated() {
            if index > 0 {
                try? await Task.sleep(nanoseconds: UInt64(220_000_000 * index))
            }
            guard let url = Self.yahooChartURL(symbol: asset.yahooSymbol, host: attempt.0) else {
                continue
            }
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.setValue(attempt.1, forHTTPHeaderField: "User-Agent")
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.cachePolicy = .reloadIgnoringLocalCacheData

            do {
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                    continue
                }
                return try Self.parseYahooChart(data: data, asset: asset, now: now)
            } catch {
                continue
            }
        }
        return nil
    }

    private func fetchCoinbaseBTC(fallback: AssetQuote, now: Date) async -> AssetQuote? {
        guard let url = URL(string: "https://api.coinbase.com/v2/prices/BTC-USD/spot") else { return nil }
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("MacroPulse/1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return nil }
            return try Self.parseCoinbaseSpot(data: data, fallback: fallback, now: now)
        } catch {
            return nil
        }
    }

    private func fetchKrakenBTC(fallback: AssetQuote, now: Date) async -> AssetQuote? {
        guard let url = URL(string: "https://api.kraken.com/0/public/Ticker?pair=XBTUSD") else { return nil }
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("MacroPulse/1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return nil }
            return try Self.parseKrakenTicker(data: data, fallback: fallback, now: now)
        } catch {
            return nil
        }
    }

    // MARK: - Deterministic Static Parsers (Unit-Testable)

    public static func yahooChartURL(symbol: String, host: String = primaryHost) -> URL? {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "^=/")
        guard let encoded = symbol.addingPercentEncoding(withAllowedCharacters: allowed) else {
            return nil
        }
        return URL(string: "https://\(host)/v8/finance/chart/\(encoded)?range=1mo&interval=1d")
    }

    /// Parses Yahoo v8 1mo/1d JSON accurately:
    /// - Filters nil/non-finite closes while preserving paired timestamps.
    /// - Computes 1D previous close strictly from the last two valid closes vs `regularMarketPrice`,
    ///   NEVER confusing 1-month `chartPreviousClose` with yesterday's close.
    /// - Computes 30D momentum from the first valid close vs `regularMarketPrice`.
    public static func parseYahooChart(data: Data, asset: MacroAssetID, now: Date = Date()) throws -> AssetQuote {
        let decoded = try JSONDecoder().decode(YahooChartResponse.self, from: data)
        guard let result = decoded.chart.result?.first else {
            throw MacroDataError.emptyPayload
        }

        let quoteSeries = result.indicators.quote?.first
        let rawCloses = quoteSeries?.close ?? []
        let rawTimestamps = result.timestamp ?? []

        var dedupByTimestamp: [TimeInterval: PricePoint] = [:]
        dedupByTimestamp.reserveCapacity(rawCloses.count)

        for (index, optionalClose) in rawCloses.enumerated() {
            guard let close = optionalClose, close.isFinite, close > 0 else { continue }
            let timestamp: TimeInterval
            if index < rawTimestamps.count {
                timestamp = rawTimestamps[index]
            } else {
                let offset = Double(rawCloses.count - 1 - index) * 86_400
                timestamp = now.addingTimeInterval(-offset).timeIntervalSince1970
            }
            dedupByTimestamp[timestamp] = PricePoint(timestamp: timestamp, close: close)
        }

        var validPoints = dedupByTimestamp.values.sorted { $0.timestamp < $1.timestamp }

        let metaPrice = result.meta.regularMarketPrice.flatMap { ($0.isFinite && $0 > 0) ? $0 : nil }
        guard let currentPrice = metaPrice ?? validPoints.last?.close else {
            throw MacroDataError.invalidPrice
        }

        let marketTime = result.meta.regularMarketTime ?? now.timeIntervalSince1970
        let trailingIsCurrentSession: Bool = {
            guard let lastPoint = validPoints.last else { return false }
            let relativeDiff = abs(lastPoint.close - currentPrice) / max(abs(currentPrice), 1e-9)
            if relativeDiff < 0.0005 {
                return true
            }
            let elapsedSinceBar = marketTime - lastPoint.timestamp
            return elapsedSinceBar >= -3_600 && elapsedSinceBar < 72_000
        }()

        // Determine true 1D previous close from valid non-nil daily closes
        let previousClose: Double
        if validPoints.count >= 2 {
            let lastValidClose = validPoints[validPoints.count - 1].close
            let secondLastClose = validPoints[validPoints.count - 2].close
            previousClose = trailingIsCurrentSession ? secondLastClose : lastValidClose
        } else if let metaPrev = result.meta.previousClose, metaPrev.isFinite, metaPrev > 0 {
            previousClose = metaPrev
        } else if let onlyClose = validPoints.last?.close {
            previousClose = onlyClose
        } else {
            previousClose = asset.fallbackPreviousClose
        }

        // Ensure the chart tail accurately reflects the live `regularMarketPrice` without duplicate same-day bars
        if let last = validPoints.last {
            if trailingIsCurrentSession {
                validPoints[validPoints.count - 1] = PricePoint(timestamp: last.timestamp, close: currentPrice)
            } else {
                let tailTimestamp = max(marketTime, last.timestamp + 3_600)
                validPoints.append(PricePoint(timestamp: tailTimestamp, close: currentPrice))
            }
        } else {
            validPoints.append(PricePoint(timestamp: marketTime, close: currentPrice))
        }

        // 30D momentum strictly from first valid close vs currentPrice
        let firstValidClose = validPoints.first?.close ?? result.meta.chartPreviousClose ?? previousClose
        let change1D = currentPrice - previousClose
        let change1DPct = previousClose > 0 ? (change1D / previousClose) * 100.0 : 0.0
        let change30DPct = firstValidClose > 0 ? ((currentPrice - firstValidClose) / firstValidClose) * 100.0 : 0.0

        // Guard against occasional rogue zero/spike ticks in futures or index intraday bars
        let validHighs = (quoteSeries?.high ?? []).compactMap { $0 }.filter {
            $0.isFinite && $0 > 0 && $0 < currentPrice * 4.0
        }
        let validLows = (quoteSeries?.low ?? []).compactMap { $0 }.filter {
            $0.isFinite && $0 > currentPrice * 0.20
        }
        let closeValues = validPoints.map(\.close)

        let high30D = max(validHighs.max() ?? currentPrice, closeValues.max() ?? currentPrice, currentPrice)
        let low30D = min(validLows.min() ?? currentPrice, closeValues.min() ?? currentPrice, currentPrice)

        let marketDate = Date(timeIntervalSince1970: marketTime)

        return AssetQuote(
            asset: asset,
            price: currentPrice,
            previousClose: previousClose,
            change1D: change1D,
            change1DPercent: change1DPct,
            change30DPercent: change30DPct,
            high30D: high30D,
            low30D: low30D,
            history: validPoints,
            source: .yahooFinance,
            marketTimestamp: marketDate
        )
    }

    public static func parseCoinbaseSpot(data: Data, fallback: AssetQuote, now: Date = Date()) throws -> AssetQuote {
        let decoded = try JSONDecoder().decode(CoinbaseSpotResponse.self, from: data)
        guard let spot = Double(decoded.data.amount), spot.isFinite, spot > 0 else {
            throw MacroDataError.invalidPrice
        }

        var updatedHistory = fallback.history
        if !updatedHistory.isEmpty {
            updatedHistory[updatedHistory.count - 1] = PricePoint(date: now, close: spot)
        } else {
            updatedHistory = [PricePoint(date: now, close: spot)]
        }

        let prevClose = fallback.previousClose > 0 ? fallback.previousClose : MacroAssetID.btc.fallbackPreviousClose
        let firstClose = updatedHistory.first?.close ?? prevClose
        let change1D = spot - prevClose
        let change1DPct = prevClose > 0 ? (change1D / prevClose) * 100.0 : 0.0
        let change30DPct = firstClose > 0 ? ((spot - firstClose) / firstClose) * 100.0 : 0.0

        return AssetQuote(
            asset: .btc,
            price: spot,
            previousClose: prevClose,
            change1D: change1D,
            change1DPercent: change1DPct,
            change30DPercent: change30DPct,
            high30D: max(fallback.high30D, spot),
            low30D: min(fallback.low30D, spot),
            history: updatedHistory,
            source: .coinbase,
            marketTimestamp: now
        )
    }

    public static func parseKrakenTicker(data: Data, fallback: AssetQuote, now: Date = Date()) throws -> AssetQuote {
        let decoded = try JSONDecoder().decode(KrakenTickerResponse.self, from: data)
        guard decoded.error.isEmpty,
              let pair = decoded.result?.values.first,
              let lastStr = pair.c.first,
              let spot = Double(lastStr),
              spot.isFinite, spot > 0 else {
            throw MacroDataError.invalidPrice
        }

        let openPrice = pair.o.flatMap(Double.init).flatMap { ($0.isFinite && $0 > 0) ? $0 : nil }
        let prevClose = openPrice ?? fallback.previousClose

        var updatedHistory = fallback.history
        if !updatedHistory.isEmpty {
            updatedHistory[updatedHistory.count - 1] = PricePoint(date: now, close: spot)
        } else {
            updatedHistory = [PricePoint(date: now, close: spot)]
        }

        let firstClose = updatedHistory.first?.close ?? prevClose
        let change1D = spot - prevClose
        let change1DPct = prevClose > 0 ? (change1D / prevClose) * 100.0 : 0.0
        let change30DPct = firstClose > 0 ? ((spot - firstClose) / firstClose) * 100.0 : 0.0

        return AssetQuote(
            asset: .btc,
            price: spot,
            previousClose: prevClose,
            change1D: change1D,
            change1DPercent: change1DPct,
            change30DPercent: change30DPct,
            high30D: max(fallback.high30D, spot),
            low30D: min(fallback.low30D, spot),
            history: updatedHistory,
            source: .kraken,
            marketTimestamp: now
        )
    }
}
