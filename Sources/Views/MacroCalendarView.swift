import SwiftUI

@MainActor
public struct MacroCalendarView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var isRecentExpanded: Bool = false

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }
    private var isChinese: Bool { l10n.isChinese }

    private func t(_ en: String, _ zh: String) -> String {
        isChinese ? zh : en
    }

    public var body: some View {
        let activeTimezone = viewModel.calendarTimezone

        return NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    headerRow

                    if let banner = viewModel.notificationBanner {
                        bannerToast(banner)
                    }

                    if let heroEvent = viewModel.nextMajorEvent {
                        nextCatalystHeroCard(event: heroEvent)
                    }

                    VStack(alignment: .leading, spacing: 9) {
                        tierFilterRow
                        categoryFilterStrip
                        timezoneFilterStrip
                    }

                    let recent = viewModel.recentEvents
                    if !recent.isEmpty {
                        recentReleasesSection(events: recent)
                    }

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
                            columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), spacing: 14, alignment: .top)],
                            spacing: 14
                        ) {
                            ForEach(events) { event in
                                MacroEventRowCard(
                                    event: event,
                                    timezone: activeTimezone,
                                    isScheduled: viewModel.scheduledEventIDs.contains(event.id),
                                    l10n: l10n,
                                    onToggleReminder: {
                                        Task {
                                            await viewModel.toggleEventReminder(event)
                                        }
                                    },
                                    onSimulateShock: {
                                        viewModel.applyCatalystShock(event)
                                    },
                                    onTapAsset: { asset in
                                        viewModel.selectAsset(asset)
                                    }
                                )
                            }
                        }
                    } else {
                        LazyVStack(spacing: 14) {
                            ForEach(events) { event in
                                MacroEventRowCard(
                                    event: event,
                                    timezone: activeTimezone,
                                    isScheduled: viewModel.scheduledEventIDs.contains(event.id),
                                    l10n: l10n,
                                    onToggleReminder: {
                                        Task {
                                            await viewModel.toggleEventReminder(event)
                                        }
                                    },
                                    onSimulateShock: {
                                        viewModel.applyCatalystShock(event)
                                    },
                                    onTapAsset: { asset in
                                        viewModel.selectAsset(asset)
                                    }
                                )
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 44)
                .frame(maxWidth: horizontalSizeClass == .regular ? 1020 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: - Minimal Institutional Header

    private var headerRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(l10n.calendarTitle)
                    .font(.system(size: 23, weight: .semibold, design: .default))
                    .tracking(-0.45)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                Text(l10n.calendarSubtitle)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(0.6)
                    .foregroundStyle(ObsidianTheme.textMuted)
            }
            Spacer()
        }
    }

    // MARK: - Notification Status Toast

    private func bannerToast(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "bell.badge")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ObsidianTheme.champagne)
            Text(text)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(ObsidianTheme.textPrimary)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(ObsidianTheme.anodizedSlate, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
        )
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    // MARK: - Sculptural Next Catalyst Hero Countdown

    private func nextCatalystHeroCard(event: MacroEvent) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 5.5) {
                    Circle()
                        .fill(ObsidianTheme.champagne)
                        .frame(width: 5, height: 5)
                    Text(l10n.nextCatalystLabel)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }

                Spacer(minLength: 8)

                Text(event.eyebrowTag)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(0.6)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .fixedSize()
            }

            Text(event.title(isChinese: l10n.isChinese))
                .font(.system(size: 21, weight: .semibold, design: .default))
                .tracking(-0.35)
                .foregroundStyle(ObsidianTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .lastTextBaseline, spacing: 10) {
                LiveCountdownText(
                    targetDate: event.date,
                    isChinese: l10n.isChinese,
                    font: .system(size: 35, weight: .light, design: .default),
                    tracking: -0.8,
                    minimumScaleFactor: 0.68
                )

                Spacer(minLength: 6)

                Text(formattedEventDateTime(event))
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .fixedSize(horizontal: true, vertical: false)
            }

            HairlineDivider()

            HStack(spacing: 8) {
                Text("\(l10n.historicalVolLabel) · \(event.historicalVolTag)")
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                Spacer(minLength: 6)
                VolatilityMeterBars(intensity: event.volatilityIntensity)
            }

            HairlineDivider()

            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.shockProfile.scenarioTitle(isChinese: l10n.isChinese))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.88)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(event.shockProfile.shocks.compactSummary)
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(2)
                        .minimumScaleFactor(0.78)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 6)

                Button {
                    viewModel.applyCatalystShock(event)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "waveform.path.ecg")
                            .font(.system(size: 10.5, weight: .semibold))
                        Text(l10n.simulateHeroCatalystButton)
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    }
                    .foregroundStyle(ObsidianTheme.champagneInk)
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7.5)
                    .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityHint(l10n.a11ySimulateCatalystHint)
                .accessibilityIdentifier("calendar_hero_simulate_button")
            }
        }
        .obsidianCard(
            padding: 18,
            cornerRadius: 24,
            accentBorder: ObsidianTheme.champagne.opacity(0.42),
            background: ObsidianTheme.milledGraphite
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    RadialGradient(
                        colors: [ObsidianTheme.champagne.opacity(0.08), Color.clear],
                        center: .topTrailing,
                        startRadius: 8,
                        endRadius: 220
                    )
                )
                .allowsHitTesting(false)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("calendar_next_catalyst")
    }

    // MARK: - Filter Pills (WCAG-AAA Solid Champagne Gold Active Pill + Sector Strip)

    private var tierFilterRow: some View {
        HStack(spacing: 8) {
            filterChip(title: l10n.filterAll, selected: viewModel.eventTierFilter == nil, id: "calendar_filter_all") {
                HapticsManager.shared.playSelection()
                withAnimation(ObsidianTheme.horologySpring) {
                    viewModel.eventTierFilter = nil
                }
            }
            filterChip(title: l10n.filterTier1, selected: viewModel.eventTierFilter == .tier1, id: "calendar_filter_tier1") {
                HapticsManager.shared.playSelection()
                withAnimation(ObsidianTheme.horologySpring) {
                    viewModel.eventTierFilter = .tier1
                }
            }
            filterChip(title: l10n.filterTier2, selected: viewModel.eventTierFilter == .tier2, id: "calendar_filter_tier2") {
                HapticsManager.shared.playSelection()
                withAnimation(ObsidianTheme.horologySpring) {
                    viewModel.eventTierFilter = .tier2
                }
            }
            Spacer()
        }
        .transaction {
            $0.animation = nil
            $0.disablesAnimations = true
        }
    }

    private var categoryFilterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                categoryChip(
                    title: l10n.categoryAllFilter,
                    selected: viewModel.eventCategoryFilter == nil,
                    id: "calendar_cat_all"
                ) {
                    HapticsManager.shared.playSelection()
                    withAnimation(ObsidianTheme.horologySpring) {
                        viewModel.eventCategoryFilter = nil
                    }
                }

                ForEach(EventCategory.allCases) { category in
                    categoryChip(
                        title: category.label(isChinese: l10n.isChinese),
                        selected: viewModel.eventCategoryFilter == category,
                        id: "calendar_cat_\(category.rawValue)"
                    ) {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.eventCategoryFilter = (viewModel.eventCategoryFilter == category) ? nil : category
                        }
                    }
                }
            }
            .padding(.vertical, 1)
        }
        .scrollClipDisabled(horizontalSizeClass != .regular)
    }

    private var timezoneFilterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "globe")
                        .font(.system(size: 10, weight: .semibold))
                    Text(t("TZ", "时区"))
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .tracking(0.55)
                }
                .foregroundStyle(ObsidianTheme.textMuted)
                .fixedSize()
                .padding(.trailing, 2)

                HStack(spacing: 2) {
                    ForEach(CalendarTimezone.allCases) { tz in
                        let isSelected = viewModel.calendarTimezone == tz
                        Button {
                            guard viewModel.calendarTimezone != tz else { return }
                            HapticsManager.shared.playSelection()
                            withAnimation(ObsidianTheme.horologySpring) {
                                viewModel.calendarTimezone = tz
                            }
                        } label: {
                            Text(tz.shortTag(isChinese: isChinese))
                                .font(.system(size: 9.8, weight: isSelected ? .bold : .medium, design: .monospaced))
                                .tracking(0.3)
                                .foregroundStyle(isSelected ? ObsidianTheme.champagne : ObsidianTheme.textSecondary)
                                .lineLimit(1)
                                .fixedSize()
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(isSelected ? ObsidianTheme.milledGraphite : Color.clear)
                                )
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(isSelected ? ObsidianTheme.champagneHairline : Color.clear, lineWidth: 0.65)
                                )
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                        .accessibilityLabel("\(t("Timezone", "时区")): \(tz.shortTag(isChinese: isChinese))")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier("calendar_tz_\(tz.rawValue)")
                    }
                }
                .padding(2.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.anodizedSlate)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                )
            }
            .padding(.vertical, 1)
        }
        .scrollClipDisabled(horizontalSizeClass != .regular)
    }

    private func categoryChip(title: String, selected: Bool, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: selected ? .bold : .medium, design: .monospaced))
                .tracking(0.35)
                .foregroundStyle(selected ? ObsidianTheme.champagne : ObsidianTheme.textSecondary)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(
                    Capsule(style: .continuous)
                        .fill(selected ? ObsidianTheme.champagne.opacity(0.14) : ObsidianTheme.milledGraphite)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(selected ? ObsidianTheme.champagne.opacity(0.75) : ObsidianTheme.hairline, lineWidth: selected ? 0.75 : 0.5)
                        )
                )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private func filterChip(title: String, selected: Bool, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11.5, weight: selected ? .bold : .semibold, design: .monospaced))
                .foregroundStyle(selected ? ObsidianTheme.bg0 : ObsidianTheme.textSecondary)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 14)
                .padding(.vertical, 7.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(selected ? ObsidianTheme.gold : ObsidianTheme.bg2)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(selected ? ObsidianTheme.gold : ObsidianTheme.hairline, lineWidth: selected ? 0.8 : 0.5)
                        )
                )
                .transaction {
                    $0.animation = nil
                    $0.disablesAnimations = true
                }
        }
        .buttonStyle(NoDimPillButtonStyle())
        .transaction {
            $0.animation = nil
            $0.disablesAnimations = true
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    // MARK: - Collapsible Recent Releases (7D / 168h) Post-Event Review Strip

    private func recentReleasesSection(events: [MacroEvent]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                HapticsManager.shared.playSelection()
                withAnimation(ObsidianTheme.horologySpring) {
                    isRecentExpanded.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)

                    Text(l10n.calendarRecentWindow7D)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .tracking(0.85)
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    Text("\(events.count)")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.champagneInk)
                        .contentTransition(.numericText())
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 2)
                        .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
                        .fixedSize()

                    Spacer(minLength: 6)

                    Image(systemName: isRecentExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(NoDimPillButtonStyle())
            .accessibilityHint(l10n.a11yRecentReleasesHint)
            .accessibilityIdentifier("calendar_recent_toggle")

            if isRecentExpanded {
                HairlineDivider()

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(events.enumerated()), id: \.element.id) { idx, event in
                        if idx > 0 {
                            HairlineDivider()
                        }
                        recentEventRow(event: event)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .obsidianCard(
            padding: 15,
            cornerRadius: 18,
            accentBorder: isRecentExpanded ? ObsidianTheme.champagneHairline : nil,
            background: ObsidianTheme.milledGraphite
        )
    }

    private func recentEventRow(event: MacroEvent) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(l10n.recentReleasesBadge)
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .tracking(0.5)
                    .foregroundStyle(ObsidianTheme.emerald)
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 2)
                    .background(ObsidianTheme.emerald.opacity(0.12), in: Capsule(style: .continuous))
                    .fixedSize()

                Text(event.eyebrowTag)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .fixedSize()

                Spacer(minLength: 4)

                LiveRelativeAgeText(date: event.date, isChinese: l10n.isChinese)
            }

            Text(event.title(isChinese: l10n.isChinese))
                .font(.system(size: 14.5, weight: .semibold, design: .default))
                .tracking(-0.15)
                .foregroundStyle(ObsidianTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text(event.watchNote(isChinese: l10n.isChinese))
                .font(.system(size: 12, weight: .regular))
                .lineSpacing(2.2)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .center, spacing: 6) {
                Text("\(formattedEventDateTime(event)) · \(event.historicalVolTag)")
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Spacer(minLength: 6)

                Button {
                    viewModel.applyCatalystShock(event)
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: "waveform.path.ecg")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(l10n.simulateCatalystButton)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                    }
                    .foregroundStyle(ObsidianTheme.champagneInk)
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, 9.5)
                    .padding(.vertical, 5.5)
                    .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityHint(l10n.a11ySimulateCatalystHint)
                .accessibilityIdentifier("event_simulate_\(event.id)")
            }
        }
    }

    private func formattedEventDateTime(_ event: MacroEvent) -> String {
        event.formattedDateTime(in: viewModel.calendarTimezone, isChinese: isChinese)
    }
}

