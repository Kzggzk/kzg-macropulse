import Charts
import SwiftUI

@MainActor
public struct StressLabView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var isShowingSaveComposer: Bool = false
    @State private var customScenarioName: String = ""
    @State private var isMixExpanded: Bool = false

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }
    private var sim: StressSimulationResult { viewModel.simulation }
    private var mixResult: EducationalMixSensitivityResult { viewModel.educationalMixResult }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    headerRow
                    scenarioPresetsStrip
                    if !viewModel.savedScenarios.isEmpty {
                        savedScenariosStrip
                    }
                    if horizontalSizeClass == .regular {
                        HStack(alignment: .top, spacing: 14) {
                            shockSlidersCard
                                .frame(maxWidth: .infinity)
                            VStack(spacing: 14) {
                                regimeTransitionCard
                                educationalMixSimulatorCard
                            }
                            .frame(maxWidth: .infinity)
                        }
                        HStack(alignment: .top, spacing: 14) {
                            impulseBarChartCard
                                .frame(maxWidth: .infinity)
                            correlationMatrixCard
                                .frame(maxWidth: .infinity)
                        }
                    } else {
                        shockSlidersCard
                        regimeTransitionCard
                        impulseBarChartCard
                        educationalMixSimulatorCard
                        correlationMatrixCard
                    }
                    educationalDisclaimerCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 40)
                .frame(maxWidth: horizontalSizeClass == .regular ? 1080 : .infinity)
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
                isShowingSaveComposer = false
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

    // MARK: - Saved Custom Scenarios Recall Strip

    private var savedScenariosStrip: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(l10n.savedScenariosTitle)
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.gold)
                Spacer()
                Text("\(viewModel.savedScenarios.count)/\(CustomScenarioStore.maxSavedCount)")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(viewModel.savedScenarios) { scenario in
                        let isSelected = viewModel.activeCustomScenarioID == scenario.id
                        HStack(spacing: 0) {
                            Button {
                                viewModel.applySavedScenario(scenario)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(scenario.name)
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(isSelected ? ObsidianTheme.gold : ObsidianTheme.textPrimary)
                                        .lineLimit(1)
                                    Text(scenario.summaryTag)
                                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(ObsidianTheme.textSecondary)
                                        .lineLimit(1)
                                }
                                .padding(.leading, 10)
                                .padding(.trailing, 6)
                                .padding(.vertical, 7)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("saved_scenario_\(scenario.id)")

                            Button {
                                viewModel.deleteSavedScenario(id: scenario.id)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(ObsidianTheme.textMuted)
                                    .frame(width: 24, height: 28)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isSelected ? ObsidianTheme.bgPanel : ObsidianTheme.bgElevated)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(isSelected ? ObsidianTheme.gold : ObsidianTheme.hairlineStrong, lineWidth: isSelected ? 1.0 : 0.75)
                        )
                    }
                }
            }
        }
    }

    // MARK: - 4 Tactile CoreHaptics Sliders (US10Y, WTI, VIX, DXY)

    private var liveProjectedShiftStrip: some View {
        let baseCode = String(viewModel.assessment.regime.code.prefix(2))
        let projCode = String(sim.projectedRegime.regime.code.prefix(2))
        let projColor = ObsidianTheme.regimeColor(sim.projectedRegime.regime)
        let strVal = Int(sim.projectedRegime.stressScore.rounded())
        let strDelta = Int((sim.projectedRegime.stressScore - viewModel.assessment.stressScore).rounded())
        let liqDelta = Int((sim.projectedRegime.liquidityScore - viewModel.assessment.liquidityScore).rounded())
        let mixPct = mixResult.totalImpactPercent

        return HStack(spacing: 8) {
            if viewModel.shocks.isNeutral {
                Circle()
                    .fill(ObsidianTheme.textMuted)
                    .frame(width: 5.5, height: 5.5)
                Text(l10n.liveShiftNeutralLabel)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                Text("\(baseCode) · \(l10n.isChinese ? "压力" : "STR") \(strVal)")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
            } else {
                HStack(spacing: 4) {
                    Circle()
                        .fill(projColor)
                        .frame(width: 6, height: 6)
                    Text("\(baseCode) → \(projCode)")
                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        .foregroundStyle(projColor)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 2.5)
                .background(projColor.opacity(0.14), in: Capsule(style: .continuous))

                Text(
                    l10n.isChinese
                        ? "压力 \(strVal) (\(String(format: "%+d", strDelta)))"
                        : "STR \(strVal) (\(String(format: "%+d", strDelta)))"
                )
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(strDelta > 0 ? ObsidianTheme.crimson : ObsidianTheme.emerald)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

                if liqDelta != 0 {
                    Text(
                        l10n.isChinese
                            ? "流动 \(String(format: "%+d", liqDelta))"
                            : "LIQ \(String(format: "%+d", liqDelta))"
                    )
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(liqDelta > 0 ? ObsidianTheme.emerald : ObsidianTheme.amber)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }

                Spacer(minLength: 4)

                Text("\(l10n.isChinese ? "组合" : "MIX") \(MacroFormatting.signedPercent(mixPct, decimals: 1))")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.deltaColor(mixPct))
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ObsidianTheme.bgPanel, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(viewModel.shocks.isNeutral ? ObsidianTheme.hairline : projColor.opacity(0.40), lineWidth: 0.75)
        )
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("stress_live_shift_strip")
    }

    private var shockSlidersCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .center, spacing: 8) {
                Text(l10n.shockControlsTitle)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundStyle(ObsidianTheme.textMuted)

                Spacer()

                Button {
                    HapticsManager.shared.playSelection()
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isShowingSaveComposer.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "bookmark.fill")
                            .font(.system(size: 9.5, weight: .bold))
                        Text(l10n.saveScenarioButton)
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    }
                    .foregroundStyle(viewModel.shocks.isNeutral ? ObsidianTheme.textMuted : ObsidianTheme.gold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule(style: .continuous)
                            .fill(viewModel.shocks.isNeutral ? ObsidianTheme.bgPanel : ObsidianTheme.gold.opacity(0.14))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(viewModel.shocks.isNeutral ? ObsidianTheme.hairline : ObsidianTheme.gold.opacity(0.4), lineWidth: 0.7)
                    )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .disabled(viewModel.shocks.isNeutral)
                .accessibilityIdentifier("stress_save_setup_button")
            }

            liveProjectedShiftStrip

            if isShowingSaveComposer && !viewModel.shocks.isNeutral {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        TextField(
                            "",
                            text: $customScenarioName,
                            prompt: Text(l10n.scenarioNamePlaceholder).foregroundStyle(ObsidianTheme.textMuted)
                        )
                        .font(.system(size: 12.5))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(ObsidianTheme.bgDeep, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(ObsidianTheme.gold.opacity(0.4), lineWidth: 0.75)
                            )

                        Button {
                            viewModel.saveCurrentScenario(named: customScenarioName)
                            customScenarioName = ""
                            withAnimation(.easeInOut(duration: 0.2)) {
                                isShowingSaveComposer = false
                            }
                        } label: {
                            Text(l10n.confirmSaveButton)
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.bgDeep)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(ObsidianTheme.gold, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("stress_confirm_save_button")
                    }

                    Text(l10n.savedCountLimitNote)
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                }
                .padding(10)
                .background(ObsidianTheme.bgPanel, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // 1. Rate Shock Slider (-150 ... +150 bps)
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

            // 2. Oil Shock Slider (-40 ... +60%)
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

            // 3. VIX Shock Slider (-10 ... +35 pts)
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

            Divider().overlay(ObsidianTheme.hairline)

            // 4. US Dollar Index (DXY) Shock Slider (-10% ... +10%)
            ShockSliderRow(
                title: l10n.dxyShockLabel,
                valueLabel: MacroFormatting.signedPercent(viewModel.shocks.dxyShockPercent, decimals: 1),
                minLabel: "-10%",
                maxLabel: "+10%",
                value: Binding(
                    get: { viewModel.shocks.dxyShockPercent },
                    set: { viewModel.setDxyShock($0) }
                ),
                range: -10...10,
                step: 0.5,
                accent: ObsidianTheme.gold
            )
            .accessibilityIdentifier("slider_dxy_shock")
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

    // MARK: - Educational Multi-Asset Mix Sensitivity Simulator (Collapsible)

    private var educationalMixSimulatorCard: some View {
        let totalImpact = mixResult.totalImpactPercent
        let impactColor = ObsidianTheme.deltaColor(totalImpact)
        let norm = mixResult.normalizedMix

        return VStack(alignment: .leading, spacing: 11) {
            Button {
                HapticsManager.shared.playSelection()
                withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                    isMixExpanded.toggle()
                }
            } label: {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(l10n.mixSimulatorTitle)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .tracking(0.8)
                            .foregroundStyle(ObsidianTheme.gold)
                        Text(l10n.mixSimulatorSubtitle)
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }

                    Spacer(minLength: 6)

                    Text(MacroFormatting.signedPercent(totalImpact, decimals: 1))
                        .font(.system(size: 12.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(impactColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(impactColor.opacity(0.14), in: Capsule(style: .continuous))
                        .contentTransition(.numericText())

                    Image(systemName: isMixExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("stress_mix_toggle")

            // Compact 100% Stacked Allocation Bar
            GeometryReader { geo in
                let totalW = max(geo.size.width - 6, 20)
                HStack(spacing: 2) {
                    if norm.equitiesTech > 0.5 {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.emerald)
                            .frame(width: totalW * CGFloat(norm.equitiesTech / 100.0))
                    }
                    if norm.goldCommodities > 0.5 {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.amber)
                            .frame(width: totalW * CGFloat(norm.goldCommodities / 100.0))
                    }
                    if norm.treasuriesCash > 0.5 {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.cyan)
                            .frame(width: totalW * CGFloat(norm.treasuriesCash / 100.0))
                    }
                    if norm.digitalAssets > 0.5 {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.violet)
                            .frame(width: totalW * CGFloat(norm.digitalAssets / 100.0))
                    }
                }
            }
            .frame(height: 6)

            if isMixExpanded {
                VStack(alignment: .leading, spacing: 10) {
                    mixSliderRow(
                        bucket: .equitiesTech,
                        label: l10n.mixEquitiesLabel,
                        weight: norm.equitiesTech,
                        contribution: mixResult.equitiesContribution,
                        color: ObsidianTheme.emerald
                    )
                    mixSliderRow(
                        bucket: .goldCommodities,
                        label: l10n.mixCommoditiesLabel,
                        weight: norm.goldCommodities,
                        contribution: mixResult.commoditiesContribution,
                        color: ObsidianTheme.amber
                    )
                    mixSliderRow(
                        bucket: .treasuriesCash,
                        label: l10n.mixTreasuriesLabel,
                        weight: norm.treasuriesCash,
                        contribution: mixResult.treasuriesContribution,
                        color: ObsidianTheme.cyan
                    )
                    mixSliderRow(
                        bucket: .digitalAssets,
                        label: l10n.mixDigitalLabel,
                        weight: norm.digitalAssets,
                        contribution: mixResult.digitalContribution,
                        color: ObsidianTheme.violet
                    )

                    HStack {
                        Text(l10n.mixDisclaimerCaption)
                            .font(.system(size: 10))
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 8)
                        Button {
                            viewModel.resetEducationalMix()
                        } label: {
                            Text(l10n.mixResetButton)
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.amber)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(ObsidianTheme.bgPanel, in: Capsule(style: .continuous))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(ObsidianTheme.amberHairline, lineWidth: 0.7)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 4)
                .transition(.opacity)
            }
        }
        .obsidianCard(padding: 14, cornerRadius: 15, accentBorder: ObsidianTheme.gold.opacity(0.32))
    }

    private func mixSliderRow(
        bucket: EducationalMixBucket,
        label: String,
        weight: Double,
        contribution: Double,
        color: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Circle()
                    .fill(color)
                    .frame(width: 6, height: 6)
                Text(label)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                Spacer()
                Text("\(Int(weight.rounded()))%")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                Text("(\(MacroFormatting.signedPercent(contribution, decimals: 1)))")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.deltaColor(contribution))
                    .frame(minWidth: 50, alignment: .trailing)
            }

            Slider(
                value: Binding(
                    get: { viewModel.educationalMix.weight(for: bucket) },
                    set: { viewModel.updateEducationalMix(bucket, to: $0) }
                ),
                in: 0...100,
                step: 1
            )
            .tint(color)
            .accessibilityLabel(label)
            .accessibilityValue("\(Int(weight.rounded()))%, \(MacroFormatting.signedPercent(contribution, decimals: 1))")
            .accessibilityHint(l10n.a11ySliderHint)
        }
    }

    // MARK: - Interactive 8x8 Correlation Matrix with Row/Column Crosshair Illumination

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
                // Column headers with active crosshair glow
                HStack(spacing: 3) {
                    Text("")
                        .frame(width: 34)
                    ForEach(assets) { col in
                        let isColActive = (viewModel.selectedCorrCol == col)
                        Text(shortMatrixHeader(col))
                            .font(.system(size: 8.5, weight: isColActive ? .heavy : .bold, design: .monospaced))
                            .foregroundStyle(isColActive ? ObsidianTheme.gold : ObsidianTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 2)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(isColActive ? ObsidianTheme.amber.opacity(0.16) : Color.clear)
                            )
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                }

                ForEach(assets) { row in
                    let isRowActive = (viewModel.selectedCorrRow == row)
                    HStack(spacing: 3) {
                        Text(shortMatrixHeader(row))
                            .font(.system(size: 8.5, weight: isRowActive ? .heavy : .bold, design: .monospaced))
                            .foregroundStyle(isRowActive ? ObsidianTheme.gold : ObsidianTheme.textSecondary)
                            .frame(width: 34, alignment: .leading)
                            .padding(.vertical, 2)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(isRowActive ? ObsidianTheme.amber.opacity(0.16) : Color.clear)
                            )
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        ForEach(assets) { col in
                            let r = StressEngine.correlation(between: row, and: col)
                            let isSelected = (viewModel.selectedCorrRow == row && viewModel.selectedCorrCol == col)
                            let isOnCrosshair = !isSelected && (viewModel.selectedCorrRow == row || viewModel.selectedCorrCol == col)
                            Button {
                                viewModel.selectCorrelation(row: row, col: col)
                            } label: {
                                Text(row == col ? "1.0" : String(format: "%+.2f", r).replacingOccurrences(of: "0.", with: "."))
                                    .font(.system(size: 8.5, weight: isSelected ? .heavy : (isOnCrosshair ? .bold : .semibold), design: .monospaced))
                                    .foregroundStyle(isSelected ? ObsidianTheme.gold : ObsidianTheme.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.65)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: cellHeight)
                                    .background(
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                                .fill(row == col ? ObsidianTheme.bgHighlight : ObsidianTheme.correlationCellColor(r))
                                            if isOnCrosshair {
                                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                                    .fill(ObsidianTheme.amber.opacity(0.09))
                                            }
                                        }
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                                            .strokeBorder(
                                                isSelected
                                                    ? ObsidianTheme.gold
                                                    : (isOnCrosshair ? ObsidianTheme.amber.opacity(0.62) : Color.clear),
                                                lineWidth: isSelected ? 1.8 : 0.95
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(l10n.isChinese ? "\(l10n.assetName(row)) 与 \(l10n.assetName(col))" : "\(row.shortTicker) versus \(col.shortTicker)")
                            .accessibilityValue(String(format: "r = %+.2f", r))
                            .accessibilityHint(l10n.a11yCorrelationCellHint)
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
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
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stress_correlation_matrix")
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
        VStack(alignment: .leading, spacing: 4.5) {
            HStack {
                Text(title)
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer()
                Text(valueLabel)
                    .font(.system(.subheadline, design: .monospaced).weight(.bold))
                    .foregroundStyle(abs(value) < 0.1 ? ObsidianTheme.textSecondary : accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2.5)
                    .background(ObsidianTheme.bgPanel, in: Capsule())
                    .contentTransition(.numericText())
            }

            Slider(value: $value, in: range, step: step)
                .tint(accent)
                .accessibilityLabel(title)
                .accessibilityValue(valueLabel)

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
