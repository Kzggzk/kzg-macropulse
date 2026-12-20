import Foundation
import UIKit

@MainActor
public final class HapticsManager {
    public static let shared = HapticsManager()

    /// Persisted global toggle allowing users to silence all tactile feedback immediately.
    public var isEnabled: Bool {
        didSet {
            SnapshotStore.saveHapticsEnabled(isEnabled)
            if !isEnabled {
                pauseForBackground()
            }
        }
    }

    private var isPrepared: Bool = false
    private var lastDetentTime: TimeInterval = 0
    private var lastScrubTime: TimeInterval = 0

    private lazy var lightImpact = UIImpactFeedbackGenerator(style: .light)
    private lazy var rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private lazy var selectionGenerator = UISelectionFeedbackGenerator()
    private lazy var notificationGenerator = UINotificationFeedbackGenerator()

    private init() {
        self.isEnabled = SnapshotStore.loadHapticsEnabled()
    }

    /// Strict active-foreground + Low Power Mode gate.
    /// Avoids CoreHaptics XPC / audio-session faults completely by using UIKit feedback generators exclusively.
    private var canFireHaptics: Bool {
        isEnabled
            && UIApplication.shared.applicationState == .active
            && !ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    /// Marks generators as needing fresh preparation when the app leaves active foreground.
    public func pauseForBackground() {
        isPrepared = false
    }

    /// Lazily prepares UIKit feedback generators only once the app is strictly active in foreground.
    public func warmUpIfSupported() {
        guard canFireHaptics else { return }
        guard !isPrepared else { return }
        lightImpact.prepare()
        rigidImpact.prepare()
        selectionGenerator.prepare()
        notificationGenerator.prepare()
        isPrepared = true
    }

    /// Crisp mechanical detent used when dragging Stress Lab faders.
    public func playSliderDetent(intensity: Float = 0.55, sharpness: Float = 0.78) {
        _ = sharpness
        guard canFireHaptics else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastDetentTime >= 0.032 else { return }
        lastDetentTime = now

        let safeIntensity: Float = intensity.isFinite ? intensity : 0.55
        let clamped = CGFloat(min(max(safeIntensity, 0.2), 1.0))
        lightImpact.impactOccurred(intensity: clamped)
        lightImpact.prepare()
        isPrepared = true
    }

    /// Distinct heavier mechanical crown detent when crossing or snapping onto the 0 baseline.
    public func playZeroDetent() {
        guard canFireHaptics else { return }
        lastDetentTime = ProcessInfo.processInfo.systemUptime
        rigidImpact.impactOccurred(intensity: 0.85)
        rigidImpact.prepare()
        isPrepared = true
    }

    /// Ultra-light high-precision tick when scrubbing across chart points.
    public func playChartScrubTick() {
        guard canFireHaptics else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastScrubTime >= 0.025 else { return }
        lastScrubTime = now

        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
        isPrepared = true
    }

    /// Crisp snap when triggering a Stress Lab scenario preset or saving a desk.
    public func playPresetSnap() {
        guard canFireHaptics else { return }
        rigidImpact.impactOccurred(intensity: 0.85)
        rigidImpact.prepare()
        isPrepared = true
    }

    /// Tactile confirmation for Morning Ritual check-in & correct Arena quiz answers.
    public func playCelebrationChime() {
        guard canFireHaptics else { return }
        notificationGenerator.notificationOccurred(.success)
        notificationGenerator.prepare()
        isPrepared = true
    }

    public func playSelection() {
        guard canFireHaptics else { return }
        selectionGenerator.selectionChanged()
        isPrepared = true
    }

    public func playRefreshComplete(isLive: Bool) {
        guard canFireHaptics else { return }
        notificationGenerator.notificationOccurred(isLive ? .success : .warning)
        isPrepared = true
    }
}
