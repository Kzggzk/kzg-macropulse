import Foundation

public enum DuelChartMode: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case indexed100
    case ratioAB

    public var id: String { rawValue }

    public func label(isChinese: Bool) -> String {
        switch self {
        case .indexed100:
            return isChinese ? "基准 100" : "Base 100"
        case .ratioAB:
            return isChinese ? "比值 A/B" : "Ratio A/B"
        }
    }
}

public struct AssetDuelPoint: Identifiable, Hashable, Sendable {
    public let id: Int
    public let date: Date
    public let normA: Double
    public let normB: Double
    public let ratioAB: Double

    public init(
        id: Int,
        date: Date,
        normA: Double,
        normB: Double,
        ratioAB: Double
    ) {
        self.id = id
        self.date = date
        self.normA = normA
        self.normB = normB
        self.ratioAB = ratioAB
    }
}

public struct AssetDuelResult: Hashable, Sendable {
    public let assetA: MacroAssetID
    public let assetB: MacroAssetID
    public let returnAPercent: Double
    public let returnBPercent: Double
    public let outperformanceAMinusB: Double
    public let currentRatio: Double
    public let ratioChangePercent: Double
    public let pearsonCorrelation: Double
    public let points: [AssetDuelPoint]
    public let winnerAsset: MacroAssetID
    public let summaryEN: String
    public let summaryZH: String

    public init(
        assetA: MacroAssetID,
        assetB: MacroAssetID,
        returnAPercent: Double,
        returnBPercent: Double,
        outperformanceAMinusB: Double,
        currentRatio: Double,
        ratioChangePercent: Double,
        pearsonCorrelation: Double,
        points: [AssetDuelPoint],
        winnerAsset: MacroAssetID,
        summaryEN: String,
        summaryZH: String
    ) {
        self.assetA = assetA
        self.assetB = assetB
        self.returnAPercent = returnAPercent
        self.returnBPercent = returnBPercent
        self.outperformanceAMinusB = outperformanceAMinusB
        self.currentRatio = currentRatio
        self.ratioChangePercent = ratioChangePercent
        self.pearsonCorrelation = pearsonCorrelation
        self.points = points
        self.winnerAsset = winnerAsset
        self.summaryEN = summaryEN
        self.summaryZH = summaryZH
    }

    public func summary(isChinese: Bool) -> String {
        isChinese ? summaryZH : summaryEN
    }
}

public enum AssetDuelEngine: Sendable {
    private static let ratioFloor: Double = 1e-6
    private static let positiveEpsilon: Double = 1e-12
    private static let secondsPerDay: TimeInterval = 86_400

    public static let featuredPairs: [(MacroAssetID, MacroAssetID)] = [
        (.gold, .btc),
        (.nvda, .sox),
        (.hstech, .ndx),
        (.silver, .copper),
        (.tlt, .spx),
        (.sol, .eth)
    ]

