import Charts
import SwiftUI

@MainActor
public struct RadarView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }
    private var assessment: RegimeAssessment { viewModel.assessment }
    private var regimeColor: Color { ObsidianTheme.regimeColor(assessment.regime) }

    private var gridColumns: [GridItem] {
        let count = horizontalSizeClass == .regular ? 4 : 2
        return Array(repeating: GridItem(.flexible(), spacing: 12), count: count)
    }

    private var heatmapColumns: [GridItem] {
        let count = horizontalSizeClass == .regular ? 5 : 2
        return Array(repeating: GridItem(.flexible(), spacing: 10), count: count)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    terminalHeader
                    regimeCompassCard
                    triadMetricsRow
                    divergencesSection
                    assetPulseGridSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 44)
                .frame(maxWidth: horizontalSizeClass == .regular ? 1040 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .refreshable {
                await viewModel.refreshLiveMarketData(userInitiated: true)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: - Minimal Institutional Masthead

    private var terminalHeader: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(l10n.appBrandName)
                    .font(.system(size: 23, weight: .semibold, design: .default))
                    .tracking(-0.45)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                Text(l10n.appBrandSubtitle)
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .tracking(0.45)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            .layoutPriority(0)

            Spacer(minLength: 6)

            HStack(spacing: 8) {
                freshnessPill
                Button {
                    Task {
                        await viewModel.refreshLiveMarketData(userInitiated: true)
                    }
                } label: {
                    Group {
                        if viewModel.isRefreshing {
                            ProgressView()
                                .controlSize(.small)
                                .tint(ObsidianTheme.champagne)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(ObsidianTheme.champagne)
                        }
                    }
                    .frame(width: 34, height: 34)
                    .background(
                        Circle()
                            .fill(ObsidianTheme.milledGraphite)
                            .overlay(Circle().strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5))
                    )
                }
                .disabled(viewModel.isRefreshing)
                .accessibilityLabel(l10n.refreshAccessibility)
                .accessibilityIdentifier("radar_refresh_button")
            }
            .fixedSize(horizontal: true, vertical: false)
            .layoutPriority(1)
        }
    }

    private var freshnessPill: some View {
        let freshness = viewModel.snapshot.freshness
        let dotColor: Color = {
            switch freshness {
            case .live: return ObsidianTheme.emerald
            case .partialLive: return ObsidianTheme.champagne
            case .cached, .baseline: return ObsidianTheme.textSecondary
            }
        }()

        return HStack(spacing: 6) {
            Circle()
                .fill(dotColor)
                .frame(width: 5.5, height: 5.5)
            VStack(alignment: .trailing, spacing: 1) {
                Text(l10n.freshnessLabel(freshness))
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(0.4)
                    .foregroundStyle(freshness.isLiveAny ? dotColor : ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                Text(MacroFormatting.relativeAge(from: viewModel.snapshot.updatedAt, isChinese: l10n.isChinese))
                    .font(.system(size: 9, weight: .regular, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule(style: .continuous)
                .fill(ObsidianTheme.milledGraphite)
                .overlay(Capsule(style: .continuous).strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5))
        )
        .fixedSize(horizontal: true, vertical: false)
        .transaction { $0.animation = nil }
        .accessibilityIdentifier("radar_freshness_pill")
    }

    // MARK: - Unified Hero Regime Compass (Zero Box-in-Box Soup)

    private var trajectorySummaryTag: String {
        guard let start = assessment.trajectory.first, let end = assessment.trajectory.last else {
            return l10n.trajectoryTrailBadge
        }
        let startCode = String(start.regime.code.prefix(2))
        let endCode = String(end.regime.code.prefix(2))
        let prefix = l10n.isChinese ? "30日" : "30D"
        if startCode != endCode {
            return "\(prefix) · \(startCode)→\(endCode)"
        }
        return l10n.trajectoryTrailBadge
    }

    private var regimeCodePill: some View {
        HStack(spacing: 4.5) {
            Circle()
                .fill(regimeColor)
                .frame(width: 5, height: 5)
            Text(assessment.regime.code)
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .tracking(0.45)
                .foregroundStyle(regimeColor)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 8)
        .padding(.vertical, 3.5)
        .background(regimeColor.opacity(0.10), in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(regimeColor.opacity(0.24), lineWidth: 0.5)
        )
    }

    private var trajectoryTrailPill: some View {
        HStack(spacing: 3.5) {
            Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                .font(.system(size: 8.5, weight: .semibold))
                .foregroundStyle(ObsidianTheme.champagne)
            Text(trajectorySummaryTag)
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .tracking(0.3)
                .foregroundStyle(ObsidianTheme.champagne)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 7.5)
        .padding(.vertical, 3.5)
        .background(ObsidianTheme.champagne.opacity(0.08), in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(ObsidianTheme.champagne.opacity(0.22), lineWidth: 0.5)
        )
    }

    private var compassAccessibilityValue: String {
        let liq = Int(assessment.liquidityScore.rounded())
        let grw = Int(assessment.growthScore.rounded())
        let str = Int(assessment.stressScore.rounded())
        let conf = Int(assessment.confidence.rounded())
        if l10n.isChinese {
            return "\(l10n.regimeTitle(assessment.regime))，置信度 \(conf)%，流动性 \(liq)，增长 \(grw)，压力 \(str)，\(trajectorySummaryTag)"
        }
        return "\(l10n.regimeTitle(assessment.regime)), confidence \(conf)%, liquidity \(liq), growth \(grw), stress \(str), \(trajectorySummaryTag)"
    }

    private var regimeCompassCard: some View {
        let confidenceFrac = min(max(assessment.confidence / 100.0, 0.1), 1.0)

        return VStack(alignment: .leading, spacing: 16) {
            // Hero Header Row
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(l10n.regimeCompassTitle)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .tracking(1.1)
                        .foregroundStyle(ObsidianTheme.textMuted)

                    Text(l10n.regimeTitle(assessment.regime))
                        .font(.system(size: 23, weight: .semibold, design: .default))
                        .tracking(-0.4)
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)

                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 6) {
                            regimeCodePill
                            trajectoryTrailPill
                        }
                        VStack(alignment: .leading, spacing: 5) {
                            regimeCodePill
                            trajectoryTrailPill
                        }
                    }
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 4) {
                    Text(l10n.confidenceLabel)
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .tracking(0.9)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text("\(Int(assessment.confidence.rounded()))%")
                        .font(.system(size: 30, weight: .light, design: .default))
                        .tracking(-0.8)
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.champagne)
                        .contentTransition(.numericText())
                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)
                            .frame(width: 48, height: 2)
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.champagne)
                            .frame(width: 48 * confidenceFrac, height: 2)
                    }
                }
            }

            // Borderless Engraved Sapphire Compass Plot
            RegimeCompassCanvas(
                coordinate: assessment.coordinate,
                regime: assessment.regime,
                trajectory: assessment.trajectory,
                l10n: l10n
            )
            .frame(height: horizontalSizeClass == .regular ? 264 : 232)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(l10n.regimeCompassTitle)
            .accessibilityValue(compassAccessibilityValue)
            .accessibilityHint(l10n.a11yCompassHint)
            .accessibilityIdentifier("radar_regime_compass")

            HairlineDivider()

            // Borderless Editorial Thesis (Zero Nested Box)
            Text(l10n.regimeDescription(assessment.regime))
                .font(.system(size: 13, weight: .regular))
                .lineSpacing(3.5)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .obsidianCard(
            padding: 18,
            cornerRadius: 24,
            accentBorder: regimeColor.opacity(0.32),
            background: ObsidianTheme.milledGraphite
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    RadialGradient(
                        colors: [regimeColor.opacity(0.08), Color.clear],
                        center: .topLeading,
                        startRadius: 8,
                        endRadius: 240
                    )
                )
                .allowsHitTesting(false)
        )
    }

    // MARK: - Unified 3-Column Hairline-Divided KPI Ledger & v1.01 Factor Attribution Drawer

    private var triadMetricsRow: some View {
        let isExpanded = viewModel.isAttributionExpanded
        let activeDim = viewModel.selectedAttributionDimension

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 0) {
                Button {
                    viewModel.selectAttributionDimension(.liquidity)
                } label: {
                    MetricLedgerColumn(
                        title: l10n.liquidityLabel,
                        displayValue: "\(Int(assessment.liquidityScore.rounded()))",
                        rangeTag: "0–100",
                        normalizedProgress: assessment.liquidityScore / 100.0,
                        accent: assessment.liquidityScore >= 50 ? ObsidianTheme.emerald : ObsidianTheme.champagne,
                        isSelected: isExpanded && activeDim == .liquidity
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint(l10n.a11yAttributionToggleHint)

                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 4)

                Button {
                    viewModel.selectAttributionDimension(.growth)
                } label: {
                    MetricLedgerColumn(
                        title: l10n.growthLabel,
                        displayValue: String(format: "%+.0f", assessment.growthScore),
                        rangeTag: "-100..+100",
                        normalizedProgress: (assessment.growthScore + 100.0) / 200.0,
                        accent: assessment.growthScore >= 0 ? ObsidianTheme.emerald : ObsidianTheme.crimson,
                        isSelected: isExpanded && activeDim == .growth
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint(l10n.a11yAttributionToggleHint)

                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 4)

                Button {
                    viewModel.selectAttributionDimension(.stress)
                } label: {
                    MetricLedgerColumn(
                        title: l10n.stressLabel,
                        displayValue: "\(Int(assessment.stressScore.rounded()))",
                        rangeTag: "0–100",
                        normalizedProgress: assessment.stressScore / 100.0,
                        accent: assessment.stressScore >= 58 ? ObsidianTheme.crimson : (assessment.stressScore >= 36 ? ObsidianTheme.champagne : ObsidianTheme.emerald),
                        isSelected: isExpanded && activeDim == .stress
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint(l10n.a11yAttributionToggleHint)
            }
            .fixedSize(horizontal: false, vertical: true)

            HairlineDivider()

            Button {
                viewModel.toggleAttributionDrawer()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                    Text(isExpanded ? l10n.factorBreakdownCollapse : l10n.factorBreakdownExpand)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .tracking(0.35)
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    Spacer(minLength: 6)
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .contentShape(Rectangle())
            }
            .buttonStyle(NoDimPillButtonStyle())
            .accessibilityHint(l10n.a11yAttributionToggleHint)
            .accessibilityIdentifier("radar_attribution_toggle")

            if isExpanded {
                regimeAttributionDrawer
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .obsidianCard(padding: 14, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private func attributionDimensionIdentifier(_ dim: RegimeScoreDimension) -> String {
        switch dim {
        case .liquidity: return "attribution_dim_liquidity"
        case .growth: return "attribution_dim_growth"
        case .stress: return "attribution_dim_stress"
        }
    }

    private var regimeAttributionDrawer: some View {
        let report = viewModel.regimeAttribution
        let activeDim = viewModel.selectedAttributionDimension
        let factors = report.factors(for: activeDim)
        let maxAbsDelta = max(factors.map { abs($0.pointsDelta) }.max() ?? 1.0, 5.0)
        let triggers = Array(report.flipTriggers.prefix(2))

        return VStack(alignment: .leading, spacing: 12) {
            HairlineDivider()

            // Header + Liquidity Baseline Reference
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(l10n.attributionHeaderTitle)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)
                Spacer(minLength: 4)
                if activeDim == .liquidity {
                    Text("\(l10n.baselineScoreTag) \(Int(report.liquidityBaseline.rounded())) \(l10n.pointsUnit)")
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textMuted)
                }
            }

            // Segmented Dimension Pill Selector
            HStack(spacing: 4) {
                ForEach(RegimeScoreDimension.allCases) { dim in
                    let isSelected = activeDim == dim
                    Button {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.selectedAttributionDimension = dim
                        }
                    } label: {
                        Text(l10n.dimensionLabel(dim))
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isSelected ? ObsidianTheme.champagne : Color.clear)
                            )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier(attributionDimensionIdentifier(dim))
                }
            }
            .padding(3)
            .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
            )

            // Ranked Factor Contribution Rows
            VStack(spacing: 10) {
                ForEach(factors) { factor in
                    attributionFactorRow(
                        factor: factor,
                        dimension: activeDim,
                        maxAbsDelta: maxAbsDelta
                    )
                }
            }

            Text(l10n.attributionTapHint)
                .font(.system(size: 9.5, weight: .regular))
                .foregroundStyle(ObsidianTheme.textMuted)

            if !triggers.isEmpty {
                HairlineDivider()

                VStack(alignment: .leading, spacing: 10) {
                    Text(l10n.flipTriggersTitle)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(0.9)
                        .foregroundStyle(ObsidianTheme.champagne)

                    ForEach(Array(triggers.enumerated()), id: \.element.id) { index, trigger in
                        if index > 0 {
                            HairlineDivider()
                        }
                        flipTriggerRow(trigger: trigger, index: index)
                    }
                }
            }
        }
        .padding(.horizontal, 2)
    }

    private func attributionFactorRow(
        factor: RegimeFactorContribution,
        dimension: RegimeScoreDimension,
        maxAbsDelta: Double
    ) -> some View {
        let delta = factor.pointsDelta
        let frac = min(max(abs(delta) / maxAbsDelta, 0.04), 1.0)
        let barColor: Color = {
            if dimension == .stress {
                return delta >= 0 ? ObsidianTheme.crimson : ObsidianTheme.emerald
            }
            if abs(delta) < 0.05 { return ObsidianTheme.textMuted }
            return delta > 0 ? ObsidianTheme.emerald : ObsidianTheme.crimson
        }()

        return Button {
            viewModel.selectAsset(factor.asset)
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(factor.asset.shortTicker)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .frame(minWidth: 40, alignment: .leading)

                    Text(factor.label(isChinese: l10n.isChinese))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)

                    Spacer(minLength: 4)

                    Text(factor.observedTag)
                        .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)

                    Text(String(format: "%+.1f", delta))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(barColor)
                        .frame(minWidth: 42, alignment: .trailing)
                }

                GeometryReader { geo in
                    let totalW = max(geo.size.width, 20)
                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)

                        if dimension == .stress {
                            Capsule(style: .continuous)
                                .fill(barColor)
                                .frame(width: max(totalW * CGFloat(frac), 4))
                        } else {
                            let halfW = totalW * 0.5
                            let barW = max(halfW * CGFloat(frac), 3)
                            let offsetX = delta >= 0 ? halfW : (halfW - barW)

                            Capsule(style: .continuous)
                                .fill(barColor)
                                .frame(width: barW)
                                .offset(x: offsetX)

                            Rectangle()
                                .fill(ObsidianTheme.hairlineStrong)
                                .frame(width: 0.75, height: 6)
                                .offset(x: halfW - 0.375)
                        }
                    }
                }
                .frame(height: 3.5)
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(factor.asset.shortTicker) \(factor.label(isChinese: l10n.isChinese)), \(factor.observedTag)")
        .accessibilityValue("\(String(format: "%+.1f", delta)) \(l10n.pointsUnit)")
    }

    private func flipTriggerRow(trigger: RegimeFlipTrigger, index: Int) -> some View {
        let targetColor = ObsidianTheme.regimeColor(trigger.targetRegime)

        return HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(targetColor)
                        .frame(width: 5.5, height: 5.5)
                    Text(trigger.headline(isChinese: l10n.isChinese))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(trigger.condition(isChinese: l10n.isChinese))
                    .font(.system(size: 11, weight: .regular))
                    .lineSpacing(2)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                viewModel.applyFlipTriggerShock(trigger)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 9.5, weight: .semibold))
                    Text(l10n.simulateFlipButton)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                }
                .foregroundStyle(ObsidianTheme.champagneInk)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 10.5)
                .padding(.vertical, 6.5)
                .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
            }
            .buttonStyle(NoDimPillButtonStyle())
            .accessibilityIdentifier(index == 0 ? "radar_simulate_flip_button" : "radar_simulate_flip_button_\(index)")
        }
    }

    // MARK: - Divergence Alerts

    private var divergencesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(l10n.divergenceSectionTitle)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .tracking(1.1)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                Spacer()
                Text("\(assessment.divergences.count)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagne)
            }

            if horizontalSizeClass == .regular {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3),
                    spacing: 12
                ) {
                    ForEach(assessment.divergences.prefix(3)) { signal in
                        DivergenceSignalCard(signal: signal, l10n: l10n) {
                            viewModel.selectAsset(signal.primaryAsset)
                        }
                    }
                }
            } else {
                VStack(spacing: 10) {
                    ForEach(assessment.divergences.prefix(3)) { signal in
                        DivergenceSignalCard(signal: signal, l10n: l10n) {
                            viewModel.selectAsset(signal.primaryAsset)
                        }
                    }
                }
            }
        }
    }

    // MARK: - 10-Asset Global Pulse Grid / Translucent Heatmap

    private var assetPulseGridSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                Text(l10n.livePulseGridTitle)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .tracking(1.1)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                Spacer()
                if !viewModel.pinnedAssets.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 8.5))
                            .foregroundStyle(ObsidianTheme.champagne)
                        Text("\(viewModel.pinnedAssets.count)")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.champagne)
                    }
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 2)
                    .background(ObsidianTheme.champagne.opacity(0.10), in: Capsule(style: .continuous))
                }
                if viewModel.snapshot.liveCount > 0 {
                    Text("\(viewModel.snapshot.liveCount)/\(viewModel.snapshot.totalCount) \(l10n.liveFeedsCountSuffix)")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.emerald)
                } else {
                    Text(l10n.pullToRefreshHint)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                }
            }

            // Display Mode (Grid / Heatmap) + Instant Metric Period (1D / 30D) Switcher
            HStack(spacing: 8) {
                HStack(spacing: 3) {
                    modeSegmentButton(
                        title: l10n.radarModeGrid,
                        icon: "square.grid.2x2",
                        selected: viewModel.radarDisplayMode == .grid,
                        id: "radar_mode_grid"
                    ) {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.radarDisplayMode = .grid
                        }
                    }

                    modeSegmentButton(
                        title: l10n.radarModeHeatmap,
                        icon: "square.grid.3x3.fill",
                        selected: viewModel.radarDisplayMode == .heatmap,
                        id: "radar_mode_heatmap"
                    ) {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.radarDisplayMode = .heatmap
                        }
                    }
                }
                .padding(3)
                .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                )

                Spacer(minLength: 6)

                HStack(spacing: 3) {
                    metricTogglePill(
                        title: l10n.oneDayLabel,
                        selected: viewModel.radarMetricPeriod == .oneDay,
                        id: "radar_metric_1d"
                    ) {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.radarMetricPeriod = .oneDay
                        }
                    }

                    metricTogglePill(
                        title: l10n.thirtyDayLabel,
                        selected: viewModel.radarMetricPeriod == .thirtyDay,
                        id: "radar_metric_30d"
                    ) {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.radarMetricPeriod = .thirtyDay
                        }
                    }
                }
                .padding(3)
                .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                )
            }

            if viewModel.radarDisplayMode == .grid {
                LazyVGrid(columns: gridColumns, spacing: 12) {
                    ForEach(viewModel.orderedAssets) { assetID in
                        let quote = viewModel.quote(for: assetID)
                        AssetPulseTile(
                            quote: quote,
                            metricPeriod: viewModel.radarMetricPeriod,
                            isPinned: viewModel.isPinned(assetID),
                            l10n: l10n,
                            onTap: { viewModel.selectAsset(assetID) },
                            onTogglePin: { viewModel.togglePin(assetID) }
                        )
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text(l10n.heatmapHint)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    LazyVGrid(columns: heatmapColumns, spacing: 10) {
                        ForEach(viewModel.orderedAssets) { assetID in
                            let quote = viewModel.quote(for: assetID)
                            AssetHeatmapTile(
                                quote: quote,
                                metricPeriod: viewModel.radarMetricPeriod,
                                isPinned: viewModel.isPinned(assetID),
                                l10n: l10n,
                                onTap: { viewModel.selectAsset(assetID) },
                                onTogglePin: { viewModel.togglePin(assetID) }
                            )
                        }
                    }
                }
                .transition(.opacity)
            }
        }
    }

    private func modeSegmentButton(
        title: String,
        icon: String,
        selected: Bool,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                Text(title)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .lineLimit(1)
            }
            .foregroundStyle(selected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5.5)
            .background(
                Capsule(style: .continuous)
                    .fill(selected ? ObsidianTheme.champagne : Color.clear)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private func metricTogglePill(
        title: String,
        selected: Bool,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(selected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(selected ? ObsidianTheme.champagne : Color.clear)
                )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }
}