private struct VolatilityMeterBars: View {
    let intensity: Double

    private var safeIntensity: Double {
        intensity.isFinite ? intensity : 0.0
    }

    private var activeCount: Int {
        MacroFormatting.safeInt(safeIntensity * 5.0, min: 1, max: 5, fallback: 1)
    }

    private var barColor: Color {
        if safeIntensity >= 0.85 { return ObsidianTheme.crimson }
        if safeIntensity >= 0.65 { return ObsidianTheme.champagne }
        return ObsidianTheme.textSecondary
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 2.5) {
            ForEach(0..<5, id: \.self) { index in
                let isLit = index < activeCount
                let barHeight = CGFloat(5 + index * 2)
                RoundedRectangle(cornerRadius: 1, style: .continuous)
                    .fill(isLit ? barColor : ObsidianTheme.brushedTitanium)
                    .frame(width: 3, height: barHeight)
            }
        }
    }
}

// MARK: - Editorial Decluttered Catalyst Card (Zero 4-Ticker Pill Box Soup)

@MainActor
private struct MacroEventRowCard: View {
    let event: MacroEvent
    let timezone: CalendarTimezone
    let isScheduled: Bool
    let l10n: L10n
    let onToggleReminder: () -> Void
    let onSimulateShock: () -> Void
    let onTapAsset: (MacroAssetID) -> Void

