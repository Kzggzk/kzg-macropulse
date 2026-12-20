import SwiftUI
import UIKit

/// Pure deterministic mathematics for `PrecisionFaderControl`, extracted for strict unit testing.
public enum PrecisionFaderMath: Sendable {
    /// Clamps `value` into `range`, snaps to the nearest multiple of `step` (anchored cleanly at `0`
    /// when `0` lies within `range`, otherwise `range.lowerBound`), and normalizes `-0.0` to `0.0`.
    public static func snap(_ value: Double, in range: ClosedRange<Double>, step: Double) -> Double {
        let anchor = (range.lowerBound <= 0.0 && range.upperBound >= 0.0) ? 0.0 : range.lowerBound
        guard value.isFinite, range.lowerBound.isFinite, range.upperBound.isFinite else {
            return abs(anchor) < 1e-9 ? 0.0 : anchor
        }
        let clamped = min(max(value, range.lowerBound), range.upperBound)
        guard step > 0, step.isFinite else {
            return abs(clamped) < 1e-9 ? 0.0 : clamped
        }
        let rawSteps = (clamped - anchor) / step
        guard rawSteps.isFinite else { return abs(anchor) < 1e-9 ? 0.0 : anchor }
        let steps = rawSteps.rounded()
        let candidate = anchor + steps * step
        guard candidate.isFinite else { return abs(anchor) < 1e-9 ? 0.0 : anchor }
        let snapped = min(max(candidate, range.lowerBound), range.upperBound)
        return abs(snapped) < 1e-9 ? 0.0 : snapped
    }

    /// Maps `value` inside `range` to a clamped normalized `[0.0, 1.0]` track position.
    public static func normalizedPosition(for value: Double, in range: ClosedRange<Double>) -> Double {
        guard value.isFinite, range.lowerBound.isFinite, range.upperBound.isFinite else { return 0.0 }
        let span = range.upperBound - range.lowerBound
        guard span > 0, span.isFinite else { return 0.0 }
        let clamped = min(max(value, range.lowerBound), range.upperBound)
        let ratio = (clamped - range.lowerBound) / span
        return ratio.isFinite ? min(max(ratio, 0.0), 1.0) : 0.0
    }

    /// Converts horizontal drag coordinate `x` along `trackWidth` into a stepped value inside `range`.
    public static func valueForLocation(
        x: Double,
        trackWidth: Double,
        range: ClosedRange<Double>,
        step: Double
    ) -> Double {
        guard x.isFinite, trackWidth.isFinite, trackWidth > 0 else {
            return snap(range.lowerBound, in: range, step: step)
        }
        let fraction = min(max(x / trackWidth, 0.0), 1.0)
        let raw = range.lowerBound + fraction * (range.upperBound - range.lowerBound)
        return snap(raw, in: range, step: step)
    }

    /// Normalized `[0.0, 1.0]` anchor of the mathematical `0` baseline when `range` spans negative to positive;
    /// otherwise `0.0` (left edge).
    public static func baselineFraction(in range: ClosedRange<Double>) -> Double {
        guard range.lowerBound < 0.0 && range.upperBound > 0.0 else { return 0.0 }
        return normalizedPosition(for: 0.0, in: range)
    }

    /// Returns normalized `(start, end)` bounds for the Satin Champagne Gold active range fill.
    public static func activeFillBounds(for value: Double, in range: ClosedRange<Double>) -> (start: Double, end: Double) {
        let base = baselineFraction(in: range)
        let current = normalizedPosition(for: value, in: range)
        return (min(base, current), max(base, current))
    }

    /// Returns true whenever stepping from `previous` to `next` crosses or settles onto the `0` baseline.
    public static func didCrossZero(from previous: Double, to next: Double, in range: ClosedRange<Double>) -> Bool {
        guard previous.isFinite, next.isFinite,
              range.lowerBound < 0.0 && range.upperBound > 0.0 else { return false }
        let prevZero = abs(previous) < 1e-9
        let nextZero = abs(next) < 1e-9
        if !prevZero && nextZero { return true }
        if (previous < 0.0 && next > 0.0) || (previous > 0.0 && next < 0.0) { return true }
        return false
    }