// MARK: - Borderless Engraved Sapphire 4-Quadrant Compass with 30D Trajectory Trail

private struct RegimeCompassCanvas: View {
    let coordinate: QuadrantCoordinate
    let regime: MacroRegime
    let trajectory: [RegimeTrajectoryPoint]
    let l10n: L10n

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let padX: CGFloat = 14
            let padY: CGFloat = 20
            let plotRect = CGRect(
                x: padX,
                y: padY,
                width: max(size.width - padX * 2, 20),
                height: max(size.height - padY * 2, 20)
            )
            let center = CGPoint(x: plotRect.midX, y: plotRect.midY)
            let beaconPoint = mappedPoint(for: coordinate, in: plotRect)
            let mappedTrail: [CGPoint] = trajectory.map { mappedPoint(for: $0.coordinate, in: plotRect) }
            let accent = ObsidianTheme.regimeColor(regime)

            ZStack {
                Canvas { context, _ in
                    let halfW = plotRect.width / 2
                    let halfH = plotRect.height / 2
                    let maxRadius = min(halfW, halfH) * 0.94

                    // Soft ambient radial glow behind active beacon (borderless, fades naturally into Milled Graphite)
                    let glowRadius = max(plotRect.width, plotRect.height) * 0.42
                    context.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .radialGradient(
                            Gradient(colors: [accent.opacity(0.15), accent.opacity(0.03), Color.clear]),
                            center: beaconPoint,
                            startRadius: 2,
                            endRadius: glowRadius
                        )
                    )

                    // Concentric engraved sapphire watch-dial rings
                    for factor in [0.34, 0.67, 1.0] {
                        let r = maxRadius * factor
                        let ringRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                        context.stroke(
                            Path(ellipseIn: ringRect),
                            with: .color(Color.white.opacity(factor == 1.0 ? 0.095 : 0.055)),
                            style: StrokeStyle(lineWidth: 0.6, dash: factor < 1.0 ? [2, 4] : [])
                        )
                    }

                    // Engraved radial horology dial graduation ticks around outer sapphire ring
                    drawRadialDialTicks(in: context, center: center, radius: maxRadius)

                    // Fine fading orthogonal crosshairs
                    var hAxis = Path()
                    hAxis.move(to: CGPoint(x: plotRect.minX, y: center.y))
                    hAxis.addLine(to: CGPoint(x: plotRect.maxX, y: center.y))
                    context.stroke(
                        hAxis,
                        with: .linearGradient(
                            Gradient(colors: [Color.clear, Color.white.opacity(0.13), Color.white.opacity(0.13), Color.clear]),
                            startPoint: CGPoint(x: plotRect.minX, y: center.y),
                            endPoint: CGPoint(x: plotRect.maxX, y: center.y)
                        ),
                        lineWidth: 0.65
                    )

                    var vAxis = Path()
                    vAxis.move(to: CGPoint(x: center.x, y: plotRect.minY))
                    vAxis.addLine(to: CGPoint(x: center.x, y: plotRect.maxY))
                    context.stroke(
                        vAxis,
                        with: .linearGradient(
                            Gradient(colors: [Color.clear, Color.white.opacity(0.13), Color.white.opacity(0.13), Color.clear]),
                            startPoint: CGPoint(x: center.x, y: plotRect.minY),
                            endPoint: CGPoint(x: center.x, y: plotRect.maxY)
                        ),
                        lineWidth: 0.65
                    )

                    // Origin precision crosshair jewel
                    let originRect = CGRect(x: center.x - 2.2, y: center.y - 2.2, width: 4.4, height: 4.4)
                    context.fill(Path(ellipseIn: originRect), with: .color(Color.white.opacity(0.28)))

                    // Delicate dashed vector ray from origin to current coordinate
                    var vectorRay = Path()
                    vectorRay.move(to: center)
                    vectorRay.addLine(to: beaconPoint)
                    context.stroke(
                        vectorRay,
                        with: .color(accent.opacity(0.26)),
                        style: StrokeStyle(lineWidth: 0.85, dash: [2.5, 3.5])
                    )

                    // 30-Day Regime Trajectory Trail (curved Satin Champagne Gold spline + checkpoint nodes + arrowhead)
                    if mappedTrail.count >= 2 {
                        let trailPath = smoothTrajectoryPath(through: mappedTrail)
                        let startPt = mappedTrail[0]
                        let endPt = mappedTrail[mappedTrail.count - 1]

                        // Subtle outer satin aura
                        context.stroke(
                            trailPath,
                            with: .linearGradient(
                                Gradient(colors: [ObsidianTheme.champagne.opacity(0.06), accent.opacity(0.22)]),
                                startPoint: startPt,
                                endPoint: endPt
                            ),
                            style: StrokeStyle(lineWidth: 4.2, lineCap: .round, lineJoin: .round)
                        )

                        // Crisp Satin Champagne Gold core filament
                        context.stroke(
                            trailPath,
                            with: .linearGradient(
                                Gradient(colors: [ObsidianTheme.champagne.opacity(0.36), ObsidianTheme.champagne.opacity(0.82), accent.opacity(0.95)]),
                                startPoint: startPt,
                                endPoint: endPt
                            ),
                            style: StrokeStyle(lineWidth: 1.65, lineCap: .round, lineJoin: .round)
                        )

                        let histCount = max(mappedTrail.count - 1, 1)
                        for idx in 0..<(mappedTrail.count - 1) {
                            let pt = mappedTrail[idx]
                            let progress = Double(idx) / Double(histCount)
                            let radius = CGFloat(1.9 + progress * 1.0)
                            let dotAlpha = 0.34 + progress * 0.52
                            let dotColor = idx == 0 ? ObsidianTheme.champagne : accent
                            let dotRect = CGRect(x: pt.x - radius, y: pt.y - radius, width: radius * 2, height: radius * 2)
                            context.fill(Path(ellipseIn: dotRect), with: .color(dotColor.opacity(dotAlpha)))
                            if idx == 0 {
                                let haloRect = CGRect(x: pt.x - 4.5, y: pt.y - 4.5, width: 9.0, height: 9.0)
                                context.stroke(Path(ellipseIn: haloRect), with: .color(ObsidianTheme.champagne.opacity(0.52)), lineWidth: 0.75)
                            }
                        }

                        drawTrajectoryArrowhead(in: context, points: mappedTrail, color: accent)
                    }
                }

