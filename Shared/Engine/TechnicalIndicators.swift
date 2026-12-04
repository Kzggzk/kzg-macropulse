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
}
