import Foundation

public enum MacroAlertMetric: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case us10y
    case us3m
    case dxy
    case vix
    case gold
    case wti
    case ndx
    case sox
    case btc
    case spx
    case hstech
    case hyg
    case copper
    case usdjpy
    case eth
    case tlt
    case tip
    case lqd
    case eurusd
    case usdcny
    case silver
    case natgas
    case rut
    case nikkei
    case us5y
    case us30y
    case dax
    case eem
    case xlf
    case sol
    case nvda
    case aapl
    case msft
    case tsla
    case tsm
    case amzn
    case yieldCurve10Y3M
    case goldSilverRatio
    case macroStressScore

    public var id: String { rawValue }

    /// Direct benchmark instrument for the 36 asset metrics; `nil` for derived macro gauges.
    private var directAsset: MacroAssetID? {
        switch self {
        case .us10y: return .us10y
        case .us3m: return .us3m
        case .dxy: return .dxy
        case .vix: return .vix
        case .gold: return .gold
        case .wti: return .wti
        case .ndx: return .ndx
        case .sox: return .sox
        case .btc: return .btc
        case .spx: return .spx
        case .hstech: return .hstech
        case .hyg: return .hyg
        case .copper: return .copper
        case .usdjpy: return .usdjpy
        case .eth: return .eth
        case .tlt: return .tlt
        case .tip: return .tip
        case .lqd: return .lqd
        case .eurusd: return .eurusd
        case .usdcny: return .usdcny
        case .silver: return .silver
        case .natgas: return .natgas
        case .rut: return .rut
        case .nikkei: return .nikkei
        case .us5y: return .us5y
        case .us30y: return .us30y
        case .dax: return .dax
        case .eem: return .eem
        case .xlf: return .xlf
        case .sol: return .sol
        case .nvda: return .nvda
        case .aapl: return .aapl
        case .msft: return .msft
        case .tsla: return .tsla
        case .tsm: return .tsm
        case .amzn: return .amzn
        case .yieldCurve10Y3M, .goldSilverRatio, .macroStressScore: return nil
        }
    }

    public var linkedAsset: MacroAssetID? {
        switch self {
        case .yieldCurve10Y3M:
            return .us10y
        case .goldSilverRatio:
            return .silver
        case .macroStressScore:
            return nil
        default:
            return directAsset
        }
    }

    public var shortCode: String {
        switch self {
        case .yieldCurve10Y3M:
            return "10Y-3M"
        case .goldSilverRatio:
            return "AU/AG"
        case .macroStressScore:
            return "STRESS"
        default:
            return directAsset?.shortTicker ?? rawValue.uppercased()
        }
    }

    public func displayName(isChinese: Bool) -> String {
        switch self {
        case .yieldCurve10Y3M:
            return isChinese ? "10Y-3M 收益率曲线" : "10Y–3M Yield Curve"
        case .goldSilverRatio:
            return isChinese ? "金银比 (AU/AG)" : "Gold / Silver Ratio"
        case .macroStressScore:
            return isChinese ? "跨资产宏观压力分" : "Macro Stress Score"
        default:
            guard let asset = directAsset else { return rawValue }
            return isChinese ? asset.chineseName : asset.englishName
        }
    }

    public func formatValue(_ value: Double) -> String {
        guard value.isFinite else { return "--" }
        switch self {
        case .yieldCurve10Y3M:
            let normalized = abs(value) < 0.5 ? 0.0 : value
            return String(format: "%+.0f bps", normalized)
        case .goldSilverRatio:
            return String(format: "%.1fx", value)
        case .macroStressScore:
            let normalized = abs(value) < 0.5 ? 0.0 : value
            return String(format: "%.0f / 100", normalized)
        default:
            guard let asset = directAsset else {
                return String(format: "%.2f", value)
            }
            return MacroFormatting.price(value, asset: asset)
        }
    }

    public var defaultSuggestedThreshold: Double {
        switch self {
        case .us10y: return 5.00
        case .us3m: return 4.50
        case .dxy: return 106.0
        case .vix: return 22.0
        case .gold: return 3800.0
        case .wti: return 90.0
        case .ndx: return 27000.0
        case .sox: return 9500.0
        case .btc: return 50000.0
        case .spx: return 7200.0
        case .hstech: return 3.20
        case .hyg: return 75.0
        case .copper: return 5.00
        case .usdjpy: return 160.0
        case .eth: return 1500.0
        case .tlt: return 80.0
        case .tip: return 105.0
        case .lqd: return 103.0
        case .eurusd: return 1.0700
        case .usdcny: return 6.750
        case .silver: return 45.00
        case .natgas: return 4.25
        case .rut: return 2600.0
        case .nikkei: return 56000.0
        case .us5y: return 4.75
        case .us30y: return 5.25
        case .dax: return 25000.0
        case .eem: return 55.0
        case .xlf: return 52.0
        case .sol: return 50.0
        case .nvda: return 120.0
        case .aapl: return 325.0
        case .msft: return 420.0
        case .tsla: return 350.0
        case .tsm: return 315.0
        case .amzn: return 250.0
        case .yieldCurve10Y3M: return 0.0
        case .goldSilverRatio: return 85.0
        case .macroStressScore: return 75.0
        }
    }

    public var stepSize: Double {
        switch self {
        case .us10y, .us3m, .us5y, .us30y: return 0.05
        case .dxy: return 0.5
        case .vix: return 1.0
        case .gold: return 25.0
        case .wti: return 1.0
        case .ndx: return 250.0
        case .sox: return 100.0
        case .btc: return 1000.0
        case .spx: return 50.0
        case .hstech: return 0.10
        case .hyg: return 0.50
        case .copper: return 0.10
        case .usdjpy: return 0.5
        case .eth: return 50.0
        case .tlt: return 1.0
        case .tip: return 0.50
        case .lqd: return 0.50
        case .eurusd: return 0.005
        case .usdcny: return 0.02
        case .silver: return 0.50
        case .natgas: return 0.10
        case .rut: return 25.0
        case .nikkei: return 500.0
        case .dax: return 200.0
        case .eem: return 0.50
        case .xlf: return 0.50
        case .sol: return 2.0
        case .nvda: return 2.5
        case .aapl: return 5.0
        case .msft: return 5.0
        case .tsla: return 5.0
        case .tsm: return 5.0
        case .amzn: return 5.0
        case .yieldCurve10Y3M: return 10.0
        case .goldSilverRatio: return 1.0
        case .macroStressScore: return 5.0
        }
    }
}