                // Subtle Quadrant Corner Micro-Labels
                VStack {
                    HStack {
                        quadrantLabel(l10n.quadrantStagflationTag, active: regime == .stagflation, color: ObsidianTheme.cyan)
                        Spacer()
                        quadrantLabel(l10n.quadrantExpansionTag, active: regime == .expansion, color: ObsidianTheme.emerald)
                    }
                    Spacer()
                    HStack {
                        quadrantLabel(l10n.quadrantPanicTag, active: regime == .panicFlush, color: ObsidianTheme.crimson)
                        Spacer()
                        quadrantLabel(l10n.quadrantReflationTag, active: regime == .reflation, color: ObsidianTheme.champagne)
                    }
                }
                .padding(.horizontal, padX + 2)
                .padding(.vertical, padY + 4)

                // Quiet Axis Edge Captions (Zero Box Clutter)
                VStack {
                    Text(l10n.axisLiquidityTop)
                        .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Spacer()
                    Text(l10n.axisLiquidityBottom)
                        .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(ObsidianTheme.textMuted)
                }
                .padding(.vertical, 2)

                HStack {
                    Text(l10n.axisGrowthLeft)
                        .font(.system(size: 7.5, weight: .medium, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(ObsidianTheme.textMuted.opacity(0.85))
                    Spacer()
                    Text(l10n.axisGrowthRight)
                        .font(.system(size: 7.5, weight: .medium, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(ObsidianTheme.textMuted.opacity(0.85))
                }
                .padding(.horizontal, padX + 2)
                .offset(y: -10)

                // Starting anchor micro-caption ("T-28d" / "28日前") with clean clearance & dashed Champagne Gold leader line
                if let startPt = mappedTrail.first,
                   let firstStop = trajectory.first,
                   hypot(beaconPoint.x - startPt.x, beaconPoint.y - startPt.y) > 26 {
                    let nextPt = mappedTrail.count > 1 ? mappedTrail[1] : beaconPoint
                    let labelPos = RegimeCompassGeometry.startLabelPosition(
                        start: startPt,
                        next: nextPt,
                        center: center,
                        plotRect: plotRect
                    )

                    Path { leader in
                        leader.move(to: startPt)
                        leader.addLine(to: labelPos)
                    }
                    .stroke(ObsidianTheme.champagne.opacity(0.45), style: StrokeStyle(lineWidth: 0.6, dash: [2, 2]))
                    .allowsHitTesting(false)

                    Text(firstStop.label(isChinese: l10n.isChinese))
                        .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.champagne)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(ObsidianTheme.milledGraphite.opacity(0.95), in: Capsule(style: .continuous))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(ObsidianTheme.champagne.opacity(0.32), lineWidth: 0.5)
                        )
                        .position(x: labelPos.x, y: labelPos.y)
                }

                // Isolated pulsing coordinate beacon (never triggers parent RadarView body animation)
                CompassBeaconPulseView(accent: accent)
                    .position(x: beaconPoint.x, y: beaconPoint.y)
            }
        }
    }

    private func mappedPoint(for coord: QuadrantCoordinate, in plotRect: CGRect) -> CGPoint {
        RegimeCompassGeometry.plotPoint(for: coord, in: plotRect)
    }

    private func drawRadialDialTicks(in context: GraphicsContext, center: CGPoint, radius: CGFloat) {
        let totalTicks = 48
        for idx in 0..<totalTicks {
            let angle = (Double(idx) / Double(totalTicks)) * (2.0 * Double.pi)
            let isCardinal = idx % 12 == 0
            let isMajor = idx % 4 == 0
            let innerR = radius - (isCardinal ? 6.0 : (isMajor ? 4.0 : 2.2))
            let cosA = CGFloat(cos(angle))
            let sinA = CGFloat(sin(angle))

            var tick = Path()
            tick.move(to: CGPoint(x: center.x + cosA * innerR, y: center.y + sinA * innerR))
            tick.addLine(to: CGPoint(x: center.x + cosA * radius, y: center.y + sinA * radius))

            let color = isCardinal
                ? ObsidianTheme.champagne.opacity(0.45)
                : (isMajor ? Color.white.opacity(0.18) : Color.white.opacity(0.08))
            context.stroke(tick, with: .color(color), lineWidth: isCardinal ? 0.9 : 0.55)
        }
    }

    private func smoothTrajectoryPath(through points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        if points.count == 2 {
            path.addLine(to: points[1])
            return path
        }
        for idx in 1..<(points.count - 1) {
            let mid = CGPoint(
                x: (points[idx].x + points[idx + 1].x) * 0.5,
                y: (points[idx].y + points[idx + 1].y) * 0.5
            )
            path.addQuadCurve(to: mid, control: points[idx])
        }
        if let last = points.last {
            path.addLine(to: last)
        }
        return path
    }

    private func drawTrajectoryArrowhead(
        in context: GraphicsContext,
        points: [CGPoint],
        color: Color
    ) {
        guard points.count >= 2 else { return }
        let end = points[points.count - 1]
        var prev = points[points.count - 2]
        for idx in stride(from: points.count - 2, through: 0, by: -1) {
            let candidate = points[idx]
            if hypot(end.x - candidate.x, end.y - candidate.y) >= 8.0 {
                prev = candidate
                break
            }
        }
        let dx = end.x - prev.x
        let dy = end.y - prev.y
        let length = hypot(dx, dy)
        guard length >= 8.0 else { return }

        let ux = dx / length
        let uy = dy / length
        let tip = CGPoint(x: end.x - ux * 9.5, y: end.y - uy * 9.5)
        let arrowLen: CGFloat = 5.8
        let halfWing: CGFloat = 3.1
        let baseX = tip.x - ux * arrowLen
        let baseY = tip.y - uy * arrowLen
        let leftWing = CGPoint(x: baseX - uy * halfWing, y: baseY + ux * halfWing)
        let rightWing = CGPoint(x: baseX + uy * halfWing, y: baseY - ux * halfWing)

        var arrow = Path()
        arrow.move(to: tip)
        arrow.addLine(to: leftWing)
        arrow.addLine(to: rightWing)
        arrow.closeSubpath()
        context.fill(arrow, with: .color(color.opacity(0.95)))
    }

    private func quadrantLabel(_ text: String, active: Bool, color: Color) -> some View {
        Text(text)
            .font(.system(size: 8.5, weight: active ? .semibold : .medium, design: .monospaced))
            .tracking(0.4)
            .foregroundStyle(active ? color : ObsidianTheme.textMuted.opacity(0.70))
    }
}

