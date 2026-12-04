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
                .padding(.bottom, 38)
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

    // MARK: - 4-Quadrant Interactive Regime Compass

    private var regimeCompassCard: some View {
        let confidenceFrac = min(max(assessment.confidence / 100.0, 0.1), 1.0)

        return VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(l10n.regimeCompassTitle)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundStyle(ObsidianTheme.textMuted)

                    Text(l10n.regimeTitle(assessment.regime))
                        .font(.system(size: 21, weight: .bold, design: .default))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)

                    HStack(spacing: 5) {
                        Circle()
                            .fill(regimeColor)
                            .frame(width: 5.5, height: 5.5)
                            .shadow(color: regimeColor.opacity(0.9), radius: 3)
                        Text(assessment.regime.code)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .tracking(0.6)
                            .foregroundStyle(regimeColor)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3.5)
                    .background(regimeColor.opacity(0.14), in: Capsule(style: .continuous))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(regimeColor.opacity(0.36), lineWidth: 0.75)
                    )
                }

                Spacer(minLength: 6)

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
                l10n: l10n,
                pulseActive: pulseActive
            )
            .frame(height: horizontalSizeClass == .regular ? 252 : 224)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(l10n.regimeCompassTitle): \(l10n.regimeTitle(assessment.regime))")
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

            VStack(spacing: 8) {
                ForEach(assessment.divergences.prefix(3)) { signal in
                    DivergenceSignalCard(signal: signal, l10n: l10n) {
                        viewModel.selectAsset(signal.primaryAsset)
                    }
                }
            }
        }
    }

    // MARK: - 10-Asset Global Pulse Grid

    private var assetPulseGridSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(l10n.livePulseGridTitle)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                Spacer()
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

            LazyVGrid(columns: gridColumns, spacing: 10) {
                ForEach(MacroAssetID.allCases) { assetID in
                    let quote = viewModel.quote(for: assetID)
                    AssetPulseTile(quote: quote, l10n: l10n) {
                        viewModel.selectAsset(assetID)
                    }
                    .accessibilityIdentifier("asset_tile_\(assetID.shortTicker)")
                }
            }
        }
    }
}

// MARK: - Precision 4-Quadrant Canvas

private struct RegimeCompassCanvas: View {
    let coordinate: QuadrantCoordinate
    let regime: MacroRegime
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
            // Keep beacon inside 0.15...0.85 safe corridor (0.18...0.82 Y) so it never overlaps quadrant corner labels
            let normX = min(max(0.5 + coordinate.x * 0.34, 0.15), 0.85)
            let normY = min(max(0.5 - coordinate.y * 0.31, 0.18), 0.82)
            let dotX = plotRect.minX + plotRect.width * CGFloat(normX)
            let dotY = plotRect.minY + plotRect.height * CGFloat(normY)
            let accent = ObsidianTheme.regimeColor(regime)