    /// Compares two assets over their aligned trailing session histories.
    /// Normalizes the opening observation to `100.0`, computes `closeA / max(closeB, 1e-6)`,
    /// and estimates daily log-return Pearson correlation clamped to `-1.0...1.0`.
    public static func compare(
        assetA: MacroAssetID,
        assetB: MacroAssetID,
        snapshot: MarketSnapshot
    ) -> AssetDuelResult {
        let seriesA = resolveSeries(for: assetA, snapshot: snapshot)
        let seriesB = resolveSeries(for: assetB, snapshot: snapshot)
        let alignedCount = min(seriesA.count, seriesB.count)

        guard alignedCount > 0 else {
            let correlation = assetA == assetB ? 1.0 : 0.0
            let copy = buildSummary(
                assetA: assetA,
                assetB: assetB,
                winnerAsset: assetA,
                sessionCount: 0,
                returnAPercent: 0.0,
                returnBPercent: 0.0,
                outperformanceAMinusB: 0.0,
                currentRatio: 0.0,
                ratioChangePercent: 0.0,
                pearsonCorrelation: correlation
            )
            return AssetDuelResult(
                assetA: assetA,
                assetB: assetB,
                returnAPercent: 0.0,
                returnBPercent: 0.0,
                outperformanceAMinusB: 0.0,
                currentRatio: 0.0,
                ratioChangePercent: 0.0,
                pearsonCorrelation: correlation,
                points: [],
                winnerAsset: assetA,
                summaryEN: copy.en,
                summaryZH: copy.zh
            )
        }

        let alignedA = Array(seriesA.suffix(alignedCount))
        let alignedB = Array(seriesB.suffix(alignedCount))
        let baseA = alignedA[0].close
        let baseB = alignedB[0].close

        var points: [AssetDuelPoint] = []
        points.reserveCapacity(alignedCount)
        var prevTimestamp: TimeInterval = 0.0

        for index in 0..<alignedCount {
            let pointA = alignedA[index]
            let pointB = alignedB[index]
            let closeA = pointA.close
            let closeB = pointB.close

            let normA: Double
            let normB: Double
            if index == 0 {
                normA = 100.0
                normB = 100.0
            } else {
                normA = baseA > positiveEpsilon
                    ? sanitize((closeA / baseA) * 100.0, fallback: 100.0)
                    : 100.0
                normB = baseB > positiveEpsilon
                    ? sanitize((closeB / baseB) * 100.0, fallback: 100.0)
                    : 100.0
            }

            let denominator = max(closeB, ratioFloor)
            let ratioAB = sanitize(closeA / denominator, fallback: 0.0)
            let rawTS = max(pointA.timestamp, pointB.timestamp)
            let safeRawTS = rawTS.isFinite ? rawTS : (index == 0 ? 0.0 : prevTimestamp + 60.0)
            let timestamp = index == 0 ? safeRawTS : max(safeRawTS, prevTimestamp + 60.0)
            prevTimestamp = timestamp
            let pointDate = Date(timeIntervalSince1970: timestamp)

            points.append(
                AssetDuelPoint(
                    id: index,
                    date: pointDate,
                    normA: normA,
                    normB: normB,
                    ratioAB: ratioAB
                )
            )
        }

        let endA = alignedA[alignedCount - 1].close
        let endB = alignedB[alignedCount - 1].close

        let returnAPercent: Double
        let returnBPercent: Double
        if alignedCount >= 2 {
            returnAPercent = baseA > positiveEpsilon
                ? normalizeZero(sanitize(((endA - baseA) / baseA) * 100.0, fallback: 0.0))
                : 0.0
            returnBPercent = baseB > positiveEpsilon
                ? normalizeZero(sanitize(((endB - baseB) / baseB) * 100.0, fallback: 0.0))
                : 0.0
        } else {
            returnAPercent = 0.0
            returnBPercent = 0.0
        }

        let outperformanceAMinusB = normalizeZero(
            sanitize(returnAPercent - returnBPercent, fallback: 0.0)
        )
        let firstRatio = points.first?.ratioAB ?? 0.0
        let currentRatio = points.last?.ratioAB ?? 0.0
        let ratioChangePercent: Double
        if alignedCount >= 2, firstRatio > ratioFloor {
            ratioChangePercent = normalizeZero(
                sanitize(((currentRatio - firstRatio) / firstRatio) * 100.0, fallback: 0.0)
            )
        } else {
            ratioChangePercent = 0.0
        }

        let pearsonCorrelation = logReturnPearson(
            seriesA: alignedA,
            seriesB: alignedB,
            sameAsset: assetA == assetB
        )
        let winnerAsset: MacroAssetID = returnAPercent >= returnBPercent ? assetA : assetB
        let copy = buildSummary(
            assetA: assetA,
            assetB: assetB,
            winnerAsset: winnerAsset,
            sessionCount: alignedCount,
            returnAPercent: returnAPercent,
            returnBPercent: returnBPercent,
            outperformanceAMinusB: outperformanceAMinusB,
            currentRatio: currentRatio,
            ratioChangePercent: ratioChangePercent,
            pearsonCorrelation: pearsonCorrelation
        )

        return AssetDuelResult(
            assetA: assetA,
            assetB: assetB,
            returnAPercent: returnAPercent,
            returnBPercent: returnBPercent,
            outperformanceAMinusB: outperformanceAMinusB,
            currentRatio: currentRatio,
            ratioChangePercent: ratioChangePercent,
            pearsonCorrelation: pearsonCorrelation,
            points: points,
            winnerAsset: winnerAsset,
            summaryEN: copy.en,
            summaryZH: copy.zh
        )
    }

    // MARK: - Private Helpers