private struct CompassBeaconPulseView: View {
    let accent: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulseActive = false

    var body: some View {
        ZStack {
            Circle()
                .fill(accent.opacity(pulseActive ? 0.10 : 0.28))
                .frame(width: pulseActive ? 32 : 16, height: pulseActive ? 32 : 16)
            Circle()
                .strokeBorder(accent.opacity(0.75), lineWidth: 1.0)
                .frame(width: 15, height: 15)
            Circle()
                .fill(accent)
                .frame(width: 8, height: 8)
                .shadow(color: accent.opacity(0.75), radius: 5)
            Circle()
                .fill(ObsidianTheme.textPrimary)
                .frame(width: 3, height: 3)
        }
        .onAppear {
            if !reduceMotion && !pulseActive {
                withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                    pulseActive = true
                }
            }
        }
    }
}

// MARK: - Subcomponents

private struct MetricLedgerColumn: View {
    let title: String
    let displayValue: String
    let rangeTag: String
    let normalizedProgress: Double
    let accent: Color
    let isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 9.5, weight: isSelected ? .semibold : .medium, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(isSelected ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if isSelected {
                    Circle()
                        .fill(ObsidianTheme.champagne)
                        .frame(width: 4, height: 4)
                }
            }

            Text(displayValue)
                .font(.system(size: 28, weight: .light, design: .default))
                .tracking(-0.7)
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .contentTransition(.numericText())

