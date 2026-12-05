import CoreHaptics
import Foundation
import UIKit

@MainActor
public final class HapticsManager {
    public static let shared = HapticsManager()

    private var engine: CHHapticEngine?
    private var isEngineRunning: Bool = false
    private let supportsCoreHaptics: Bool
    private var lastDetentTime: TimeInterval = 0
    private var lastScrubTime: TimeInterval = 0

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let selectionGenerator = UISelectionFeedbackGenerator()
    private let notificationGenerator = UINotificationFeedbackGenerator()

    private init() {
        self.supportsCoreHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
        prepareFallbackGenerators()
        if supportsCoreHaptics {
            prepareEngineIfNeeded()
        }
    }

    private func prepareFallbackGenerators() {
        lightImpact.prepare()
        rigidImpact.prepare()
        selectionGenerator.prepare()
        notificationGenerator.prepare()
    }

    private func prepareEngineIfNeeded() {
        guard supportsCoreHaptics else { return }
        if engine != nil {
            if !isEngineRunning {
                restartEngine()
            }
            return
        }

        do {
            let hapticEngine = try CHHapticEngine()
            hapticEngine.playsHapticsOnly = true
            hapticEngine.isAutoShutdownEnabled = true

            hapticEngine.stoppedHandler = { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.isEngineRunning = false
                }
            }
            hapticEngine.resetHandler = { [weak self] in
                Task { @MainActor [weak self] in
                    self?.isEngineRunning = false
                    self?.restartEngine()
                }
            }

            try hapticEngine.start()
            self.engine = hapticEngine
            self.isEngineRunning = true
        } catch {
            self.engine = nil
            self.isEngineRunning = false
        }
    }

    private func restartEngine() {
        guard supportsCoreHaptics else { return }
        guard let engine else {
            prepareEngineIfNeeded()
            return
        }
        do {
            try engine.start()
            isEngineRunning = true
        } catch {
            self.engine = nil
            self.isEngineRunning = false
        }
    }

    /// Cleanly pauses CoreHaptics when entering background so iOS never logs audio-session errors.
    public func pauseForBackground() {
        guard isEngineRunning else { return }
        engine?.stop(completionHandler: nil)
        isEngineRunning = false
    }

    /// Warms up haptic engine cleanly when the app returns to foreground.
    public func warmUpIfSupported() {
        prepareFallbackGenerators()
        if supportsCoreHaptics && !ProcessInfo.processInfo.isLowPowerModeEnabled {
            prepareEngineIfNeeded()
        }
    }

    /// Crisp mechanical detent used when dragging Stress Lab faders.
    public func playSliderDetent(intensity: Float = 0.55, sharpness: Float = 0.78) {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastDetentTime >= 0.032 else { return }
        lastDetentTime = now

        if !ProcessInfo.processInfo.isLowPowerModeEnabled,
           playTransientCoreHaptic(intensity: intensity, sharpness: sharpness) {
            return
        }
        lightImpact.impactOccurred(intensity: CGFloat(min(max(intensity, 0.2), 1.0)))
        lightImpact.prepare()
    }

    /// Distinct heavier mechanical crown detent when crossing or snapping onto the 0 baseline.
    public func playZeroDetent() {
        let now = ProcessInfo.processInfo.systemUptime
        lastDetentTime = now

        if !ProcessInfo.processInfo.isLowPowerModeEnabled,
           playTransientCoreHaptic(intensity: 0.86, sharpness: 0.94) {
            return
        }
        rigidImpact.impactOccurred(intensity: 0.85)
        rigidImpact.prepare()
    }

    /// Ultra-light high-precision tick when scrubbing across Swift Charts points.
    public func playChartScrubTick() {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastScrubTime >= 0.025 else { return }
        lastScrubTime = now

        if !ProcessInfo.processInfo.isLowPowerModeEnabled,
           playTransientCoreHaptic(intensity: 0.42, sharpness: 0.90) {
            return
        }
        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
    }

    /// Dual-pulse crisp snap when triggering a Stress Lab scenario preset.
    public func playPresetSnap() {
        if supportsCoreHaptics && !ProcessInfo.processInfo.isLowPowerModeEnabled {
            prepareEngineIfNeeded()
            if let engine {
                do {
                    try engine.start()
                    let first = CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.65),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.70)
                        ],
                        relativeTime: 0.0
                    )
                    let second = CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.85),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.92)
                        ],
                        relativeTime: 0.055
                    )
                    let pattern = try CHHapticPattern(events: [first, second], parameters: [])
                    let player = try engine.makePlayer(with: pattern)
                    try player.start(atTime: CHHapticTimeImmediate)
                    return
                } catch {
                    isEngineRunning = false
                    // Fall through to UIImpactFeedbackGenerator gracefully
                }
            }
        }
        rigidImpact.impactOccurred(intensity: 0.85)
        rigidImpact.prepare()
    }

    public func playSelection() {
        if playTransientCoreHaptic(intensity: 0.35, sharpness: 0.82) {
            return
        }
        selectionGenerator.selectionChanged()
    }

    public func playRefreshComplete(isLive: Bool) {
        notificationGenerator.notificationOccurred(isLive ? .success : .warning)
    }

    private func playTransientCoreHaptic(intensity: Float, sharpness: Float) -> Bool {
        guard supportsCoreHaptics,
              !ProcessInfo.processInfo.isLowPowerModeEnabled,
              UIApplication.shared.applicationState != .background else {
            return false
        }
        prepareEngineIfNeeded()
        guard let engine else { return false }

        do {
            if !isEngineRunning {
                try engine.start()
                isEngineRunning = true
            }
            let clampedIntensity = min(max(intensity, 0.05), 1.0)
            let clampedSharpness = min(max(sharpness, 0.05), 1.0)
            let event = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: clampedIntensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: clampedSharpness)
                ],
                relativeTime: 0
            )
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
            return true
        } catch {
            isEngineRunning = false
            return false
        }
    }
}

