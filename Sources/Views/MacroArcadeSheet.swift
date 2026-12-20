import SwiftUI

private enum MacroArcadeSectionTab: String, CaseIterable, Hashable, Sendable {
    case calls
    case quiz
    case medals

    var accessibilityID: String {
        switch self {
        case .calls: return "arcade_tab_calls"
        case .quiz: return "arcade_tab_quiz"
        case .medals: return "arcade_tab_medals"
        }
    }

    func title(isChinese: Bool) -> String {
        switch self {
        case .calls: return isChinese ? "每日预判" : "Daily Calls"
        case .quiz: return isChinese ? "危机盲测" : "Time Machine"
        case .medals: return isChinese ? "8 枚勋章" : "Medals"
        }
    }
}

/// Strictly educational macro calibration studio & historical crisis knowledge deck.
/// No real-money activity, wagering, or financial advice.
@MainActor
public struct MacroArcadeSheet: View {
    private let snapshot: MarketSnapshot
    private let arcadeState: MacroArcadeState
    private let isChinese: Bool
    private let onSubmitCall: (MacroAssetID, CallDirection, String) -> Void
    private let onAnswerQuiz: (String, Int) -> Bool
    private let onReplayCrisis: (MacroQuizQuestion) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedTab: MacroArcadeSectionTab = .calls
    @State private var localCallDirections: [MacroAssetID: CallDirection] = [:]
    @State private var noteDrafts: [MacroAssetID: String] = [:]
    @State private var expandedNoteAssets: Set<MacroAssetID> = []

    @State private var currentQuizIndex: Int = 0
    @State private var selectedQuizOptions: [String: Int] = [:]
    @State private var quizOutcomes: [String: Bool] = [:]
    @State private var revealedPreviouslySolved: Set<String> = []
    @State private var firstSolveBonusIDs: Set<String> = []

    public init(
        snapshot: MarketSnapshot,
        arcadeState: MacroArcadeState,
        isChinese: Bool,
        onSubmitCall: @escaping (MacroAssetID, CallDirection, String) -> Void,
        onAnswerQuiz: @escaping (String, Int) -> Bool,
        onReplayCrisis: @escaping (MacroQuizQuestion) -> Void
    ) {
        self.snapshot = snapshot
        self.arcadeState = arcadeState
        self.isChinese = isChinese
        self.onSubmitCall = onSubmitCall
        self.onAnswerQuiz = onAnswerQuiz
        self.onReplayCrisis = onReplayCrisis
    }

    private func t(_ en: String, _ zh: String) -> String {
        isChinese ? zh : en
    }

    private var isLight: Bool {
        colorScheme == .light
    }

    private var todayKey: String {
        MacroArcadeEngine.dayKey(for: Date())
    }

    private var featuredAssets: [MacroAssetID] {
        MacroArcadeEngine.dailyFeaturedAssets(for: todayKey)
    }

    private var currentRank: MasteryRank {
        MacroArcadeEngine.rank(for: arcadeState.xp)
    }

    private var accuracyPercent: Int? {
        MacroArcadeEngine.accuracyPercent(for: arcadeState)
    }

    private var allMedals: [MasteryMedal] {
        MacroArcadeEngine.medals(for: arcadeState)
    }

    private var quizBank: [MacroQuizQuestion] {
        MacroArcadeEngine.quizBank
    }

    private var sortedRecentCalls: [MacroPredictionCall] {
        Array(
            arcadeState.calls
                .sorted { lhs, rhs in
                    if lhs.dayKey != rhs.dayKey {
                        return lhs.dayKey > rhs.dayKey
                    }
                    return lhs.createdAt > rhs.createdAt
                }
                .prefix(12)
        )
    }

    private var rankProgress: Double {
        guard let nextXP = currentRank.nextXP, nextXP > currentRank.minXP else {
            return 1.0
        }
        let earned = Double(arcadeState.xp - currentRank.minXP)
        let span = Double(nextXP - currentRank.minXP)
        return min(max(earned / span, 0.0), 1.0)
    }