            GeometryReader { geo in
                let clamped = min(max(normalizedProgress, 0.04), 1.0)
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.anodizedSlate)
                    Capsule(style: .continuous)
                        .fill(accent)
                        .frame(width: max(geo.size.width * clamped, 3))
                }
            }
            .frame(height: 2)
            .padding(.top, 2)

            Text(rangeTag)
                .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isSelected ? ObsidianTheme.anodizedSlate.opacity(0.72) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isSelected ? ObsidianTheme.champagneHairline : Color.clear, lineWidth: 0.5)
        )
        .contentShape(Rectangle())
    }
}

private struct DivergenceSignalCard: View {
    let signal: DivergenceSignal
    let l10n: L10n
    let onTap: () -> Void

    var body: some View {
        let color = ObsidianTheme.severityColor(signal.severity)
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .center, spacing: 6) {
                    Circle()
                        .fill(color)
                        .frame(width: 5, height: 5)
                    Text(signal.code)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .tracking(0.6)
                        .foregroundStyle(color)
                    Spacer()
                    Text(signal.metricTag)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }

                Text(l10n.divergenceTitle(signal))
                    .font(.system(size: 15, weight: .semibold, design: .default))
                    .tracking(-0.2)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .multilineTextAlignment(.leading)

                Text(l10n.divergenceDetail(signal))
                    .font(.system(size: 12.5, weight: .regular))
                    .lineSpacing(2.5)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .obsidianCard(padding: 15, cornerRadius: 18, background: ObsidianTheme.milledGraphite)
        }
        .buttonStyle(.plain)
    }
}

