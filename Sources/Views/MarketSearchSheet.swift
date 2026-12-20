import SwiftUI

@MainActor
public struct MarketSearchSheet: View {
    private let snapshot: MarketSnapshot
    private let isChinese: Bool
    private let onSelectResult: (MacroSearchResult) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var query: String = ""
    @State private var hasUserInteracted: Bool = false
    @FocusState private var isSearchFocused: Bool

    private static let suggestionChips: [String] = ["NVDA", "GOLD", "10Y", "BTC", "NIKKEI", "SOL"]
    private static let categoryOrder: [MacroSearchCategory] = [.tool, .asset, .ratio, .quadrant]

    public init(
        snapshot: MarketSnapshot,
        isChinese: Bool,
        onSelectResult: @escaping (MacroSearchResult) -> Void
    ) {
        self.snapshot = snapshot
        self.isChinese = isChinese
        self.onSelectResult = onSelectResult
    }

    private func t(_ en: String, _ zh: String) -> String {
        isChinese ? zh : en
    }

    private var isLight: Bool {
        colorScheme == .light
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public var body: some View {
        let results = MacroSearchEngine.search(query: trimmedQuery, snapshot: snapshot)

        NavigationStack {
            VStack(spacing: 0) {
                searchBarHeader(matchCount: results.count)
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 12)
                    .frame(maxWidth: isRegularWidth ? 760 : .infinity)
                    .frame(maxWidth: .infinity)
                    .background(ObsidianTheme.bgDeep)

                HairlineDivider()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        if trimmedQuery.isEmpty {
                            suggestionChipsSection
                        }

                        if !results.isEmpty {
                            groupedResultsList(results: results)
                        } else if !trimmedQuery.isEmpty {
                            emptyNoMatchCard
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 42)
                    .frame(maxWidth: isRegularWidth ? 760 : .infinity)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(t("Quick Search", "全局检索"))
                        .font(.system(size: 14, weight: .semibold, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Done", "完成")) {
                        hasUserInteracted = true
                        isSearchFocused = false
                        dismiss()
                    }
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .accessibilityIdentifier("market_search_close")
                }
            }
            .toolbarBackground(ObsidianTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .presentationBackground(ObsidianTheme.bgDeep)
        .onDisappear {
            hasUserInteracted = true
            isSearchFocused = false
        }
        .task {
            guard !ProcessInfo.processInfo.arguments.contains("-UITestMode") else { return }
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled, !hasUserInteracted else { return }
            isSearchFocused = true
        }
    }

    // MARK: - Spotlight Search Bar

    private func searchBarHeader(matchCount: Int) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(isSearchFocused ? ObsidianTheme.champagne : ObsidianTheme.textMuted)

                TextField(
                    "",
                    text: $query,
                    prompt: Text(t("Search benchmarks, ratios, tools, quadrants…", "搜索资产、比值、工具或宏观象限…"))
                        .foregroundStyle(ObsidianTheme.textMuted)
                )
                .font(.system(size: 15, weight: .regular, design: .default))
                .foregroundStyle(ObsidianTheme.textPrimary)
                .tint(ObsidianTheme.champagne)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .submitLabel(.search)
                .focused($isSearchFocused)
                .accessibilityIdentifier("market_search_field")

                if !query.isEmpty {
                    Button {
                        HapticsManager.shared.playSelection()
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(ObsidianTheme.textMuted)
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityLabel(t("Clear search", "清空搜索"))
                    .accessibilityIdentifier("market_search_clear")
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(ObsidianTheme.milledGraphite)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(
                        isSearchFocused ? ObsidianTheme.champagneHairline : ObsidianTheme.hairlineStrong,
                        lineWidth: isSearchFocused ? 0.9 : 0.6
                    )
            )

            if !trimmedQuery.isEmpty {
                Text(
                    isChinese
                        ? "共找到 \(matchCount) 项匹配"
                        : "\(matchCount) \(matchCount == 1 ? "match" : "matches")"
                )
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)
                .padding(.horizontal, 4)
            }
        }
    }

    // MARK: - Empty-State Suggestion Chips