    @State private var isPrepExpanded: Bool = false

    private var safeVolatilityIntensity: Double {
        event.volatilityIntensity.isFinite ? event.volatilityIntensity : 0.0
    }

    private var volAccent: Color {
        if safeVolatilityIntensity >= 0.85 { return ObsidianTheme.crimson }
        if safeVolatilityIntensity >= 0.65 { return ObsidianTheme.champagne }
        return ObsidianTheme.textSecondary
    }

    var body: some View {
        let tierColor = event.tier == .tier1 ? ObsidianTheme.champagne : ObsidianTheme.textSecondary
        let volScore = MacroFormatting.safeInt(safeVolatilityIntensity * 100.0, min: 0, max: 100)

        VStack(alignment: .leading, spacing: 11) {
            // Top Editorial Metadata Strip (Zero Competing Pills)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(event.tier.label(isChinese: l10n.isChinese))
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(0.6)
                    .foregroundStyle(tierColor)
                    .lineLimit(1)
                    .fixedSize()

                Text("·")
                    .foregroundStyle(ObsidianTheme.textMuted)

                Text(event.eyebrowTag)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .fixedSize()

                Text("·")
                    .foregroundStyle(ObsidianTheme.textMuted)

                Text(event.category.label(isChinese: l10n.isChinese))
                    .font(.system(size: 9, weight: .regular, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 4)

                LiveCountdownText(
                    targetDate: event.date,
                    isChinese: l10n.isChinese,
                    font: .system(size: 11, weight: .semibold, design: .monospaced),
                    tracking: 0,
                    minimumScaleFactor: 0.82,
                    intervalSeconds: 60.0
                )
                .fixedSize(horizontal: true, vertical: false)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(event.title(isChinese: l10n.isChinese))
                    .font(.system(size: 16, weight: .semibold, design: .default))
                    .tracking(-0.2)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(event.watchNote(isChinese: l10n.isChinese))
                    .font(.system(size: 12.5, weight: .regular))
                    .lineSpacing(2.5)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 6) {
                Text(event.formattedDateTime(in: timezone, isChinese: l10n.isChinese))
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .fixedSize(horizontal: true, vertical: false)

                Text("·")
                    .foregroundStyle(ObsidianTheme.textMuted)

                Text(event.historicalVolTag)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)
            }

            // Volatility Meter + Borderless Editorial Checklist Disclosure
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Text(l10n.volImpactMeterLabel)
                        .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                    VolatilityMeterBars(intensity: safeVolatilityIntensity)
                    Text("\(volScore)")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(volAccent)
                        .contentTransition(.numericText())
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(l10n.volImpactMeterLabel)
                .accessibilityValue("\(volScore) / 100")

                Spacer(minLength: 4)

                Button {
                    HapticsManager.shared.playSelection()
                    withAnimation(ObsidianTheme.horologySpring) {
                        isPrepExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(isPrepExpanded ? l10n.whatToWatchCollapse : l10n.whatToWatchExpand)
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .lineLimit(1)
                        Image(systemName: isPrepExpanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 8.5, weight: .semibold))
                    }
                    .foregroundStyle(ObsidianTheme.champagne)
                    .padding(.vertical, 3)
                    .contentShape(Rectangle())
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityHint(l10n.a11yToggleChecklistHint)
                .accessibilityIdentifier("event_brief_toggle_\(event.id)")
            }

