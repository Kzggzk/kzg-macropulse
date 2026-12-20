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

// MARK: - Secondary US-Safe Crypto Fallbacks (Coinbase & Kraken — US-safe only)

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

    private struct CachedTimeframeSeries {
        let points: [PricePoint]
        let fetchedAt: Date
    }

    private struct TimeframeFetchResult: Sendable {
        let points: [PricePoint]
        let isLive: Bool
    }

    private var timeframeCache: [String: CachedTimeframeSeries] = [:]
    private var inFlightSnapshotTask: Task<MarketSnapshot, Never>? = nil
    private var inFlightTimeframeTasks: [String: Task<TimeframeFetchResult, Never>] = [:]

    public static let primaryHost = "query1.finance.yahoo.com"
    public static let maxConcurrentSnapshotFetches = 4
    private static let secondaryHost = "query2.finance.yahoo.com"
    private static let primaryUserAgent = "Mozilla/5.0"
    private static let safariUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1"
    private static let appUserAgent = "MacroPulse/1.07"
    private static let minValidMarketTimestamp: TimeInterval = 946_684_800
    private static let maxValidMarketTimestamp: TimeInterval = 4_102_444_800

    private static let snapshotDeadlineSeconds: TimeInterval = 25.0

    private static let sharedSession: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 7
        config.timeoutIntervalForResource = 14
        config.waitsForConnectivity = false
        config.httpMaximumConnectionsPerHost = maxConcurrentSnapshotFetches
        config.httpAdditionalHeaders = ["User-Agent": appUserAgent]
        return URLSession(configuration: config)
    }()

    public init(session: URLSession? = nil) {
        self.session = session ?? Self.sharedSession
    }

    public func clearCache() {
        timeframeCache.removeAll()
    }

    /// Cancels all active snapshot and timeframe network tasks (e.g. when entering background).
    public func cancelInFlightFetches() {
        inFlightSnapshotTask?.cancel()
        inFlightSnapshotTask = nil
        for (_, task) in inFlightTimeframeTasks {
            task.cancel()
        }
        inFlightTimeframeTasks.removeAll()
    }

    /// Identifies transport errors that indicate offline or unreachable DNS state where immediate retries waste time.
    public static func isOfflineOrDNSError(_ error: Error) -> Bool {
        guard let urlError = error as? URLError else { return false }
        switch urlError.code {
        case .notConnectedToInternet,
             .dataNotAllowed,
             .cannotFindHost,
             .dnsLookupFailed,
             .internationalRoamingOff,
             .networkConnectionLost:
            return true
        default:
            return false
        }
    }

    /// Fetches multi-timeframe (`1W`, `1M`, `3M`, `1Y`) chart series from Yahoo Finance v8
    /// with actor-isolated in-memory caching, in-flight request deduplication, and deterministic offline fallback.
    public func fetchTimeframeHistory(
        for asset: MacroAssetID,
        timeframe: ChartTimeframe,
        fallbackQuote: AssetQuote,
        now: Date = Date()
    ) async -> (points: [PricePoint], isLive: Bool) {
        if timeframe == .oneMonth && fallbackQuote.history.count >= 5 {
            return (fallbackQuote.history, fallbackQuote.source.isLive)
        }

        let cacheKey = "\(asset.rawValue)_\(timeframe.rawValue)"
        if let cached = timeframeCache[cacheKey],
           now.timeIntervalSince(cached.fetchedAt) < timeframe.cacheTTLSeconds,
           cached.points.count >= 2 {
            return (cached.points, true)
        }

        if let existingTask = inFlightTimeframeTasks[cacheKey] {
            let shared = await existingTask.value
            return (shared.points, shared.isLive)
        }

        let task = Task<TimeframeFetchResult, Never> {
            await self.performTimeframeFetch(
                asset: asset,
                timeframe: timeframe,
                fallbackQuote: fallbackQuote,
                now: now
            )
        }

        inFlightTimeframeTasks[cacheKey] = task
        defer {
            if inFlightTimeframeTasks[cacheKey] == task {
                inFlightTimeframeTasks[cacheKey] = nil
            }
        }
        let result = await task.value

        if result.isLive && result.points.count >= 2 {
            timeframeCache[cacheKey] = CachedTimeframeSeries(points: result.points, fetchedAt: now)
        }
        return (result.points, result.isLive)
    }

    private func performTimeframeFetch(
        asset: MacroAssetID,
        timeframe: ChartTimeframe,
        fallbackQuote: AssetQuote,
        now: Date
    ) async -> TimeframeFetchResult {
        let attempts: [(String, String)] = [
            (Self.primaryHost, Self.primaryUserAgent),
            (Self.secondaryHost, Self.safariUserAgent)
        ]

        for (index, attempt) in attempts.enumerated() {
            if Task.isCancelled { break }
            if index > 0 {
                do {
                    try await Task.sleep(nanoseconds: 160_000_000)
                } catch {
                    if Task.isCancelled { break }
                }
            }
            if Task.isCancelled { break }
            guard let url = Self.yahooChartURL(symbol: asset.yahooSymbol, timeframe: timeframe, host: attempt.0) else {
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
                let parsed = try Self.parseYahooTimeframeSeries(data: data, now: now)
                if parsed.count >= 2 {
                    return TimeframeFetchResult(points: parsed, isLive: true)
                }
            } catch {
                if Task.isCancelled || Self.isOfflineOrDNSError(error) { break }
                continue
            }
        }

        let fallbackPoints = Self.synthesizedFallbackHistory(
            for: asset,
            timeframe: timeframe,
            anchorQuote: fallbackQuote,
            now: now
        )
        return TimeframeFetchResult(points: fallbackPoints, isLive: false)
    }

    public func fetchLiveSnapshot(
        assets: [MacroAssetID] = MacroAssetID.allCases,
        fallbackSnapshot: MarketSnapshot? = nil
    ) async -> MarketSnapshot {
        await fetchLiveSnapshot(
            assets: assets,
            fallbackSnapshot: fallbackSnapshot,
            maxConcurrent: Self.maxConcurrentSnapshotFetches
        )
    }

    public func fetchLiveSnapshot(
        assets: [MacroAssetID] = MacroAssetID.allCases,
        fallbackSnapshot: MarketSnapshot? = nil,
        maxConcurrent: Int
    ) async -> MarketSnapshot {
        let uniqueAssets = Self.deduplicatedAssets(assets)
        let clampedConcurrency = Swift.max(1, Swift.min(maxConcurrent, Self.maxConcurrentSnapshotFetches))
        let isFullSnapshot = uniqueAssets == MacroAssetID.allCases
        if isFullSnapshot, let active = inFlightSnapshotTask {
            return await active.value
        }

        let task = Task<MarketSnapshot, Never> {
            await self.performLiveSnapshotFetch(
                assets: uniqueAssets,
                fallbackSnapshot: fallbackSnapshot,
                maxConcurrent: clampedConcurrency
            )
        }
        if isFullSnapshot {
            inFlightSnapshotTask = task
        }
        defer {
            if isFullSnapshot, inFlightSnapshotTask == task {
                inFlightSnapshotTask = nil
            }
        }
        return await task.value
    }

    private static func deduplicatedAssets(_ assets: [MacroAssetID]) -> [MacroAssetID] {
        var seen: Set<MacroAssetID> = []
        seen.reserveCapacity(assets.count)
        var ordered: [MacroAssetID] = []
        ordered.reserveCapacity(assets.count)
        for asset in assets where seen.insert(asset).inserted {
            ordered.append(asset)
        }
        return ordered
    }

    private static func sanitizeTimestamp(_ raw: TimeInterval?, fallback: Date) -> TimeInterval {
        let fallbackTS = fallback.timeIntervalSince1970
        let safeFallback = fallbackTS.isFinite
            ? Swift.min(Swift.max(fallbackTS, minValidMarketTimestamp), maxValidMarketTimestamp)
            : 1_767_225_600.0
        guard let raw, raw.isFinite else { return safeFallback }
        if raw < minValidMarketTimestamp || raw > maxValidMarketTimestamp {
            return safeFallback
        }
        return raw
    }

    private func performLiveSnapshotFetch(
        assets: [MacroAssetID],
        fallbackSnapshot: MarketSnapshot?,
        maxConcurrent: Int
    ) async -> MarketSnapshot {
        let now = Date()
        let fallback = fallbackSnapshot ?? SnapshotStore.loadInitialSnapshot(now: now)
        let fallbackMap = fallback.quoteMap

        guard !assets.isEmpty else {
            let hasCachedOrigin = fallback.freshness == .cached || fallback.quotes.contains { $0.source == .cached || $0.source.isLive }
            return MarketSnapshot(
                quotes: [],
                updatedAt: now,
                freshness: hasCachedOrigin ? .cached : .baseline,
                liveCount: 0,
                totalCount: 0
            )
        }

        let deadline = ProcessInfo.processInfo.systemUptime + Self.snapshotDeadlineSeconds

        let fetchedQuotes: [MacroAssetID: AssetQuote] = await withTaskGroup(
            of: (MacroAssetID, AssetQuote?, Bool).self
        ) { group in
            let maxConcurrency = Swift.max(1, Swift.min(maxConcurrent, Swift.max(assets.count, 1)))
            var iterator = assets.makeIterator()
            var launched = 0

            while launched < maxConcurrency, let asset = iterator.next() {
                let existingFallback = fallbackMap[asset] ?? SnapshotStore.baselineQuote(for: asset, now: now)
                group.addTask {
                    let outcome = await self.fetchAsset(asset, fallback: existingFallback, now: now)
                    return (asset, outcome.quote, outcome.offlineAbort)
                }
                launched += 1
            }

            var results: [MacroAssetID: AssetQuote] = [:]
            results.reserveCapacity(assets.count)
            var offlineErrors = 0
            var stopDispatching = false

            for await (asset, quote, offlineAbort) in group {
                if let quote {
                    results[asset] = quote
                    offlineErrors = 0
                } else if offlineAbort {
                    offlineErrors += 1
                    if offlineErrors >= 3 {
                        stopDispatching = true
                    }
                }
                if ProcessInfo.processInfo.systemUptime >= deadline {
                    stopDispatching = true
                }
                if !Task.isCancelled, !stopDispatching, let nextAsset = iterator.next() {
                    let existingFallback = fallbackMap[nextAsset] ?? SnapshotStore.baselineQuote(for: nextAsset, now: now)
                    group.addTask {
                        let outcome = await self.fetchAsset(nextAsset, fallback: existingFallback, now: now)
                        return (nextAsset, outcome.quote, outcome.offlineAbort)
                    }
                }
            }
            return results
        }

        var mergedQuotes: [AssetQuote] = []
        mergedQuotes.reserveCapacity(assets.count)
        var liveCount = 0

        for asset in assets {
            if let live = fetchedQuotes[asset] {
                mergedQuotes.append(live)
                if live.source.isLive {
                    liveCount += 1
                }
            } else if let existing = fallbackMap[asset] {
                let sanitized = SnapshotStore.sanitizeQuote(existing, now: now)
                let preservedSource: QuoteSource = sanitized.source == .embeddedBaseline ? .embeddedBaseline : .cached
                mergedQuotes.append(AssetQuote(
                    asset: sanitized.asset,
                    price: sanitized.price,
                    previousClose: sanitized.previousClose,
                    change1D: sanitized.change1D,
                    change1DPercent: sanitized.change1DPercent,
                    change30DPercent: sanitized.change30DPercent,
                    high30D: sanitized.high30D,
                    low30D: sanitized.low30D,
                    history: sanitized.history,
                    source: preservedSource,
                    marketTimestamp: sanitized.marketTimestamp
                ))
            } else {
                mergedQuotes.append(SnapshotStore.baselineQuote(for: asset, now: now))
            }
        }

        let hasCachedOrigin = fallback.freshness == .cached || fallback.quotes.contains { $0.source == .cached || $0.source.isLive }
        let freshness: DataFreshness
        if liveCount > 0 && (liveCount == assets.count || (assets.count >= 8 && liveCount >= assets.count - 2)) {
            freshness = .live
        } else if liveCount > 0 {
            freshness = .partialLive
        } else if hasCachedOrigin {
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

    private func fetchAsset(_ asset: MacroAssetID, fallback: AssetQuote, now: Date) async -> (quote: AssetQuote?, offlineAbort: Bool) {
        if Task.isCancelled { return (nil, false) }
        // Primary: Yahoo Finance v8 (query1 -> query2 fallback with dual UA resilience)
        let yahooResult = await fetchYahooQuote(for: asset, now: now)
        if let yahooQuote = yahooResult.quote {
            return (yahooQuote, false)
        }
        if yahooResult.offlineAbort {
            return (nil, true)
        }

        if Task.isCancelled { return (nil, false) }
        // Secondary US-safe live fallbacks for BTC, ETH & SOL: Coinbase -> Kraken
        if asset == .btc || asset == .eth || asset == .sol {
            if let coinbaseQuote = await fetchCoinbaseCrypto(asset: asset, fallback: fallback, now: now) {
                return (coinbaseQuote, false)
            }
            if Task.isCancelled { return (nil, false) }
            if let krakenQuote = await fetchKrakenCrypto(asset: asset, fallback: fallback, now: now) {
                return (krakenQuote, false)
            }
        }

        return (nil, false)
    }

    private func fetchYahooQuote(for asset: MacroAssetID, now: Date) async -> (quote: AssetQuote?, offlineAbort: Bool) {
        let attempts: [(String, String)] = [
            (Self.primaryHost, Self.primaryUserAgent),
            (Self.secondaryHost, Self.safariUserAgent)
        ]

        for (index, attempt) in attempts.enumerated() {
            if Task.isCancelled { return (nil, false) }
            if index > 0 {
                do {
                    try await Task.sleep(nanoseconds: 160_000_000)
                } catch {
                    if Task.isCancelled { return (nil, false) }
                }
            }
            if Task.isCancelled { return (nil, false) }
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
                return (try Self.parseYahooChart(data: data, asset: asset, now: now), false)
            } catch {
                if Task.isCancelled { return (nil, false) }
                if Self.isOfflineOrDNSError(error) { return (nil, true) }
                continue
            }
        }
        return (nil, false)
    }

    private func fetchCoinbaseCrypto(asset: MacroAssetID, fallback: AssetQuote, now: Date) async -> AssetQuote? {
        if Task.isCancelled { return nil }
        guard let url = Self.coinbaseSpotURL(for: asset) else { return nil }
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(Self.appUserAgent, forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return nil }
            return try Self.parseCoinbaseSpot(data: data, fallback: fallback, now: now)
        } catch {
            return nil
        }
    }

    private func fetchKrakenCrypto(asset: MacroAssetID, fallback: AssetQuote, now: Date) async -> AssetQuote? {
        if Task.isCancelled { return nil }
        guard let url = Self.krakenTickerURL(for: asset) else { return nil }
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(Self.appUserAgent, forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return nil }
            return try Self.parseKrakenTicker(data: data, fallback: fallback, now: now)
        } catch {
            return nil
        }
    }

    // MARK: - Deterministic Static Parsers & URL Builders (Unit-Testable)

    public static func coinbaseSpotURL(for asset: MacroAssetID) -> URL? {
        switch asset {
        case .btc:
            return URL(string: "https://api.coinbase.com/v2/prices/BTC-USD/spot")
        case .eth:
            return URL(string: "https://api.coinbase.com/v2/prices/ETH-USD/spot")
        case .sol:
            return URL(string: "https://api.coinbase.com/v2/prices/SOL-USD/spot")
        default:
            return nil
        }
    }

    public static func krakenTickerURL(for asset: MacroAssetID) -> URL? {
        switch asset {
        case .btc:
            return URL(string: "https://api.kraken.com/0/public/Ticker?pair=XBTUSD")
        case .eth:
            return URL(string: "https://api.kraken.com/0/public/Ticker?pair=XETHZUSD")
        case .sol:
            return URL(string: "https://api.kraken.com/0/public/Ticker?pair=SOLUSD")
        default:
            return nil
        }
    }

    public static func yahooChartURL(symbol: String, host: String = primaryHost) -> URL? {
        yahooChartURL(symbol: symbol, timeframe: .oneMonth, host: host)
    }

    public static func yahooChartURL(
        symbol: String,
        timeframe: ChartTimeframe,
        host: String = primaryHost
    ) -> URL? {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "^=/")
        guard let encoded = symbol.addingPercentEncoding(withAllowedCharacters: allowed) else {
            return nil
        }
        return URL(
            string: "https://\(host)/v8/finance/chart/\(encoded)?range=\(timeframe.yahooRange)&interval=\(timeframe.yahooInterval)"
        )
    }

    /// Parses Yahoo Finance v8 multi-timeframe series (`5d/1h`, `1mo/1d`, `3mo/1d`, `1y/1wk`)
    /// into deduplicated, sorted finite positive `PricePoint` values.
    public static func parseYahooTimeframeSeries(data: Data, now: Date = Date()) throws -> [PricePoint] {
        let decoded = try JSONDecoder().decode(YahooChartResponse.self, from: data)
        guard let result = decoded.chart.result?.first else {
            throw MacroDataError.emptyPayload
        }

        let rawCloses = result.indicators.quote?.first?.close ?? []
        let rawTimestamps = result.timestamp ?? []
        var dedupByTimestamp: [TimeInterval: PricePoint] = [:]
        dedupByTimestamp.reserveCapacity(rawCloses.count)

        for (index, optionalClose) in rawCloses.enumerated() {
            guard let close = optionalClose, close.isFinite, close > 0 else { continue }
            let timestamp: TimeInterval
            if index < rawTimestamps.count,
               rawTimestamps[index].isFinite,
               rawTimestamps[index] >= Self.minValidMarketTimestamp,
               rawTimestamps[index] <= Self.maxValidMarketTimestamp {
                timestamp = rawTimestamps[index]
            } else {
                let offset = Double(rawCloses.count - 1 - index) * 86_400
                timestamp = Self.sanitizeTimestamp(now.addingTimeInterval(-offset).timeIntervalSince1970, fallback: now)
            }
            dedupByTimestamp[timestamp] = PricePoint(timestamp: timestamp, close: close)
        }

        var points = dedupByTimestamp.values.sorted { $0.timestamp < $1.timestamp }
        if let metaPrice = result.meta.regularMarketPrice, metaPrice.isFinite, metaPrice > 0 {
            let marketTime = Self.sanitizeTimestamp(result.meta.regularMarketTime, fallback: now)
            if let last = points.last {
                if marketTime - last.timestamp < 3_600 {
                    points[points.count - 1] = PricePoint(timestamp: last.timestamp, close: metaPrice)
                } else {
                    points.append(PricePoint(timestamp: marketTime, close: metaPrice))
                }
            } else {
                points.append(PricePoint(timestamp: marketTime, close: metaPrice))
            }
        }
        guard !points.isEmpty else {
            throw MacroDataError.invalidPrice
        }
        return points
    }

    /// Deterministic offline curve synthesis anchored precisely to `anchorQuote.price` at `now`.
    public static func synthesizedFallbackHistory(
        for asset: MacroAssetID,
        timeframe: ChartTimeframe,
        anchorQuote: AssetQuote,
        now: Date = Date()
    ) -> [PricePoint] {
        let baseHistory = anchorQuote.history.count >= 2
            ? anchorQuote.history
            : SnapshotStore.baselineQuote(for: asset, now: now).history

        if timeframe == .oneMonth {
            return baseHistory
        }

        let endPrice = (anchorQuote.price.isFinite && anchorQuote.price > 1e-4)
            ? anchorQuote.price
            : max(asset.fallbackPrice, 1e-4)
        let seedPhase: Double = {
            switch asset {
            case .us10y: return 0.4
            case .dxy: return 1.1
            case .vix: return 2.0
            case .gold: return 2.7
            case .wti: return 3.3
            case .ndx: return 4.0
            case .sox: return 4.6
            case .btc: return 5.2
            case .spx: return 5.8
            case .hstech: return 6.4
            case .us3m: return 0.75
            case .hyg: return 1.55
            case .copper: return 3.00
            case .usdjpy: return 1.35
            case .eth: return 5.55
            case .tlt: return 0.90
            case .tip: return 1.02
            case .lqd: return 1.72
            case .eurusd: return 1.24
            case .usdcny: return 1.48
            case .silver: return 2.86
            case .natgas: return 3.58
            case .rut: return 6.10
            case .nikkei: return 6.72
            case .us5y: return 0.58
            case .us30y: return 0.22
            case .dax: return 6.95
            case .eem: return 6.26
            case .xlf: return 5.94
            case .sol: return 5.38
            case .nvda: return 4.78
            case .aapl: return 4.18
            case .msft: return 4.34
            case .tsla: return 4.96
            case .tsm: return 4.62
            case .amzn: return 4.46
            }
        }()

        let volScale: Double = {
            switch asset {
            case .us10y: return 0.045
            case .dxy: return 0.028
            case .vix: return 0.16
            case .gold: return 0.065
            case .wti: return 0.085
            case .ndx: return 0.075
            case .sox: return 0.105
            case .btc: return 0.18
            case .spx: return 0.055
            case .hstech: return 0.115
            case .us3m: return 0.025
            case .hyg: return 0.032
            case .copper: return 0.090
            case .usdjpy: return 0.042
            case .eth: return 0.21
            case .tlt: return 0.068
            case .tip: return 0.030
            case .lqd: return 0.038
            case .eurusd: return 0.026
            case .usdcny: return 0.015
            case .silver: return 0.105
            case .natgas: return 0.145
            case .rut: return 0.082
            case .nikkei: return 0.078
            case .us5y: return 0.042
            case .us30y: return 0.048
            case .dax: return 0.068
            case .eem: return 0.074
            case .xlf: return 0.064
            case .sol: return 0.25
            case .nvda: return 0.145
            case .aapl: return 0.072
            case .msft: return 0.070
            case .tsla: return 0.165
            case .tsm: return 0.112
            case .amzn: return 0.088
            }
        }()

        let pointCount: Int
        let stepSeconds: TimeInterval
        let trendFactor: Double

        switch timeframe {
        case .oneWeek:
            pointCount = 30
            stepSeconds = 14_400 // 4-hour spacing across ~5 days
            trendFactor = anchorQuote.change1DPercent * 1.4 / 100.0
        case .oneMonth:
            return baseHistory
        case .threeMonths:
            pointCount = 63
            stepSeconds = 123_428 // ~90 days across 63 sessions
            trendFactor = (anchorQuote.change30DPercent * 1.65) / 100.0
        case .oneYear:
            pointCount = 52
            stepSeconds = 604_800 // 52 weekly candles
            trendFactor = (anchorQuote.change30DPercent * 2.4) / 100.0
        }

        let clampedTrend = trendFactor.isFinite ? min(max(trendFactor, -0.35), 0.45) : 0.0
        let startPrice = max(endPrice / (1.0 + clampedTrend), endPrice * 0.45)
        let ampScale: Double = {
            switch timeframe {
            case .oneWeek: return 0.22
            case .oneMonth: return 0.55
            case .threeMonths: return 0.85
            case .oneYear: return 1.25
            }
        }()

        var points: [PricePoint] = []
        points.reserveCapacity(pointCount)

        for idx in 0..<pointCount {
            let progress = Double(idx) / Double(max(pointCount - 1, 1))
            let timestamp = now.addingTimeInterval(-Double(pointCount - 1 - idx) * stepSeconds).timeIntervalSince1970
            if idx == pointCount - 1 {
                points.append(PricePoint(timestamp: timestamp, close: endPrice))
                continue
            }
            let linear = startPrice + (endPrice - startPrice) * progress
            let envelope = sin(progress * .pi)
            let wave1 = sin(progress * .pi * 3.5 + seedPhase) * 0.65
            let wave2 = cos(progress * .pi * 7.2 + seedPhase * 1.3) * 0.35
            let modulation = 1.0 + (wave1 + wave2) * volScale * ampScale * envelope
            let value = max(linear * modulation, endPrice * 0.20)
            points.append(PricePoint(timestamp: timestamp, close: value))
        }
        return points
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
            if index < rawTimestamps.count,
               rawTimestamps[index].isFinite,
               rawTimestamps[index] >= Self.minValidMarketTimestamp,
               rawTimestamps[index] <= Self.maxValidMarketTimestamp {
                timestamp = rawTimestamps[index]
            } else {
                let offset = Double(rawCloses.count - 1 - index) * 86_400
                timestamp = Self.sanitizeTimestamp(now.addingTimeInterval(-offset).timeIntervalSince1970, fallback: now)
            }
            dedupByTimestamp[timestamp] = PricePoint(timestamp: timestamp, close: close)
        }

        var validPoints = dedupByTimestamp.values.sorted { $0.timestamp < $1.timestamp }

        let metaPrice = result.meta.regularMarketPrice.flatMap { ($0.isFinite && $0 > 0) ? $0 : nil }
        guard let currentPrice = metaPrice ?? validPoints.last?.close else {
            throw MacroDataError.invalidPrice
        }

        let marketTime = Self.sanitizeTimestamp(result.meta.regularMarketTime, fallback: now)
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
        let rawChange1D = currentPrice - previousClose
        let change1D = rawChange1D.isFinite ? rawChange1D : 0.0
        let rawChange1DPct = (previousClose.isFinite && previousClose > 0) ? (change1D / previousClose) * 100.0 : 0.0
        let change1DPct = rawChange1DPct.isFinite ? rawChange1DPct : 0.0
        let rawChange30DPct = (firstValidClose.isFinite && firstValidClose > 0) ? ((currentPrice - firstValidClose) / firstValidClose) * 100.0 : 0.0
        let change30DPct = rawChange30DPct.isFinite ? rawChange30DPct : 0.0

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

    private static func deduplicatedSortedHistory(_ history: [PricePoint]) -> [PricePoint] {
        var byTimestamp: [TimeInterval: PricePoint] = [:]
        byTimestamp.reserveCapacity(history.count)
        for point in history where point.timestamp.isFinite && point.close.isFinite && point.close > 0 {
            byTimestamp[point.timestamp] = point
        }
        return byTimestamp.values.sorted { $0.timestamp < $1.timestamp }
    }

    public static func parseCoinbaseSpot(data: Data, fallback: AssetQuote, now: Date = Date()) throws -> AssetQuote {
        let decoded = try JSONDecoder().decode(CoinbaseSpotResponse.self, from: data)
        guard let spot = Double(decoded.data.amount), spot.isFinite, spot > 0 else {
            throw MacroDataError.invalidPrice
        }

        let resolvedAsset = fallback.asset
        var updatedHistory = deduplicatedSortedHistory(fallback.history)
        let nowTS = Self.sanitizeTimestamp(now.timeIntervalSince1970, fallback: now)
        if updatedHistory.count >= 2 {
            let prevPoint = updatedHistory[updatedHistory.count - 2]
            let tailTS = prevPoint.timestamp.isFinite
                ? Swift.max(nowTS, prevPoint.timestamp + 60.0)
                : nowTS
            updatedHistory[updatedHistory.count - 1] = PricePoint(timestamp: tailTS, close: spot)
        } else if !updatedHistory.isEmpty {
            updatedHistory[updatedHistory.count - 1] = PricePoint(timestamp: nowTS, close: spot)
        } else {
            updatedHistory = [PricePoint(timestamp: nowTS, close: spot)]
        }

        let prevClose = (fallback.previousClose.isFinite && fallback.previousClose > 0)
            ? fallback.previousClose
            : resolvedAsset.fallbackPreviousClose
        let firstClose = updatedHistory.first?.close ?? prevClose
        let rawChange1D = spot - prevClose
        let change1D = rawChange1D.isFinite ? rawChange1D : 0.0
        let rawChange1DPct = prevClose > 0 ? (change1D / prevClose) * 100.0 : 0.0
        let change1DPct = rawChange1DPct.isFinite ? rawChange1DPct : 0.0
        let rawChange30DPct = (firstClose.isFinite && firstClose > 0) ? ((spot - firstClose) / firstClose) * 100.0 : 0.0
        let change30DPct = rawChange30DPct.isFinite ? rawChange30DPct : 0.0
        let safeHigh30D = fallback.high30D.isFinite ? max(fallback.high30D, spot) : spot
        let safeLow30D = (fallback.low30D.isFinite && fallback.low30D > 0) ? min(fallback.low30D, spot) : spot

        return AssetQuote(
            asset: resolvedAsset,
            price: spot,
            previousClose: prevClose,
            change1D: change1D,
            change1DPercent: change1DPct,
            change30DPercent: change30DPct,
            high30D: safeHigh30D,
            low30D: safeLow30D,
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

        let resolvedAsset = fallback.asset
        let openPrice = pair.o.flatMap(Double.init).flatMap { ($0.isFinite && $0 > 0) ? $0 : nil }
        let fallbackPrev = (fallback.previousClose.isFinite && fallback.previousClose > 0)
            ? fallback.previousClose
            : resolvedAsset.fallbackPreviousClose
        let prevClose = openPrice ?? fallbackPrev

        var updatedHistory = deduplicatedSortedHistory(fallback.history)
        let nowTS = Self.sanitizeTimestamp(now.timeIntervalSince1970, fallback: now)
        if updatedHistory.count >= 2 {
            let prevPoint = updatedHistory[updatedHistory.count - 2]
            let tailTS = prevPoint.timestamp.isFinite
                ? Swift.max(nowTS, prevPoint.timestamp + 60.0)
                : nowTS
            updatedHistory[updatedHistory.count - 1] = PricePoint(timestamp: tailTS, close: spot)
        } else if !updatedHistory.isEmpty {
            updatedHistory[updatedHistory.count - 1] = PricePoint(timestamp: nowTS, close: spot)
        } else {
            updatedHistory = [PricePoint(timestamp: nowTS, close: spot)]
        }

        let firstClose = updatedHistory.first?.close ?? prevClose
        let rawChange1D = spot - prevClose
        let change1D = rawChange1D.isFinite ? rawChange1D : 0.0
        let rawChange1DPct = prevClose > 0 ? (change1D / prevClose) * 100.0 : 0.0
        let change1DPct = rawChange1DPct.isFinite ? rawChange1DPct : 0.0
        let rawChange30DPct = (firstClose.isFinite && firstClose > 0) ? ((spot - firstClose) / firstClose) * 100.0 : 0.0
        let change30DPct = rawChange30DPct.isFinite ? rawChange30DPct : 0.0
        let safeHigh30D = fallback.high30D.isFinite ? max(fallback.high30D, spot) : spot
        let safeLow30D = (fallback.low30D.isFinite && fallback.low30D > 0) ? min(fallback.low30D, spot) : spot

        return AssetQuote(
            asset: resolvedAsset,
            price: spot,
            previousClose: prevClose,
            change1D: change1D,
            change1DPercent: change1DPct,
            change30DPercent: change30DPct,
            high30D: safeHigh30D,
            low30D: safeLow30D,
            history: updatedHistory,
            source: .kraken,
            marketTimestamp: now
        )
    }
}
