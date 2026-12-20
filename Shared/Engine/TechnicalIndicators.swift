import Foundation

public struct SupportResistanceLevels: Hashable, Sendable {
    public let high: Double
    public let low: Double
    public let fib50: Double

    public init(high: Double, low: Double, fib50: Double) {
        self.high = high
        self.low = low
        self.fib50 = fib50
    }
}

public enum TechnicalIndicators: Sendable {
    /// Computes an exponential moving average (default 20-period) over a sorted price series.
    /// Uses warm-start exponential smoothing (`alpha = 2 / (period + 1)`) so shorter 1M windows
    /// render a smooth, continuous institutional EMA overlay without blank leading gaps.
    public static func exponentialMovingAverage(
        points: [PricePoint],
        period: Int = 20
    ) -> [PricePoint] {
        let validPoints = points.filter { $0.close.isFinite && $0.timestamp.isFinite }
        guard validPoints.count >= 2 else { return [] }
        let safePeriod = max(2, period)
        let alpha = 2.0 / Double(safePeriod + 1)

        var result: [PricePoint] = []
        result.reserveCapacity(validPoints.count)

        var ema = validPoints[0].close
        result.append(PricePoint(timestamp: validPoints[0].timestamp, close: ema))

        for index in 1..<validPoints.count {
            let close = validPoints[index].close
            let nextEma = (close * alpha) + (ema * (1.0 - alpha))
            guard nextEma.isFinite else { continue }
            ema = nextEma
            result.append(PricePoint(timestamp: validPoints[index].timestamp, close: ema))
        }
        return result
    }

    /// Computes percentage return from the first valid point to a target close value.
    public static func returnFromStartPercent(
        points: [PricePoint],
        targetClose: Double? = nil
    ) -> Double {
        guard let first = points.first?.close, first.isFinite, first > 0 else { return 0.0 }
        let last = targetClose ?? points.last?.close ?? first
        guard last.isFinite else { return 0.0 }
        let pct = ((last - first) / first) * 100.0
        guard pct.isFinite else { return 0.0 }
        return pct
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

    /// Computes period high (resistance), low (support), and 50% Fibonacci midpoint
    /// across all finite closes. Returns `nil` when no finite points exist.
    public static func supportResistance(points: [PricePoint]) -> SupportResistanceLevels? {
        let closes = points.map(\.close).filter { $0.isFinite }
        guard let low = closes.min(), let high = closes.max() else { return nil }
        let fib50 = low + (high - low) * 0.5
        guard fib50.isFinite else { return nil }
        return SupportResistanceLevels(high: high, low: low, fib50: fib50)
    }

    /// Computes maximum peak-to-trough percentage drawdown across finite positive closes.
    /// Always finite and non-positive (`<= 0.0`, e.g. `-14.2` for a 14.2% peak-to-trough drop).
    public static func maxDrawdownPercent(points: [PricePoint]) -> Double {
        let closes = points.map(\.close).filter { $0.isFinite && $0 > 0.0 }
        guard let first = closes.first, closes.count >= 2 else { return 0.0 }

        var peak = first
        var worstDrawdown = 0.0
        for close in closes.dropFirst() {
            if close > peak {
                peak = close
            } else {
                let drawdown = ((close - peak) / peak) * 100.0
                if drawdown.isFinite && drawdown < worstDrawdown {
                    worstDrawdown = drawdown
                }
            }
        }
        return min(worstDrawdown, 0.0)
    }

    /// Computes a simple moving average over finite price points.
    /// Uses an expanding warm-start window for the first `period - 1` points (matching
    /// `exponentialMovingAverage`) so shorter 1M windows render continuously without blank
    /// leading gaps, while every index `>= period - 1` equals the exact trailing `period`-session mean.
    /// Returns `[]` when `period < 1` or fewer than 2 finite points exist.
    public static func simpleMovingAverage(
        points: [PricePoint],
        period: Int
    ) -> [PricePoint] {
        guard period >= 1 else { return [] }
        let valid = points.filter { $0.close.isFinite }
        guard valid.count >= 2 else { return [] }

        var result: [PricePoint] = []
        result.reserveCapacity(valid.count)

        for index in 0..<valid.count {
            let start = max(0, index - period + 1)
            let count = Double(index - start + 1)
            var sum = 0.0
            for cursor in start...index {
                sum += valid[cursor].close
            }
            let mean = sum / count
            if mean.isFinite {
                result.append(PricePoint(timestamp: valid[index].timestamp, close: mean))
            }
        }
        return result
    }

    /// Computes Pearson correlation coefficient between two series (tail-aligned when lengths differ),
    /// clamped to `-1.0...1.0`. Returns `0.0` if fewer than 3 finite paired values exist or either
    /// series has variance below `1e-12`.
    public static func pearsonCorrelation(seriesA: [Double], seriesB: [Double]) -> Double {
        let pairedCount = min(seriesA.count, seriesB.count)
        guard pairedCount >= 3 else { return 0.0 }

        var xs: [Double] = []
        var ys: [Double] = []
        xs.reserveCapacity(pairedCount)
        ys.reserveCapacity(pairedCount)
        for (a, b) in zip(seriesA.suffix(pairedCount), seriesB.suffix(pairedCount)) where a.isFinite && b.isFinite {
            xs.append(a)
            ys.append(b)
        }
        guard xs.count >= 3 else { return 0.0 }

        let count = Double(xs.count)
        let meanX = xs.reduce(0.0, +) / count
        let meanY = ys.reduce(0.0, +) / count

        var cov = 0.0
        var sumSqX = 0.0
        var sumSqY = 0.0
        for index in 0..<xs.count {
            let dx = xs[index] - meanX
            let dy = ys[index] - meanY
            cov += dx * dy
            sumSqX += dx * dx
            sumSqY += dy * dy
        }

        let varX = sumSqX / count
        let varY = sumSqY / count
        guard varX >= 1e-12, varY >= 1e-12 else { return 0.0 }

        let denom = sqrt(sumSqX * sumSqY)
        guard denom > 0.0, denom.isFinite else { return 0.0 }

        let r = cov / denom
        guard r.isFinite else { return 0.0 }
        return min(max(r, -1.0), 1.0)
    }
}