            // Hairline-Separated Institutional Prep Checklist (Zero Nested Box)
            if isPrepExpanded {
                VStack(alignment: .leading, spacing: 10) {
                    HairlineDivider()

                    Text(l10n.prepBriefHeader)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(0.9)
                        .foregroundStyle(ObsidianTheme.champagne)

                    VStack(alignment: .leading, spacing: 7) {
                        ForEach(Array(event.prepBullets(isChinese: l10n.isChinese).enumerated()), id: \.offset) { idx, bullet in
                            HStack(alignment: .top, spacing: 8) {
                                Text("0\(idx + 1)")
                                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(ObsidianTheme.champagne)
                                    .padding(.top, 2)
                                Text(bullet)
                                    .font(.system(size: 12, weight: .regular))
                                    .lineSpacing(2.5)
                                    .foregroundStyle(ObsidianTheme.textPrimary.opacity(0.90))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    if !event.assetVolBenchmarks.isEmpty {
                        HairlineDivider()

                        VStack(spacing: 6) {
                            ForEach(event.assetVolBenchmarks) { bar in
                                let safeBarIntensity = bar.intensity.isFinite ? min(max(bar.intensity, 0.0), 1.0) : 0.0
                                HStack(spacing: 8) {
                                    Text(bar.asset.shortTicker)
                                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(ObsidianTheme.textSecondary)
                                        .frame(width: 44, alignment: .leading)

                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule(style: .continuous)
                                                .fill(ObsidianTheme.anodizedSlate)
                                            Capsule(style: .continuous)
                                                .fill(
                                                    LinearGradient(
                                                        colors: [ObsidianTheme.champagneSoft, volAccent],
                                                        startPoint: .leading,
                                                        endPoint: .trailing
                                                    )
                                                )
                                                .frame(width: max(geo.size.width * CGFloat(safeBarIntensity), 6))
                                        }
                                    }
                                    .frame(height: 3)

                                    Text(bar.moveLabel)
                                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                        .monospacedDigit()
                                        .foregroundStyle(ObsidianTheme.textPrimary)
                                        .frame(width: 54, alignment: .trailing)
                                }
                            }
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            HairlineDivider()

            // Dot-Separated Interactive Tickers + Compact Simulate & Remind Actions
            HStack(alignment: .center, spacing: 6) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(Array(event.impactAssets.enumerated()), id: \.element.id) { idx, asset in
                            if idx > 0 {
                                Text("·")
                                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                                    .foregroundStyle(ObsidianTheme.textMuted)
                            }
                            Button {
                                onTapAsset(asset)
                            } label: {
                                Text(asset.shortTicker)
                                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                                    .tracking(0.35)
                                    .foregroundStyle(ObsidianTheme.textSecondary)
                                    .padding(.vertical, 3)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.trailing, 14)
                }
                .mask {
                    HStack(spacing: 0) {
                        Color.white
                        LinearGradient(
                            colors: [Color.white, Color.white.opacity(0)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: 14)
                    }
                }

                HStack(spacing: 6) {
                    Button(action: onSimulateShock) {
                        HStack(spacing: 3.5) {
                            Image(systemName: "waveform.path.ecg")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text(l10n.simulateCatalystButton)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                        }
                        .foregroundStyle(ObsidianTheme.champagneInk)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5.5)
                        .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityHint(l10n.a11ySimulateCatalystHint)
                    .accessibilityIdentifier("event_simulate_\(event.id)")

                    Button(action: onToggleReminder) {
                        HStack(spacing: 4) {
                            Image(systemName: isScheduled ? "bell.fill" : "bell")
                                .font(.system(size: 10, weight: .semibold))
                            Text(isScheduled ? l10n.reminderSetLabel : l10n.reminderOffLabel)
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        }
                        .foregroundStyle(isScheduled ? ObsidianTheme.champagneInk : ObsidianTheme.champagne)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isScheduled ? ObsidianTheme.champagne : ObsidianTheme.champagne.opacity(0.10))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(ObsidianTheme.champagne.opacity(isScheduled ? 0.0 : 0.30), lineWidth: 0.5)
                                )
                        )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityIdentifier("event_reminder_\(event.id)")
                }
                .fixedSize(horizontal: true, vertical: false)
            }
        }
        .obsidianCard(
            padding: 16,
            cornerRadius: 20,
            accentBorder: event.tier == .tier1 ? ObsidianTheme.champagneHairline : nil,
            background: ObsidianTheme.milledGraphite
        )
    }
}

private struct LiveCountdownText: View {
    let targetDate: Date
    let isChinese: Bool
    let font: Font
    let tracking: CGFloat
    let minimumScaleFactor: CGFloat
    var intervalSeconds: TimeInterval = 1.0

    var body: some View {
        TimelineView(.periodic(from: Date(timeIntervalSinceReferenceDate: 0), by: intervalSeconds)) { context in
            Text(MacroFormatting.countdownString(to: targetDate, now: context.date, isChinese: isChinese))
                .font(font)
                .tracking(tracking)
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.champagne)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(minimumScaleFactor)
        }
    }
}

private struct LiveRelativeAgeText: View {
    let date: Date
    let isChinese: Bool

    var body: some View {
        TimelineView(.periodic(from: Date(timeIntervalSinceReferenceDate: 0), by: 60.0)) { context in
            Text(MacroFormatting.relativeAge(from: date, now: context.date, isChinese: isChinese))
                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
        }
    }
}