private struct AssetPulseTile: View {
    let quote: AssetQuote
    let metricPeriod: RadarMetricPeriod
    let isPinned: Bool
    let l10n: L10n
    let onTap: () -> Void
    let onTogglePin: () -> Void

    var body: some View {
        let primaryDeltaValue = metricPeriod == .oneDay ? quote.change1D : quote.change30DPercent
        let deltaColor = ObsidianTheme.deltaColor(primaryDeltaValue)
        let points = quote.history
        let closes = points.map(\.close)
        let rawMin = closes.min() ?? quote.price
        let rawMax = closes.max() ?? quote.price
        let span = max(rawMax - rawMin, max(abs(quote.price) * 0.005, 0.01))
        let yLow = rawMin - span * 0.12
        let yHigh = rawMax + span * 0.12

        let primaryBadgeText: String = metricPeriod == .oneDay
            ? MacroFormatting.primaryDelta(for: quote)
            : MacroFormatting.signedPercent(quote.change30DPercent, decimals: 1)

        let secondaryBadgeText: String = metricPeriod == .oneDay
            ? "\(l10n.thirtyDayLabel) \(MacroFormatting.signedPercent(quote.change30DPercent, decimals: 1))"
            : "\(l10n.oneDayLabel) \(MacroFormatting.primaryDelta(for: quote))"

        ZStack(alignment: .topTrailing) {
            Button(action: onTap) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(quote.asset.shortTicker)
                            .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                        Text(l10n.categoryTitle(quote.asset.category))
                            .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                            .tracking(0.4)
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .lineLimit(1)
                        Spacer(minLength: 22)
                    }

                    Text(l10n.assetName(quote.asset))
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .lineLimit(1)

                    Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                        .font(.system(size: 19, weight: .semibold, design: .default))
                        .tracking(-0.4)
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)

