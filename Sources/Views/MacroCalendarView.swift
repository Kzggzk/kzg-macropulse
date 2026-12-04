import SwiftUI

@MainActor
public struct MacroCalendarView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }

    public var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1.0)) { context in
                let now = context.date
                ScrollView {
                    VStack(spacing: 16) {
                        headerRow

                        if let banner = viewModel.notificationBanner {
                            bannerToast(banner)
                        }

                        if let heroEvent = viewModel.nextMajorEvent {
                            nextCatalystHeroCard(event: heroEvent, now: now)
                        }

                        tierFilterRow

                        let events = viewModel.filteredEvents
                        if events.isEmpty {
                            Text(l10n.noUpcomingEventsText)
                                .font(.system(.subheadline, design: .default))
                                .foregroundStyle(ObsidianTheme.textSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 28)
                                .obsidianCard()
                        } else {
                            LazyVStack(spacing: 10) {
                                ForEach(events) { event in
                                    MacroEventRowCard(
                                        event: event,
                                        now: now,
                                        isScheduled: viewModel.scheduledEventIDs.contains(event.id),
                                        l10n: l10n,
                                        onToggleReminder: {
                                            Task {
                                                await viewModel.toggleEventReminder(event)
                                            }
                                        },
                                        onTapAsset: { asset in
                                            viewModel.selectAsset(asset)
                                        }
                                    )
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                    .frame(maxWidth: horizontalSizeClass == .regular ? 980 : .infinity)
                    .frame(maxWidth: .infinity)
                }
                .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: - Header

    private var headerRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(ObsidianTheme.amber)
                        .frame(width: 4, height: 16)
                    Text(l10n.calendarTitle)
                        .font(.system(.headline, design: .monospaced).weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
                Text(l10n.calendarSubtitle)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
            }
            Spacer()
        }
    }

    // MARK: - Notification Status Toast

    private func bannerToast(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "bell.badge.fill")
                .font(.system(size: 13))
                .foregroundStyle(ObsidianTheme.amber)
            Text(text)
                .font(.system(.caption, design: .default).weight(.medium))
                .foregroundStyle(ObsidianTheme.textPrimary)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(ObsidianTheme.bgPanel, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(ObsidianTheme.amberHairline, lineWidth: 0.75)
        )
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    // MARK: - Next Catalyst Hero Countdown

    private func nextCatalystHeroCard(event: MacroEvent, now: Date) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(l10n.nextCatalystLabel)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.amber)
                Spacer()
                Text("\(event.countryCode) · \(event.code)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.bgDeep)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(ObsidianTheme.amber, in: Capsule())
            }

            Text(event.title(isChinese: l10n.isChinese))
                .font(.system(.title3, design: .default).weight(.bold))
                .foregroundStyle(ObsidianTheme.textPrimary)

            HStack(alignment: .firstTextBaseline) {
                Text(MacroFormatting.countdownString(to: event.date, now: now, isChinese: l10n.isChinese))
                    .font(.system(size: 28, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.gold)
                    .monospacedDigit()

                Spacer()

                Text(formattedEventDateTime(event.date))
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
            }

            HStack(spacing: 8) {
                Text("\(l10n.historicalVolLabel): \(event.historicalVolTag)")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.cyan)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(ObsidianTheme.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                Spacer()
            }
        }
        .obsidianCard(padding: 15, cornerRadius: 16, accentBorder: ObsidianTheme.amberHairline)
        .accessibilityIdentifier("calendar_next_catalyst")
    }

    // MARK: - Filter Pills

    private var tierFilterRow: some View {
        HStack(spacing: 8) {
            filterChip(title: l10n.filterAll, selected: viewModel.eventTierFilter == nil, id: "calendar_filter_all") {
                HapticsManager.shared.playSelection()
                withAnimation(.easeInOut(duration: 0.18)) { viewModel.eventTierFilter = nil }
            }
            filterChip(title: l10n.filterTier1, selected: viewModel.eventTierFilter == .tier1, id: "calendar_filter_tier1") {
                HapticsManager.shared.playSelection()
                withAnimation(.easeInOut(duration: 0.18)) { viewModel.eventTierFilter = .tier1 }
            }
            filterChip(title: l10n.filterTier2, selected: viewModel.eventTierFilter == .tier2, id: "calendar_filter_tier2") {
                HapticsManager.shared.playSelection()
                withAnimation(.easeInOut(duration: 0.18)) { viewModel.eventTierFilter = .tier2 }
            }
            Spacer()
        }
    }

    private func filterChip(title: String, selected: Bool, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(selected ? ObsidianTheme.bgDeep : ObsidianTheme.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule(style: .continuous)
                        .fill(selected ? ObsidianTheme.amber : ObsidianTheme.bgElevated)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(selected ? ObsidianTheme.amber : ObsidianTheme.hairline, lineWidth: 0.75)
                        )
                )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private func formattedEventDateTime(_ date: Date) -> String {
        MacroFormatting.localizedDateTime(date, isChinese: l10n.isChinese)
    }
}

private struct MacroEventRowCard: View {
    let event: MacroEvent
    let now: Date
    let isScheduled: Bool
    let l10n: L10n
    let onToggleReminder: () -> Void
    let onTapAsset: (MacroAssetID) -> Void

    var body: some View {
        let tierColor = event.tier == .tier1 ? ObsidianTheme.amber : ObsidianTheme.cyan

        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .center, spacing: 6) {
                Text(event.tier.label(isChinese: l10n.isChinese))
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(tierColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(tierColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 4, style: .continuous))

                Text("\(event.countryCode) · \(event.code)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)

                Text(event.category.label(isChinese: l10n.isChinese))
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)

                Spacer()

                Text(MacroFormatting.countdownString(to: event.date, now: now, isChinese: l10n.isChinese))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.gold)
                    .monospacedDigit()
            }

            Text(event.title(isChinese: l10n.isChinese))
                .font(.system(.subheadline, design: .default).weight(.bold))
                .foregroundStyle(ObsidianTheme.textPrimary)

            Text(event.watchNote(isChinese: l10n.isChinese))
                .font(.system(.caption, design: .default))
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                Text(MacroFormatting.localizedDateTime(event.date, isChinese: l10n.isChinese))
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)

                Text("·")
                    .foregroundStyle(ObsidianTheme.textMuted)

                Text(event.historicalVolTag)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            HStack(alignment: .center, spacing: 6) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(event.impactAssets) { asset in
                            Button {
                                onTapAsset(asset)
                            } label: {
                                Text(asset.shortTicker)
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(ObsidianTheme.textPrimary)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 4)
                                    .background(ObsidianTheme.bgPanel, in: Capsule())
                                    .overlay(Capsule().strokeBorder(ObsidianTheme.hairline, lineWidth: 0.75))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Button(action: onToggleReminder) {
                    HStack(spacing: 4) {
                        Image(systemName: isScheduled ? "bell.fill" : "bell")
                            .font(.system(size: 11, weight: .bold))
                        Text(isScheduled ? l10n.reminderSetLabel : l10n.reminderOffLabel)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                    }
                    .foregroundStyle(isScheduled ? ObsidianTheme.bgDeep : ObsidianTheme.amber)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isScheduled ? ObsidianTheme.amber : ObsidianTheme.amber.opacity(0.14))
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("event_reminder_\(event.id)")
            }
        }
        .obsidianCard(padding: 13, cornerRadius: 14, accentBorder: event.tier == .tier1 ? ObsidianTheme.amberHairline.opacity(0.75) : ObsidianTheme.hairline)
    }
}
