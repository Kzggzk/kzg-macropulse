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
                    VStack(spacing: 20) {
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
                                columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), spacing: 14, alignment: .top)],
                                spacing: 14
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
                            LazyVStack(spacing: 14) {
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
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 44)
                    .frame(maxWidth: horizontalSizeClass == .regular ? 1020 : .infinity)
                    .frame(maxWidth: .infinity)
                }
                .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            }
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

    private func nextCatalystHeroCard(event: MacroEvent, now: Date) -> some View {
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
                Text(MacroFormatting.countdownString(to: event.date, now: now, isChinese: l10n.isChinese))
                    .font(.system(size: 35, weight: .light, design: .default))
                    .tracking(-0.8)
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Spacer(minLength: 6)

                Text(formattedEventDateTime(event.date))
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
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

    // MARK: - Filter Pills (WCAG-AAA Solid Champagne Gold Active Pill)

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
        if intensity >= 0.65 { return ObsidianTheme.champagne }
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
    let now: Date
    let isScheduled: Bool
    let l10n: L10n
    let onToggleReminder: () -> Void
    let onTapAsset: (MacroAssetID) -> Void

    @State private var isPrepExpanded: Bool = false

    private var volAccent: Color {
        if event.volatilityIntensity >= 0.85 { return ObsidianTheme.crimson }
        if event.volatilityIntensity >= 0.65 { return ObsidianTheme.champagne }
        return ObsidianTheme.textSecondary
    }

    var body: some View {
        let tierColor = event.tier == .tier1 ? ObsidianTheme.champagne : ObsidianTheme.textSecondary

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

                Text(MacroFormatting.countdownString(to: event.date, now: now, isChinese: l10n.isChinese))
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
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
                Text(MacroFormatting.localizedDateTime(event.date, isChinese: l10n.isChinese))
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: true, vertical: false)

                Text("·")
                    .foregroundStyle(ObsidianTheme.textMuted)

                Text(event.historicalVolTag)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }

            // Volatility Meter + Borderless Editorial Checklist Disclosure
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Text(l10n.volImpactMeterLabel)
                        .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                    VolatilityMeterBars(intensity: event.volatilityIntensity)
                    Text("\(Int((event.volatilityIntensity * 100.0).rounded()))")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(volAccent)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(l10n.volImpactMeterLabel)
                .accessibilityValue("\(Int((event.volatilityIntensity * 100.0).rounded())) / 100")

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
                                                .frame(width: max(geo.size.width * CGFloat(bar.intensity), 6))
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

            // Dot-Separated Interactive Tickers + Single Quiet Champagne Remind Action
            HStack(alignment: .center, spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(Array(event.impactAssets.enumerated()), id: \.element.id) { idx, asset in
                            if idx > 0 {
                                Text("·")
                                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                                    .foregroundStyle(ObsidianTheme.textMuted)
                            }
                            Button {
                                onTapAsset(asset)
                            } label: {
                                Text(asset.shortTicker)
                                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                                    .tracking(0.4)
                                    .foregroundStyle(ObsidianTheme.textSecondary)
                                    .padding(.vertical, 3)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Button(action: onToggleReminder) {
                    HStack(spacing: 4.5) {
                        Image(systemName: isScheduled ? "bell.fill" : "bell")
                            .font(.system(size: 10.5, weight: .semibold))
                        Text(isScheduled ? l10n.reminderSetLabel : l10n.reminderOffLabel)
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    }
                    .foregroundStyle(isScheduled ? ObsidianTheme.champagneInk : ObsidianTheme.champagne)
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, 10.5)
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
        }
        .obsidianCard(
            padding: 16,
            cornerRadius: 20,
            accentBorder: event.tier == .tier1 ? ObsidianTheme.champagneHairline : nil,
            background: ObsidianTheme.milledGraphite
        )
    }
}