    private static func resolveSeries(
        for asset: MacroAssetID,
        snapshot: MarketSnapshot
    ) -> [PricePoint] {
        if let quote = snapshot.quote(for: asset) {
            let valid = quote.history
                .filter { $0.timestamp.isFinite && $0.close.isFinite && $0.close > 0.0 }
                .sorted { $0.timestamp < $1.timestamp }
            if valid.count >= 2 {
                return valid
            }
        }

        let anchor = snapshot.updatedAt.timeIntervalSince1970
        let safeAnchor = anchor.isFinite ? anchor : 0.0
        let fallbackCloses = asset.fallback30DCloses.filter { $0.isFinite && $0 > 0.0 }
        guard fallbackCloses.isEmpty == false else {
            let quotePrice = snapshot.quote(for: asset)?.price ?? asset.fallbackPrice
            let safePrice = (quotePrice.isFinite && quotePrice > 0.0)
                ? quotePrice
                : max(asset.fallbackPrice, ratioFloor)
            return [PricePoint(timestamp: safeAnchor, close: safePrice)]
        }

        let count = fallbackCloses.count
        return fallbackCloses.enumerated().map { index, close in
            let offset = Double(count - 1 - index) * secondsPerDay
            return PricePoint(timestamp: safeAnchor - offset, close: close)
        }
    }

    private static func logReturnPearson(
        seriesA: [PricePoint],
        seriesB: [PricePoint],
        sameAsset: Bool
    ) -> Double {
        if sameAsset {
            return 1.0
        }

        let count = min(seriesA.count, seriesB.count)
        guard count >= 4 else { return 0.0 }

        var returnsA: [Double] = []
        var returnsB: [Double] = []
        returnsA.reserveCapacity(count - 1)
        returnsB.reserveCapacity(count - 1)

        for index in 1..<count {
            let prevA = seriesA[index - 1].close
            let currA = seriesA[index].close
            let prevB = seriesB[index - 1].close
            let currB = seriesB[index].close
            guard prevA > positiveEpsilon,
                  currA > positiveEpsilon,
                  prevB > positiveEpsilon,
                  currB > positiveEpsilon else {
                continue
            }

            let retA = log(currA / prevA)
            let retB = log(currB / prevB)
            if retA.isFinite && retB.isFinite {
                returnsA.append(retA)
                returnsB.append(retB)
            }
        }

        let sampleCount = returnsA.count
        guard sampleCount >= 3 else { return 0.0 }

        let invCount = 1.0 / Double(sampleCount)
        let meanA = returnsA.reduce(0.0, +) * invCount
        let meanB = returnsB.reduce(0.0, +) * invCount

        var covariance = 0.0
        var sumSqA = 0.0
        var sumSqB = 0.0
        for index in 0..<sampleCount {
            let diffA = returnsA[index] - meanA
            let diffB = returnsB[index] - meanB
            covariance += diffA * diffB
            sumSqA += diffA * diffA
            sumSqB += diffB * diffB
        }

        guard sumSqA >= positiveEpsilon, sumSqB >= positiveEpsilon else { return 0.0 }
        let denominator = sqrt(sumSqA * sumSqB)
        guard denominator >= positiveEpsilon, denominator.isFinite else { return 0.0 }

        let correlation = covariance / denominator
        guard correlation.isFinite else { return 0.0 }
        return normalizeZero(min(max(correlation, -1.0), 1.0))
    }

