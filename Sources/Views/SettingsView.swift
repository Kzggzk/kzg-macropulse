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
        VStack(alignment: .leading, spacing: 12) {
            Text(l10n.settingsSectionTitle)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .tracking(1.0)
                .foregroundStyle(ObsidianTheme.textSecondary)

            languageCard
            liveTelemetryCard
            widgetsTipCard
            infoCard(
                icon: "function",
                accent: ObsidianTheme.cyan,
                title: l10n.methodologyTitle,
                bodyText: l10n.methodologyBody
            )
            infoCard(
                icon: "antenna.radiowaves.left.and.right",
                accent: ObsidianTheme.emerald,
                title: l10n.dataSourcesTitle,
                bodyText: l10n.dataSourcesBody
            )
            infoCard(
                icon: "lock.shield.fill",
                accent: ObsidianTheme.gold,
                title: l10n.privacyTitle,
                bodyText: l10n.privacyBody
            )
            infoCard(
                icon: "exclamationmark.triangle.fill",
                accent: ObsidianTheme.amber,
                title: l10n.disclaimerTitle,
                bodyText: l10n.disclaimerBody
            )

            HStack {
                Text(l10n.versionLabel)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                Spacer()
                Text("MacroPulse \(appVersionDisplay)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
            }
            .obsidianCard(padding: 12, cornerRadius: 12)
        }
    }

    private var languageCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "globe")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.amber)
                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.languageSettingTitle)
                        .font(.system(.subheadline, design: .default).weight(.bold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                    Text(l10n.languageSettingSubtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
            }

            HStack(spacing: 8) {
                ForEach(AppLanguage.allCases) { option in
                    let isSelected = viewModel.language == option
                    Button {
                        HapticsManager.shared.playSelection()
                        withAnimation(.easeInOut(duration: 0.18)) {
                            viewModel.language = option
                        }
                    } label: {
                        Text(option.label(in: l10n.isChinese))
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(isSelected ? ObsidianTheme.bgDeep : ObsidianTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(isSelected ? ObsidianTheme.amber : ObsidianTheme.bgPanel)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(isSelected ? ObsidianTheme.amber : ObsidianTheme.hairline, lineWidth: 0.75)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("lang_option_\(option.rawValue)")
                }
            }
        }
        .obsidianCard(padding: 14, cornerRadius: 14, accentBorder: ObsidianTheme.amberHairline)
    }

    private var liveTelemetryCard: some View {
        let freshness = viewModel.snapshot.freshness
        let badgeColor: Color = freshness.isLiveAny ? ObsidianTheme.emerald : ObsidianTheme.amber

        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(badgeColor)
                        .frame(width: 7, height: 7)
                    Text(l10n.telemetryStatusTitle)
                        .font(.system(.subheadline, design: .default).weight(.bold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
                Text("\(l10n.freshnessLabel(freshness)) · \(viewModel.snapshot.totalCount) \(l10n.benchmarksLabel) · \(MacroFormatting.relativeAge(from: viewModel.snapshot.updatedAt, isChinese: l10n.isChinese))")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
            }
            Spacer(minLength: 8)
            Button {
                Task {
                    await viewModel.refreshLiveMarketData(userInitiated: true)
                }
            } label: {
                Text(l10n.syncNowButton)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.bgDeep)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(ObsidianTheme.amber, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isRefreshing)
        }
        .obsidianCard(padding: 13, cornerRadius: 13)
    }

    private var widgetsTipCard: some View {
        infoCard(
            icon: "square.grid.2x2.fill",
            accent: ObsidianTheme.violet,
            title: l10n.widgetsTipTitle,
            bodyText: l10n.widgetsTipBody
        )
    }

    private func infoCard(icon: String, accent: Color, title: String, bodyText: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(accent)
                Text(title)
                    .font(.system(.subheadline, design: .default).weight(.bold))
                    .foregroundStyle(ObsidianTheme.textPrimary)
            }

            Text(bodyText)
                .font(.system(.caption, design: .default))
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(padding: 13, cornerRadius: 13)
    }
}