            ZStack {
                Canvas { context, _ in
                    let halfW = plotRect.width / 2
                    let halfH = plotRect.height / 2
                    let borderPath = Path(roundedRect: plotRect, cornerRadius: 11)

                    context.drawLayer { layer in
                        layer.clip(to: borderPath)

                        // Subtle semantic quadrant fills clipped cleanly to rounded border
                        let q1 = CGRect(x: center.x, y: plotRect.minY, width: halfW, height: halfH)
                        let q2 = CGRect(x: plotRect.minX, y: plotRect.minY, width: halfW, height: halfH)
                        let q3 = CGRect(x: plotRect.minX, y: center.y, width: halfW, height: halfH)
                        let q4 = CGRect(x: center.x, y: center.y, width: halfW, height: halfH)

                        layer.fill(Path(q1), with: .color(ObsidianTheme.emerald.opacity(regime == .expansion ? 0.14 : 0.04)))
                        layer.fill(Path(q2), with: .color(ObsidianTheme.cyan.opacity(regime == .stagflation ? 0.14 : 0.04)))
                        layer.fill(Path(q3), with: .color(ObsidianTheme.crimson.opacity(regime == .panicFlush ? 0.15 : 0.04)))
                        layer.fill(Path(q4), with: .color(ObsidianTheme.amber.opacity(regime == .reflation ? 0.15 : 0.04)))

                        // Ambient radial glow behind active beacon coordinate
                        let beaconCenter = CGPoint(x: dotX, y: dotY)
                        let glowRadius = max(plotRect.width, plotRect.height) * 0.42
                        layer.fill(
                            borderPath,
                            with: .radialGradient(
                                Gradient(colors: [accent.opacity(0.24), accent.opacity(0.06), Color.clear]),
                                center: beaconCenter,
                                startRadius: 4,
                                endRadius: glowRadius
                            )
                        )

                        // Concentric radar rings (echoing AppIcon obsidian dial)
                        let maxRadius = min(halfW, halfH) * 0.90
                        for factor in [0.34, 0.67, 1.0] {
                            let r = maxRadius * factor
                            let ringRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                            layer.stroke(
                                Path(ellipseIn: ringRect),
                                with: .color(Color.white.opacity(factor == 1.0 ? 0.08 : 0.055)),
                                style: StrokeStyle(lineWidth: 0.75, dash: factor < 1.0 ? [3, 4] : [])
                            )
                        }

                        // Orthogonal crosshairs
                        var hAxis = Path()
                        hAxis.move(to: CGPoint(x: plotRect.minX, y: center.y))
                        hAxis.addLine(to: CGPoint(x: plotRect.maxX, y: center.y))
                        layer.stroke(hAxis, with: .color(Color.white.opacity(0.18)), lineWidth: 0.9)

                        var vAxis = Path()
                        vAxis.move(to: CGPoint(x: center.x, y: plotRect.minY))
                        vAxis.addLine(to: CGPoint(x: center.x, y: plotRect.maxY))
                        layer.stroke(vAxis, with: .color(Color.white.opacity(0.18)), lineWidth: 0.9)

                        // Origin precision crosshair jewel
                        let originRect = CGRect(x: center.x - 2.5, y: center.y - 2.5, width: 5, height: 5)
                        layer.fill(Path(ellipseIn: originRect), with: .color(Color.white.opacity(0.32)))

                        // Dashed vector ray from origin to current coordinate
                        var vectorRay = Path()
                        vectorRay.move(to: center)
                        vectorRay.addLine(to: beaconCenter)
                        layer.stroke(
                            vectorRay,
                            with: .color(accent.opacity(0.62)),
                            style: StrokeStyle(lineWidth: 1.35, dash: [4, 3])
                        )
                    }

                    // Outer top-lit anodized border
                    context.stroke(
                        borderPath,
                        with: .linearGradient(
                            Gradient(colors: [ObsidianTheme.specularTop, ObsidianTheme.specularBottom]),
                            startPoint: CGPoint(x: plotRect.midX, y: plotRect.minY),
                            endPoint: CGPoint(x: plotRect.midX, y: plotRect.maxY)
                        ),
                        lineWidth: 0.9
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
                .padding(.horizontal, padX + 9)
                .padding(.vertical, padY + 7)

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
                .padding(.horizontal, padX + 7)

                // Pulsing coordinate beacon with specular inner jewel core
                ZStack {
                    Circle()
                        .fill(accent.opacity(pulseActive ? 0.14 : 0.34))
                        .frame(width: pulseActive ? 34 : 18, height: pulseActive ? 34 : 18)
                    Circle()
                        .strokeBorder(accent.opacity(0.80), lineWidth: 1.25)
                        .frame(width: 17, height: 17)
                    Circle()
                        .fill(accent)
                        .frame(width: 9, height: 9)
                        .shadow(color: accent.opacity(0.95), radius: 7)
                    Circle()
                        .fill(Color.white.opacity(0.88))
                        .frame(width: 3.5, height: 3.5)
                }
                .position(x: dotX, y: dotY)
            }
        }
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
    let l10n: L10n
    let onTap: () -> Void

    var body: some View {
        let deltaColor = ObsidianTheme.deltaColor(quote.change1D)
        let catColor = ObsidianTheme.categoryAccent(quote.asset.category)
        let points = quote.history
        let closes = points.map(\.close)
        let rawMin = closes.min() ?? quote.price
        let rawMax = closes.max() ?? quote.price
        let span = max(rawMax - rawMin, max(abs(quote.price) * 0.005, 0.01))
        let yLow = rawMin - span * 0.12
        let yHigh = rawMax + span * 0.12

        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .center) {
                    Text(quote.asset.shortTicker)
                        .font(.system(.subheadline, design: .monospaced).weight(.bold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                    Spacer()
                    Text(l10n.categoryTitle(quote.asset.category))
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(catColor)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(catColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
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
                    Text(MacroFormatting.primaryDelta(for: quote))
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(deltaColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(deltaColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 5, style: .continuous))

                    Spacer(minLength: 2)

                    Text("\(l10n.thirtyDayLabel) \(MacroFormatting.signedPercent(quote.change30DPercent, decimals: 1))")
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .obsidianCard(padding: 12, cornerRadius: 14)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(l10n.assetName(quote.asset)), \(MacroFormatting.price(quote.price, asset: quote.asset)), \(l10n.oneDayLabel) \(MacroFormatting.primaryDelta(for: quote)), \(l10n.thirtyDayLabel) \(MacroFormatting.signedPercent(quote.change30DPercent, decimals: 1))")
        .accessibilityHint(l10n.tapForDetailHint)
    }
}