    private static func buildSummary(
        assetA: MacroAssetID,
        assetB: MacroAssetID,
        winnerAsset: MacroAssetID,
        sessionCount: Int,
        returnAPercent: Double,
        returnBPercent: Double,
        outperformanceAMinusB: Double,
        currentRatio: Double,
        ratioChangePercent: Double,
        pearsonCorrelation: Double
    ) -> (en: String, zh: String) {
        let tickerA = assetA.shortTicker
        let tickerB = assetB.shortTicker
        let retAStr = MacroFormatting.signedPercent(returnAPercent, decimals: 2)
        let retBStr = MacroFormatting.signedPercent(returnBPercent, decimals: 2)
        let ratioStr = formatRatio(currentRatio)
        let ratioChgStr = MacroFormatting.signedPercent(ratioChangePercent, decimals: 2)
        let corrStr = formatSignedDecimal(pearsonCorrelation, decimals: 2)

        if sessionCount == 0 {
            return (
                en: "Insufficient overlapping history for \(tickerA) versus \(tickerB).",
                zh: "\(tickerA) 与 \(tickerB) 暂无足够重叠历史数据用于对比。"
            )
        }

        if assetA == assetB {
            return (
                en: "\(tickerA) tracks its own \(sessionCount)-session path (\(retAStr), r = \(corrStr)). Select a second benchmark to evaluate relative spread and co-movement.",
                zh: "\(tickerA) 与自身近 \(sessionCount) 个周期走势完全一致（\(retAStr)，r = \(corrStr)）。选择另一项基准可观察相对强弱与联动性。"
            )
        }

        let correlationDescriptor = describeCorrelation(pearsonCorrelation)
        let spreadAbs = abs(outperformanceAMinusB)
        if spreadAbs < 0.05 {
            let spreadStr = formatSignedDecimal(outperformanceAMinusB, decimals: 2)
            return (
                en: "Over \(sessionCount) sessions, \(tickerA) (\(retAStr)) and \(tickerB) (\(retBStr)) finished nearly level (\(spreadStr) pp). Daily log-returns were \(correlationDescriptor.en) (r = \(corrStr)), with \(tickerA)/\(tickerB) at \(ratioStr) (\(ratioChgStr)).",
                zh: "近 \(sessionCount) 个周期内，\(tickerA)（\(retAStr)）与 \(tickerB)（\(retBStr)）表现基本持平（差值 \(spreadStr) 个百分点）。日度对数收益呈\(correlationDescriptor.zh)（r = \(corrStr)），\(tickerA)/\(tickerB) 比值报 \(ratioStr)（\(ratioChgStr)）。"
            )
        }

        let laggardAsset: MacroAssetID = winnerAsset == assetA ? assetB : assetA
        let marginStr = formatUnsignedDecimal(spreadAbs, decimals: 2)
        return (
            en: "Over \(sessionCount) sessions, \(winnerAsset.shortTicker) outperformed \(laggardAsset.shortTicker) by \(marginStr) pp (\(tickerA) \(retAStr) vs \(tickerB) \(retBStr)). Daily log-returns were \(correlationDescriptor.en) (r = \(corrStr)), and the \(tickerA)/\(tickerB) ratio sits at \(ratioStr) (\(ratioChgStr)).",
            zh: "近 \(sessionCount) 个周期内，\(winnerAsset.shortTicker) 跑赢 \(laggardAsset.shortTicker) \(marginStr) 个百分点（\(tickerA) \(retAStr) 对比 \(tickerB) \(retBStr)）。日度对数收益呈\(correlationDescriptor.zh)（r = \(corrStr)），\(tickerA)/\(tickerB) 比值报 \(ratioStr)（\(ratioChgStr)）。"
        )
    }

    private static func describeCorrelation(_ value: Double) -> (en: String, zh: String) {
        if value >= 0.70 {
            return ("tightly positive", "高度正相关")
        } else if value >= 0.30 {
            return ("moderately positive", "温和正相关")
        } else if value > -0.30 {
            return ("weakly decoupled", "低相关分化")
        } else if value > -0.70 {
            return ("moderately inverse", "温和负相关")
        } else {
            return ("strongly inverse", "显著负相关")
        }
    }

    private static func formatRatio(_ value: Double) -> String {
        guard value.isFinite else { return "--" }
        let posix = Locale(identifier: "en_US_POSIX")
        let magnitude = abs(value)
        if magnitude >= 100.0 {
            return String(format: "%.1f", locale: posix, value)
        } else if magnitude >= 1.0 {
            return String(format: "%.3f", locale: posix, value)
        } else if magnitude >= 0.01 {
            return String(format: "%.4f", locale: posix, value)
        } else {
            return String(format: "%.6f", locale: posix, value)
        }
    }

    private static func formatSignedDecimal(_ value: Double, decimals: Int) -> String {
        guard value.isFinite else { return "--" }
        let safeDecimals = max(0, min(decimals, 6))
        let posix = Locale(identifier: "en_US_POSIX")
        let threshold = pow(10.0, -Double(safeDecimals)) * 0.5
        let clamped = abs(value) < threshold ? 0.0 : value
        let sign = clamped > 0.0 ? "+" : ""
        return sign + String(format: "%.\(safeDecimals)f", locale: posix, clamped)
    }

    private static func formatUnsignedDecimal(_ value: Double, decimals: Int) -> String {
        guard value.isFinite else { return "--" }
        let posix = Locale(identifier: "en_US_POSIX")
        return String(format: "%.\(decimals)f", locale: posix, abs(value))
    }

    private static func sanitize(_ value: Double, fallback: Double) -> Double {
        value.isFinite ? value : fallback
    }

    private static func normalizeZero(_ value: Double) -> Double {
        abs(value) < positiveEpsilon ? 0.0 : value
    }
}