public enum MacroAlertDirection: String, Codable, CaseIterable, Hashable, Sendable {
    case aboveOrEqual
    case belowOrEqual

    public var symbol: String {
        self == .aboveOrEqual ? "≥" : "≤"
    }

    public func label(isChinese: Bool) -> String {
        switch self {
        case .aboveOrEqual:
            return isChinese ? "高于或等于" : "At or Above"
        case .belowOrEqual:
            return isChinese ? "低于或等于" : "At or Below"
        }
    }
}

public struct MacroAlertRule: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public var metric: MacroAlertMetric
    public var direction: MacroAlertDirection
    public var threshold: Double
    public var isEnabled: Bool
    public var titleEN: String
    public var titleZH: String

    public init(
        id: String,
        metric: MacroAlertMetric,
        direction: MacroAlertDirection,
        threshold: Double,
        isEnabled: Bool = true,
        titleEN: String,
        titleZH: String
    ) {
        self.id = id
        self.metric = metric
        self.direction = direction
        self.threshold = threshold
        self.isEnabled = isEnabled
        self.titleEN = titleEN
        self.titleZH = titleZH
    }

    public func title(isChinese: Bool) -> String {
        isChinese ? titleZH : titleEN
    }
}

public struct MacroAlertEvaluation: Identifiable, Hashable, Sendable {
    public var id: String { rule.id }
    public let rule: MacroAlertRule
    public let currentValue: Double
    public let formattedCurrent: String
    public let formattedThreshold: String
    public let isTriggered: Bool
    public let deltaFromThreshold: Double
    public let linkedAsset: MacroAssetID?

    public init(
        rule: MacroAlertRule,
        currentValue: Double,
        formattedCurrent: String,
        formattedThreshold: String,
        isTriggered: Bool,
        deltaFromThreshold: Double,
        linkedAsset: MacroAssetID?
    ) {
        self.rule = rule
        self.currentValue = currentValue
        self.formattedCurrent = formattedCurrent
        self.formattedThreshold = formattedThreshold
        self.isTriggered = isTriggered
        self.deltaFromThreshold = deltaFromThreshold
        self.linkedAsset = linkedAsset
    }
}

public enum MacroAlertEngine: Sendable {
    private static let comparisonEpsilon: Double = 1e-9

    /// Five institutional macro alert rules calibrated to the Dec-2026 baseline.
    public static let defaultRules: [MacroAlertRule] = [
        MacroAlertRule(
            id: "rule_vix_regime",
            metric: .vix,
            direction: .aboveOrEqual,
            threshold: 22.0,
            isEnabled: true,
            titleEN: "Volatility Regime Break",
            titleZH: "恐慌波动突破"
        ),
        MacroAlertRule(
            id: "rule_us10y_stress",
            metric: .us10y,
            direction: .aboveOrEqual,
            threshold: 5.00,
            isEnabled: true,
            titleEN: "US 10Y Yield Stress",
            titleZH: "长端美债破 5%"
        ),
        MacroAlertRule(
            id: "rule_curve_inversion",
            metric: .yieldCurve10Y3M,
            direction: .belowOrEqual,
            threshold: 0.0,
            isEnabled: true,
            titleEN: "10Y-3M Curve Inversion",
            titleZH: "收益率曲线倒挂"
        ),
        MacroAlertRule(
            id: "rule_usdjpy_intervention",
            metric: .usdjpy,
            direction: .aboveOrEqual,
            threshold: 160.0,
            isEnabled: true,
            titleEN: "BoJ Intervention Zone",
            titleZH: "日元干预警戒区"
        ),
        MacroAlertRule(
            id: "rule_macro_stress",
            metric: .macroStressScore,
            direction: .aboveOrEqual,
            threshold: 75.0,
            isEnabled: true,
            titleEN: "Deleveraging Stress Alert",
            titleZH: "跨资产高压预警"
        )
    ]

