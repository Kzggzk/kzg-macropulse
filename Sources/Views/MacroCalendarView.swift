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
                        } else if horizontalSizeClass == .regular {
                            LazyVGrid(
                                columns: [GridItem(.flexible(), spacing: 12, alignment: .top), GridItem(.flexible(), spacing: 12, alignment: .top)],
                                spacing: 12
                            ) {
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
                    .padding(.bottom, 40)
                    .frame(maxWidth: horizontalSizeClass == .regular ? 1020 : .infinity)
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
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(ObsidianTheme.amber)
                        .frame(width: 5.5, height: 5.5)
                        .shadow(color: ObsidianTheme.amber.opacity(0.9), radius: 3)
                    Text(l10n.nextCatalystLabel)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(ObsidianTheme.amber)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 6)
                Text("\(event.countryCode) · \(event.code)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.bgDeep)
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        LinearGradient(
                            colors: [ObsidianTheme.gold, ObsidianTheme.amber],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Capsule(style: .continuous)
                    )
            }

            Text(event.title(isChinese: l10n.isChinese))
                .font(.system(.title3, design: .default).weight(.bold))
                .foregroundStyle(ObsidianTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(MacroFormatting.countdownString(to: event.date, now: now, isChinese: l10n.isChinese))
                    .font(.system(size: 27, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.gold)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Spacer(minLength: 8)

                Text(formattedEventDateTime(event.date))
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(ObsidianTheme.bgPanel.opacity(0.9), in: Capsule(style: .continuous))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.65)
                    )
            }

            HStack(spacing: 8) {
                Text("\(l10n.historicalVolLabel): \(event.historicalVolTag)")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.cyan)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(ObsidianTheme.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(ObsidianTheme.cyan.opacity(0.28), lineWidth: 0.65)
                    )
                Spacer(minLength: 4)
                VolatilityMeterBars(intensity: event.volatilityIntensity)
            }
        }
        .obsidianCard(padding: 15, cornerRadius: 16, accentBorder: ObsidianTheme.amber.opacity(0.48))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    RadialGradient(
                        colors: [ObsidianTheme.amber.opacity(0.15), Color.clear],
                        center: .topTrailing,
                        startRadius: 8,
                        endRadius: 230
                    )
                )
                .allowsHitTesting(false)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("calendar_next_catalyst")
    }

    // MARK: - Filter Pills

    private var tierFilterRow: some View {
        HStack(spacing: 8) {
            filterChip(title: l10n.filterAll, selected: viewModel.eventTierFilter == nil, id: "calendar_filter_all") {
                HapticsManager.shared.playSelection()
                viewModel.eventTierFilter = nil
            }
            filterChip(title: l10n.filterTier1, selected: viewModel.eventTierFilter == .tier1, id: "calendar_filter_tier1") {
                HapticsManager.shared.playSelection()
                viewModel.eventTierFilter = .tier1
            }
            filterChip(title: l10n.filterTier2, selected: viewModel.eventTierFilter == .tier2, id: "calendar_filter_tier2") {
                HapticsManager.shared.playSelection()
                viewModel.eventTierFilter = .tier2
            }
            Spacer()
        }
    }

    private func filterChip(title: String, selected: Bool, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11.5, weight: selected ? .heavy : .bold, design: .monospaced))
                .foregroundStyle(selected ? ObsidianTheme.bg0 : ObsidianTheme.textPrimary)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 13)
                .padding(.vertical, 7.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(selected ? ObsidianTheme.gold : ObsidianTheme.bg2)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(selected ? ObsidianTheme.gold : ObsidianTheme.hairlineStrong, lineWidth: selected ? 1.0 : 0.85)
                        )
                )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private func formattedEventDateTime(_ date: Date) -> String {
        MacroFormatting.localizedDateTime(date, isChinese: l10n.isChinese)
    }
}

private struct VolatilityMeterBars: View {
    let intensity: Double

    private var activeCount: Int {
        max(1, min(5, Int((intensity * 5.0).rounded())))
    }

    private var barColor: Color {
        if intensity >= 0.85 { return ObsidianTheme.crimson }
        if intensity >= 0.65 { return ObsidianTheme.amber }
        return ObsidianTheme.cyan
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 2.5) {
            ForEach(0..<5, id: \.self) { index in
                let isLit = index < activeCount
                let barHeight = CGFloat(6 + index * 2)
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(isLit ? barColor : ObsidianTheme.bgHighlight)
                    .frame(width: 4, height: barHeight)
            }
        }
    }
}

@MainActor
private struct MacroEventRowCard: View {
    let event: MacroEvent
    let now: Date
    let isScheduled: Bool
    let l10n: L10n
    let onToggleReminder: () -> Void
    let onTapAsset: (MacroAssetID) -> Void

    @State private var isPrepExpanded: Bool = false

