import Charts
import SwiftUI

@MainActor
public struct RadarView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulseActive = false

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }
    private var assessment: RegimeAssessment { viewModel.assessment }
    private var regimeColor: Color { ObsidianTheme.regimeColor(assessment.regime) }

    private var gridColumns: [GridItem] {
        let count = horizontalSizeClass == .regular ? 4 : 2
        return Array(repeating: GridItem(.flexible(), spacing: 10), count: count)
    }

    private var heatmapColumns: [GridItem] {
        let count = horizontalSizeClass == .regular ? 5 : 2
        return Array(repeating: GridItem(.flexible(), spacing: 8), count: count)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    terminalHeader
                    regimeCompassCard
                    triadMetricsRow
                    divergencesSection
                    assetPulseGridSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 40)
                .frame(maxWidth: horizontalSizeClass == .regular ? 1040 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .refreshable {
                await viewModel.refreshLiveMarketData(userInitiated: true)
            }
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                if !reduceMotion && !pulseActive {
                    withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                        pulseActive = true
                    }
                }
            }
        }
    }

    // MARK: - Top Terminal Header

    private var terminalHeader: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(ObsidianTheme.amber)
                        .frame(width: 4, height: 16)
                    Text(l10n.appBrandName)
                        .font(.system(.headline, design: .monospaced).weight(.bold))
                        .tracking(1.4)
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
                Text(l10n.appBrandSubtitle)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.textMuted)
            }

            Spacer(minLength: 8)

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
                                .tint(ObsidianTheme.amber)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(ObsidianTheme.amber)
                        }
                    }
                    .frame(width: 32, height: 32)
                    .background(
                        Circle()
                            .fill(ObsidianTheme.bgElevated)
                            .overlay(Circle().strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.75))
                    )
                }
                .disabled(viewModel.isRefreshing)
                .accessibilityLabel(l10n.refreshAccessibility)
                .accessibilityIdentifier("radar_refresh_button")
            }
        }
    }

    private var freshnessPill: some View {
        let freshness = viewModel.snapshot.freshness
        let dotColor: Color = {
            switch freshness {
            case .live: return ObsidianTheme.emerald
            case .partialLive: return ObsidianTheme.amber
            case .cached, .baseline: return ObsidianTheme.textSecondary
            }
        }()

        return HStack(spacing: 6) {
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
                .shadow(color: dotColor.opacity(freshness.isLiveAny ? 0.85 : 0.0), radius: 4)
            VStack(alignment: .trailing, spacing: 0) {
                Text(l10n.freshnessLabel(freshness))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(freshness.isLiveAny ? dotColor : ObsidianTheme.textSecondary)
                Text(MacroFormatting.relativeAge(from: viewModel.snapshot.updatedAt, isChinese: l10n.isChinese))
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule(style: .continuous)
                .fill(ObsidianTheme.bgElevated)
                .overlay(Capsule(style: .continuous).strokeBorder(dotColor.opacity(0.32), lineWidth: 0.75))
        )
        .accessibilityIdentifier("radar_freshness_pill")
    }

    // MARK: - Horology-Grade 4-Quadrant Regime Compass v2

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
                .frame(width: 5.5, height: 5.5)
                .shadow(color: regimeColor.opacity(0.9), radius: 3)
            Text(assessment.regime.code)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .tracking(0.35)
                .foregroundStyle(regimeColor)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 7.5)
        .padding(.vertical, 3.5)
        .background(regimeColor.opacity(0.14), in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(regimeColor.opacity(0.38), lineWidth: 0.75)
        )
    }

    private var trajectoryTrailPill: some View {
        HStack(spacing: 3.5) {
            Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                .font(.system(size: 8.5, weight: .bold))
                .foregroundStyle(ObsidianTheme.gold)
            Text(trajectorySummaryTag)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(ObsidianTheme.gold)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 6.5)
        .padding(.vertical, 3.5)
        .background(ObsidianTheme.gold.opacity(0.11), in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(ObsidianTheme.gold.opacity(0.30), lineWidth: 0.65)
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

        return VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(l10n.regimeCompassTitle)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundStyle(ObsidianTheme.textMuted)

                    Text(l10n.regimeTitle(assessment.regime))
                        .font(.system(size: 21, weight: .bold, design: .default))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)

                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 5) {
                            regimeCodePill
                            trajectoryTrailPill
                        }
                        VStack(alignment: .leading, spacing: 5) {
                            regimeCodePill
                            trajectoryTrailPill
                        }
                    }
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 4) {
                    Text(l10n.confidenceLabel)
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text("\(Int(assessment.confidence.rounded()))%")
                        .font(.system(size: 21, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.gold)
                        .contentTransition(.numericText())
                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.bgHighlight)
                            .frame(width: 44, height: 3.5)
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [ObsidianTheme.amber, ObsidianTheme.gold],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: 44 * confidenceFrac, height: 3.5)
                    }
                }
            }

            RegimeCompassCanvas(
                coordinate: assessment.coordinate,
                regime: assessment.regime,
                trajectory: assessment.trajectory,
                l10n: l10n,
                pulseActive: pulseActive
            )
            .frame(height: horizontalSizeClass == .regular ? 260 : 230)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(l10n.regimeCompassTitle)
            .accessibilityValue(compassAccessibilityValue)
            .accessibilityHint(l10n.a11yCompassHint)
            .accessibilityIdentifier("radar_regime_compass")

            HStack(alignment: .top, spacing: 9) {
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(regimeColor)
                    .frame(width: 2.5)
                Text(l10n.regimeDescription(assessment.regime))
                    .font(.system(size: 12.5, weight: .regular))
                    .lineSpacing(2.5)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ObsidianTheme.bgPanel.opacity(0.88), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.75)
            )
        }
        .obsidianCard(padding: 15, cornerRadius: 16, accentBorder: regimeColor.opacity(0.42))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    RadialGradient(
                        colors: [regimeColor.opacity(0.13), Color.clear],
                        center: .topLeading,
                        startRadius: 6,
                        endRadius: 240
                    )
                )
                .allowsHitTesting(false)
        )
    }

    // MARK: - Liquidity / Growth / Stress Triad Gauges

    private var triadMetricsRow: some View {
        HStack(spacing: 10) {
            MetricGaugeTile(
                title: l10n.liquidityLabel,
                displayValue: "\(Int(assessment.liquidityScore.rounded()))",
                rangeTag: "0–100",
                normalizedProgress: assessment.liquidityScore / 100.0,
                accent: assessment.liquidityScore >= 50 ? ObsidianTheme.emerald : ObsidianTheme.amber
            )

            MetricGaugeTile(
                title: l10n.growthLabel,
                displayValue: String(format: "%+.0f", assessment.growthScore),
                rangeTag: "-100..+100",
                normalizedProgress: (assessment.growthScore + 100.0) / 200.0,
                accent: assessment.growthScore >= 0 ? ObsidianTheme.cyan : ObsidianTheme.crimson
            )

            MetricGaugeTile(
                title: l10n.stressLabel,
                displayValue: "\(Int(assessment.stressScore.rounded()))",
                rangeTag: "0–100",
                normalizedProgress: assessment.stressScore / 100.0,
                accent: assessment.stressScore >= 58 ? ObsidianTheme.crimson : (assessment.stressScore >= 36 ? ObsidianTheme.amber : ObsidianTheme.emerald)
            )
        }
    }

    // MARK: - Divergence Alerts

    private var divergencesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(l10n.divergenceSectionTitle)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                Spacer()
                Text("\(assessment.divergences.count)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.amber)
            }

            if horizontalSizeClass == .regular {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3),
                    spacing: 10
                ) {
                    ForEach(assessment.divergences.prefix(3)) { signal in
                        DivergenceSignalCard(signal: signal, l10n: l10n) {
                            viewModel.selectAsset(signal.primaryAsset)
                        }
                    }
                }
            } else {
                VStack(spacing: 8) {
                    ForEach(assessment.divergences.prefix(3)) { signal in
                        DivergenceSignalCard(signal: signal, l10n: l10n) {
                            viewModel.selectAsset(signal.primaryAsset)
                        }
                    }
                }
            }
        }
    }

    // MARK: - 10-Asset Global Pulse Grid / Bloomberg Heatmap

    private var assetPulseGridSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                Text(l10n.livePulseGridTitle)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                Spacer()
                if !viewModel.pinnedAssets.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 8.5))
                            .foregroundStyle(ObsidianTheme.gold)
                        Text("\(viewModel.pinnedAssets.count)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.gold)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(ObsidianTheme.gold.opacity(0.12), in: Capsule(style: .continuous))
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
                        withAnimation(.easeInOut(duration: 0.2)) {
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
                        withAnimation(.easeInOut(duration: 0.2)) {
                            viewModel.radarDisplayMode = .heatmap
                        }
                    }
                }
                .padding(3)
                .background(ObsidianTheme.bgElevated, in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.75)
                )

                Spacer(minLength: 6)

                HStack(spacing: 3) {
                    metricTogglePill(
                        title: l10n.oneDayLabel,
                        selected: viewModel.radarMetricPeriod == .oneDay,
                        id: "radar_metric_1d"
                    ) {
                        HapticsManager.shared.playSelection()
                        withAnimation(.easeInOut(duration: 0.18)) {
                            viewModel.radarMetricPeriod = .oneDay
                        }
                    }

                    metricTogglePill(
                        title: l10n.thirtyDayLabel,
                        selected: viewModel.radarMetricPeriod == .thirtyDay,
                        id: "radar_metric_30d"
                    ) {
                        HapticsManager.shared.playSelection()
                        withAnimation(.easeInOut(duration: 0.18)) {
                            viewModel.radarMetricPeriod = .thirtyDay
                        }
                    }
                }
                .padding(3)
                .background(ObsidianTheme.bgElevated, in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.75)
                )
            }

            if viewModel.radarDisplayMode == .grid {
                LazyVGrid(columns: gridColumns, spacing: 10) {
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
                VStack(alignment: .leading, spacing: 8) {
                    Text(l10n.heatmapHint)
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    LazyVGrid(columns: heatmapColumns, spacing: 8) {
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
                    .font(.system(size: 10, weight: .bold))
                Text(title)
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .lineLimit(1)
            }
            .foregroundStyle(selected ? ObsidianTheme.bgDeep : ObsidianTheme.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5.5)
            .background(
                Capsule(style: .continuous)
                    .fill(selected ? ObsidianTheme.gold : Color.clear)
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
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .foregroundStyle(selected ? ObsidianTheme.bgDeep : ObsidianTheme.textSecondary)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(selected ? ObsidianTheme.amber : Color.clear)
                )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }
}

// MARK: - Horology-Grade Precision 4-Quadrant Canvas with 30D Trajectory Trail

private struct RegimeCompassCanvas: View {
    let coordinate: QuadrantCoordinate
    let regime: MacroRegime
    let trajectory: [RegimeTrajectoryPoint]
    let l10n: L10n
    let pulseActive: Bool

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let padX: CGFloat = 24
            let padY: CGFloat = 22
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
                    let borderPath = Path(roundedRect: plotRect, cornerRadius: 11)
                    let innerBezelPath = Path(roundedRect: plotRect.insetBy(dx: 3.5, dy: 3.5), cornerRadius: 8.5)

                    context.drawLayer { layer in
                        layer.clip(to: borderPath)

                        // Refined semantic quadrant fills clipped cleanly to rounded border
                        let q1 = CGRect(x: center.x, y: plotRect.minY, width: halfW, height: halfH)
                        let q2 = CGRect(x: plotRect.minX, y: plotRect.minY, width: halfW, height: halfH)
                        let q3 = CGRect(x: plotRect.minX, y: center.y, width: halfW, height: halfH)
                        let q4 = CGRect(x: center.x, y: center.y, width: halfW, height: halfH)

                        layer.fill(Path(q1), with: .color(ObsidianTheme.emerald.opacity(regime == .expansion ? 0.15 : 0.035)))
                        layer.fill(Path(q2), with: .color(ObsidianTheme.cyan.opacity(regime == .stagflation ? 0.15 : 0.035)))
                        layer.fill(Path(q3), with: .color(ObsidianTheme.crimson.opacity(regime == .panicFlush ? 0.16 : 0.035)))
                        layer.fill(Path(q4), with: .color(ObsidianTheme.amber.opacity(regime == .reflation ? 0.16 : 0.035)))

                        // Ambient radial glow behind active beacon coordinate
                        let glowRadius = max(plotRect.width, plotRect.height) * 0.44
                        layer.fill(
                            borderPath,
                            with: .radialGradient(
                                Gradient(colors: [accent.opacity(0.24), accent.opacity(0.06), Color.clear]),
                                center: beaconPoint,
                                startRadius: 4,
                                endRadius: glowRadius
                            )
                        )

                        // Patek/Leica chronograph hairline graduation ticks along outer bezel
                        drawChronographTicks(in: layer, rect: plotRect)

                        // Concentric radar rings (echoing AppIcon obsidian dial)
                        let maxRadius = min(halfW, halfH) * 0.88
                        for factor in [0.33, 0.66, 1.0] {
                            let r = maxRadius * factor
                            let ringRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                            layer.stroke(
                                Path(ellipseIn: ringRect),
                                with: .color(Color.white.opacity(factor == 1.0 ? 0.085 : 0.05)),
                                style: StrokeStyle(lineWidth: 0.7, dash: factor < 1.0 ? [2.5, 4] : [])
                            )
                        }

                        // Subtle inner horological double-bezel hairline
                        layer.stroke(innerBezelPath, with: .color(Color.white.opacity(0.055)), lineWidth: 0.6)

                        // Orthogonal crosshairs
                        var hAxis = Path()
                        hAxis.move(to: CGPoint(x: plotRect.minX, y: center.y))
                        hAxis.addLine(to: CGPoint(x: plotRect.maxX, y: center.y))
                        layer.stroke(hAxis, with: .color(Color.white.opacity(0.18)), lineWidth: 0.85)

                        var vAxis = Path()
                        vAxis.move(to: CGPoint(x: center.x, y: plotRect.minY))
                        vAxis.addLine(to: CGPoint(x: center.x, y: plotRect.maxY))
                        layer.stroke(vAxis, with: .color(Color.white.opacity(0.18)), lineWidth: 0.85)

                        // Origin precision crosshair jewel
                        let originRect = CGRect(x: center.x - 2.5, y: center.y - 2.5, width: 5, height: 5)
                        layer.fill(Path(ellipseIn: originRect), with: .color(Color.white.opacity(0.32)))

                        // Subtle dashed vector ray from origin to current coordinate
                        var vectorRay = Path()
                        vectorRay.move(to: center)
                        vectorRay.addLine(to: beaconPoint)
                        layer.stroke(
                            vectorRay,
                            with: .color(accent.opacity(0.32)),
                            style: StrokeStyle(lineWidth: 1.0, dash: [3, 3.5])
                        )

                        // 30-Day Regime Trajectory Trail (curved luminous path + fade-in dots + directional arrowhead)
                        if mappedTrail.count >= 2 {
                            let trailPath = smoothTrajectoryPath(through: mappedTrail)
                            let startPt = mappedTrail[0]
                            let endPt = mappedTrail[mappedTrail.count - 1]

                            // Outer warm luminous aura
                            layer.stroke(
                                trailPath,
                                with: .linearGradient(
                                    Gradient(colors: [ObsidianTheme.gold.opacity(0.08), accent.opacity(0.32)]),
                                    startPoint: startPt,
                                    endPoint: endPt
                                ),
                                style: StrokeStyle(lineWidth: 5.0, lineCap: .round, lineJoin: .round)
                            )

                            // Crisp core trajectory filament
                            layer.stroke(
                                trailPath,
                                with: .linearGradient(
                                    Gradient(colors: [ObsidianTheme.gold.opacity(0.34), ObsidianTheme.gold.opacity(0.75), accent.opacity(0.96)]),
                                    startPoint: startPt,
                                    endPoint: endPt
                                ),
                                style: StrokeStyle(lineWidth: 1.85, lineCap: .round, lineJoin: .round)
                            )

                            // Fade-in historical checkpoint nodes (T-28d ... T-3d)
                            let histCount = max(mappedTrail.count - 1, 1)
                            for idx in 0..<(mappedTrail.count - 1) {
                                let pt = mappedTrail[idx]
                                let progress = Double(idx) / Double(histCount)
                                let radius = CGFloat(2.1 + progress * 1.1)
                                let dotAlpha = 0.32 + progress * 0.56
                                let dotColor = idx == 0 ? ObsidianTheme.gold : accent
                                let dotRect = CGRect(x: pt.x - radius, y: pt.y - radius, width: radius * 2, height: radius * 2)
                                layer.fill(Path(ellipseIn: dotRect), with: .color(dotColor.opacity(dotAlpha)))
                                if idx == 0 {
                                    let haloRect = CGRect(x: pt.x - 4.8, y: pt.y - 4.8, width: 9.6, height: 9.6)
                                    layer.stroke(Path(ellipseIn: haloRect), with: .color(ObsidianTheme.gold.opacity(0.55)), lineWidth: 0.85)
                                }
                            }

                            // Directional arrowhead aligned to final trajectory tangent
                            drawTrajectoryArrowhead(in: layer, points: mappedTrail, color: accent)
                        }
                    }

                    // Outer top-lit anodized bezel border
                    context.stroke(
                        borderPath,
                        with: .linearGradient(
                            Gradient(colors: [ObsidianTheme.specularTop, ObsidianTheme.gold.opacity(0.18), ObsidianTheme.specularBottom]),
                            startPoint: CGPoint(x: plotRect.midX, y: plotRect.minY),
                            endPoint: CGPoint(x: plotRect.midX, y: plotRect.maxY)
                        ),
                        lineWidth: 0.95
                    )
                }

                // Quadrant corner micro-labels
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
                        quadrantLabel(l10n.quadrantReflationTag, active: regime == .reflation, color: ObsidianTheme.amber)
                    }
                }
                .padding(.horizontal, padX + 10)
                .padding(.vertical, padY + 9)

                // Axis edge captions (Vertical Liquidity + Horizontal Growth)
                VStack {
                    Text(l10n.axisLiquidityTop)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Spacer()
                    Text(l10n.axisLiquidityBottom)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                }
                .padding(.vertical, 4)

                HStack {
                    Text(l10n.axisGrowthLeft)
                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted.opacity(0.88))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(ObsidianTheme.bgDeep.opacity(0.82), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                    Spacer()
                    Text(l10n.axisGrowthRight)
                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted.opacity(0.88))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(ObsidianTheme.bgDeep.opacity(0.82), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
                .padding(.horizontal, padX + 8)

                // Starting anchor micro-caption ("T-28d" / "28日前") positioned away from crosshair & trail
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
                    .stroke(ObsidianTheme.gold.opacity(0.45), style: StrokeStyle(lineWidth: 0.65, dash: [2, 2]))
                    .allowsHitTesting(false)

                    Text(firstStop.label(isChinese: l10n.isChinese))
                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.gold)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(ObsidianTheme.bgDeep.opacity(0.92), in: Capsule(style: .continuous))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(ObsidianTheme.gold.opacity(0.38), lineWidth: 0.6)
                        )
                        .position(x: labelPos.x, y: labelPos.y)
                }

                // Pulsing coordinate beacon with specular inner jewel core
                ZStack {
                    Circle()
                        .fill(accent.opacity(pulseActive ? 0.14 : 0.34))
                        .frame(width: pulseActive ? 34 : 18, height: pulseActive ? 34 : 18)
                    Circle()
                        .strokeBorder(accent.opacity(0.82), lineWidth: 1.25)
                        .frame(width: 17, height: 17)
                    Circle()
                        .fill(accent)
                        .frame(width: 9, height: 9)
                        .shadow(color: accent.opacity(0.95), radius: 7)
                    Circle()
                        .fill(Color.white.opacity(0.90))
                        .frame(width: 3.5, height: 3.5)
                }
                .position(x: beaconPoint.x, y: beaconPoint.y)
            }
        }
    }

    private func mappedPoint(for coord: QuadrantCoordinate, in plotRect: CGRect) -> CGPoint {
        RegimeCompassGeometry.plotPoint(for: coord, in: plotRect)
    }

    private func drawChronographTicks(in context: GraphicsContext, rect: CGRect) {
        let hDivisions = 20
        for step in 1..<hDivisions {
            let x = rect.minX + (rect.width * CGFloat(step) / CGFloat(hDivisions))
            let isMajor = step % 5 == 0
            let tickLen: CGFloat = isMajor ? 5.5 : 2.8
            let color = isMajor ? ObsidianTheme.gold.opacity(0.42) : Color.white.opacity(0.16)
            let width: CGFloat = isMajor ? 0.9 : 0.6

            var topTick = Path()
            topTick.move(to: CGPoint(x: x, y: rect.minY))
            topTick.addLine(to: CGPoint(x: x, y: rect.minY + tickLen))
            context.stroke(topTick, with: .color(color), lineWidth: width)

            var bottomTick = Path()
            bottomTick.move(to: CGPoint(x: x, y: rect.maxY))
            bottomTick.addLine(to: CGPoint(x: x, y: rect.maxY - tickLen))
            context.stroke(bottomTick, with: .color(color), lineWidth: width)
        }

        let vDivisions = 16
        for step in 1..<vDivisions {
            let y = rect.minY + (rect.height * CGFloat(step) / CGFloat(vDivisions))
            let isMajor = step % 4 == 0
            let tickLen: CGFloat = isMajor ? 5.5 : 2.8
            let color = isMajor ? ObsidianTheme.gold.opacity(0.42) : Color.white.opacity(0.16)
            let width: CGFloat = isMajor ? 0.9 : 0.6

            var leftTick = Path()
            leftTick.move(to: CGPoint(x: rect.minX, y: y))
            leftTick.addLine(to: CGPoint(x: rect.minX + tickLen, y: y))
            context.stroke(leftTick, with: .color(color), lineWidth: width)

            var rightTick = Path()
            rightTick.move(to: CGPoint(x: rect.maxX, y: y))
            rightTick.addLine(to: CGPoint(x: rect.maxX - tickLen, y: y))
            context.stroke(rightTick, with: .color(color), lineWidth: width)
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
        // Walk backwards to find a non-degenerate tangent anchor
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
        // Place tip just behind Today's outer beacon ring
        let tip = CGPoint(x: end.x - ux * 10.5, y: end.y - uy * 10.5)
        let arrowLen: CGFloat = 6.2
        let halfWing: CGFloat = 3.4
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
            .font(.system(size: 8.5, weight: active ? .bold : .medium, design: .monospaced))
            .foregroundStyle(active ? color : ObsidianTheme.textMuted.opacity(0.75))
    }
}

