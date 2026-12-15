import SwiftUI

@MainActor
public struct CustomDeskComposerSheet: View {
    public let existingDesks: [CustomWatchlistDesk]
    public let isChinese: Bool
    private let onSaveDesk: (CustomWatchlistDesk) -> Void
    private let onDeleteDesk: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var deskName: String = ""
    @State private var selectedIcon: String = PersonalDeskStore.availableIcons.first ?? "star.fill"
    @State private var selectedAssets: [MacroAssetID] = []
    @State private var searchQuery: String = ""
    @State private var recentlySavedName: String? = nil

    private let maxDeskNameLength: Int = 32

    public init(
        existingDesks: [CustomWatchlistDesk],
        isChinese: Bool,
        onSaveDesk: @escaping (CustomWatchlistDesk) -> Void,
        onDeleteDesk: @escaping (String) -> Void
    ) {
        self.existingDesks = existingDesks
        self.isChinese = isChinese
        self.onSaveDesk = onSaveDesk
        self.onDeleteDesk = onDeleteDesk
    }

    private func t(_ en: String, _ zh: String) -> String {
        isChinese ? zh : en
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var columnCount: Int {
        isRegularWidth ? 5 : 3
    }

    private var containerMaxWidth: CGFloat {
        isRegularWidth ? 860 : 720
    }

    private var trimmedName: String {
        String(deskName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxDeskNameLength))
    }

    private var canSave: Bool {
        !trimmedName.isEmpty && !selectedAssets.isEmpty
    }

    private var trimmedSearch: String {
        searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var filteredCategories: [(category: AssetCategory, assets: [MacroAssetID])] {
        let query = trimmedSearch
        return AssetCategory.allCases.compactMap { category in
            let matches = MacroAssetID.allCases.filter { asset in
                guard asset.category == category else { return false }
                guard !query.isEmpty else { return true }
                return asset.shortTicker.localizedCaseInsensitiveContains(query)
                    || asset.englishName.localizedCaseInsensitiveContains(query)
                    || asset.chineseName.localizedCaseInsensitiveContains(query)
                    || asset.compactNameEN.localizedCaseInsensitiveContains(query)
                    || asset.compactNameZH.localizedCaseInsensitiveContains(query)
                    || asset.yahooSymbol.localizedCaseInsensitiveContains(query)
                    || category.titleEN.localizedCaseInsensitiveContains(query)
                    || category.titleZH.localizedCaseInsensitiveContains(query)
            }
            guard !matches.isEmpty else { return nil }
            return (category: category, assets: matches)
        }
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    sheetHeader

                    if let saved = recentlySavedName {
                        savedConfirmationBanner(name: saved)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    if !existingDesks.isEmpty {
                        existingDesksSection
                    }

                    deskIdentityCard
                    assetSelectorCard

                    if existingDesks.isEmpty {
                        emptyDesksFooter
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 28)
                .frame(maxWidth: containerMaxWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                saveFooterBar
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(t("Custom Desks", "自定义看板"))
                        .font(.system(size: 14, weight: .semibold, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Close", "关闭")) {
                        dismiss()
                    }
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .accessibilityIdentifier("custom_desk_close")
                }
            }
            .toolbarBackground(ObsidianTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .presentationBackground(ObsidianTheme.bgDeep)
        .onChange(of: deskName) { _, newValue in
            if recentlySavedName != nil && !newValue.isEmpty {
                recentlySavedName = nil
            }
        }
    }

    // MARK: - Header

    private var sheetHeader: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(t("PERSONAL DESK STUDIO", "专属看板工坊"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(t("Watchlist Desks", "自定义观察看板"))
                    .font(ObsidianTypography.mastheadTitle)
                    .tracking(-0.35)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)
            }

            Spacer(minLength: 6)

            let hasSelection = !selectedAssets.isEmpty
            HStack(spacing: 5) {
                Circle()
                    .fill(hasSelection ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
                    .frame(width: 5.5, height: 5.5)
                Text(
                    isChinese
                        ? "已选 \(selectedAssets.count) / \(MacroAssetID.allCases.count)"
                        : "\(selectedAssets.count) / \(MacroAssetID.allCases.count) Picked"
                )
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(hasSelection ? ObsidianTheme.champagne : ObsidianTheme.textSecondary)
                .lineLimit(1)
                .contentTransition(.numericText())
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 9.5)
            .padding(.vertical, 5.5)
            .background(
                Capsule(style: .continuous)
                    .fill(hasSelection ? ObsidianTheme.champagne.opacity(0.12) : ObsidianTheme.anodizedSlate)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(
                        hasSelection ? ObsidianTheme.champagneHairline : ObsidianTheme.hairline,
                        lineWidth: 0.6
                    )
            )
        }
    }

    private func savedConfirmationBanner(name: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(ObsidianTheme.emerald)
            Text(t("Saved desk \"\(name)\".", "已保存看板“\(name)”。"))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(ObsidianTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
            Spacer(minLength: 4)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(ObsidianTheme.emerald.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(ObsidianTheme.emerald.opacity(0.28), lineWidth: 0.6)
        )
    }

    // MARK: - Existing Custom Desks

    private var existingDesksSection: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(t("SAVED CUSTOM DESKS", "已保存的自定义看板"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(0.95)
                    .foregroundStyle(ObsidianTheme.champagne)
                Spacer(minLength: 4)
                Text("\(existingDesks.count)")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
                    .overlay(Capsule(style: .continuous).strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5))
            }

            VStack(spacing: 10) {
                ForEach(Array(existingDesks.enumerated()), id: \.element.id) { index, desk in
                    existingDeskRow(desk)
                    if index < existingDesks.count - 1 {
                        HairlineDivider()
                    }
                }
            }
        }
        .obsidianCard(
            padding: 15,
            cornerRadius: 18,
            accentBorder: ObsidianTheme.champagneHairline,
            background: ObsidianTheme.bgElevated
        )
    }

    private func existingDeskRow(_ desk: CustomWatchlistDesk) -> some View {
        let previewTickers = desk.assets.prefix(5).map(\.shortTicker).joined(separator: " · ")
        let overflow = max(0, desk.assets.count - 5)
        let summaryLine = overflow > 0 ? "\(previewTickers) +\(overflow)" : previewTickers

        return HStack(alignment: .center, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(ObsidianTheme.champagne.opacity(0.14))
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.6)
                Image(systemName: desk.iconName)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
            }
            .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 2.5) {
                HStack(spacing: 6) {
                    Text(desk.name)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    Text(isChinese ? "\(desk.assets.count) 项" : "\(desk.assets.count)")
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
                        .overlay(Capsule(style: .continuous).strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5))
                }

