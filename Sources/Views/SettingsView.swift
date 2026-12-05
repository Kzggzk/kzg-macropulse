import SwiftUI

@MainActor
public struct SettingsView: View {
    @ObservedObject var viewModel: MacroPulseViewModel

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }

    private var appVersionDisplay: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "v\(short) (\(build))"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(l10n.settingsSectionTitle)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .tracking(1.0)
                .foregroundStyle(ObsidianTheme.textSecondary)

            languageCard
            liveTelemetryCard
            institutionalReferenceLedger

            HStack {
                Text(l10n.versionLabel)
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                Spacer()
                Text("MacroPulse \(appVersionDisplay)")
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
            }
            .obsidianCard(padding: 14, cornerRadius: 16, background: ObsidianTheme.milledGraphite)
        }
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
                    .foregroundStyle(ObsidianTheme.textSecondary)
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
