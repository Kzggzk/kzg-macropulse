import SwiftUI

@MainActor
public struct SettingsView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }

    private var appVersionDisplay: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? MacroPulseChangelog.currentVersion
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "25"
        return "v\(short) (\(build))"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(l10n.settingsSectionTitle)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .tracking(1.0)
                .foregroundStyle(ObsidianTheme.textSecondary)

            if horizontalSizeClass == .regular {
                HStack(alignment: .top, spacing: 14) {
                    languageCard
                        .frame(maxWidth: .infinity)
                    appearanceThemeCard
                        .frame(maxWidth: .infinity)
                }
                HStack(alignment: .top, spacing: 14) {
                    currencyOverlayCard
                        .frame(maxWidth: .infinity)
                    kzgSignatureCard
                        .frame(maxWidth: .infinity)
                }
            } else {
                languageCard
                appearanceThemeCard
                currencyOverlayCard
                kzgSignatureCard
            }

            liveTelemetryCard
            institutionalReferenceLedger
            evolutionLogButton
        }
        .sheet(isPresented: $viewModel.showChangelogSheet) {
            MacroPulseChangelogSheet(viewModel: viewModel)
                .environment(\.locale, viewModel.locale)
                .presentationBackground(ObsidianTheme.bgDeep)
        }
    }

    private var appearanceThemeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: themeIcon(for: viewModel.themeMode))
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(ObsidianTheme.champagne)
                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.themeSettingTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                    Text(l10n.themeSettingSubtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 8) {
                ForEach(AppThemeMode.allCases) { option in
                    let isSelected = viewModel.themeMode == option
                    Button {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.themeMode = option
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: themeIcon(for: option))
                                .font(.system(size: 10.5, weight: .semibold))
                            Text(option.label(isChinese: l10n.isChinese))
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 9.5)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isSelected ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(isSelected ? ObsidianTheme.champagne : ObsidianTheme.hairline, lineWidth: 0.5)
                        )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityHint(l10n.a11yThemeSwitchHint)
                    .accessibilityIdentifier("theme_option_\(option.rawValue)")
                }
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private func themeIcon(for mode: AppThemeMode) -> String {
        switch mode {
        case .system: return "circle.lefthalf.filled"
        case .dark: return "moon.stars.fill"
        case .light: return "sun.max.fill"
        }
    }

    private var currencyOverlayCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "banknote")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(ObsidianTheme.champagne)
                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.currencySettingTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                    Text(l10n.currencySettingSubtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 7) {
                ForEach(DisplayCurrency.allCases) { curr in
                    let isSelected = viewModel.preferredCurrency == curr
                    Button {
                        viewModel.selectPreferredCurrency(curr)
                    } label: {
                        VStack(spacing: 2) {
                            Text(curr.code)
                                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                            Text(l10n.isChinese ? curr.label(isChinese: true) : curr.symbol)
                                .font(.system(size: 9.2, weight: .medium, design: .monospaced))
                                .lineLimit(1)
                                .minimumScaleFactor(0.74)
                                .opacity(isSelected ? 0.88 : 0.78)
                        }
                        .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isSelected ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(isSelected ? ObsidianTheme.champagne : ObsidianTheme.hairline, lineWidth: 0.5)
                        )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityLabel("\(curr.code) \(curr.label(isChinese: l10n.isChinese))")
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier("settings_currency_\(curr.rawValue)")
                }
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private var kzgSignatureCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 7) {
                        KZGMonographSeal(compact: true, isChinese: l10n.isChinese)
                        Spacer(minLength: 4)
                    }

                    Text(l10n.kzgSignatureSettingTitle)
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)

                    Text(l10n.kzgSignatureSettingSubtitle)
                        .font(.system(size: 11.5))
                        .lineSpacing(2)
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 6)

                Toggle("", isOn: $viewModel.kzgSignatureEnabled)
                    .labelsHidden()
                    .tint(ObsidianTheme.champagne)
                    .accessibilityLabel(l10n.kzgSignatureSettingTitle)
                    .accessibilityHint(l10n.a11yKzgSignatureHint)
                    .accessibilityIdentifier("settings_kzg_toggle")
            }
        }
        .obsidianCard(
            padding: 16,
            cornerRadius: 20,
            accentBorder: viewModel.kzgSignatureEnabled ? ObsidianTheme.champagneHairline : nil,
            background: ObsidianTheme.milledGraphite
        )
    }

    private var evolutionLogButton: some View {
        Button {
            HapticsManager.shared.playSelection()
            viewModel.showChangelogSheet = true
        } label: {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ObsidianTheme.champagne)
                        Text(l10n.changelogCardTitle)
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                    }

                    Text(l10n.changelogCardSubtitle)
                        .font(.system(size: 11.5, weight: .regular))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)

                    Text("MacroPulse \(appVersionDisplay)")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textMuted)
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    Text("v\(MacroPulseChangelog.currentVersion) · \(l10n.changelogLatestBadge)")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(0.35)
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 8.5)
                        .padding(.vertical, 4)
                        .background(ObsidianTheme.champagne.opacity(0.10), in: Capsule(style: .continuous))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                        )

                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textMuted)
                }
                .fixedSize(horizontal: true, vertical: false)
            }
            .contentShape(Rectangle())
            .obsidianCard(
                padding: 16,
                cornerRadius: 20,
                accentBorder: ObsidianTheme.champagneHairline,
                background: ObsidianTheme.milledGraphite
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityIdentifier("settings_changelog_button")
    }

    private var languageCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "globe")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(ObsidianTheme.champagne)
                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.languageSettingTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                    Text(l10n.languageSettingSubtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
            }

            HStack(spacing: 8) {
                ForEach(AppLanguage.allCases) { option in
                    let isSelected = viewModel.language == option
                    Button {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.language = option
                        }
                    } label: {
                        Text(option.label(in: l10n.isChinese))
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9.5)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(isSelected ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(isSelected ? ObsidianTheme.champagne : ObsidianTheme.hairline, lineWidth: 0.5)
                            )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityIdentifier("lang_option_\(option.rawValue)")
                }
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private var liveTelemetryCard: some View {
        let freshness = viewModel.snapshot.freshness
        let badgeColor: Color = freshness.isLiveAny ? ObsidianTheme.emerald : ObsidianTheme.champagne

        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(badgeColor)
                        .frame(width: 6, height: 6)
                    Text(l10n.telemetryStatusTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
                Text("\(l10n.freshnessLabel(freshness)) · \(viewModel.snapshot.totalCount) \(l10n.benchmarksLabel) · \(MacroFormatting.relativeAge(from: viewModel.snapshot.updatedAt, isChinese: l10n.isChinese))")
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .contentTransition(.numericText())
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Button {
                Task {
                    await viewModel.refreshLiveMarketData(userInitiated: true)
                }
            } label: {
                Text(l10n.syncNowButton)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagneInk)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
            }
            .buttonStyle(NoDimPillButtonStyle())
            .disabled(viewModel.isRefreshing)
        }
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    // Unified Hairline-Divided Reference Ledger (Replaces 5 Stacked Rainbow Icon Cards)
    private var institutionalReferenceLedger: some View {
        VStack(alignment: .leading, spacing: 14) {
            referenceEntry(
                icon: "square.grid.2x2",
                title: l10n.widgetsTipTitle,
                bodyText: l10n.widgetsTipBody
            )
            HairlineDivider()
            referenceEntry(
                icon: "function",
                title: l10n.methodologyTitle,
                bodyText: l10n.methodologyBody
            )
            HairlineDivider()
            referenceEntry(
                icon: "antenna.radiowaves.left.and.right",
                title: l10n.dataSourcesTitle,
                bodyText: l10n.dataSourcesBody
            )
            HairlineDivider()
            referenceEntry(
                icon: "lock.shield",
                title: l10n.privacyTitle,
                bodyText: l10n.privacyBody
            )
            HairlineDivider()
            referenceEntry(
                icon: "exclamationmark.triangle",
                title: l10n.disclaimerTitle,
                bodyText: l10n.disclaimerBody
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private func referenceEntry(icon: String, title: String, bodyText: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(ObsidianTheme.champagne)
                Text(title)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.textPrimary)
            }

            Text(bodyText)
                .font(.system(size: 12.5, weight: .regular))
                .lineSpacing(3)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Adaptive Swiss Museum Ivory / Carbon Obsidian Evolution Log Sheet

@MainActor
public struct MacroPulseChangelogSheet: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    sheetMasthead

                    ForEach(Array(MacroPulseChangelog.releases.enumerated()), id: \.element.id) { idx, release in
                        releaseCard(release: release, isLatest: idx == 0)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 42)
                .frame(maxWidth: horizontalSizeClass == .regular ? 760 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(l10n.changelogCardTitle)
                        .font(.system(size: 14, weight: .semibold, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(l10n.closeButton) {
                        dismiss()
                    }
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .accessibilityIdentifier("changelog_sheet_close")
                }
            }
            .toolbarBackground(ObsidianTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .preferredColorScheme(viewModel.preferredColorScheme)
        .presentationBackground(ObsidianTheme.bgDeep)
    }

    private var sheetMasthead: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(l10n.changelogSectionSubtitle)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.champagne)
                Text(l10n.changelogSheetTitle)
                    .font(.system(size: 23, weight: .semibold, design: .default))
                    .tracking(-0.4)
                    .foregroundStyle(ObsidianTheme.textPrimary)
            }
            Spacer(minLength: 6)
            Text("v\(MacroPulseChangelog.currentVersion)")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(ObsidianTheme.champagneInk)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
        }
    }

    private func releaseCard(release: ChangelogRelease, isLatest: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 8) {
                Text("v\(release.version)")
                    .font(.system(size: 18, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textPrimary)

                if isLatest {
                    Text(l10n.changelogLatestBadge)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(ObsidianTheme.champagneInk)
                        .padding(.horizontal, 7.5)
                        .padding(.vertical, 3)
                        .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
                }

                Spacer(minLength: 6)

                Text(release.releaseDate)
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textMuted)
            }

            Text(release.summary(isChinese: l10n.isChinese))
                .font(.system(size: 13, weight: .regular))
                .lineSpacing(3)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if !release.highlights.isEmpty {
                HairlineDivider()

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(release.highlights.enumerated()), id: \.element.id) { bIdx, bullet in
                        if bIdx > 0 {
                            HairlineDivider()
                        }

                        VStack(alignment: .leading, spacing: 5) {
                            HStack(alignment: .center, spacing: 7) {
                                Text(bullet.tag(isChinese: l10n.isChinese))
                                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                    .tracking(0.45)
                                    .foregroundStyle(ObsidianTheme.champagne)
                                    .lineLimit(1)
                                    .fixedSize()
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2.5)
                                    .background(ObsidianTheme.champagne.opacity(0.10), in: Capsule(style: .continuous))
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                                    )

                                Text(bullet.title(isChinese: l10n.isChinese))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(ObsidianTheme.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            Text(bullet.detail(isChinese: l10n.isChinese))
                                .font(.system(size: 12, weight: .regular))
                                .lineSpacing(2.5)
                                .foregroundStyle(ObsidianTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(
            padding: 18,
            cornerRadius: 20,
            accentBorder: isLatest ? ObsidianTheme.champagne.opacity(0.42) : nil,
            background: ObsidianTheme.milledGraphite
        )
    }
}