                    if points.count >= 2 {
                        Chart(points) { point in
                            AreaMark(
                                x: .value("T", point.date),
                                yStart: .value("Low", yLow),
                                yEnd: .value("Close", point.close)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [deltaColor.opacity(0.18), deltaColor.opacity(0.0)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )

                            LineMark(
                                x: .value("T", point.date),
                                y: .value("Close", point.close)
                            )
                            .interpolationMethod(.catmullRom)
                            .lineStyle(StrokeStyle(lineWidth: 1.45, lineCap: .round))
                            .foregroundStyle(deltaColor)
                        }
                        .chartXAxis(.hidden)
                        .chartYAxis(.hidden)
                        .chartYScale(domain: yLow...yHigh)
                        .frame(height: 32)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(primaryBadgeText)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(deltaColor)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)

                        Spacer(minLength: 2)

                        Text(secondaryBadgeText)
                            .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
                .obsidianCard(
                    padding: 14,
                    cornerRadius: 18,
                    accentBorder: isPinned ? ObsidianTheme.champagne.opacity(0.55) : nil,
                    background: ObsidianTheme.milledGraphite
                )
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(l10n.assetName(quote.asset)), \(MacroFormatting.price(quote.price, asset: quote.asset)), \(l10n.oneDayLabel) \(MacroFormatting.primaryDelta(for: quote)), \(l10n.thirtyDayLabel) \(MacroFormatting.signedPercent(quote.change30DPercent, decimals: 1))")
            .accessibilityHint(l10n.tapForDetailHint)
            .accessibilityIdentifier("asset_tile_\(quote.asset.shortTicker)")

            // Sibling quick-pin button (zero Button nesting)
            Button(action: onTogglePin) {
                Image(systemName: isPinned ? "star.fill" : "star")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(isPinned ? ObsidianTheme.champagne : ObsidianTheme.textMuted.opacity(0.65))
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 7)
            .padding(.trailing, 7)
            .accessibilityLabel(isPinned ? l10n.unpinAssetAction : l10n.pinAssetAction)
            .accessibilityIdentifier("pin_tile_\(quote.asset.shortTicker)")
        }
    }
}