    private var contentMaxWidth: CGFloat {
        horizontalSizeClass == .regular ? 860 : .infinity
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    sheetHeader
                    rankAndXPBanner
                    segmentedTabBar

                    switch selectedTab {
                    case .calls:
                        dailyCallsSection
                    case .quiz:
                        timeMachineQuizSection
                    case .medals:
                        medalsSection
                    }

                    educationalFootnote
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 42)
                .frame(maxWidth: contentMaxWidth)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(t("Macro Arena", "宏观竞技场"))
                        .font(.system(size: 14, weight: .semibold, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Done", "完成")) {
                        dismiss()
                    }
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .accessibilityIdentifier("arcade_sheet_close")
                }
            }
            .toolbarBackground(ObsidianTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .presentationBackground(ObsidianTheme.bgDeep)
        .onChange(of: arcadeState.calls.count) { _, newCount in
            if newCount == 0 {
                localCallDirections.removeAll()
                noteDrafts.removeAll()
                expandedNoteAssets.removeAll()
            }
        }
    }

    // MARK: - Header & Rank Banner

    private var sheetHeader: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(t("EDUCATIONAL MACRO STUDIO", "宏观认知校准与复盘"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(t("Macro Arena", "宏观竞技场"))
                    .font(ObsidianTypography.mastheadTitle)
                    .tracking(-0.35)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)
            }

            Spacer(minLength: 6)

            Text(todayKey)
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.textSecondary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.anodizedSlate)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.6)
                )
        }
    }

    private var rankAndXPBanner: some View {
        let rankTitle = t(currentRank.titleEN, currentRank.titleZH)
        let accuracyText = accuracyPercent.map { "\($0)%" } ?? "--"
        let streakText = t("\(arcadeState.currentStreak)d", "\(arcadeState.currentStreak)天")
        let nextLevelText: String
        if let nextXP = currentRank.nextXP {
            let remaining = max(0, nextXP - arcadeState.xp)
            nextLevelText = t(
                "\(remaining) XP to LV \(currentRank.level + 1)",
                "距 LV \(currentRank.level + 1) 还差 \(remaining) XP"
            )
        } else {
            nextLevelText = t("APEX TIER", "最高段位")
        }

        return VStack(alignment: .leading, spacing: 14) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 12) {
                    rankTitleCluster(level: currentRank.level, title: rankTitle)
                    Spacer(minLength: 8)
                    bannerMetricBadges(streakText: streakText, accuracyText: accuracyText)
                }

                VStack(alignment: .leading, spacing: 10) {
                    rankTitleCluster(level: currentRank.level, title: rankTitle)
                    bannerMetricBadges(streakText: streakText, accuracyText: accuracyText)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(MacroFormatting.grouped(Double(arcadeState.xp), decimals: 0)) XP")
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.champagne)
                        .contentTransition(.numericText())

                    Spacer(minLength: 4)

                    Text(nextLevelText)
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                GeometryReader { proxy in
                    let fillWidth = max(4, proxy.size.width * rankProgress)
                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [ObsidianTheme.champagneSoft, ObsidianTheme.champagne],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: fillWidth)
                            .animation(ObsidianMotion.horologySnap, value: rankProgress)
                    }
                }
                .frame(height: 4)
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 20, accentBorder: ObsidianTheme.champagne)
    }

    private func rankTitleCluster(level: Int, title: String) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(ObsidianTheme.champagne.opacity(isLight ? 0.14 : 0.16))
                Circle()
                    .strokeBorder(ObsidianTheme.champagne.opacity(0.6), lineWidth: 0.8)
                Text("L\(level)")
                    .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.champagne)
            }
            .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text(t("MASTERY RANK · LV \(level)", "研判段位 · LV \(level)"))
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)

                Text(title)
                    .font(ObsidianTypography.editorialSubhead)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
        }
    }

    private func bannerMetricBadges(streakText: String, accuracyText: String) -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 4.5) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(
                        arcadeState.currentStreak > 0 ? ObsidianTheme.champagne : ObsidianTheme.textMuted
                    )
                Text(streakText)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .contentTransition(.numericText())
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 9)
            .padding(.vertical, 5.5)
            .background(
                Capsule(style: .continuous)
                    .fill(ObsidianTheme.anodizedSlate)
            )
            .accessibilityLabel(t("Streak \(streakText)", "连续签到 \(streakText)"))

            HStack(spacing: 4.5) {
                Image(systemName: "scope")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.emerald)
                Text(t("ACC \(accuracyText)", "命中率 \(accuracyText)"))
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .contentTransition(.numericText())
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 9)
            .padding(.vertical, 5.5)
            .background(
                Capsule(style: .continuous)
                    .fill(ObsidianTheme.anodizedSlate)
            )
        }
    }

    // MARK: - Segmented Tabs

    private var segmentedTabBar: some View {
        HStack(spacing: 4) {
            ForEach(MacroArcadeSectionTab.allCases, id: \.self) { tab in
                let isSelected = selectedTab == tab
                Button {
                    guard selectedTab != tab else { return }
                    HapticsManager.shared.playSelection()
                    withAnimation(ObsidianMotion.horologySnap) {
                        selectedTab = tab
                    }
                } label: {
                    Text(tab.title(isChinese: isChinese))
                        .font(.system(size: 11.5, weight: .semibold, design: .default))
                        .foregroundStyle(
                            isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary
                        )
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.vertical, 9)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSelected ? ObsidianTheme.champagne : Color.clear)
                        )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier(tab.accessibilityID)
            }
        }
        .padding(4)
        .background(
            Capsule(style: .continuous)
                .fill(ObsidianTheme.anodizedSlate)
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.6)
        )
    }

    // MARK: - Tab 1: Daily Calls

    private var dailyCallsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(t("NEXT-SESSION DIRECTIONAL PRACTICE", "下一交易日方向研判练习"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.textMuted)
                Text(
                    t(
                        "Log your view on 3 rotating benchmarks (+15 XP). Graded automatically on the next UTC day (|Δ| ≤ 0.35% counts as flat).",
                        "每日轮换 3 项全球基准，记录你的方向判断（+15 XP）。次日 UTC 自动核验（涨跌幅 ≤ 0.35% 记为横盘）。"
                    )
                )
                .font(.system(size: 12, weight: .regular, design: .default))
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            }

            ForEach(featuredAssets) { asset in
                dailyCallCard(for: asset)
            }

            recentCallsLedger
        }
    }

    private func existingTodayCall(for asset: MacroAssetID) -> MacroPredictionCall? {
        arcadeState.calls.first { $0.dayKey == todayKey && $0.asset == asset }
    }

    private func dailyCallCard(for asset: MacroAssetID) -> some View {
        let quote = snapshot.quote(for: asset)
        let spotPrice = quote?.price ?? asset.fallbackPrice
        let priceText = MacroFormatting.price(spotPrice, asset: asset, compact: false)
        let deltaText = quote.map { MacroFormatting.primaryDelta(for: $0) } ?? "--"
        let deltaValue = quote?.change1D ?? 0.0
        let existing = existingTodayCall(for: asset)
        let activeDirection = existing?.direction ?? localCallDirections[asset]
        let isNoteExpanded = expandedNoteAssets.contains(asset)
        let assetName = t(asset.compactNameEN, asset.compactNameZH)
        let catAccent = ObsidianTheme.categoryAccent(asset.category)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2.5) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(catAccent)
                            .frame(width: 6, height: 6)
                        Text(asset.shortTicker)
                            .font(.system(size: 15, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                        Text(asset.category.title(isChinese: isChinese))
                            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                            .tracking(0.5)
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .lineLimit(1)
                    }
                    Text(assetName)
                        .font(.system(size: 11.5, weight: .regular, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(priceText)
                        .font(.system(size: 15, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                    Text(deltaText)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.deltaColor(deltaValue))
                        .lineLimit(1)
                }
            }

            HStack(spacing: 8) {
                ForEach(CallDirection.allCases, id: \.self) { direction in
                    let isSelected = activeDirection == direction
                    let tint = directionTint(direction)
                    let buttonID = "arcade_call_\(asset.shortTicker)_\(direction.rawValue)"

                    Button {
                        HapticsManager.shared.playSelection()
                        let rawNote = noteDrafts[asset] ?? existing?.note ?? ""
                        let trimmed = String(rawNote.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
                        withAnimation(ObsidianMotion.horologySnap) {
                            localCallDirections[asset] = direction
                        }
                        onSubmitCall(asset, direction, trimmed)
                    } label: {
                        HStack(spacing: 4) {
                            Text(direction.symbol)
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                            Text(direction.label(isChinese: isChinese))
                                .font(.system(size: 11.5, weight: .semibold, design: .default))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .foregroundStyle(isSelected ? tint : ObsidianTheme.textSecondary)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(
                                    isSelected
                                        ? tint.opacity(isLight ? 0.16 : 0.22)
                                        : ObsidianTheme.anodizedSlate
                                )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(
                                    isSelected ? tint.opacity(0.62) : ObsidianTheme.hairline,
                                    lineWidth: isSelected ? 0.9 : 0.55
                                )
                        )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier(buttonID)
                }
            }

            if isNoteExpanded {
                let binding = Binding<String>(
                    get: { noteDrafts[asset] ?? existing?.note ?? "" },
                    set: { updated in
                        noteDrafts[asset] = updated
                    }
                )
                HStack(spacing: 8) {
                    TextField(
                        t("Optional thesis note (max 120 chars)...", "可选逻辑附注（最多 120 字）..."),
                        text: binding
                    )
                    .font(.system(size: 12, weight: .regular, design: .default))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .tint(ObsidianTheme.champagne)
                    .submitLabel(.done)
                    .onSubmit {
                        if let dir = activeDirection {
                            let cleaned = String((noteDrafts[asset] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
                            noteDrafts[asset] = cleaned
                            onSubmitCall(asset, dir, cleaned)
                        }
                    }

                    if let dir = activeDirection {
                        Button(t("Save", "保存")) {
                            HapticsManager.shared.playSelection()
                            let cleaned = String((noteDrafts[asset] ?? existing?.note ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
                            noteDrafts[asset] = cleaned
                            onSubmitCall(asset, dir, cleaned)
                            withAnimation(ObsidianMotion.horologySnap) {
                                _ = expandedNoteAssets.remove(asset)
                            }
                        }
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.champagne)
                    }
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(ObsidianTheme.anodizedSlate)
                )
            }

            HStack(spacing: 8) {
                if let dir = activeDirection {
                    HStack(spacing: 4.5) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(ObsidianTheme.champagne)
                        Text(
                            t(
                                "Logged \(dir.symbol) \(dir.label(isChinese: false)) · +15 XP",
                                "已记录 \(dir.symbol) \(dir.label(isChinese: true)) · +15 XP"
                            )
                        )
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    }
                } else {
                    Text(t("Tap a direction to record today's view", "点击上方按钮记录今日判断"))
                        .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Button {
                    HapticsManager.shared.playSelection()
                    withAnimation(ObsidianMotion.horologySnap) {
                        if isNoteExpanded {
                            expandedNoteAssets.remove(asset)
                        } else {
                            if noteDrafts[asset] == nil, let saved = existing?.note {
                                noteDrafts[asset] = saved
                            }
                            expandedNoteAssets.insert(asset)
                        }
                    }
                } label: {
                    let hasNote = !(existing?.note.isEmpty ?? true) || !(noteDrafts[asset]?.isEmpty ?? true)
                    Text(
                        isNoteExpanded
                            ? t("Hide Note", "收起附注")
                            : (hasNote ? t("Edit Note", "编辑附注") : t("+ Note", "+ 附注"))
                    )
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .obsidianCard(
            padding: 15,
            cornerRadius: 18,
            accentBorder: activeDirection != nil ? ObsidianTheme.champagne.opacity(0.65) : nil
        )
    }

    private var recentCallsLedger: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(t("RECENT CALIBRATION LOG", "近期预判记录"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.textMuted)
                Spacer()
                Text(t("\(arcadeState.calls.count) Total", "共 \(arcadeState.calls.count) 条"))
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textMuted)
            }
            .padding(.top, 4)

            if sortedRecentCalls.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "text.book.closed")
                        .font(.system(size: 18, weight: .light))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(t("No directional calls recorded yet", "尚无预判记录"))
                        .font(.system(size: 12.5, weight: .medium, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                    Text(t("Select Higher, Flat, or Lower on any benchmark above to start your log.", "在上方任一基准选择走高、横盘或走低，即可建立个人复盘日志。"))
                        .font(.system(size: 11, weight: .regular, design: .default))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, 22)
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity)
                .obsidianCard(padding: 0, cornerRadius: 18)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(sortedRecentCalls.enumerated()), id: \.element.id) { idx, call in
                        callHistoryRow(call)
                        if idx < sortedRecentCalls.count - 1 {
                            HairlineDivider()
                                .padding(.horizontal, 14)
                        }
                    }
                }
                .obsidianCard(padding: 0, cornerRadius: 18)
            }
        }
    }

    private func callHistoryRow(_ call: MacroPredictionCall) -> some View {
        let entryText = MacroFormatting.price(call.entryPrice, asset: call.asset, compact: true)
        let priceLine: String
        if let exitPrice = call.exitPrice {
            let exitText = MacroFormatting.price(exitPrice, asset: call.asset, compact: true)
            if let pct = call.realizedChangePercent {
                priceLine = "\(entryText) → \(exitText) · \(MacroFormatting.signedPercent(pct, decimals: 2))"
            } else {
                priceLine = "\(entryText) → \(exitText)"
            }
        } else {
            priceLine = "\(entryText) · \(t("Pending", "待验证"))"
        }
        let gradeTint = gradeColor(call.grade)

        return HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(call.asset.shortTicker)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                    Text("\(call.direction.symbol) \(call.direction.label(isChinese: isChinese))")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(directionTint(call.direction))
                    Text("· \(call.dayKey)")
                        .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                }

                Text(priceLine)
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)

                if !call.note.isEmpty {
                    Text(call.note)
                        .font(.system(size: 10.5, weight: .regular, design: .default))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 6)

            Text(call.grade.label(isChinese: isChinese))
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(gradeTint)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 8.5)
                .padding(.vertical, 4)
                .background(
                    Capsule(style: .continuous)
                        .fill(gradeTint.opacity(isLight ? 0.12 : 0.16))
                )
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }

    // MARK: - Tab 2: Time Machine Quiz

    private var timeMachineQuizSection: some View {
        let total = quizBank.count
        let safeIndex = total > 0 ? min(max(currentQuizIndex, 0), total - 1) : 0
        let solvedCount = arcadeState.solvedQuizIDs.count

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 8) {
                Text(t("HISTORICAL BLIND CASE \(safeIndex + 1) / \(max(total, 1))", "历史盲测案例 \(safeIndex + 1) / \(max(total, 1))"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Text(t("\(solvedCount)/\(total) Solved", "已通关 \(solvedCount)/\(total)"))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.champagne)
                    .contentTransition(.numericText())
            }

            if total > 0 {
                quizProgressStrip(total: total, activeIndex: safeIndex)
                quizQuestionCard(quizBank[safeIndex], index: safeIndex, total: total)
            }
        }
    }

    private func quizProgressStrip(total: Int, activeIndex: Int) -> some View {
        HStack(spacing: 4) {
            ForEach(0..<total, id: \.self) { idx in
                let question = quizBank[idx]
                let isSolved = arcadeState.solvedQuizIDs.contains(question.id)
                let isCurrent = idx == activeIndex
                let fillColor: Color = isCurrent
                    ? ObsidianTheme.champagne
                    : (isSolved ? ObsidianTheme.emerald.opacity(0.68) : ObsidianTheme.hairlineStrong)

                Button {
                    HapticsManager.shared.playSelection()
                    withAnimation(ObsidianMotion.horologySnap) {
                        currentQuizIndex = idx
                    }
                } label: {
                    Capsule(style: .continuous)
                        .fill(fillColor)
                        .frame(height: isCurrent ? 4 : 2.5)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t("Case \(idx + 1)", "第 \(idx + 1) 题"))
            }
        }
    }

    private func quizQuestionCard(_ question: MacroQuizQuestion, index: Int, total: Int) -> some View {
        let options = isChinese ? question.optionsZH : question.optionsEN
        let selectedIdx = selectedQuizOptions[question.id]
        let isAlreadySolved = arcadeState.solvedQuizIDs.contains(question.id)
        let isRevealed = selectedIdx != nil || revealedPreviouslySolved.contains(question.id)
        let wasCorrect = quizOutcomes[question.id] ?? (selectedIdx == question.correctIndex)
        let earnedBonus = firstSolveBonusIDs.contains(question.id)
        let clueText = t(question.clueEN, question.clueZH)
        let letters = ["A", "B", "C", "D"]

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Text(question.clueBadge)
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 8.5)
                    .padding(.vertical, 4)
                    .background(
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.champagne.opacity(isLight ? 0.14 : 0.16))
                    )

                if isRevealed {
                    Text(question.year)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }

                Spacer(minLength: 4)

                if isAlreadySolved {
                    HStack(spacing: 3.5) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 10))
                        Text(t("SOLVED", "已掌握"))
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .tracking(0.5)
                    }
                    .foregroundStyle(ObsidianTheme.emerald)
                }
            }

            Text(clueText)
                .font(.system(size: 15, weight: .medium, design: .serif))
                .lineSpacing(4.5)
                .foregroundStyle(ObsidianTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            HairlineDivider()

            shockTelemetryStrip(question)

            VStack(spacing: 8) {
                ForEach(0..<options.count, id: \.self) { optIdx in
                    quizOptionButton(
                        question: question,
                        optIdx: optIdx,
                        optionLabel: options[optIdx],
                        letter: optIdx < letters.count ? letters[optIdx] : "\(optIdx + 1)",
                        selectedIdx: selectedIdx,
                        isRevealed: isRevealed
                    )
                }
            }

            if !isRevealed && isAlreadySolved {
                HStack {
                    Spacer()
                    Button(t("Review Solution", "查看解析")) {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianMotion.cardReveal) {
                            _ = revealedPreviouslySolved.insert(question.id)
                        }
                    }
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagne)
                }
            }

            if isRevealed {
                HairlineDivider()
                quizRevealPanel(
                    question: question,
                    index: index,
                    total: total,
                    selectedIdx: selectedIdx,
                    wasCorrect: wasCorrect,
                    earnedBonus: earnedBonus
                )
            } else {
                HStack {
                    Button {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianMotion.horologySnap) {
                            currentQuizIndex = (index - 1 + total) % total
                        }
                    } label: {
                        Label(t("Prev", "上一题"), systemImage: "chevron.left")
                            .font(.system(size: 11, weight: .semibold, design: .default))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianMotion.horologySnap) {
                            currentQuizIndex = (index + 1) % total
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(t("Skip", "跳过"))
                            Image(systemName: "chevron.right")
                        }
                        .font(.system(size: 11, weight: .semibold, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 2)
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 20)
    }

    private func quizOptionButton(
        question: MacroQuizQuestion,
        optIdx: Int,
        optionLabel: String,
        letter: String,
        selectedIdx: Int?,
        isRevealed: Bool
    ) -> some View {
        let isCorrectOption = optIdx == question.correctIndex
        let isChosenOption = selectedIdx == optIdx
        let borderColor: Color
        let bgColor: Color
        let trailingIcon: String?
        let trailingColor: Color
        let rowOpacity: Double
        let letterColor: Color

        if isRevealed {
            if isCorrectOption {
                borderColor = ObsidianTheme.emerald.opacity(0.68)
                bgColor = ObsidianTheme.emerald.opacity(isLight ? 0.14 : 0.18)
                trailingIcon = "checkmark.circle.fill"
                trailingColor = ObsidianTheme.emerald
                letterColor = ObsidianTheme.emerald
                rowOpacity = 1.0
            } else if isChosenOption {
                borderColor = ObsidianTheme.crimson.opacity(0.68)
                bgColor = ObsidianTheme.crimson.opacity(isLight ? 0.14 : 0.18)
                trailingIcon = "xmark.circle.fill"
                trailingColor = ObsidianTheme.crimson
                letterColor = ObsidianTheme.crimson
                rowOpacity = 1.0
            } else {
                borderColor = ObsidianTheme.hairline
                bgColor = ObsidianTheme.anodizedSlate
                trailingIcon = nil
                trailingColor = ObsidianTheme.textMuted
                letterColor = ObsidianTheme.champagne
                rowOpacity = 0.55
            }
        } else {
            borderColor = ObsidianTheme.hairline
            bgColor = ObsidianTheme.anodizedSlate
            trailingIcon = nil
            trailingColor = ObsidianTheme.textMuted
            letterColor = ObsidianTheme.champagne
            rowOpacity = 1.0
        }

        let borderWidth: CGFloat = isRevealed && (isCorrectOption || isChosenOption) ? 0.9 : 0.55

        return Button {
            guard !isRevealed else { return }
            let wasUnsolvedBefore = !arcadeState.solvedQuizIDs.contains(question.id)
            let correct = onAnswerQuiz(question.id, optIdx)
            if correct {
                HapticsManager.shared.playCelebrationChime()
            } else {
                HapticsManager.shared.playSelection()
            }
            withAnimation(correct ? ObsidianMotion.celebrationSpring : ObsidianMotion.cardReveal) {
                selectedQuizOptions[question.id] = optIdx
                quizOutcomes[question.id] = correct
                if correct && wasUnsolvedBefore {
                    firstSolveBonusIDs.insert(question.id)
                }
            }
        } label: {
            HStack(alignment: .center, spacing: 10) {
                Text(letter)
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(letterColor)
                    .frame(width: 22, height: 22)
                    .background(
                        Circle()
                            .fill(ObsidianTheme.milledGraphite)
                    )

                Text(optionLabel)
                    .font(.system(size: 13, weight: .medium, design: .default))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 6)

                if let icon = trailingIcon {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(trailingColor)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(bgColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: borderWidth)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .disabled(isRevealed)
        .opacity(rowOpacity)
        .accessibilityIdentifier("arcade_quiz_opt_\(optIdx)")
    }

    private func quizRevealPanel(
        question: MacroQuizQuestion,
        index: Int,
        total: Int,
        selectedIdx: Int?,
        wasCorrect: Bool,
        earnedBonus: Bool
    ) -> some View {
        let isPositive = selectedIdx == nil || wasCorrect
        let statusTint = isPositive ? ObsidianTheme.emerald : ObsidianTheme.crimson
        let statusTitle: String
        if selectedIdx == nil {
            statusTitle = t("ARCHIVE SOLUTION · \(question.year)", "档案解析 · \(question.year)")
        } else if wasCorrect {
            statusTitle = earnedBonus
                ? t("CORRECT · \(question.year) · +40 XP", "回答正确 · \(question.year) · +40 XP")
                : t("CORRECT · \(question.year)", "回答正确 · \(question.year)")
        } else {
            statusTitle = t("HISTORICAL MATCH · \(question.year)", "历史正解 · \(question.year)")
        }

        return VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 8) {
                Circle()
                    .fill(statusTint)
                    .frame(width: 6, height: 6)
                Text(statusTitle)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(0.5)
                    .foregroundStyle(statusTint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Text(t(question.explanationEN, question.explanationZH))
                .font(ObsidianTypography.editorialBody)
                .lineSpacing(3.5)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 7) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                Text(t("Resilient Anchor", "当期强势避险锚"))
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                Text(question.winningHedge.shortTicker)
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagne)
                Text(t(question.winningHedge.compactNameEN, question.winningHedge.compactNameZH))
                    .font(.system(size: 10.5, weight: .regular, design: .default))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule(style: .continuous)
                    .fill(ObsidianTheme.champagne.opacity(isLight ? 0.12 : 0.14))
            )

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    replayStressLabButton(question)
                    nextQuizButton(index: index, total: total)
                }
                VStack(spacing: 8) {
                    replayStressLabButton(question)
                    nextQuizButton(index: index, total: total)
                }
            }
            .padding(.top, 2)
        }
        .transition(.opacity)
    }

    private func shockTelemetryStrip(_ question: MacroQuizQuestion) -> some View {
        HStack(spacing: 0) {
            shockCell(
                label: t("US10Y", "美债10Y"),
                value: MacroFormatting.signedBps(question.rateBps, decimals: 0)
            )
            HairlineDivider(axis: .vertical)
                .padding(.vertical, 2)
            shockCell(
                label: t("WTI OIL", "原油"),
                value: MacroFormatting.signedPercent(question.oilPct, decimals: 0)
            )
            HairlineDivider(axis: .vertical)
                .padding(.vertical, 2)
            shockCell(
                label: "VIX",
                value: String(format: "%+.0f pt", question.vixPts)
            )
            HairlineDivider(axis: .vertical)
                .padding(.vertical, 2)
            shockCell(
                label: "DXY",
                value: MacroFormatting.signedPercent(question.dxyPct, decimals: 0)
            )
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func shockCell(label: String, value: String) -> some View {
        VStack(spacing: 2.5) {
            Text(label)
                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                .tracking(0.5)
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
        }
        .frame(maxWidth: .infinity)
    }

    private func replayStressLabButton(_ question: MacroQuizQuestion) -> some View {
        Button {
            HapticsManager.shared.playPresetSnap()
            onReplayCrisis(question)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 11.5, weight: .semibold))
                Text(t("Replay in Stress Lab", "在压力实验室复盘"))
                    .font(.system(size: 12, weight: .semibold, design: .default))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(ObsidianTheme.champagneInk)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .background(
                Capsule(style: .continuous)
                    .fill(ObsidianTheme.champagne)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityIdentifier("arcade_quiz_replay_button")
    }

    private func nextQuizButton(index: Int, total: Int) -> some View {
        let isLast = index >= total - 1
        return Button {
            HapticsManager.shared.playSelection()
            withAnimation(ObsidianMotion.horologySnap) {
                currentQuizIndex = (index + 1) % max(total, 1)
            }
        } label: {
            HStack(spacing: 5) {
                Text(isLast ? t("Back to #1", "回到第 1 题") : t("Next Question", "下一题"))
                    .font(.system(size: 12, weight: .semibold, design: .default))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Image(systemName: isLast ? "arrow.counterclockwise" : "arrow.right")
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(ObsidianTheme.textPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .background(
                Capsule(style: .continuous)
                    .fill(ObsidianTheme.anodizedSlate)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.65)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityIdentifier("arcade_quiz_next_button")
    }

    // MARK: - Tab 3: Engraved Medals

    private var medalsSection: some View {
        let medals = allMedals
        let unlockedCount = medals.filter(\.isUnlocked).count
        let columnCount = horizontalSizeClass == .regular ? 4 : 2
        let columns = Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: columnCount)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(t("SWISS-ENGRAVED MILESTONES", "瑞士铭刻研究勋章"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.textMuted)
                Spacer()
                Text(t("\(unlockedCount) / \(medals.count) Unlocked", "已解锁 \(unlockedCount) / \(medals.count)"))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.champagne)
            }

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(medals) { medal in
                    medalCard(medal)
                }
            }
        }
    }

    private func medalCard(_ medal: MasteryMedal) -> some View {
        let unlocked = medal.isUnlocked
        let ringColor = unlocked ? ObsidianTheme.champagne : ObsidianTheme.textMuted.opacity(0.36)
        let dashColor = unlocked ? ObsidianTheme.champagne.opacity(0.42) : ObsidianTheme.textMuted.opacity(0.22)

        return VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(
                        unlocked
                            ? ObsidianTheme.champagne.opacity(isLight ? 0.14 : 0.16)
                            : ObsidianTheme.milledGraphite.opacity(0.7)
                    )
                Circle()
                    .strokeBorder(ringColor, lineWidth: unlocked ? 1.0 : 0.7)
                Circle()
                    .stroke(
                        dashColor,
                        style: StrokeStyle(lineWidth: 0.6, dash: [2.0, 2.5])
                    )
                    .padding(4.5)
                Image(systemName: medal.iconName)
                    .font(.system(size: 20, weight: unlocked ? .semibold : .regular))
                    .foregroundStyle(unlocked ? ObsidianTheme.champagne : ObsidianTheme.textMuted.opacity(0.55))
            }
            .frame(width: 54, height: 54)

            VStack(spacing: 4) {
                Text(t(medal.titleEN, medal.titleZH))
                    .font(.system(size: 12.5, weight: .semibold, design: .serif))
                    .foregroundStyle(unlocked ? ObsidianTheme.textPrimary : ObsidianTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)

                Text(t(medal.requirementEN, medal.requirementZH))
                    .font(.system(size: 10, weight: .regular, design: .default))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.85)
            }

            Spacer(minLength: 0)

            Text(unlocked ? t("ENGRAVED", "已铭刻") : t("LOCKED", "未解锁"))
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(unlocked ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    Capsule(style: .continuous)
                        .fill(
                            unlocked
                                ? ObsidianTheme.champagne.opacity(isLight ? 0.14 : 0.16)
                                : ObsidianTheme.milledGraphite
                        )
                )
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 168)
        .obsidianCard(
            padding: 0,
            cornerRadius: 18,
            accentBorder: unlocked ? ObsidianTheme.champagne : nil,
            background: unlocked ? ObsidianTheme.milledGraphite : ObsidianTheme.anodizedSlate
        )
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("arcade_medal_\(medal.id)")
    }

    // MARK: - Helpers & Compliance Footnote

    private var educationalFootnote: some View {
        Text(
            t(
                "Strictly educational macro study & historical knowledge practice. No real-money activity or investment advice.",
                "仅供宏观学习与历史案例复盘练习，不涉及任何资金或投资建议。"
            )
        )
        .font(.system(size: 9.5, weight: .regular, design: .monospaced))
        .foregroundStyle(ObsidianTheme.textMuted)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }

    private func directionTint(_ direction: CallDirection) -> Color {
        switch direction {
        case .higher: return ObsidianTheme.emerald
        case .flat: return ObsidianTheme.champagne
        case .lower: return ObsidianTheme.crimson
        }
    }

    private func gradeColor(_ grade: CallGrade) -> Color {
        switch grade {
        case .hit: return ObsidianTheme.emerald
        case .miss: return ObsidianTheme.crimson
        case .pending: return ObsidianTheme.champagne
        }
    }
}