                Text(summaryLine)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)
            }

            Spacer(minLength: 4)

            Button {
                HapticsManager.shared.playSelection()
                withAnimation(ObsidianTheme.horologySpring) {
                    onDeleteDesk(desk.id)
                }
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ObsidianTheme.crimson)
                    .frame(width: 32, height: 32)
                    .background(ObsidianTheme.crimson.opacity(0.10), in: Circle())
                    .overlay(Circle().strokeBorder(ObsidianTheme.crimson.opacity(0.26), lineWidth: 0.5))
            }
            .buttonStyle(NoDimPillButtonStyle())
            .accessibilityLabel(t("Delete desk \(desk.name)", "删除看板 \(desk.name)"))
            .accessibilityIdentifier("custom_desk_delete_\(desk.id)")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("custom_desk_row_\(desk.id)")
    }

    private var emptyDesksFooter: some View {
        HStack(spacing: 10) {
            Image(systemName: "square.grid.2x2")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(ObsidianTheme.textMuted)
            Text(
                t(
                    "No custom desks yet. Name your desk, choose an icon, and pick benchmarks above.",
                    "暂无自定义看板。在上方命名、挑选图标并勾选关注的全球基准即可创建。"
                )
            )
            .font(.system(size: 11.5, weight: .regular))
            .foregroundStyle(ObsidianTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(padding: 14, cornerRadius: 16, background: ObsidianTheme.bgElevated)
    }

    // MARK: - New Desk Identity (Name + Icon Selector)

    private var deskIdentityCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(t("DESK NAME", "看板名称"))
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(0.85)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Spacer(minLength: 4)
                    Text("\(trimmedName.count)/\(maxDeskNameLength)")
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textMuted)
                }

                HStack(spacing: 9) {
                    Image(systemName: selectedIcon)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                        .frame(width: 24, height: 24)

                    TextField(
                        "",
                        text: $deskName,
                        prompt: Text(t("e.g. AI Compute & Yields", "例如：AI 算力与美债"))
                            .foregroundStyle(ObsidianTheme.textMuted)
                    )
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.done)
                    .accessibilityIdentifier("custom_desk_name_field")

                    if !deskName.isEmpty {
                        Button {
                            deskName = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(ObsidianTheme.textMuted)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(t("Clear desk name", "清空看板名称"))
                    }
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 10)
                .background(ObsidianTheme.bgDeep, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(
                            trimmedName.isEmpty ? ObsidianTheme.hairline : ObsidianTheme.champagneHairline,
                            lineWidth: 0.7
                        )
                )
            }

            HairlineDivider()

            VStack(alignment: .leading, spacing: 8) {
                Text(t("DESK ICON", "看板图标"))
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(0.85)
                    .foregroundStyle(ObsidianTheme.textMuted)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(PersonalDeskStore.availableIcons, id: \.self) { icon in
                            let isSelected = selectedIcon == icon
                            Button {
                                HapticsManager.shared.playSelection()
                                withAnimation(ObsidianMotion.horologySnap) {
                                    selectedIcon = icon
                                }
                            } label: {
                                Image(systemName: icon)
                                    .font(.system(size: 14.5, weight: .semibold))
                                    .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                                    .frame(width: 40, height: 40)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(isSelected ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(
                                                isSelected ? ObsidianTheme.champagne : ObsidianTheme.hairline,
                                                lineWidth: isSelected ? 0.8 : 0.6
                                            )
                                    )
                            }
                            .buttonStyle(NoDimPillButtonStyle())
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                            .accessibilityLabel(icon)
                            .accessibilityIdentifier("custom_desk_icon_\(icon)")
                        }
                    }
                    .padding(.vertical, 1)
                }
            }
        }
        .obsidianCard(
            padding: 16,
            cornerRadius: 18,
            accentBorder: ObsidianTheme.champagneHairline,
            background: ObsidianTheme.bgElevated
        )
    }

    // MARK: - Searchable 36-Asset Multi-Select Grid

    private var assetSelectorCard: some View {
        let grouped = filteredCategories
        let totalAssets = MacroAssetID.allCases.count

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(t("SELECT BENCHMARKS (\(totalAssets))", "勾选全球基准 (\(totalAssets))"))
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(0.85)
                    .foregroundStyle(ObsidianTheme.textMuted)
                Spacer(minLength: 4)
                if !selectedAssets.isEmpty {
                    Button {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianMotion.horologySnap) {
                            selectedAssets = []
                        }
                    } label: {
                        Text(t("Clear (\(selectedAssets.count))", "清空 (\(selectedAssets.count))"))
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.champagne)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("custom_desk_clear_assets")
                }
            }

            // Search bar
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(ObsidianTheme.textMuted)

                TextField(
                    "",
                    text: $searchQuery,
                    prompt: Text(t("Filter ticker, name, or asset class", "搜索代码、名称或资产类别"))
                        .foregroundStyle(ObsidianTheme.textMuted)
                )
                .font(.system(size: 13))
                .foregroundStyle(ObsidianTheme.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .submitLabel(.search)
                .accessibilityIdentifier("custom_desk_search_field")

                if !searchQuery.isEmpty {
                    Button {
                        searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 13.5))
                            .foregroundStyle(ObsidianTheme.textMuted)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(t("Clear search", "清空搜索"))
                    .accessibilityIdentifier("custom_desk_search_clear")
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 9)
            .background(ObsidianTheme.bgDeep, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.6)
            )

            // Selected summary ribbon
            if !selectedAssets.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(selectedAssets) { asset in
                            Button {
                                toggleAsset(asset)
                            } label: {
                                HStack(spacing: 4) {
                                    Text(asset.shortTicker)
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    Image(systemName: "xmark")
                                        .font(.system(size: 8, weight: .bold))
                                }
                                .foregroundStyle(ObsidianTheme.champagne)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4.5)
                                .background(ObsidianTheme.champagne.opacity(0.12), in: Capsule(style: .continuous))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                                )
                            }
                            .buttonStyle(NoDimPillButtonStyle())
                            .accessibilityLabel(t("Remove \(asset.shortTicker)", "移除 \(asset.shortTicker)"))
                        }
                    }
                    .padding(.vertical, 1)
                }
            }

            if grouped.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 18, weight: .light))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(t("No benchmarks match \"\(trimmedSearch)\".", "未找到匹配“\(trimmedSearch)”的基准。"))
                        .font(.system(size: 12))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .multilineTextAlignment(.center)
                    Button(t("Reset Filter", "重置筛选")) {
                        searchQuery = ""
                    }
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagne)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            } else {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(grouped.enumerated()), id: \.element.category.id) { index, group in
                        categoryGroupSection(category: group.category, assets: group.assets)
                        if index < grouped.count - 1 {
                            HairlineDivider()
                        }
                    }
                }
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 18, background: ObsidianTheme.bgElevated)
    }

    private func categoryGroupSection(category: AssetCategory, assets: [MacroAssetID]) -> some View {
        let rows = chunkedAssets(assets, size: columnCount)
        let selectedInCategory = assets.filter { selectedAssets.contains($0) }.count
        let accent = ObsidianTheme.categoryAccent(category)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(accent)
                    .frame(width: 6, height: 6)
                Text(category.title(isChinese: isChinese))
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(selectedInCategory > 0 ? "\(selectedInCategory)/\(assets.count)" : "\(assets.count)")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(selectedInCategory > 0 ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
            }

            // Eager grid rows prevent off-screen LazyVGrid unmounting across all 36 benchmark chips.
            VStack(spacing: 8) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack(spacing: 8) {
                        ForEach(row) { asset in
                            assetChipButton(asset)
                        }
                        let remainder = max(0, columnCount - row.count)
                        if remainder > 0 {
                            ForEach(0..<remainder, id: \.self) { _ in
                                Color.clear
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 1)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                }
            }
        }
    }

    private func assetChipButton(_ asset: MacroAssetID) -> some View {
        let isSelected = selectedAssets.contains(asset)
        let compactLabel = isChinese ? asset.compactNameZH : asset.compactNameEN

        return Button {
            toggleAsset(asset)
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(asset.shortTicker)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    Spacer(minLength: 2)
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(ObsidianTheme.champagneInk)
                    } else {
                        Circle()
                            .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.9)
                            .frame(width: 9.5, height: 9.5)
                    }
                }

                Text(compactLabel)
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(isSelected ? ObsidianTheme.champagneInk.opacity(0.84) : ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)
            }
            .padding(.horizontal, 8.5)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(isSelected ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(
                        isSelected ? ObsidianTheme.champagne : ObsidianTheme.hairline,
                        lineWidth: isSelected ? 0.8 : 0.6
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityLabel("\(asset.shortTicker) \(isChinese ? asset.chineseName : asset.englishName)")
        .accessibilityIdentifier("custom_desk_asset_\(asset.shortTicker)")
    }

    // MARK: - Sticky Save Footer

    private var saveFooterBar: some View {
        VStack(spacing: 0) {
            HairlineDivider(color: ObsidianTheme.hairlineStrong)
            VStack(spacing: 8) {
                if !canSave {
                    Text(
                        trimmedName.isEmpty && selectedAssets.isEmpty
                            ? t("Enter a desk name and pick at least 1 benchmark", "请输入看板名称并至少勾选 1 项基准")
                            : (trimmedName.isEmpty
                                ? t("Enter a desk name to save", "请输入看板名称以保存")
                                : t("Select at least 1 benchmark to save", "请至少勾选 1 项基准以保存"))
                    )
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                }

                Button {
                    saveDesk()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13, weight: .semibold))
                        Text(
                            selectedAssets.isEmpty
                                ? t("Save Custom Desk", "保存自定义看板")
                                : t(
                                    "Save Desk (\(selectedAssets.count))",
                                    "保存看板 (\(selectedAssets.count) 项)"
                                )
                        )
                        .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    }
                    .foregroundStyle(canSave ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(canSave ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(
                                canSave ? ObsidianTheme.champagne : ObsidianTheme.hairlineStrong,
                                lineWidth: 0.6
                            )
                    )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .disabled(!canSave)
                .accessibilityIdentifier("custom_desk_save_button")
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 12)
            .frame(maxWidth: containerMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .background(ObsidianTheme.bgDeep)
    }

    // MARK: - Actions & Helpers

    private func toggleAsset(_ asset: MacroAssetID) {
        HapticsManager.shared.playSelection()
        withAnimation(ObsidianMotion.horologySnap) {
            recentlySavedName = nil
            if let existingIndex = selectedAssets.firstIndex(of: asset) {
                selectedAssets.remove(at: existingIndex)
            } else {
                selectedAssets.append(asset)
            }
        }
    }

    private func saveDesk() {
        let name = trimmedName
        var seen = Set<MacroAssetID>()
        let orderedAssets = selectedAssets.filter { seen.insert($0).inserted }
        guard !name.isEmpty, !orderedAssets.isEmpty else { return }

        let desk = CustomWatchlistDesk(
            id: "desk_\(UUID().uuidString.lowercased())",
            name: name,
            iconName: selectedIcon,
            assets: orderedAssets,
            createdAt: Date()
        )
        HapticsManager.shared.playPresetSnap()
        onSaveDesk(desk)

        withAnimation(ObsidianTheme.horologySpring) {
            recentlySavedName = name
            deskName = ""
            selectedAssets = []
            searchQuery = ""
        }
    }

    private func chunkedAssets(_ assets: [MacroAssetID], size: Int) -> [[MacroAssetID]] {
        guard size > 0 else { return [] }
        return stride(from: 0, to: assets.count, by: size).map { start in
            Array(assets[start..<min(start + size, assets.count)])
        }
    }
}