private struct AssetHeatmapTile: View {
    let quote: AssetQuote
    let metricPeriod: RadarMetricPeriod
    let isPinned: Bool
    let l10n: L10n
    let onTap: () -> Void
    let onTogglePin: () -> Void

    var body: some View {
        let metricPct = metricPeriod == .oneDay ? quote.change1DPercent : quote.change30DPercent
        let fill = ObsidianTheme.heatmapTileFill(changePercent: metricPct)
        let border = isPinned ? ObsidianTheme.champagne.opacity(0.72) : ObsidianTheme.heatmapTileBorder(changePercent: metricPct)
        let accentText = ObsidianTheme.deltaColor(metricPct)
        let intensity = min(abs(metricPct), 10.0) / 10.0

        let deltaDisplay: String = {
            if metricPeriod == .oneDay {
                return MacroFormatting.primaryDelta(for: quote)
            }
            return MacroFormatting.signedPercent(quote.change30DPercent, decimals: 1)
        }()

        ZStack(alignment: .topTrailing) {
            Button(action: onTap) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 5) {
                        Text(quote.asset.shortTicker)
                            .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                        Text(metricPeriod == .oneDay ? l10n.oneDayLabel : l10n.thirtyDayLabel)
                            .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textMuted)
                        Spacer(minLength: 20)
                    }

                    Text(deltaDisplay)
                        .font(.system(size: 22, weight: .semibold, design: .default))
                        .tracking(-0.5)
                        .monospacedDigit()
                        .foregroundStyle(accentText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                            .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer(minLength: 4)
                        Text(l10n.assetCompactName(quote.asset))
                            .font(.system(size: 9.5, weight: .regular))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.76)
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule(style: .continuous)
                                .fill(ObsidianTheme.carbonObsidian.opacity(0.45))
                            Capsule(style: .continuous)
                                .fill(accentText.opacity(0.85))
                                .frame(width: max(geo.size.width * CGFloat(max(intensity, 0.08)), 5))
                        }
                    }
                    .frame(height: 2)
                }
                .padding(14)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(ObsidianTheme.milledGraphite)
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(fill)
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(border, lineWidth: isPinned ? 0.85 : 0.5)
                )
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(l10n.assetName(quote.asset))\(isPinned ? ", \(l10n.pinnedAssetAction)" : "")")
            .accessibilityValue("\(MacroFormatting.price(quote.price, asset: quote.asset)), \(metricPeriod == .oneDay ? l10n.oneDayLabel : l10n.thirtyDayLabel) \(deltaDisplay)")
            .accessibilityHint(l10n.tapForDetailHint)
            .accessibilityIdentifier("heatmap_tile_\(quote.asset.shortTicker)")

            Button(action: onTogglePin) {
                Image(systemName: isPinned ? "star.fill" : "star")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(isPinned ? ObsidianTheme.champagne : ObsidianTheme.textSecondary.opacity(0.65))
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
            .padding(.trailing, 6)
            .accessibilityLabel(isPinned ? l10n.unpinAssetAction : l10n.pinAssetAction)
        }
    }
}