// MARK: - Subcomponents

private struct MetricGaugeTile: View {
    let title: String
    let displayValue: String
    let rangeTag: String
    let normalizedProgress: Double
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .tracking(0.6)
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(displayValue)
                .font(.system(.title3, design: .monospaced).weight(.bold))
                .foregroundStyle(ObsidianTheme.textPrimary)
                .contentTransition(.numericText())

            GeometryReader { geo in
                let clamped = min(max(normalizedProgress, 0.05), 1.0)
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.bgHighlight)
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [accent.opacity(0.72), accent],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * clamped)
                        .shadow(color: accent.opacity(0.45), radius: 3)
                }
            }
            .frame(height: 5.5)

            Text(rangeTag)
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)
        }
        .obsidianCard(padding: 11, cornerRadius: 12)
    }
}

private struct DivergenceSignalCard: View {
    let signal: DivergenceSignal
    let l10n: L10n
    let onTap: () -> Void

    var body: some View {
        let color = ObsidianTheme.severityColor(signal.severity)
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(color)
                    .frame(width: 3.5)

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(signal.code)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(color)
                        Spacer()
                        Text(signal.metricTag)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(ObsidianTheme.bgPanel, in: Capsule())
                    }

                    Text(l10n.divergenceTitle(signal))
                        .font(.system(.subheadline, design: .default).weight(.semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .multilineTextAlignment(.leading)

                    Text(l10n.divergenceDetail(signal))
                        .font(.system(.caption, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .obsidianCard(padding: 12, cornerRadius: 13, accentBorder: color.opacity(0.28))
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
        let catColor = ObsidianTheme.categoryAccent(quote.asset.category)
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
                    HStack(alignment: .center, spacing: 5) {
                        Text(quote.asset.shortTicker)
                            .font(.system(.subheadline, design: .monospaced).weight(.bold))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                        Text(l10n.categoryTitle(quote.asset.category))
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundStyle(catColor)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(catColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                        Spacer(minLength: 22)
                    }

                    Text(l10n.assetName(quote.asset))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .lineLimit(1)

                    Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                        .font(.system(.headline, design: .monospaced).weight(.bold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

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
                                    colors: [deltaColor.opacity(0.28), deltaColor.opacity(0.0)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )

                            LineMark(
                                x: .value("T", point.date),
                                y: .value("Close", point.close)
                            )
                            .interpolationMethod(.catmullRom)
                            .lineStyle(StrokeStyle(lineWidth: 1.6))
                            .foregroundStyle(deltaColor)
                        }
                        .chartXAxis(.hidden)
                        .chartYAxis(.hidden)
                        .chartYScale(domain: yLow...yHigh)
                        .frame(height: 34)
                    }

                    HStack(alignment: .center, spacing: 4) {
                        Text(primaryBadgeText)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(deltaColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(deltaColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)

                        Spacer(minLength: 2)

                        Text(secondaryBadgeText)
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
                .obsidianCard(
                    padding: 12,
                    cornerRadius: 14,
                    accentBorder: isPinned ? ObsidianTheme.gold.opacity(0.55) : nil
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
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isPinned ? ObsidianTheme.gold : ObsidianTheme.textMuted.opacity(0.65))
                    .frame(width: 26, height: 26)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
            .padding(.trailing, 6)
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
        let border = isPinned ? ObsidianTheme.gold.opacity(0.78) : ObsidianTheme.heatmapTileBorder(changePercent: metricPct)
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
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 4) {
                        Text(quote.asset.shortTicker)
                            .font(.system(.subheadline, design: .monospaced).weight(.heavy))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                        Text(metricPeriod == .oneDay ? l10n.oneDayLabel : l10n.thirtyDayLabel)
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .padding(.horizontal, 4.5)
                            .padding(.vertical, 1.5)
                            .background(ObsidianTheme.bgDeep.opacity(0.55), in: Capsule(style: .continuous))
                        Spacer(minLength: 20)
                    }

                    Text(deltaDisplay)
                        .font(.system(size: 20, weight: .heavy, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textPrimary.opacity(0.92))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer(minLength: 4)
                        Text(l10n.assetName(quote.asset))
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .lineLimit(1)
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule(style: .continuous)
                                .fill(ObsidianTheme.bgDeep.opacity(0.45))
                            Capsule(style: .continuous)
                                .fill(accentText)
                                .frame(width: max(geo.size.width * CGFloat(max(intensity, 0.08)), 6))
                        }
                    }
                    .frame(height: 3.5)
                }
                .padding(11)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(ObsidianTheme.bgElevated)
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(fill)
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(border, lineWidth: isPinned ? 1.2 : 0.9)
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
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(isPinned ? ObsidianTheme.gold : ObsidianTheme.textPrimary.opacity(0.55))
                    .frame(width: 26, height: 26)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 5)
            .padding(.trailing, 5)
            .accessibilityLabel(isPinned ? l10n.unpinAssetAction : l10n.pinAssetAction)
        }
    }
}
