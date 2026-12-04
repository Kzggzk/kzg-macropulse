import Charts
import SwiftUI

@MainActor
public struct RadarView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulseActive = false
    @State private var showRegimeDetail = false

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
                .padding(.bottom, 28)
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
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(l10n.regimeCompassTitle)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .tracking(1.1)
                        .foregroundStyle(ObsidianTheme.textMuted)

                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(l10n.regimeTitle(assessment.regime))
                            .font(.system(.title3, design: .default).weight(.bold))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                        Text(assessment.regime.code)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(regimeColor)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(regimeColor.opacity(0.14), in: Capsule())
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(l10n.confidenceLabel)
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text("\(Int(assessment.confidence.rounded()))%")
                        .font(.system(.subheadline, design: .monospaced).weight(.bold))
                        .foregroundStyle(ObsidianTheme.gold)
                        .contentTransition(.numericText())
                }
            }

            RegimeCompassCanvas(
                coordinate: assessment.coordinate,
                regime: assessment.regime,
                l10n: l10n,
                pulseActive: pulseActive
            )
            .frame(height: horizontalSizeClass == .regular ? 240 : 210)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(l10n.regimeCompassTitle): \(l10n.regimeTitle(assessment.regime))")
            .accessibilityIdentifier("radar_regime_compass")

            Button {
                HapticsManager.shared.playSelection()
                withAnimation(.easeInOut(duration: 0.22)) {
                    showRegimeDetail.toggle()
                }
            } label: {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: showRegimeDetail ? "chevron.up.circle.fill" : "info.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(regimeColor)
                        .padding(.top, 1)
                    Text(l10n.regimeDescription(assessment.regime))
                        .font(.system(.caption, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(showRegimeDetail ? nil : 2)
                    Spacer(minLength: 0)
                }
                .padding(10)
                .background(ObsidianTheme.bgPanel.opacity(0.85), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .obsidianCard(padding: 14, cornerRadius: 16, accentBorder: regimeColor.opacity(0.32))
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
            let dotX = center.x + CGFloat(coordinate.x) * (plotRect.width * 0.48)
            let dotY = center.y - CGFloat(coordinate.y) * (plotRect.height * 0.48)
            let accent = ObsidianTheme.regimeColor(regime)

            ZStack {
                Canvas { context, _ in
                    let halfW = plotRect.width / 2
                    let halfH = plotRect.height / 2

                    // Subtle semantic quadrant fills
                    let q1 = CGRect(x: center.x, y: plotRect.minY, width: halfW, height: halfH)
                    let q2 = CGRect(x: plotRect.minX, y: plotRect.minY, width: halfW, height: halfH)
                    let q3 = CGRect(x: plotRect.minX, y: center.y, width: halfW, height: halfH)
                    let q4 = CGRect(x: center.x, y: center.y, width: halfW, height: halfH)

                    context.fill(Path(q1), with: .color(ObsidianTheme.emerald.opacity(regime == .expansion ? 0.13 : 0.045)))
                    context.fill(Path(q2), with: .color(ObsidianTheme.cyan.opacity(regime == .stagflation ? 0.13 : 0.045)))
                    context.fill(Path(q3), with: .color(ObsidianTheme.crimson.opacity(regime == .panicFlush ? 0.14 : 0.045)))
                    context.fill(Path(q4), with: .color(ObsidianTheme.amber.opacity(regime == .reflation ? 0.14 : 0.045)))

                    // Outer border
                    let borderPath = Path(roundedRect: plotRect, cornerRadius: 10)
                    context.stroke(borderPath, with: .color(ObsidianTheme.hairlineStrong), lineWidth: 0.75)

                    // Concentric radar rings (echoing AppIcon obsidian dial)
                    let maxRadius = min(halfW, halfH) * 0.92
                    for factor in [0.34, 0.67, 1.0] {
                        let r = maxRadius * factor
                        let ringRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                        context.stroke(
                            Path(ellipseIn: ringRect),
                            with: .color(Color.white.opacity(0.06)),
                            style: StrokeStyle(lineWidth: 0.75, dash: factor < 1.0 ? [3, 4] : [])
                        )
                    }

                    // Orthogonal crosshairs
                    var hAxis = Path()
                    hAxis.move(to: CGPoint(x: plotRect.minX, y: center.y))
                    hAxis.addLine(to: CGPoint(x: plotRect.maxX, y: center.y))
                    context.stroke(hAxis, with: .color(Color.white.opacity(0.18)), lineWidth: 0.9)

                    var vAxis = Path()
                    vAxis.move(to: CGPoint(x: center.x, y: plotRect.minY))
                    vAxis.addLine(to: CGPoint(x: center.x, y: plotRect.maxY))
                    context.stroke(vAxis, with: .color(Color.white.opacity(0.18)), lineWidth: 0.9)

                    // Dashed vector ray from origin to current coordinate
                    var vectorRay = Path()
                    vectorRay.move(to: center)
                    vectorRay.addLine(to: CGPoint(x: dotX, y: dotY))
                    context.stroke(
                        vectorRay,
                        with: .color(accent.opacity(0.55)),
                        style: StrokeStyle(lineWidth: 1.25, dash: [4, 3])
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
                .padding(.horizontal, padX + 8)
                .padding(.vertical, padY + 6)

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
                        .foregroundStyle(ObsidianTheme.textMuted.opacity(0.85))
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(ObsidianTheme.bgDeep.opacity(0.75), in: RoundedRectangle(cornerRadius: 3, style: .continuous))
                    Spacer()
                    Text(l10n.axisGrowthRight)
                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted.opacity(0.85))
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(ObsidianTheme.bgDeep.opacity(0.75), in: RoundedRectangle(cornerRadius: 3, style: .continuous))
                }
                .padding(.horizontal, padX + 6)

                // Pulsing coordinate beacon
                ZStack {
                    Circle()
                        .fill(accent.opacity(pulseActive ? 0.14 : 0.32))
                        .frame(width: pulseActive ? 34 : 18, height: pulseActive ? 34 : 18)
                    Circle()
                        .strokeBorder(accent.opacity(0.75), lineWidth: 1.25)
                        .frame(width: 16, height: 16)
                    Circle()
                        .fill(accent)
                        .frame(width: 8, height: 8)
                        .shadow(color: accent.opacity(0.9), radius: 6)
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
                let clamped = min(max(normalizedProgress, 0.04), 1.0)
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.bgHighlight)
                    Capsule(style: .continuous)
                        .fill(accent)
                        .frame(width: geo.size.width * clamped)
                }
            }
            .frame(height: 5)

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