    private var volAccent: Color {
        if event.volatilityIntensity >= 0.85 { return ObsidianTheme.crimson }
        if event.volatilityIntensity >= 0.65 { return ObsidianTheme.amber }
        return ObsidianTheme.cyan
    }

    var body: some View {
        let tierColor = event.tier == .tier1 ? ObsidianTheme.amber : ObsidianTheme.cyan

        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .center, spacing: 6) {
                Text(event.tier.label(isChinese: l10n.isChinese))
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(tierColor)
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(tierColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 4, style: .continuous))

                Text("\(event.countryCode) · \(event.code)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .fixedSize()

                Text(event.category.label(isChinese: l10n.isChinese))
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 4)

                Text(MacroFormatting.countdownString(to: event.date, now: now, isChinese: l10n.isChinese))
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.gold)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: true, vertical: false)
            }

            Text(event.title(isChinese: l10n.isChinese))
                .font(.system(.subheadline, design: .default).weight(.bold))
                .foregroundStyle(ObsidianTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text(event.watchNote(isChinese: l10n.isChinese))
                .font(.system(.caption, design: .default))
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                Text(MacroFormatting.localizedDateTime(event.date, isChinese: l10n.isChinese))
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: true, vertical: false)

                Text("·")
                    .foregroundStyle(ObsidianTheme.textMuted)

                Text(event.historicalVolTag)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }

            // Visual Volatility Impact Meter + "What to Watch" Expand Toggle
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Text(l10n.volImpactMeterLabel)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                    VolatilityMeterBars(intensity: event.volatilityIntensity)
                    Text("\(Int((event.volatilityIntensity * 100.0).rounded()))")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(volAccent)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(l10n.volImpactMeterLabel)
                .accessibilityValue("\(Int((event.volatilityIntensity * 100.0).rounded())) / 100")

                Spacer(minLength: 4)

                Button {
                    HapticsManager.shared.playSelection()
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.85)) {
                        isPrepExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "checklist")
                            .font(.system(size: 9.5, weight: .bold))
                        Text(isPrepExpanded ? l10n.whatToWatchCollapse : l10n.whatToWatchExpand)
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .lineLimit(1)
                        Image(systemName: isPrepExpanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 8.5, weight: .bold))
                    }
                    .foregroundStyle(ObsidianTheme.gold)
                    .padding(.horizontal, 8.5)
                    .padding(.vertical, 4.5)
                    .background(ObsidianTheme.gold.opacity(0.12), in: Capsule(style: .continuous))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.gold.opacity(0.36), lineWidth: 0.7)
                    )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityHint(l10n.a11yToggleChecklistHint)
                .accessibilityIdentifier("event_brief_toggle_\(event.id)")
            }

            // Expandable Institutional 3-Bullet Prep Brief + Asset Volatility Comparison Bars
            if isPrepExpanded {
                VStack(alignment: .leading, spacing: 9) {
                    Text(l10n.prepBriefHeader)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(ObsidianTheme.gold)

                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(event.prepBullets(isChinese: l10n.isChinese).enumerated()), id: \.offset) { idx, bullet in
                            HStack(alignment: .top, spacing: 7) {
                                Text("0\(idx + 1)")
                                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
                                    .foregroundStyle(ObsidianTheme.amber)
                                    .padding(.top, 1.5)
                                Text(bullet)
                                    .font(.system(size: 11.5))
                                    .lineSpacing(1.8)
                                    .foregroundStyle(ObsidianTheme.textPrimary.opacity(0.92))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    if !event.assetVolBenchmarks.isEmpty {
                        Divider().overlay(ObsidianTheme.hairline)

                        VStack(spacing: 5) {
                            ForEach(event.assetVolBenchmarks) { bar in
                                HStack(spacing: 8) {
                                    Text(bar.asset.shortTicker)
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(ObsidianTheme.textSecondary)
                                        .frame(width: 44, alignment: .leading)

                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule(style: .continuous)
                                                .fill(ObsidianTheme.bgDeep)
                                            Capsule(style: .continuous)
                                                .fill(
                                                    LinearGradient(
                                                        colors: [ObsidianTheme.amber.opacity(0.75), volAccent],
                                                        startPoint: .leading,
                                                        endPoint: .trailing
                                                    )
                                                )
                                                .frame(width: max(geo.size.width * CGFloat(bar.intensity), 8))
                                        }
                                    }
                                    .frame(height: 5.5)

                                    Text(bar.moveLabel)
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(ObsidianTheme.textPrimary)
                                        .frame(width: 54, alignment: .trailing)
                                }
                            }
                        }
                    }
                }
                .padding(11)
                .background(ObsidianTheme.bgPanel.opacity(0.92), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(ObsidianTheme.amberHairline.opacity(0.65), lineWidth: 0.7)
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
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
                    .lineLimit(1)
                    .fixedSize()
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
        .obsidianCard(padding: 13, cornerRadius: 14, accentBorder: event.tier == .tier1 ? ObsidianTheme.amberHairline.opacity(0.85) : nil)
    }
}
