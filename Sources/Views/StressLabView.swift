import Charts
import SwiftUI

@MainActor
public struct StressLabView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }
    private var sim: StressSimulationResult { viewModel.simulation }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerRow
                    scenarioPresetsStrip
                    shockSlidersCard
                    regimeTransitionCard
                    impulseBarChartCard
                    correlationMatrixCard
                    educationalDisclaimerCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 40)
                .frame(maxWidth: horizontalSizeClass == .regular ? 1040 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: - Header

    private var headerRow: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(ObsidianTheme.amber)
                        .frame(width: 4, height: 16)
                    Text(l10n.stressLabTitle)
                        .font(.system(.headline, design: .monospaced).weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
                Text(l10n.stressLabSubtitle)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
            }

            Spacer()

            Button {
                viewModel.resetShocks()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 11, weight: .bold))
                    Text(l10n.resetButton)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                }
                .foregroundStyle(viewModel.shocks.isNeutral ? ObsidianTheme.textMuted : ObsidianTheme.amber)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.bgElevated)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(viewModel.shocks.isNeutral ? ObsidianTheme.hairline : ObsidianTheme.amberHairline, lineWidth: 0.75)
                        )
                )
            }
            .disabled(viewModel.shocks.isNeutral)
            .accessibilityIdentifier("stress_reset_button")
        }
    }

    // MARK: - 5 One-Tap Scenario Presets

    private var scenarioPresetsStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(l10n.scenarioPresetsTitle)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(0.9)
                .foregroundStyle(ObsidianTheme.textSecondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 11) {
                    ForEach(StressEngine.presets) { preset in
                        let isSelected = viewModel.activePresetID == preset.id
                        Button {
                            viewModel.applyPreset(preset)
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(preset.tag(isChinese: l10n.isChinese))
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(isSelected ? ObsidianTheme.bgDeep : ObsidianTheme.amber)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2.5)
                                    .background(
                                        isSelected ? ObsidianTheme.amber : ObsidianTheme.amber.opacity(0.14),
                                        in: Capsule(style: .continuous)
                                    )

                                Text(preset.title(isChinese: l10n.isChinese))
                                    .font(.system(.subheadline, design: .default).weight(.bold))
                                    .foregroundStyle(ObsidianTheme.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.88)

                                Text(preset.subtitle(isChinese: l10n.isChinese))
                                    .font(.system(size: 11.5))
                                    .lineSpacing(1.8)
                                    .foregroundStyle(ObsidianTheme.textSecondary)
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)

                                Spacer(minLength: 0)
                            }
                            .frame(minWidth: 228, maxWidth: 228, minHeight: 86, alignment: .topLeading)
                            .obsidianCard(
                                padding: 13,
                                cornerRadius: 14,
                                accentBorder: isSelected ? ObsidianTheme.amber : nil,
                                background: isSelected ? ObsidianTheme.bgPanel : ObsidianTheme.bgElevated
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("preset_\(preset.id)")
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    // MARK: - 3 Tactile CoreHaptics Sliders

    private var shockSlidersCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(l10n.shockControlsTitle)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(0.9)
                .foregroundStyle(ObsidianTheme.textMuted)

            // Rate Shock Slider (-150 ... +150 bps)
            ShockSliderRow(
                title: l10n.rateShockLabel,
                valueLabel: MacroFormatting.signedBps(viewModel.shocks.rateShockBps, decimals: 0),
                minLabel: "-150 bps",
                maxLabel: "+150 bps",
                value: Binding(
                    get: { viewModel.shocks.rateShockBps },
                    set: { viewModel.setRateShock($0) }
                ),
                range: -150...150,
                step: 5,
                accent: ObsidianTheme.cyan
            )
            .accessibilityIdentifier("slider_rate_shock")

            Divider().overlay(ObsidianTheme.hairline)

            // Oil Shock Slider (-40 ... +60%)
            ShockSliderRow(
                title: l10n.oilShockLabel,
                valueLabel: MacroFormatting.signedPercent(viewModel.shocks.oilShockPercent, decimals: 0),
                minLabel: "-40%",
                maxLabel: "+60%",
                value: Binding(
                    get: { viewModel.shocks.oilShockPercent },
                    set: { viewModel.setOilShock($0) }
                ),
                range: -40...60,
                step: 2,
                accent: ObsidianTheme.amber
            )
            .accessibilityIdentifier("slider_oil_shock")

            Divider().overlay(ObsidianTheme.hairline)

            // VIX Shock Slider (-10 ... +35 pts)
            ShockSliderRow(
                title: l10n.vixShockLabel,
                valueLabel: String(format: "%+.0f pts", viewModel.shocks.vixShockPoints),
                minLabel: "-10 pts",
                maxLabel: "+35 pts",
                value: Binding(
                    get: { viewModel.shocks.vixShockPoints },
                    set: { viewModel.setVixShock($0) }
                ),
                range: -10...35,
                step: 1,
                accent: ObsidianTheme.crimson
            )
            .accessibilityIdentifier("slider_vix_shock")
        }
        .obsidianCard(padding: 14, cornerRadius: 15)
    }

    // MARK: - Projected Regime Shift

    private var regimeTransitionCard: some View {
        let baseRegime = viewModel.assessment.regime
        let projRegime = sim.projectedRegime.regime
        let baseColor = ObsidianTheme.regimeColor(baseRegime)
        let projColor = ObsidianTheme.regimeColor(projRegime)

        return VStack(alignment: .leading, spacing: 11) {
            Text(l10n.regimeTransitionTitle)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(0.9)
                .foregroundStyle(ObsidianTheme.textMuted)

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(l10n.currentLabel)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(l10n.regimeShortTag(baseRegime))
                        .font(.system(.subheadline, design: .monospaced).weight(.bold))
                        .foregroundStyle(baseColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(11)
                .background(ObsidianTheme.bgPanel, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.75)
                )

                Image(systemName: "arrow.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(ObsidianTheme.amber)

                VStack(alignment: .leading, spacing: 3) {
                    Text(l10n.simulatedLabel)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(l10n.regimeShortTag(projRegime))
                        .font(.system(.subheadline, design: .monospaced).weight(.bold))
                        .foregroundStyle(projColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(11)
                .background(
                    LinearGradient(
                        colors: [projColor.opacity(0.20), projColor.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(projColor.opacity(0.45), lineWidth: 0.9)
                )
            }

            HStack(spacing: 8) {
                deltaChip(
                    label: l10n.liquidityLabel,
                    value: Int(sim.projectedRegime.liquidityScore.rounded()),
                    delta: Int((sim.projectedRegime.liquidityScore - viewModel.assessment.liquidityScore).rounded())
                )
                deltaChip(
                    label: l10n.growthLabel,
                    value: Int(sim.projectedRegime.growthScore.rounded()),
                    delta: Int((sim.projectedRegime.growthScore - viewModel.assessment.growthScore).rounded())
                )
                deltaChip(
                    label: l10n.stressLabel,
                    value: Int(sim.projectedRegime.stressScore.rounded()),
                    delta: Int((sim.projectedRegime.stressScore - viewModel.assessment.stressScore).rounded())
                )
            }
        }
        .obsidianCard(padding: 15, cornerRadius: 15, accentBorder: projColor.opacity(0.36))
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(
                    RadialGradient(
                        colors: [projColor.opacity(0.11), Color.clear],
                        center: .topTrailing,
                        startRadius: 8,
                        endRadius: 210
                    )
                )
                .allowsHitTesting(false)
        )
    }

    private func deltaChip(label: String, value: Int, delta: Int) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)
            Text("\(value)")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textPrimary)
            if delta != 0 {
                Text(String(format: "(%+d)", delta))
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(delta > 0 ? ObsidianTheme.emerald : ObsidianTheme.crimson)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .padding(.horizontal, 6)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity)
        .background(ObsidianTheme.bgPanel.opacity(0.75), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.6)
        )
    }

    // MARK: - Diverging Horizontal BarMark Impulse Chart

    private var impulseBarChartCard: some View {
        let sorted = sim.impulsesSortedByReturn
        let maxAbs = sorted.map { abs($0.projectedReturnPercent) }.max() ?? 0.0
        let axisBound = max(8.0, ceil(maxAbs * 1.48))

        return VStack(alignment: .leading, spacing: 10) {
            Text(l10n.impulseChartTitle)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(ObsidianTheme.textMuted)

            if let headline = sim.impactHeadline(isChinese: l10n.isChinese) {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(ObsidianTheme.gold)
                    Text(headline)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ObsidianTheme.bgPanel, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(ObsidianTheme.amberHairline, lineWidth: 0.75)
                )
            } else if viewModel.shocks.isNeutral {
                Text(l10n.neutralImpulseHint)
                    .font(.system(.caption, design: .default))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .padding(.vertical, 6)
            }

            Chart {
                RuleMark(x: .value("Zero", 0.0))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .foregroundStyle(ObsidianTheme.hairlineStrong)

                ForEach(sorted) { item in
                    let positive = item.projectedReturnPercent >= 0
                    BarMark(
                        xStart: .value("Baseline", 0.0),
                        xEnd: .value("Impulse", item.projectedReturnPercent),
                        y: .value("Asset", item.asset.shortTicker)
                    )
                    .cornerRadius(4)
                    .foregroundStyle(
                        abs(item.projectedReturnPercent) < 0.05
                            ? ObsidianTheme.textMuted.opacity(0.4)
                            : (positive ? ObsidianTheme.emerald : ObsidianTheme.crimson)
                    )
                    .annotation(position: positive ? .trailing : .leading, alignment: .center, spacing: 4) {
                        Text(impulseAnnotation(for: item))
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                    }
                }
            }
            .chartXScale(domain: -axisBound...axisBound)
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 5)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        .foregroundStyle(ObsidianTheme.hairline)
                    AxisValueLabel {
                        if let v = value.as(Double.self) {
                            Text(String(format: "%+.0f%%", v))
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.textMuted)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { _ in
                    AxisValueLabel()
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
            }
            .frame(height: 296)
            .accessibilityIdentifier("stress_impulse_chart")
        }
        .obsidianCard(padding: 14, cornerRadius: 15)
    }

    private func impulseAnnotation(for item: AssetImpulseResult) -> String {
        if let bps = item.projectedYieldBpsChange, abs(bps) >= 0.5 {
            return MacroFormatting.signedBps(bps, decimals: 0)
        }
        return MacroFormatting.signedPercent(item.projectedReturnPercent, decimals: 1)
    }

    // MARK: - Interactive 8x8 Correlation Matrix

    private var correlationMatrixCard: some View {
        let assets = MacroAssetID.coreEight
        let insight = viewModel.selectedCorrelationInsight
        let cellHeight: CGFloat = horizontalSizeClass == .regular ? 36 : 28

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(l10n.correlationMatrixTitle)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.textMuted)
                Spacer()
                Text(l10n.correlationTapHint)
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.amber)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            VStack(spacing: 3) {
                // Column headers
                HStack(spacing: 3) {
                    Text("")
                        .frame(width: 34)
                    ForEach(assets) { col in
                        Text(shortMatrixHeader(col))
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                }

                ForEach(assets) { row in
                    HStack(spacing: 3) {
                        Text(shortMatrixHeader(row))
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .frame(width: 34, alignment: .leading)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        ForEach(assets) { col in
                            let r = StressEngine.correlation(between: row, and: col)
                            let isSelected = (viewModel.selectedCorrRow == row && viewModel.selectedCorrCol == col)
                            Button {
                                viewModel.selectCorrelation(row: row, col: col)
                            } label: {
                                Text(row == col ? "1.0" : String(format: "%+.2f", r).replacingOccurrences(of: "0.", with: "."))
                                    .font(.system(size: 8.5, weight: isSelected ? .heavy : .semibold, design: .monospaced))
                                    .foregroundStyle(ObsidianTheme.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.65)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: cellHeight)
                                    .background(
                                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                                            .fill(row == col ? ObsidianTheme.bgHighlight : ObsidianTheme.correlationCellColor(r))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                                            .strokeBorder(isSelected ? ObsidianTheme.gold : Color.clear, lineWidth: 1.5)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(row.shortTicker) vs \(col.shortTicker), correlation \(String(format: "%.2f", r))")
                        }
                    }
                }
            }

            // Selected pair plain-language explanation card
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("\(insight.row.shortTicker) × \(insight.col.shortTicker)")
                        .font(.system(.subheadline, design: .monospaced).weight(.bold))
                        .foregroundStyle(ObsidianTheme.gold)
                    Spacer()
                    Text(String(format: "r = %+.2f", insight.coefficient))
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.deltaColor(insight.coefficient))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(ObsidianTheme.bgDeep, in: Capsule())
                }

                Text(insight.explanation(isChinese: l10n.isChinese))
                    .font(.system(.caption, design: .default))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(11)
            .background(ObsidianTheme.bgPanel, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(ObsidianTheme.amberHairline, lineWidth: 0.75)
            )
        }
        .obsidianCard(padding: 14, cornerRadius: 15)
    }

    private func shortMatrixHeader(_ asset: MacroAssetID) -> String {
        asset == .us10y ? "10Y" : asset.shortTicker
    }

    // MARK: - Educational Simulation Disclaimer

    private var educationalDisclaimerCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 14))
                .foregroundStyle(ObsidianTheme.textMuted)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 3) {
                Text(l10n.stressDisclaimerTitle)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                Text(l10n.stressDisclaimerBody)
                    .font(.system(size: 11))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .obsidianCard(padding: 12, cornerRadius: 12, background: ObsidianTheme.bgElevated.opacity(0.7))
    }
}

private struct ShockSliderRow: View {
    let title: String
    let valueLabel: String
    let minLabel: String
    let maxLabel: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                Spacer()
                Text(valueLabel)
                    .font(.system(.subheadline, design: .monospaced).weight(.bold))
                    .foregroundStyle(abs(value) < 0.1 ? ObsidianTheme.textSecondary : accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(ObsidianTheme.bgPanel, in: Capsule())
                    .contentTransition(.numericText())
            }

            Slider(value: $value, in: range, step: step)
                .tint(accent)

            HStack {
                Text(minLabel)
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                Spacer()
                Text("0")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                Spacer()
                Text(maxLabel)
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
            }
        }
    }
}