    public static func currentValue(
        for metric: MacroAlertMetric,
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment
    ) -> Double {
        switch metric {
        case .yieldCurve10Y3M:
            let us10y = snapshot.quote(for: .us10y)?.price ?? MacroAssetID.us10y.fallbackPrice
            let us3m = snapshot.quote(for: .us3m)?.price ?? MacroAssetID.us3m.fallbackPrice
            return (us10y - us3m) * 100.0
        case .goldSilverRatio:
            let gold = snapshot.quote(for: .gold)?.price ?? MacroAssetID.gold.fallbackPrice
            let silver = snapshot.quote(for: .silver)?.price ?? MacroAssetID.silver.fallbackPrice
            guard silver > 1e-9 else { return 0.0 }
            return gold / silver
        case .macroStressScore:
            return Double(assessment.stressScore)
        default:
            if let asset = metric.linkedAsset {
                return snapshot.quote(for: asset)?.price ?? asset.fallbackPrice
            }
            return 0.0
        }
    }

    public static func evaluate(
        rules: [MacroAlertRule],
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment
    ) -> [MacroAlertEvaluation] {
        rules.map { rule in
            let current = currentValue(for: rule.metric, snapshot: snapshot, assessment: assessment)
            let threshold = rule.threshold
            let validNumbers = current.isFinite && threshold.isFinite

            let conditionMet: Bool
            if validNumbers {
                switch rule.direction {
                case .aboveOrEqual:
                    conditionMet = (current + comparisonEpsilon) >= threshold
                case .belowOrEqual:
                    conditionMet = (current - comparisonEpsilon) <= threshold
                }
            } else {
                conditionMet = false
            }

            let isTriggered = rule.isEnabled && conditionMet
            let delta = validNumbers ? (current - threshold) : 0.0

            return MacroAlertEvaluation(
                rule: rule,
                currentValue: current,
                formattedCurrent: rule.metric.formatValue(current),
                formattedThreshold: rule.metric.formatValue(threshold),
                isTriggered: isTriggered,
                deltaFromThreshold: delta,
                linkedAsset: rule.metric.linkedAsset
            )
        }
    }

    public static func triggeredAlerts(
        rules: [MacroAlertRule],
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment
    ) -> [MacroAlertEvaluation] {
        evaluate(rules: rules, snapshot: snapshot, assessment: assessment).filter(\.isTriggered)
    }
}

public enum MacroAlertStore: Sendable {
    public static func load(defaults: UserDefaults = .standard) -> [MacroAlertRule] {
        guard let data = SnapshotStore.loadAlertRulesData(defaults: defaults) else {
            return MacroAlertEngine.defaultRules
        }
        let decoder = JSONDecoder()
        guard let decoded = try? decoder.decode([MacroAlertRule].self, from: data) else {
            return MacroAlertEngine.defaultRules
        }
        return decoded
    }

    public static func save(_ rules: [MacroAlertRule], defaults: UserDefaults = .standard) {
        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(rules) else { return }
        SnapshotStore.saveAlertRulesData(data, defaults: defaults)
    }

    public static func upsert(
        _ rule: MacroAlertRule,
        existing: [MacroAlertRule],
        defaults: UserDefaults = .standard
    ) -> [MacroAlertRule] {
        var updated = existing
        if let index = updated.firstIndex(where: { $0.id == rule.id }) {
            updated[index] = rule
        } else {
            updated.append(rule)
        }
        save(updated, defaults: defaults)
        return updated
    }

    public static func toggle(
        id: String,
        existing: [MacroAlertRule],
        defaults: UserDefaults = .standard
    ) -> [MacroAlertRule] {
        let updated = existing.map { rule in
            guard rule.id == id else { return rule }
            var toggled = rule
            toggled.isEnabled.toggle()
            return toggled
        }
        save(updated, defaults: defaults)
        return updated
    }

    public static func delete(
        id: String,
        existing: [MacroAlertRule],
        defaults: UserDefaults = .standard
    ) -> [MacroAlertRule] {
        let updated = existing.filter { $0.id != id }
        save(updated, defaults: defaults)
        return updated
    }

    public static func resetDefaults(defaults: UserDefaults = .standard) -> [MacroAlertRule] {
        let rules = MacroAlertEngine.defaultRules
        save(rules, defaults: defaults)
        return rules
    }
}