    /// Classifies whether a touch vector `(dx, dy)` represents intentional horizontal fader scrubbing
    /// versus vertical `ScrollView` scrolling (uses a 1.15× horizontal bias so diagonal thumb scrolls
    /// never accidentally hijack the parent `ScrollView` or nudge shock values).
    public static func isHorizontalDragIntent(dx: Double, dy: Double) -> Bool {
        guard dx.isFinite, dy.isFinite else { return false }
        let absX = abs(dx)
        let absY = abs(dy)
        guard absX > 0.0 || absY > 0.0 else { return false }
        return absX >= absY * 1.15
    }

    /// Steps `value` up (`+1`) or down (`-1`) by `step` for VoiceOver `.accessibilityAdjustableAction`.
    public static func adjusted(
        _ value: Double,
        direction: Int,
        in range: ClosedRange<Double>,
        step: Double
    ) -> Double {
        guard value.isFinite else { return snap(range.lowerBound, in: range, step: step) }
        let safeStep = (step.isFinite && step > 0) ? step : 1e-6
        let delta = Double(direction) * max(safeStep, 1e-6)
        return snap(value + delta, in: range, step: step)
    }
}

/// ScrollView-friendly UIKit horizontal pan + tap gesture overlay.
/// Fails immediately in `gestureRecognizerShouldBegin(_:)` on vertical swipes so parent `ScrollView`
/// scrolling is 100% smooth and never hijacked, while horizontal drags and direct track taps engage instantaneously.
@MainActor
private struct HorizontalFaderTouchOverlay: UIViewRepresentable {
    let onLocationX: (Double) -> Void
    let onDragStateChanged: (Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = false
        view.isAccessibilityElement = false

        context.coordinator.onLocationX = onLocationX
        context.coordinator.onDragStateChanged = onDragStateChanged

        let pan = UIPanGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handlePan(_:))
        )
        pan.maximumNumberOfTouches = 1
        pan.cancelsTouchesInView = false
        pan.delegate = context.coordinator

        let tap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleTap(_:))
        )
        tap.cancelsTouchesInView = false
        tap.require(toFail: pan)

        view.addGestureRecognizer(pan)
        view.addGestureRecognizer(tap)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onLocationX = onLocationX
        context.coordinator.onDragStateChanged = onDragStateChanged
    }

    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onLocationX: ((Double) -> Void)?
        var onDragStateChanged: ((Bool) -> Void)?

        override init() {
            super.init()
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer,
                  let view = pan.view else {
                return true
            }
            let velocity = pan.velocity(in: view)
            let translation = pan.translation(in: view)
            let dx: Double
            let dy: Double
            if hypot(velocity.x, velocity.y) >= 1.0 {
                dx = Double(velocity.x)
                dy = Double(velocity.y)
            } else {
                dx = Double(translation.x)
                dy = Double(translation.y)
            }
            return PrecisionFaderMath.isHorizontalDragIntent(dx: dx, dy: dy)
        }

        @objc func handlePan(_ pan: UIPanGestureRecognizer) {
            guard let view = pan.view else { return }
            let loc = pan.location(in: view)
            switch pan.state {
            case .began:
                onDragStateChanged?(true)
                onLocationX?(Double(loc.x))
            case .changed:
                onLocationX?(Double(loc.x))
            case .ended, .cancelled, .failed:
                onDragStateChanged?(false)
            default:
                break
            }
        }

        @objc func handleTap(_ tap: UITapGestureRecognizer) {
            guard tap.state == .ended, let view = tap.view else { return }
            let loc = tap.location(in: view)
            onLocationX?(Double(loc.x))
        }
    }
}