    private var suggestionChipsSection: some View {
        let chips = Self.suggestionChips

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text(t("TRENDING QUERIES", "热门快捷检索"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(0.95)
                    .foregroundStyle(ObsidianTheme.champagne)

                Spacer(minLength: 4)

                Text(t("Tap to filter", "轻触填充"))
                    .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
            }
            .padding(.horizontal, 2)

            if isRegularWidth {
                HStack(spacing: 8) {
                    ForEach(chips, id: \.self) { chip in
                        suggestionChipButton(chip)
                    }
                }
            } else {
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        ForEach(Array(chips.prefix(3)), id: \.self) { chip in
                            suggestionChipButton(chip)
                        }
                    }
                    HStack(spacing: 8) {
                        ForEach(Array(chips.dropFirst(3)), id: \.self) { chip in
                            suggestionChipButton(chip)
                        }
                    }
                }
            }
        }
    }

    private func suggestionChipButton(_ chip: String) -> some View {
        let quote = quoteForSuggestion(chip)

        return Button {
            hasUserInteracted = true
            HapticsManager.shared.playSelection()
            withAnimation(ObsidianMotion.horologySnap) {
                query = chip
            }
        } label: {
            HStack(spacing: 5) {
                Text(chip)
                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)

                if let quote {
                    Spacer(minLength: 2)
                    Text(formattedCompactDelta(quote))
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.deltaColor(quote.change1D))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(ObsidianTheme.milledGraphite)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.6)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityIdentifier("market_search_chip_\(chip)")
    }

    // MARK: - Grouped Results

    private func groupedResultsList(results: [MacroSearchResult]) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(Self.categoryOrder, id: \.self) { category in
                let items = results.filter { $0.category == category }
                if !items.isEmpty {
                    resultSection(category: category, items: items)
                }
            }
        }
    }

    private func resultSection(category: MacroSearchCategory, items: [MacroSearchResult]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(sectionTitle(for: category))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(0.95)
                    .foregroundStyle(ObsidianTheme.textMuted)

                Text("\(items.count)")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)
                    )

                Spacer(minLength: 4)
            }
            .padding(.horizontal, 2)

            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, result in
                    if index > 0 {
                        HairlineDivider()
                            .padding(.horizontal, 14)
                    }
                    resultRow(result)
                }
            }
            .obsidianCard(padding: 0, cornerRadius: 18, background: ObsidianTheme.milledGraphite)
        }
    }

    private func resultRow(_ result: MacroSearchResult) -> some View {
        Button {
            hasUserInteracted = true
            HapticsManager.shared.playSelection()
            isSearchFocused = false
            onSelectResult(result)
        } label: {
            HStack(spacing: 12) {
                leadingBadge(for: result)

                VStack(alignment: .leading, spacing: 2.5) {
                    Text(result.title(isChinese: isChinese))
                        .font(.system(size: 14, weight: .semibold, design: .default))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)

                    let subtitle = rowSubtitle(for: result)
                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 11.5, weight: .regular, design: .default))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)
                    }
                }

                Spacer(minLength: 8)

                trailingAccessory(for: result)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityIdentifier("market_search_row_\(result.id)")
    }

    @ViewBuilder
    private func leadingBadge(for result: MacroSearchResult) -> some View {
        switch result.category {
        case .asset:
            let accent = result.assetID.map { ObsidianTheme.categoryAccent($0.category) }
                ?? ObsidianTheme.champagne
            let ticker = result.assetID?.shortTicker ?? result.badge
            Text(ticker)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(accent)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
                .padding(.horizontal, 5)
                .frame(width: 52, height: 34)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(accent.opacity(isLight ? 0.12 : 0.15))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(accent.opacity(0.26), lineWidth: 0.5)
                )

        case .tool:
            iconMedallion(systemName: toolSymbol(for: result), tint: ObsidianTheme.champagne)

        case .ratio:
            iconMedallion(systemName: "chart.line.uptrend.xyaxis", tint: ObsidianTheme.cyan)

        case .quadrant:
            let tint = result.regime.map { ObsidianTheme.regimeColor($0) } ?? ObsidianTheme.champagne
            iconMedallion(systemName: "safari", tint: tint)
        }
    }

    private func iconMedallion(systemName: String, tint: Color) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 13.5, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: 34, height: 34)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tint.opacity(isLight ? 0.12 : 0.15))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(tint.opacity(0.26), lineWidth: 0.5)
            )
    }

    @ViewBuilder
    private func trailingAccessory(for result: MacroSearchResult) -> some View {
        if result.category == .asset,
           let assetID = result.assetID,
           let quote = snapshot.quote(for: assetID) {
            VStack(alignment: .trailing, spacing: 2) {
                Text(MacroFormatting.price(quote.price, asset: assetID, compact: true))
                    .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)

                Text(formattedAssetDelta(quote))
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.deltaColor(quote.change1D))
                    .lineLimit(1)
            }
        } else {
            HStack(spacing: 6) {
                if !result.badge.isEmpty {
                    let badgeTint = result.regime.map { ObsidianTheme.regimeColor($0) }
                        ?? ObsidianTheme.textSecondary
                    Text(result.badge)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(badgeTint)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule(style: .continuous)
                                .fill(ObsidianTheme.anodizedSlate)
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                        )
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.textMuted.opacity(0.75))
            }
        }
    }

    // MARK: - Empty No-Match State

    private var emptyNoMatchCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 24, weight: .light))
                .foregroundStyle(ObsidianTheme.champagne)
                .frame(width: 48, height: 48)
                .background(
                    Circle()
                        .fill(ObsidianTheme.anodizedSlate)
                )

            Text(t("No matching results", "未找到匹配结果"))
                .font(ObsidianTypography.editorialSubhead)
                .foregroundStyle(ObsidianTheme.textPrimary)

            Text(
                t(
                    "Try a ticker like NVDA, GOLD, 10Y, BTC, or a tool such as Yield Curve or Alerts.",
                    "可尝试输入 NVDA、GOLD、10Y、BTC，或搜索收益率曲线、提醒等工具。"
                )
            )
            .font(.system(size: 12.5, weight: .regular, design: .default))
            .foregroundStyle(ObsidianTheme.textSecondary)
            .multilineTextAlignment(.center)
            .lineSpacing(3)

            Button {
                HapticsManager.shared.playSelection()
                query = ""
            } label: {
                Text(t("Clear Search", "清空搜索"))
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.champagne.opacity(isLight ? 0.11 : 0.14))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.6)
                    )
            }
            .buttonStyle(NoDimPillButtonStyle())
            .padding(.top, 2)
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .obsidianCard(padding: 20, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    // MARK: - Helpers

    private func sectionTitle(for category: MacroSearchCategory) -> String {
        switch category {
        case .tool:
            return t("QUICK TOOLS", "快捷工具")
        case .asset:
            return t("BENCHMARKS", "全球基准")
        case .ratio:
            return t("SPREADS & RATIOS", "利差与比值")
        case .quadrant:
            return t("QUADRANTS", "宏观象限")
        }
    }

    private func toolSymbol(for result: MacroSearchResult) -> String {
        let key = "\(result.id) \(result.deepLinkPath ?? "") \(result.titleEN)".lowercased()
        if key.contains("curve") || key.contains("yield") {
            return "waveform.path.ecg"
        }
        if key.contains("arcade") || key.contains("arena") || key.contains("quiz") {
            return "trophy"
        }
        if key.contains("ritual") || key.contains("morning") {
            return "sun.horizon"
        }
        if key.contains("duel") || key.contains("pk") {
            return "arrow.left.arrow.right"
        }
        if key.contains("compare") || key.contains("stress") {
            return "slider.horizontal.3"
        }
        if key.contains("ledger") || key.contains("history") {
            return "clock.arrow.circlepath"
        }
        if key.contains("alert") {
            return "bell.badge"
        }
        return "sparkles"
    }

    private func rowSubtitle(for result: MacroSearchResult) -> String {
        if result.category == .asset,
           let assetID = result.assetID,
           snapshot.quote(for: assetID) != nil {
            return "\(assetID.category.title(isChinese: isChinese)) · \(assetID.yahooSymbol)"
        }
        return result.subtitle(isChinese: isChinese)
    }

    private func quoteForSuggestion(_ chip: String) -> AssetQuote? {
        let targetTicker = chip == "10Y" ? "US10Y" : chip
        return snapshot.quotes.first { $0.asset.shortTicker == targetTicker }
    }

    private func formattedAssetDelta(_ quote: AssetQuote) -> String {
        MacroFormatting.primaryDelta(for: quote)
    }

    private func formattedCompactDelta(_ quote: AssetQuote) -> String {
        if quote.asset.unit == .percent {
            let bps = quote.change1DBps
            guard bps.isFinite else { return "--" }
            let rounded = abs(bps) < 0.5 ? 0.0 : bps
            let sign = rounded > 0 ? "+" : ""
            return "\(sign)\(String(format: "%.0f", rounded))bp"
        }
        return MacroFormatting.signedPercent(quote.change1DPercent, decimals: 1)
    }
}
