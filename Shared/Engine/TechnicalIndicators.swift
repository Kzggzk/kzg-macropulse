import Foundation

public enum TechnicalIndicators: Sendable {
    /// Computes an exponential moving average (default 20-period) over a sorted price series.
    /// Uses warm-start exponential smoothing (`alpha = 2 / (period + 1)`) so shorter 1M windows
    /// render a smooth, continuous institutional EMA overlay without blank leading gaps.
    public static func exponentialMovingAverage(
        points: [PricePoint],
        period: Int = 20
    ) -> [PricePoint] {
        guard points.count >= 2 else { return [] }
        let safePeriod = max(2, period)
        let alpha = 2.0 / Double(safePeriod + 1)

        var result: [PricePoint] = []
        result.reserveCapacity(points.count)

        var ema = points[0].close
        result.append(PricePoint(timestamp: points[0].timestamp, close: ema))

        for index in 1..<points.count {
            let close = points[index].close
            guard close.isFinite else { continue }
            ema = (close * alpha) + (ema * (1.0 - alpha))
            result.append(PricePoint(timestamp: points[index].timestamp, close: ema))
        }
        return result
    }

    /// Computes percentage return from the first valid point to a target close value.
    public static func returnFromStartPercent(
        points: [PricePoint],
        targetClose: Double? = nil
    ) -> Double {
        guard let first = points.first?.close, first > 0 else { return 0.0 }
        let end = targetClose ?? points.last?.close ?? first
        guard end.isFinite else { return 0.0 }
        return ((end - first) / first) * 100.0
    }

    /// Computes Wilder-smoothed Relative Strength Index (0...100, default 14-period).
    /// Returns neutral `50.0` when fewer than 2 valid points exist or price changes are zero.
    public static func relativeStrengthIndex(
        points: [PricePoint],
        period: Int = 14
    ) -> Double {
        let closes = points.map(\.close).filter { $0.isFinite }
        guard closes.count >= 2 else { return 50.0 }

        var deltas: [Double] = []
        deltas.reserveCapacity(closes.count - 1)
        for index in 1..<closes.count {
            deltas.append(closes[index] - closes[index - 1])
        }
        guard !deltas.isEmpty else { return 50.0 }

        let safePeriod = max(2, period)
        let initCount = min(safePeriod, deltas.count)

        var initialGains = 0.0
        var initialLosses = 0.0
        for index in 0..<initCount {
            let delta = deltas[index]
            if delta > 0 {
                initialGains += delta
            } else if delta < 0 {
                initialLosses += -delta
            }
        }

        var avgGain = initialGains / Double(initCount)
        var avgLoss = initialLosses / Double(initCount)

        if deltas.count > initCount {
            let weight = Double(safePeriod - 1)
            let denom = Double(safePeriod)
            for index in initCount..<deltas.count {
                let delta = deltas[index]
                let gain = delta > 0 ? delta : 0.0
                let loss = delta < 0 ? -delta : 0.0
                avgGain = ((avgGain * weight) + gain) / denom
                avgLoss = ((avgLoss * weight) + loss) / denom
            }
        }

        if avgGain <= 1e-12 && avgLoss <= 1e-12 {
            return 50.0
        }
        if avgLoss <= 1e-12 {
            return 100.0
        }
        if avgGain <= 1e-12 {
            return 0.0
        }

        let relativeStrength = avgGain / avgLoss
        let rsi = 100.0 - (100.0 / (1.0 + relativeStrength))
        guard rsi.isFinite else { return 50.0 }
        return min(max(rsi, 0.0), 100.0)
    }

    /// Computes rolling 30-session Z-Score of `spotPrice` relative to recent closes,
    /// clamped to `-4.0...4.0`. Returns `0.0` when variance is negligible (`std < 1e-9`).
    public static func zScore30D(
        points: [PricePoint],
        spotPrice: Double
    ) -> Double {
        guard spotPrice.isFinite else { return 0.0 }
        let validCloses = points.map(\.close).filter { $0.isFinite }
        guard validCloses.count >= 2 else { return 0.0 }

        let window = Array(validCloses.suffix(30))
        let count = Double(window.count)
        let mean = window.reduce(0.0, +) / count
        let variance = window.reduce(0.0) { acc, value in
            let diff = value - mean
            return acc + (diff * diff)
        } / count

        let std = sqrt(max(variance, 0.0))
        guard std >= 1e-9 else { return 0.0 }

        let z = (spotPrice - mean) / std
        guard z.isFinite else { return 0.0 }
        return min(max(z, -4.0), 4.0)
    }

    /// Computes annualized realized volatility in percent (`log-return std * sqrt(252) * 100`).
    /// Always finite and non-negative (`>= 0.0`).
    public static func annualizedVolatilityPercent(points: [PricePoint]) -> Double {
        let closes = points.map(\.close).filter { $0.isFinite && $0 > 0.0 }
        guard closes.count >= 3 else { return 0.0 }

        var logReturns: [Double] = []
        logReturns.reserveCapacity(closes.count - 1)
        for index in 1..<closes.count {
            let ratio = closes[index] / closes[index - 1]
            guard ratio > 0.0, ratio.isFinite else { continue }
            let ret = log(ratio)
            if ret.isFinite {
                logReturns.append(ret)
            }
        }
        guard logReturns.count >= 2 else { return 0.0 }

        let count = Double(logReturns.count)
        let mean = logReturns.reduce(0.0, +) / count
        let sumSq = logReturns.reduce(0.0) { acc, value in
            let diff = value - mean
            return acc + (diff * diff)
        }
        let sampleVariance = sumSq / Double(logReturns.count - 1)
        let volPercent = sqrt(max(sampleVariance, 0.0)) * sqrt(252.0) * 100.0
        guard volPercent.isFinite else { return 0.0 }
        return max(volPercent, 0.0)
    }
}