/// Swiss-horology machined tactile fader replacing clunky default iOS white-circle `Slider`s.
/// Uses a unified Anodized Slate trough, calibrated graduation ticks, true mathematical `0` detent notch,
/// monochrome Satin Champagne Gold active range fill, brushed metallic capsule thumb, ScrollView-safe
/// horizontal pan/tap gesture recognition, mechanical haptics, and VoiceOver `.accessibilityAdjustableAction`.
@MainActor
public struct PrecisionFaderControl: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let accessibilityLabelText: String
    let accessibilityValueText: String
    let accessibilityHintText: String
    let showZeroNotch: Bool

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDragging: Bool = false

    private let thumbWidth: CGFloat = 22
    private let thumbHeight: CGFloat = 14
    private let trackHeight: CGFloat = 3
    private let graduationCount: Int = 10

    private var isLight: Bool {
        colorScheme == .light
    }

    private var dragMotion: Animation {
        reduceMotion ? .easeOut(duration: 0.12) : ObsidianMotion.horologySnap
    }

    public init(
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        accessibilityLabel: String,
        accessibilityValue: String,
        accessibilityHint: String = "",
        showZeroNotch: Bool = true
    ) {
        self._value = value
        self.range = range
        self.step = step
        self.accessibilityLabelText = accessibilityLabel
        self.accessibilityValueText = accessibilityValue
        self.accessibilityHintText = accessibilityHint
        self.showZeroNotch = showZeroNotch
    }

    private var hasInteriorZero: Bool {
        showZeroNotch && range.lowerBound < 0.0 && range.upperBound > 0.0
    }

    public var body: some View {
        GeometryReader { geo in
            let halfThumb = thumbWidth * 0.5
            let usableWidth = max(geo.size.width - thumbWidth, 1.0)
            let midY = geo.size.height * 0.5

            let posFrac = CGFloat(PrecisionFaderMath.normalizedPosition(for: value, in: range))
            let zeroFrac = CGFloat(PrecisionFaderMath.baselineFraction(in: range))
            let fillBounds = PrecisionFaderMath.activeFillBounds(for: value, in: range)

            let thumbCenterX = halfThumb + usableWidth * posFrac
            let zeroX = halfThumb + usableWidth * zeroFrac
            let fillStartX = halfThumb + usableWidth * CGFloat(fillBounds.start)
            let fillWidth = max(usableWidth * CGFloat(fillBounds.end - fillBounds.start), 0.0)
            let isAtZero = hasInteriorZero && abs(value) < 1e-6

            let tickEndColor = isLight ? Color(hex: 0x14151A).opacity(0.24) : Color.white.opacity(0.16)
            let tickMidColor = isLight ? Color(hex: 0x14151A).opacity(0.13) : Color.white.opacity(0.09)
            let troughFill = isLight ? ObsidianTheme.brushedTitanium : ObsidianTheme.anodizedSlate
            let zeroNotchInactive = isLight ? Color(hex: 0x14151A).opacity(0.34) : Color.white.opacity(0.32)
            let thumbTopColor = isDragging
                ? (isLight ? Color(hex: 0xFFFDF8) : Color(hex: 0xFAF6EE))
                : (isLight ? Color(hex: 0xFFFFFF) : Color(hex: 0xF4F4F5))
            let thumbBottomColor = isDragging
                ? (isLight ? Color(hex: 0xD8B46E) : ObsidianTheme.darkChampagne)
                : (isLight ? Color(hex: 0xE9E2D4) : Color(hex: 0xCECFD6))
            let thumbShadowColor = isDragging
                ? ObsidianTheme.champagne.opacity(isLight ? 0.34 : 0.44)
                : (isLight ? Color(hex: 0x14151A).opacity(0.18) : ObsidianTheme.darkCarbonObsidian.opacity(0.55))
            let gripHairlineColor = isLight
                ? Color(hex: 0x14151A).opacity(isDragging ? 0.62 : 0.42)
                : ObsidianTheme.darkCarbonObsidian.opacity(0.45)

            ZStack(alignment: .leading) {
                // Fine calibrated horology graduation ticks
                Canvas { context, _ in
                    for idx in 0...graduationCount {
                        let frac = CGFloat(idx) / CGFloat(graduationCount)
                        let tx = halfThumb + usableWidth * frac
                        if hasInteriorZero && abs(tx - zeroX) < 5.0 {
                            continue
                        }
                        let isEnd = (idx == 0 || idx == graduationCount)
                        let tickHalfH: CGFloat = isEnd ? 4.5 : 2.8
                        var tick = Path()
                        tick.move(to: CGPoint(x: tx, y: midY - tickHalfH))
                        tick.addLine(to: CGPoint(x: tx, y: midY + tickHalfH))
                        context.stroke(
                            tick,
                            with: .color(isEnd ? tickEndColor : tickMidColor),
                            lineWidth: 0.75
                        )
                    }
                }
                .allowsHitTesting(false)

                // Recessed 3pt machined trough (Anodized Slate in Dark / Brushed Sandstone in Light)
                Capsule(style: .continuous)
                    .fill(troughFill)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                    )
                    .frame(width: usableWidth, height: trackHeight)
                    .position(x: halfThumb + usableWidth * 0.5, y: midY)
                    .allowsHitTesting(false)

                // Unified Champagne / Burnished Bronze active range fill (strictly from 0 baseline to current value)
                if fillWidth > 0.5 {
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [ObsidianTheme.champagneSoft, ObsidianTheme.champagne],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .shadow(
                            color: isDragging ? ObsidianTheme.champagne.opacity(isLight ? 0.28 : 0.36) : Color.clear,
                            radius: isDragging ? 3.5 : 0
                        )
                        .frame(width: fillWidth, height: trackHeight)
                        .position(x: fillStartX + fillWidth * 0.5, y: midY)
                        .animation(dragMotion, value: isDragging)
                        .allowsHitTesting(false)
                }

                // Distinct calibrated center/mathematical 0 baseline detent notch
                if hasInteriorZero {
                    Capsule(style: .continuous)
                        .fill(isAtZero ? ObsidianTheme.champagne : zeroNotchInactive)
                        .frame(width: 1.5, height: 11)
                        .position(x: zeroX, y: midY)
                        .allowsHitTesting(false)
                }

                // Subtle Satin Champagne Gold tactile aura halo during active scrubbing
                Capsule(style: .continuous)
                    .fill(ObsidianTheme.champagne.opacity(isLight ? 0.20 : 0.26))
                    .frame(width: thumbWidth + 10, height: thumbHeight + 8)
                    .blur(radius: 4.5)
                    .scaleEffect(isDragging ? 1.04 : 0.72)
                    .opacity(isDragging ? 1.0 : 0.0)
                    .position(x: thumbCenterX, y: midY)
                    .animation(dragMotion, value: isDragging)
                    .allowsHitTesting(false)

                // Machined brushed-platinum & champagne capsule thumb (22×14pt)
                ZStack {
                    // Crisp specular focus ring expanded slightly during active thumb drag
                    Capsule(style: .continuous)
                        .strokeBorder(
                            ObsidianTheme.champagne.opacity(isDragging ? (isLight ? 0.48 : 0.54) : 0.0),
                            lineWidth: 0.75
                        )
                        .frame(width: thumbWidth + 5, height: thumbHeight + 5)
                        .scaleEffect(isDragging ? 1.0 : 0.88)

                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [thumbTopColor, thumbBottomColor],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(
                                    isDragging ? ObsidianTheme.champagne : ObsidianTheme.champagne.opacity(isLight ? 0.78 : 0.65),
                                    lineWidth: isDragging ? 1.15 : (isLight ? 0.85 : 0.75)
                                )
                        )
                        .frame(width: thumbWidth, height: thumbHeight)
                        .shadow(color: thumbShadowColor, radius: isDragging ? 6 : 4, x: 0, y: 2)

                    // Engraved tactile grip index hairline
                    RoundedRectangle(cornerRadius: 0.5, style: .continuous)
                        .fill(gripHairlineColor)
                        .frame(width: 1.2, height: 6)
                }
                .frame(width: thumbWidth + 6, height: thumbHeight + 6)
                .scaleEffect(isDragging ? 1.07 : 1.0)
                .position(x: thumbCenterX, y: midY)
                .animation(dragMotion, value: isDragging)
                .allowsHitTesting(false)

                // ScrollView-safe UIKit horizontal pan + tap gesture overlay
                HorizontalFaderTouchOverlay(
                    onLocationX: { locX in
                        let localX = locX - Double(halfThumb)
                        let nextVal = PrecisionFaderMath.valueForLocation(
                            x: localX,
                            trackWidth: Double(usableWidth),
                            range: range,
                            step: step
                        )
                        applySteppedValue(nextVal)
                    },
                    onDragStateChanged: { active in
                        if isDragging != active {
                            isDragging = active
                        }
                    }
                )
            }
        }
        .frame(height: 28)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue(accessibilityValueText)
        .accessibilityHint(accessibilityHintText)
        .accessibilityAdjustableAction { direction in
            let stepDir: Int
            switch direction {
            case .increment:
                stepDir = 1
            case .decrement:
                stepDir = -1
            @unknown default:
                return
            }
            let nextVal = PrecisionFaderMath.adjusted(value, direction: stepDir, in: range, step: step)
            applySteppedValue(nextVal)
        }
    }

    private func applySteppedValue(_ nextVal: Double) {
        guard abs(nextVal - value) >= 1e-9 else { return }
        let crossedZero = PrecisionFaderMath.didCrossZero(from: value, to: nextVal, in: range)
        if crossedZero {
            HapticsManager.shared.playZeroDetent()
        }
        value = nextVal
        if !crossedZero {
            HapticsManager.shared.playSliderDetent(intensity: 0.48, sharpness: 0.80)
        }
    }
}
