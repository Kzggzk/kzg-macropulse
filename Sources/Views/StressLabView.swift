import Charts
import SwiftUI

@MainActor
public struct StressLabView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var isShowingSaveComposer: Bool = false
    @State private var customScenarioName: String = ""
    @State private var isMixExpanded: Bool = false
    @State private var isProVariablesExpanded: Bool = false
    @State private var selectedTransmissionStage: Int = 0
    @State private var impulseCategoryFilter: AssetCategory? = nil
    @State private var compareCategoryFilter: AssetCategory? = nil

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }

    private func t(_ en: String, _ zh: String) -> String {
        l10n.isChinese ? zh : en
    }

    public var body: some View {
        NavigationStack {
            ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(spacing: 20) {
                        Color.clear
                            .frame(height: 0)
                            .id("stress_lab_top")
                        headerRow
                        stressModeSegmentedBar
                        if viewModel.isCompareModeEnabled {
                            scenarioComparisonDeck
                                .transition(.opacity)
                        } else {
                            let sim = viewModel.simulation
                            let mixResult = viewModel.educationalMixResult
                            scenarioPresetsStrip
                            historicalCrisesStrip
                            if !viewModel.savedScenarios.isEmpty {
                                savedScenariosStrip
                            }
                            if let catalystTitle = viewModel.activeCatalystTitle {
                                activeCatalystBanner(
                                    title: catalystTitle,
                                    rationale: viewModel.activeCatalystRationale
                                )
                                .transition(.opacity.combined(with: .move(edge: .top)))
                            }
                            if horizontalSizeClass == .regular {
                                HStack(alignment: .top, spacing: 16) {
                                    shockSlidersCard(sim: sim, mixResult: mixResult)
                                        .frame(maxWidth: .infinity)
                                    VStack(spacing: 16) {
                                        regimeTransitionCard(sim: sim)
                                        educationalMixSimulatorCard(mixResult: mixResult)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                historicalAnalogTransmissionCard(sim: sim)
                                HStack(alignment: .top, spacing: 16) {
                                    impulseBarChartCard(sim: sim)
                                        .frame(maxWidth: .infinity)
                                    correlationMatrixCard
                                        .frame(maxWidth: .infinity)
                                }
                            } else {
                                shockSlidersCard(sim: sim, mixResult: mixResult)
                                regimeTransitionCard(sim: sim)
                                historicalAnalogTransmissionCard(sim: sim)
                                impulseBarChartCard(sim: sim)
                                educationalMixSimulatorCard(mixResult: mixResult)
                                correlationMatrixCard
                            }
                        }
                        educationalDisclaimerCard
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 44)
                    .frame(maxWidth: horizontalSizeClass == .regular ? 1080 : .infinity)
                    .frame(maxWidth: .infinity)
                }
                .background(ObsidianTheme.bgDeep.ignoresSafeArea())
                .onChange(of: viewModel.activeCatalystTitle) { _, newValue in
                    guard newValue != nil else { return }
                    withAnimation(.easeOut(duration: 0.25)) {
                        scrollProxy.scrollTo("stress_lab_top", anchor: .top)
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: - Active Catalyst / Regime-Flip Simulation Banner

    private func activeCatalystBanner(title: String, rationale: String?) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 5.5) {
                    Circle()
                        .fill(ObsidianTheme.champagne)
                        .frame(width: 5.5, height: 5.5)
                    Text(l10n.activeCatalystSourceLabel)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(0.95)
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                Button {
                    viewModel.resetShocks()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .frame(width: 26, height: 26)
                        .background(ObsidianTheme.milledGraphite, in: Circle())
                        .overlay(Circle().strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5))
                        .contentShape(Rectangle())
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityLabel(l10n.resetButton)
            }

            Text(title)
                .font(.system(size: 14.5, weight: .semibold, design: .default))
                .tracking(-0.2)
                .foregroundStyle(ObsidianTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            if let rationale, !rationale.isEmpty {
                Text(rationale)
                    .font(.system(size: 12, weight: .regular))
                    .lineSpacing(2.5)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(
            padding: 15,
            cornerRadius: 18,
            accentBorder: ObsidianTheme.champagne.opacity(0.50),
            background: ObsidianTheme.anodizedSlate
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stress_catalyst_banner")
    }

    // MARK: - Minimal Institutional Header

    private var headerRow: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text(l10n.stressLabTitle)
                    .font(.system(size: 23, weight: .semibold, design: .default))
                    .tracking(-0.45)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                Text(l10n.stressLabSubtitle)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(0.6)
                    .foregroundStyle(ObsidianTheme.textMuted)
            }

            Spacer()

            Button {
                viewModel.resetShocks()
                isShowingSaveComposer = false
            } label: {
                HStack(spacing: 4.5) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text(l10n.resetButton)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                }
                .foregroundStyle(viewModel.shocks.isNeutral ? ObsidianTheme.textMuted : ObsidianTheme.champagne)
                .padding(.horizontal, 11)
                .padding(.vertical, 6.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.milledGraphite)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(viewModel.shocks.isNeutral ? ObsidianTheme.hairline : ObsidianTheme.champagneHairline, lineWidth: 0.5)
                        )
                )
            }
            .buttonStyle(NoDimPillButtonStyle())
            .disabled(viewModel.shocks.isNeutral)
            .accessibilityIdentifier("stress_reset_button")
        }
    }

    // MARK: - v1.03 Stress Mode Segmented Bar (Single Shock ⇄ Compare A vs B)

    private var stressModeSegmentedBar: some View {
        HStack(spacing: 4) {
            stressModeButton(
                title: l10n.stressModeSingle,
                icon: "slider.horizontal.3",
                isSelected: !viewModel.isCompareModeEnabled,
                identifier: "stress_mode_single"
            ) {
                viewModel.setCompareMode(false)
            }

            stressModeButton(
                title: l10n.stressModeCompare,
                icon: "arrow.left.arrow.right",
                isSelected: viewModel.isCompareModeEnabled,
                identifier: "stress_mode_compare"
            ) {
                viewModel.setCompareMode(true)
            }
        }
        .padding(3.5)
        .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.55)
        )
    }

    private func stressModeButton(
        title: String,
        icon: String,
        isSelected: Bool,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5.5) {
                Image(systemName: icon)
                    .font(.system(size: 10.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .padding(.horizontal, 10)
            .background(
                Capsule(style: .continuous)
                    .fill(isSelected ? ObsidianTheme.champagne : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }

    // MARK: - v1.03 Scenario Comparison Deck (A vs B)

    private var scenarioComparisonDeck: some View {
        let comparison = viewModel.scenarioComparison
        let options = viewModel.comparisonOptions

        return Group {
            if horizontalSizeClass == .regular {
                HStack(alignment: .top, spacing: 18) {
                    VStack(spacing: 16) {
                        comparisonSelectorsCard(options: options)
                        comparisonRegimeResilienceCard(comparison: comparison)
                    }
                    .frame(maxWidth: .infinity)

                    comparisonDivergenceChartCard(comparison: comparison)
                        .frame(maxWidth: .infinity)
                }
            } else {
                VStack(spacing: 16) {
                    comparisonSelectorsCard(options: options)
                    comparisonRegimeResilienceCard(comparison: comparison)
                    comparisonDivergenceChartCard(comparison: comparison)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stress_comparison_deck")
    }

    private func comparisonSelectorsCard(options: [ComparisonScenarioOption]) -> some View {
        let isLivePinnedA = viewModel.compareScenarioAID == ScenarioComparisonEngine.currentFadersOptionID

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                Text(l10n.compareHeaderTitle)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(0.95)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Spacer(minLength: 4)

                Button {
                    viewModel.pinCurrentShocksToCompareA()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 8.5, weight: .semibold))
                        Text(l10n.comparePinLiveToA)
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundStyle(isLivePinnedA ? ObsidianTheme.champagneInk : ObsidianTheme.champagne)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isLivePinnedA ? ObsidianTheme.champagne : ObsidianTheme.champagne.opacity(0.10))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                    )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityIdentifier("stress_compare_pin_a")
            }

            // Scenario A (Champagne Gold)
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 5.5) {
                    Circle()
                        .fill(ObsidianTheme.champagne)
                        .frame(width: 6, height: 6)
                    Text(l10n.compareScenarioALabel)
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .tracking(0.85)
                        .foregroundStyle(ObsidianTheme.champagne)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(options) { option in
                            let isSelected = viewModel.compareScenarioAID == option.id
                            comparisonOptionPill(
                                option: option,
                                accent: ObsidianTheme.champagne,
                                isSelected: isSelected,
                                identifier: "compare_a_\(option.id)"
                            ) {
                                viewModel.selectCompareScenarioA(option.id)
                            }
                        }
                    }
                    .padding(.vertical, 1)
                }
                .modifier(CardInsetHorizontalScrollModifier(cardPadding: 16, fadeWidth: 12))
            }

            HairlineDivider()

            // Scenario B (Ice Cyan)
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 5.5) {
                    Circle()
                        .fill(ObsidianTheme.cyan)
                        .frame(width: 6, height: 6)
                    Text(l10n.compareScenarioBLabel)
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .tracking(0.85)
                        .foregroundStyle(ObsidianTheme.cyan)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(options) { option in
                            let isSelected = viewModel.compareScenarioBID == option.id
                            comparisonOptionPill(
                                option: option,
                                accent: ObsidianTheme.cyan,
                                isSelected: isSelected,
                                identifier: "compare_b_\(option.id)"
                            ) {
                                viewModel.selectCompareScenarioB(option.id)
                            }
                        }
                    }
                    .padding(.vertical, 1)
                }
                .modifier(CardInsetHorizontalScrollModifier(cardPadding: 16, fadeWidth: 12))
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private func comparisonOptionPill(
        option: ComparisonScenarioOption,
        accent: Color,
        isSelected: Bool,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(option.shortCode)
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(isSelected ? ObsidianTheme.champagneInk.opacity(0.82) : accent)
                Text(option.title(isChinese: l10n.isChinese))
                    .font(.system(size: 11, weight: .semibold, design: .default))
                    .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textPrimary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10.5)
            .padding(.vertical, 6.5)
            .background(
                Capsule(style: .continuous)
                    .fill(isSelected ? accent : ObsidianTheme.anodizedSlate)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(isSelected ? accent : ObsidianTheme.hairline, lineWidth: 0.55)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }

    private func comparisonRegimeResilienceCard(comparison: ScenarioComparisonResult) -> some View {
        let spreadColor = ObsidianTheme.deltaColor(comparison.portfolioDeltaBMinusA)
        let stressDelta = comparison.stressDeltaBMinusA
        let liqDelta = comparison.liquidityDeltaBMinusA

        return VStack(alignment: .leading, spacing: 14) {
            // Side-by-side Scenario A vs Scenario B columns
            HStack(alignment: .top, spacing: 0) {
                comparisonSideColumn(
                    tag: "A",
                    accent: ObsidianTheme.champagne,
                    option: comparison.scenarioA,
                    simulation: comparison.simA,
                    mix: comparison.mixA
                )

                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 4)

                comparisonSideColumn(
                    tag: "B",
                    accent: ObsidianTheme.cyan,
                    option: comparison.scenarioB,
                    simulation: comparison.simB,
                    mix: comparison.mixB
                )
            }
            .fixedSize(horizontal: false, vertical: true)

            HairlineDivider()

            // Portfolio Spread Δ & Macro Score Deltas
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(l10n.comparePortfolioSpread)
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .tracking(0.65)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text(MacroFormatting.signedPercent(comparison.portfolioDeltaBMinusA, decimals: 1))
                        .font(.system(size: 20, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(spreadColor)
                        .contentTransition(.numericText())
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(l10n.isChinese ? "压力 Δ \(String(format: "%+d", stressDelta))" : "STR Δ \(String(format: "%+d", stressDelta))")
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(stressDelta == 0 ? ObsidianTheme.textSecondary : (stressDelta > 0 ? ObsidianTheme.crimson : ObsidianTheme.emerald))
                            .contentTransition(.numericText())
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))

                        Text(l10n.isChinese ? "流动 Δ \(String(format: "%+d", liqDelta))" : "LIQ Δ \(String(format: "%+d", liqDelta))")
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(liqDelta == 0 ? ObsidianTheme.textSecondary : (liqDelta > 0 ? ObsidianTheme.emerald : ObsidianTheme.champagne))
                            .contentTransition(.numericText())
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
                    }

                    if let hedge = comparison.asymmetricHedgeAsset {
                        Button {
                            viewModel.selectAsset(hedge)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "shield.checkered")
                                    .font(.system(size: 9.5, weight: .semibold))
                                Text("\(l10n.compareAsymmetricHedge): \(hedge.shortTicker)")
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .lineLimit(1)
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 8, weight: .semibold))
                            }
                            .foregroundStyle(ObsidianTheme.emerald)
                            .padding(.horizontal, 8.5)
                            .padding(.vertical, 4)
                            .background(ObsidianTheme.emerald.opacity(0.11), in: Capsule(style: .continuous))
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(ObsidianTheme.emerald.opacity(0.28), lineWidth: 0.5)
                            )
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                    }
                }
            }

            HairlineDivider()

            // Bilingual Editorial Takeaway
            Text(comparison.summary(isChinese: l10n.isChinese))
                .font(ObsidianTypography.editorialBody)
                .lineSpacing(3.2)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .obsidianCard(
            padding: 16,
            cornerRadius: 20,
            accentBorder: ObsidianTheme.champagneHairline,
            background: ObsidianTheme.milledGraphite
        )
    }

    private func comparisonSideColumn(
        tag: String,
        accent: Color,
        option: ComparisonScenarioOption,
        simulation: StressSimulationResult,
        mix: EducationalMixSensitivityResult
    ) -> some View {
        let regime = simulation.projectedRegime.regime
        let regimeColor = ObsidianTheme.regimeColor(regime)
        let stressVal = MacroFormatting.safeInt(simulation.projectedRegime.stressScore, min: 0, max: 100)
        let liqVal = MacroFormatting.safeInt(simulation.projectedRegime.liquidityScore, min: 0, max: 100)
        let growthVal = MacroFormatting.safeInt(simulation.projectedRegime.growthScore, min: -100, max: 100)
        let mixPct = mix.totalImpactPercent

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Text(tag)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagneInk)
                    .frame(width: 17, height: 17)
                    .background(accent, in: Circle())
                Text(option.title(isChinese: l10n.isChinese))
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }

            // Regime pill
            HStack(spacing: 4) {
                Circle()
                    .fill(regimeColor)
                    .frame(width: 5, height: 5)
                Text(l10n.regimeShortTag(regime))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(regimeColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }
            .padding(.horizontal, 7.5)
            .padding(.vertical, 3.5)
            .background(regimeColor.opacity(0.11), in: Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(regimeColor.opacity(0.24), lineWidth: 0.5)
            )

            // Mix Impact KPI
            VStack(alignment: .leading, spacing: 1.5) {
                Text(l10n.mixEstimatedImpactLabel)
                    .font(.system(size: 8, weight: .medium, design: .monospaced))
                    .tracking(0.5)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                Text(MacroFormatting.signedPercent(mixPct, decimals: 1))
                    .font(.system(size: 18, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.deltaColor(mixPct))
                    .contentTransition(.numericText())
            }

            // Compact score telemetry
            HStack(spacing: 8) {
                Text("\(l10n.isChinese ? "压力" : "STR") \(stressVal)")
                    .foregroundStyle(stressVal >= 58 ? ObsidianTheme.crimson : ObsidianTheme.textSecondary)
                    .contentTransition(.numericText())
                Text("\(l10n.isChinese ? "流动" : "LIQ") \(liqVal)")
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .contentTransition(.numericText())
                Text("\(l10n.isChinese ? "增长" : "GRW") \(String(format: "%+d", growthVal))")
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .contentTransition(.numericText())
            }
            .font(.system(size: 9, weight: .medium, design: .monospaced))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.74)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
    }

    private func comparisonDivergenceChartCard(comparison: ScenarioComparisonResult) -> some View {
        let allDeltas = comparison.assetDeltas
        let deltas: [AssetComparisonDelta] = {
            guard let filter = compareCategoryFilter else { return allDeltas }
            return allDeltas.filter { $0.asset.category == filter }
        }()
        let maxAbsImpact = max(
            deltas.flatMap { [abs($0.impactA), abs($0.impactB)] }.max() ?? 1.0,
            2.5
        )

        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(l10n.compareDivergenceChartTitle)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .tracking(0.95)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 4)
                    Text("\(deltas.count) \(l10n.benchmarksLabel)")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.champagne)
                        .contentTransition(.numericText())
                }

                Text(l10n.compareDivergenceSubtitle)
                    .font(.system(size: 10.5, weight: .regular))
                    .foregroundStyle(ObsidianTheme.textSecondary)
            }

            stressCategoryFilterBar(
                selected: $compareCategoryFilter,
                totalCount: allDeltas.count,
                idPrefix: "compare_cat_",
                cardPadding: 16
            )

            // Compact Color Legend + Column Headers
            HStack(spacing: 10) {
                HStack(spacing: 4.5) {
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.champagne)
                        .frame(width: 10, height: 3.5)
                    Text("A · \(comparison.scenarioA.shortCode)")
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                }

                HStack(spacing: 4.5) {
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.cyan)
                        .frame(width: 10, height: 3.5)
                    Text("B · \(comparison.scenarioB.shortCode)")
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.cyan)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Text("Δ (B−A)")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
            }

            HairlineDivider()

            VStack(spacing: 0) {
                ForEach(Array(deltas.enumerated()), id: \.element.id) { idx, item in
                    if idx > 0 {
                        HairlineDivider()
                    }
                    divergenceAssetRow(item: item, maxAbsImpact: maxAbsImpact)
                }
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private func divergenceAssetRow(
        item: AssetComparisonDelta,
        maxAbsImpact: Double
    ) -> some View {
        Button {
            viewModel.selectAsset(item.asset)
        } label: {
            HStack(alignment: .center, spacing: 8) {
                // Asset Ticker
                Text(item.asset.shortTicker)
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
                    .frame(width: 50, alignment: .leading)

                // Dual Diverging Bars (Scenario A Champagne + Scenario B Ice Cyan)
                VStack(spacing: 5) {
                    dualBarLine(
                        value: item.impactA,
                        maxAbs: maxAbsImpact,
                        barColor: ObsidianTheme.champagne
                    )
                    dualBarLine(
                        value: item.impactB,
                        maxAbs: maxAbsImpact,
                        barColor: ObsidianTheme.cyan
                    )
                }
                .frame(maxWidth: .infinity)

                // Right-aligned Δ Spread (B - A)
                Text(MacroFormatting.signedPercent(item.spreadBMinusA, decimals: 1))
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.deltaColor(item.spreadBMinusA))
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(width: 52, alignment: .trailing)
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(item.asset.shortTicker): A \(MacroFormatting.signedPercent(item.impactA, decimals: 1)), B \(MacroFormatting.signedPercent(item.impactB, decimals: 1)), \(l10n.isChinese ? "差值" : "Spread") \(MacroFormatting.signedPercent(item.spreadBMinusA, decimals: 1))"
        )
    }

    private func dualBarLine(
        value: Double,
        maxAbs: Double,
        barColor: Color
    ) -> some View {
        let safeValue = value.isFinite ? value : 0.0
        let safeMax = (maxAbs.isFinite && maxAbs > 1e-9) ? maxAbs : 1.0
        let clampedFrac = min(max(abs(safeValue) / safeMax, 0.0), 1.0)
        return HStack(spacing: 6) {
            GeometryReader { geo in
                let totalW = max(geo.size.width, 16)
                let halfW = totalW * 0.5
                let barW = abs(safeValue) < 0.05 ? 2.0 : max(halfW * CGFloat(clampedFrac), 3.0)
                let offsetX = safeValue >= 0 ? halfW : (halfW - barW)

                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.anodizedSlate)
                        .frame(height: 4.5)

                    Capsule(style: .continuous)
                        .fill(abs(safeValue) < 0.05 ? ObsidianTheme.textMuted.opacity(0.45) : barColor)
                        .frame(width: barW, height: 4.5)
                        .offset(x: offsetX)

                    Rectangle()
                        .fill(ObsidianTheme.hairlineStrong)
                        .frame(width: 0.75, height: 8)
                        .offset(x: halfW - 0.375)
                }
                .frame(maxHeight: .infinity, alignment: .center)
            }
            .frame(height: 11)

            Text(MacroFormatting.signedPercent(value, decimals: 1))
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(abs(value) < 0.05 ? ObsidianTheme.textMuted : barColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: 46, alignment: .trailing)
        }
    }

    // MARK: - 5 One-Tap Scenario Presets

    private var scenarioPresetsStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(l10n.scenarioPresetsTitle)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .tracking(1.0)
                .foregroundStyle(ObsidianTheme.textSecondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(StressEngine.presets) { preset in
                        let isSelected = viewModel.activePresetID == preset.id
                        Button {
                            viewModel.applyPreset(preset)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(preset.tag(isChinese: l10n.isChinese))
                                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                    .tracking(0.3)
                                    .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.champagne)
                                    .padding(.horizontal, 7.5)
                                    .padding(.vertical, 2.5)
                                    .background(
                                        isSelected ? ObsidianTheme.champagne : ObsidianTheme.champagne.opacity(0.10),
                                        in: Capsule(style: .continuous)
                                    )

                                Text(preset.title(isChinese: l10n.isChinese))
                                    .font(.system(size: 15, weight: .semibold, design: .default))
                                    .tracking(-0.2)
                                    .foregroundStyle(ObsidianTheme.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.88)

                                Text(preset.subtitle(isChinese: l10n.isChinese))
                                    .font(.system(size: 11.5))
                                    .lineSpacing(2)
                                    .foregroundStyle(ObsidianTheme.textSecondary)
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)

                                Spacer(minLength: 0)
                            }
                            .frame(minWidth: 232, maxWidth: 232, minHeight: 88, alignment: .topLeading)
                            .obsidianCard(
                                padding: 14,
                                cornerRadius: 18,
                                accentBorder: isSelected ? ObsidianTheme.champagne : nil,
                                background: isSelected ? ObsidianTheme.anodizedSlate : ObsidianTheme.milledGraphite
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("preset_\(preset.id)")
                    }
                }
                .padding(.vertical, 2)
            }
            .contentMargins(.trailing, horizontalSizeClass == .regular ? 14 : 0, for: .scrollContent)
            .scrollClipDisabled(horizontalSizeClass != .regular)
            .overlay(alignment: .trailing) {
                if horizontalSizeClass == .regular {
                    LinearGradient(
                        colors: [ObsidianTheme.bgDeep.opacity(0), ObsidianTheme.bgDeep],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 14)
                    .allowsHitTesting(false)
                }
            }
        }
    }

    // MARK: - Historical Crisis Replay Strip (2020 COVID / 2022 Rate Shock / 2024 Yen Carry Unwind)

    private var historicalCrisesStrip: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Image(systemName: "clock.arrow.2.circlepath")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.crimson)
                Text(l10n.historicalCrisesTitle)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                Spacer(minLength: 4)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(StressEngine.historicalCrises) { preset in
                        let isSelected = viewModel.activePresetID == preset.id
                        Button {
                            viewModel.applyPreset(preset)
                        } label: {
                            VStack(alignment: .leading, spacing: 5.5) {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(isSelected ? ObsidianTheme.crimson : ObsidianTheme.crimson.opacity(0.65))
                                        .frame(width: 5, height: 5)
                                    Text(preset.tag(isChinese: l10n.isChinese))
                                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                        .tracking(0.3)
                                        .foregroundStyle(isSelected ? ObsidianTheme.crimson : ObsidianTheme.textSecondary)
                                        .lineLimit(1)
                                    Spacer(minLength: 2)
                                }

                                Text(preset.title(isChinese: l10n.isChinese))
                                    .font(.system(size: 13.5, weight: .semibold, design: .default))
                                    .tracking(-0.2)
                                    .foregroundStyle(ObsidianTheme.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.84)

                                Text(preset.subtitle(isChinese: l10n.isChinese))
                                    .font(.system(size: 11, weight: .regular))
                                    .lineSpacing(1.8)
                                    .foregroundStyle(ObsidianTheme.textSecondary)
                                    .multilineTextAlignment(.leading)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(minWidth: 212, maxWidth: 212, minHeight: 78, alignment: .topLeading)
                            .obsidianCard(
                                padding: 13,
                                cornerRadius: 16,
                                accentBorder: isSelected ? ObsidianTheme.crimson : ObsidianTheme.crimson.opacity(0.24),
                                background: isSelected ? ObsidianTheme.anodizedSlate : ObsidianTheme.milledGraphite
                            )
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier(preset.id.hasPrefix("crisis_") ? preset.id : "crisis_\(preset.id)")
                    }
                }
                .padding(.vertical, 2)
            }
            .contentMargins(.trailing, horizontalSizeClass == .regular ? 14 : 0, for: .scrollContent)
            .scrollClipDisabled(horizontalSizeClass != .regular)
            .overlay(alignment: .trailing) {
                if horizontalSizeClass == .regular {
                    LinearGradient(
                        colors: [ObsidianTheme.bgDeep.opacity(0), ObsidianTheme.bgDeep],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 14)
                    .allowsHitTesting(false)
                }
            }
        }
    }

    // MARK: - Saved Custom Scenarios Recall Strip

    private var savedScenariosStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(l10n.savedScenariosTitle)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundStyle(ObsidianTheme.champagne)
                Spacer()
                Text("\(viewModel.savedScenarios.count)/\(CustomScenarioStore.maxSavedCount)")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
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
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundStyle(isSelected ? ObsidianTheme.champagne : ObsidianTheme.textPrimary)
                                        .lineLimit(1)
                                    Text(scenario.summaryTag)
                                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                                        .foregroundStyle(ObsidianTheme.textSecondary)
                                        .lineLimit(1)
                                }
                                .padding(.leading, 11)
                                .padding(.trailing, 6)
                                .padding(.vertical, 7)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("saved_scenario_\(scenario.id)")

                            Button {
                                viewModel.deleteSavedScenario(id: scenario.id)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundStyle(ObsidianTheme.textMuted)
                                    .frame(width: 24, height: 28)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isSelected ? ObsidianTheme.anodizedSlate : ObsidianTheme.milledGraphite)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(isSelected ? ObsidianTheme.champagne : ObsidianTheme.hairline, lineWidth: isSelected ? 0.75 : 0.5)
                        )
                    }
                }
                .padding(.vertical, 1)
            }
            .contentMargins(.trailing, horizontalSizeClass == .regular ? 14 : 0, for: .scrollContent)
            .scrollClipDisabled(horizontalSizeClass != .regular)
            .overlay(alignment: .trailing) {
                if horizontalSizeClass == .regular {
                    LinearGradient(
                        colors: [ObsidianTheme.bgDeep.opacity(0), ObsidianTheme.bgDeep],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 14)
                    .allowsHitTesting(false)
                }
            }
        }
    }

    // MARK: - 4 Machined Tactile Faders (US10Y, WTI, VIX, DXY — Zero Rainbow Default Sliders)

    private func liveProjectedShiftStrip(
        sim: StressSimulationResult,
        mixResult: EducationalMixSensitivityResult
    ) -> some View {
        let baseCode = String(viewModel.assessment.regime.code.prefix(2))
        let projCode = String(sim.projectedRegime.regime.code.prefix(2))
        let projColor = ObsidianTheme.regimeColor(sim.projectedRegime.regime)
        let strVal = MacroFormatting.safeInt(sim.projectedRegime.stressScore, min: 0, max: 100)
        let strDelta = MacroFormatting.safeInt(sim.projectedRegime.stressScore - viewModel.assessment.stressScore, min: -200, max: 200)
        let liqDelta = MacroFormatting.safeInt(sim.projectedRegime.liquidityScore - viewModel.assessment.liquidityScore, min: -200, max: 200)
        let mixPct = mixResult.totalImpactPercent

        return HStack(spacing: 8) {
            if viewModel.shocks.isNeutral {
                Circle()
                    .fill(ObsidianTheme.textMuted)
                    .frame(width: 5, height: 5)
                Text(l10n.liveShiftNeutralLabel)
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                Text("\(baseCode) · \(l10n.isChinese ? "压力" : "STR") \(strVal)")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
            } else {
                HStack(spacing: 4.5) {
                    Circle()
                        .fill(projColor)
                        .frame(width: 5.5, height: 5.5)
                    Text("\(baseCode) → \(projCode)")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(projColor)
                }

                Text("·")
                    .foregroundStyle(ObsidianTheme.textMuted)

                Text(
                    l10n.isChinese
                        ? "压力 \(strVal) (\(String(format: "%+d", strDelta)))"
                        : "STR \(strVal) (\(String(format: "%+d", strDelta)))"
                )
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(strDelta > 0 ? ObsidianTheme.crimson : ObsidianTheme.emerald)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.8)

                if liqDelta != 0 {
                    Text(
                        l10n.isChinese
                            ? "流动 \(String(format: "%+d", liqDelta))"
                            : "LIQ \(String(format: "%+d", liqDelta))"
                    )
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(liqDelta > 0 ? ObsidianTheme.emerald : ObsidianTheme.champagne)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }

                Spacer(minLength: 4)

                Text("\(l10n.isChinese ? "组合" : "MIX") \(MacroFormatting.signedPercent(mixPct, decimals: 1))")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.deltaColor(mixPct))
                    .contentTransition(.numericText())
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ObsidianTheme.anodizedSlate, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(viewModel.shocks.isNeutral ? ObsidianTheme.hairline : projColor.opacity(0.28), lineWidth: 0.5)
        )
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("stress_live_shift_strip")
    }

    private var proShockActiveSummary: String? {
        var parts: [String] = []
        if abs(viewModel.shocks.creditShockBps) >= 1.0 {
            parts.append("HY \(MacroFormatting.signedBps(viewModel.shocks.creditShockBps, decimals: 0))")
        }
        if abs(viewModel.shocks.fxCarryShockPercent) >= 0.1 {
            parts.append("JPY \(MacroFormatting.signedPercent(viewModel.shocks.fxCarryShockPercent, decimals: 1))")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func shockSlidersCard(
        sim: StressSimulationResult,
        mixResult: EducationalMixSensitivityResult
    ) -> some View {
        let hasProShocks = viewModel.shocks.hasProShocks

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 8) {
                Text(l10n.shockControlsTitle)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.textMuted)

                Spacer()

                Button {
                    HapticsManager.shared.playSelection()
                    withAnimation(ObsidianTheme.horologySpring) {
                        isShowingSaveComposer.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "bookmark")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(l10n.saveScenarioButton)
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    }
                    .foregroundStyle(viewModel.shocks.isNeutral ? ObsidianTheme.textMuted : ObsidianTheme.champagne)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(viewModel.shocks.isNeutral ? ObsidianTheme.anodizedSlate : ObsidianTheme.champagne.opacity(0.10))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(viewModel.shocks.isNeutral ? ObsidianTheme.hairline : ObsidianTheme.champagneHairline, lineWidth: 0.5)
                    )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .disabled(viewModel.shocks.isNeutral)
                .accessibilityIdentifier("stress_save_setup_button")
            }

            liveProjectedShiftStrip(sim: sim, mixResult: mixResult)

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
                        .background(ObsidianTheme.carbonObsidian, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                        )

                        Button {
                            let safeName = String(
                                customScenarioName
                                    .trimmingCharacters(in: .whitespacesAndNewlines)
                                    .prefix(48)
                            )
                            viewModel.saveCurrentScenario(named: safeName)
                            customScenarioName = ""
                            withAnimation(ObsidianTheme.horologySpring) {
                                isShowingSaveComposer = false
                            }
                        } label: {
                            Text(l10n.confirmSaveButton)
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.champagneInk)
                                .padding(.horizontal, 13)
                                .padding(.vertical, 8)
                                .background(ObsidianTheme.champagne, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                        .accessibilityIdentifier("stress_confirm_save_button")
                    }

                    Text(l10n.savedCountLimitNote)
                        .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                }
                .padding(10)
                .background(ObsidianTheme.anodizedSlate, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // 1. Rate Shock Precision Fader (-150 ... +150 bps)
            ShockFaderRow(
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
                hint: l10n.a11ySliderHint,
                identifier: "slider_rate_shock"
            )

            HairlineDivider()

            // 2. Oil Shock Precision Fader (-40 ... +60%)
            ShockFaderRow(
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
                hint: l10n.a11ySliderHint,
                identifier: "slider_oil_shock"
            )

            HairlineDivider()

            // 3. VIX Shock Precision Fader (-10 ... +35 pts)
            ShockFaderRow(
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
                hint: l10n.a11ySliderHint,
                identifier: "slider_vix_shock"
            )

            HairlineDivider()

            // 4. US Dollar Index (DXY) Shock Precision Fader (-10% ... +10%)
            ShockFaderRow(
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
                hint: l10n.a11ySliderHint,
                identifier: "slider_dxy_shock"
            )

            HairlineDivider()

            // Expandable Pro Variables (+2: Credit Spread & Yen Carry) Drawer
            Button {
                HapticsManager.shared.playSelection()
                withAnimation(ObsidianTheme.horologySpring) {
                    isProVariablesExpanded.toggle()
                }
            } label: {
                HStack(alignment: .center, spacing: 8) {
                    Image(systemName: "dial.medium")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)

                    VStack(alignment: .leading, spacing: 2.5) {
                        Text(l10n.stressProVariablesToggle)
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .tracking(0.4)
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.76)

                        if let proSummary = proShockActiveSummary, !isProVariablesExpanded {
                            Text(proSummary)
                                .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(ObsidianTheme.champagne)
                                .contentTransition(.numericText())
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                        }
                    }

                    Spacer(minLength: 4)

                    Image(systemName: isProVariablesExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(isProVariablesExpanded || hasProShocks ? ObsidianTheme.champagne : ObsidianTheme.textSecondary)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(ObsidianTheme.anodizedSlate)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(
                            (isProVariablesExpanded || hasProShocks) ? ObsidianTheme.champagneHairline : ObsidianTheme.hairline,
                            lineWidth: 0.6
                        )
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(NoDimPillButtonStyle())
            .accessibilityIdentifier("stress_pro_vars_toggle")

            if isProVariablesExpanded {
                VStack(alignment: .leading, spacing: 14) {
                    // 5. High-Yield Credit Spread Shock (-100 ... +250 bps)
                    ShockFaderRow(
                        title: l10n.stressCreditSpreadLabel,
                        valueLabel: MacroFormatting.signedBps(viewModel.shocks.creditShockBps, decimals: 0),
                        minLabel: "-100 bps",
                        maxLabel: "+250 bps",
                        value: Binding(
                            get: { viewModel.shocks.creditShockBps },
                            set: { viewModel.setCreditShock($0) }
                        ),
                        range: -100...250,
                        step: 5,
                        hint: l10n.a11ySliderHint,
                        identifier: "slider_credit_shock"
                    )

                    HairlineDivider()

                    // 6. Yen Carry Unwind Shock (-10% ... +10%, negative = JPY surge / carry unwind)
                    ShockFaderRow(
                        title: l10n.stressFxCarryLabel,
                        valueLabel: MacroFormatting.signedPercent(viewModel.shocks.fxCarryShockPercent, decimals: 1),
                        minLabel: "-10%",
                        maxLabel: "+10%",
                        value: Binding(
                            get: { viewModel.shocks.fxCarryShockPercent },
                            set: { viewModel.setFxCarryShock($0) }
                        ),
                        range: -10...10,
                        step: 0.5,
                        hint: l10n.a11ySliderHint,
                        identifier: "slider_fx_carry_shock",
                        invertPolarity: true
                    )
                }
                .padding(.top, 2)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .obsidianCard(padding: 18, cornerRadius: 22, background: ObsidianTheme.milledGraphite)
    }

    // MARK: - Projected Regime Shift (Unified Hairline Ledger, Zero Nested Boxes)

    private func regimeTransitionCard(sim: StressSimulationResult) -> some View {
        let baseRegime = viewModel.assessment.regime
        let projRegime = sim.projectedRegime.regime
        let baseColor = ObsidianTheme.regimeColor(baseRegime)
        let projColor = ObsidianTheme.regimeColor(projRegime)

        return VStack(alignment: .leading, spacing: 14) {
            Text(l10n.regimeTransitionTitle)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .tracking(1.0)
                .foregroundStyle(ObsidianTheme.textMuted)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(l10n.currentLabel)
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(l10n.regimeShortTag(baseRegime))
                        .font(.system(size: 16, weight: .semibold, design: .monospaced))
                        .foregroundStyle(baseColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "arrow.right")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ObsidianTheme.champagne)

                VStack(alignment: .trailing, spacing: 4) {
                    Text(l10n.simulatedLabel)
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(l10n.regimeShortTag(projRegime))
                        .font(.system(size: 16, weight: .semibold, design: .monospaced))
                        .foregroundStyle(projColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }

            HairlineDivider()

            HStack(spacing: 0) {
                regimeDeltaColumn(
                    label: l10n.liquidityLabel,
                    value: MacroFormatting.safeInt(sim.projectedRegime.liquidityScore, min: 0, max: 100),
                    delta: MacroFormatting.safeInt(sim.projectedRegime.liquidityScore - viewModel.assessment.liquidityScore, min: -200, max: 200),
                    invertSemantic: false
                )
                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 2)
                regimeDeltaColumn(
                    label: l10n.growthLabel,
                    value: MacroFormatting.safeInt(sim.projectedRegime.growthScore, min: -100, max: 100),
                    delta: MacroFormatting.safeInt(sim.projectedRegime.growthScore - viewModel.assessment.growthScore, min: -200, max: 200),
                    invertSemantic: false
                )
                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 2)
                regimeDeltaColumn(
                    label: l10n.stressLabel,
                    value: MacroFormatting.safeInt(sim.projectedRegime.stressScore, min: 0, max: 100),
                    delta: MacroFormatting.safeInt(sim.projectedRegime.stressScore - viewModel.assessment.stressScore, min: -200, max: 200),
                    invertSemantic: true
                )
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .obsidianCard(
            padding: 18,
            cornerRadius: 20,
            accentBorder: projColor.opacity(0.30),
            background: ObsidianTheme.milledGraphite
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    RadialGradient(
                        colors: [projColor.opacity(0.08), Color.clear],
                        center: .topTrailing,
                        startRadius: 8,
                        endRadius: 220
                    )
                )
                .allowsHitTesting(false)
        )
    }

    private func regimeDeltaColumn(
        label: String,
        value: Int,
        delta: Int,
        invertSemantic: Bool
    ) -> some View {
        let deltaColor: Color = {
            if delta == 0 { return ObsidianTheme.textMuted }
            let isFavorable = invertSemantic ? (delta < 0) : (delta > 0)
            return isFavorable ? ObsidianTheme.emerald : ObsidianTheme.crimson
        }()

        return VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .tracking(0.6)
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(value)")
                    .font(.system(size: 16, weight: .semibold, design: .default))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .contentTransition(.numericText())
                if delta != 0 {
                    Text(String(format: "%+d", delta))
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(deltaColor)
                        .contentTransition(.numericText())
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
    }

    // MARK: - v1.04 Historical Analog Radar, 3-Hop Causal Transmission Chain & Tilt Solutions

    private func historicalAnalogTransmissionCard(sim: StressSimulationResult) -> some View {
        let topAnalogs = Array(viewModel.historicalAnalogs.prefix(3))
        let chain = viewModel.transmissionChain
        let activeNode = chain.first(where: { $0.stageIndex == selectedTransmissionStage }) ?? chain.first
        let solutions = viewModel.portfolioTiltSolutions

        return VStack(alignment: .leading, spacing: 16) {
            // TOP STRIP — Historical Analog Radar (Top 3 Matched Episodes)
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 6) {
                    Image(systemName: "scope")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                    Text(l10n.analogRadarTitle)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .tracking(0.95)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)
                    Spacer(minLength: 4)
                    Text(l10n.isChinese ? "历史映射 TOP 3" : "TOP 3 MATCHES")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.champagne)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(ObsidianTheme.champagne.opacity(0.11), in: Capsule(style: .continuous))
                        .fixedSize()
                }

                if horizontalSizeClass == .regular {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(topAnalogs) { analog in
                            historicalAnalogCard(analog: analog)
                                .frame(maxWidth: .infinity)
                        }
                    }
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 11) {
                            ForEach(topAnalogs) { analog in
                                historicalAnalogCard(analog: analog)
                                    .frame(width: 248)
                            }
                        }
                        .padding(.vertical, 1)
                    }
                    .modifier(CardInsetHorizontalScrollModifier(cardPadding: 18, fadeWidth: 12))
                }
            }

            HairlineDivider()

            // MIDDLE STRIP — Interactive 3-Hop Causal Transmission Chain (Trigger -> Channel -> Asset Impact)
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .center, spacing: 6) {
                        Image(systemName: "arrow.triangle.branch")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(ObsidianTheme.champagne)
                        Text(l10n.transmissionChainTitle)
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .tracking(0.95)
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
                        Spacer(minLength: 4)
                    }

                    Text(l10n.transmissionTapNodeHint)
                        .font(.system(size: 10.5, weight: .regular))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(alignment: .center, spacing: 0) {
                    ForEach(Array(chain.enumerated()), id: \.element.id) { idx, node in
                        if idx > 0 {
                            goldenConduitConnector
                        }
                        transmissionNodeButton(
                            node: node,
                            isSelected: activeNode?.stageIndex == node.stageIndex
                        )
                    }
                }

                if let node = activeNode {
                    expandedTransmissionDetailPanel(node: node, sim: sim)
                        .transition(.opacity)
                }
            }

            HairlineDivider()

            // BOTTOM STRIP — 3 Actionable Educational Mix Tilt Solutions
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 6) {
                    Image(systemName: "chart.pie.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                    Text(l10n.tiltSolutionsTitle)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .tracking(0.95)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)
                    Spacer(minLength: 4)
                }

                if horizontalSizeClass == .regular {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(solutions) { solution in
                            portfolioTiltSolutionCard(solution: solution)
                                .frame(maxWidth: .infinity)
                        }
                    }
                } else {
                    VStack(spacing: 10) {
                        ForEach(solutions) { solution in
                            portfolioTiltSolutionCard(solution: solution)
                        }
                    }
                }
            }
        }
        .obsidianCard(
            padding: 18,
            cornerRadius: 22,
            accentBorder: ObsidianTheme.champagneHairline,
            background: ObsidianTheme.milledGraphite
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stress_analog_transmission_card")
    }

    private func historicalAnalogCard(analog: HistoricalAnalogMatch) -> some View {
        let regimeColor = ObsidianTheme.regimeColor(analog.regime)
        let matchTint: Color = analog.matchPercent >= 75
            ? ObsidianTheme.emerald
            : (analog.matchPercent >= 50 ? ObsidianTheme.champagne : ObsidianTheme.textSecondary)
        let winnersText = analog.keyWinners.prefix(2).map(\.shortTicker).joined(separator: ", ")
        let losersText = analog.keyLosers.prefix(2).map(\.shortTicker).joined(separator: ", ")

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 6) {
                Text(analog.yearLabel)
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.champagne)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(ObsidianTheme.champagne.opacity(0.12), in: Capsule(style: .continuous))
                    .fixedSize()

                Spacer(minLength: 4)

                Text("\(analog.matchPercent)% \(l10n.analogMatchBadge)")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(matchTint)
                    .contentTransition(.numericText())
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(matchTint.opacity(0.12), in: Capsule(style: .continuous))
                    .lineLimit(1)
                    .fixedSize()
            }

            Text(analog.title(isChinese: l10n.isChinese))
                .font(.system(size: 13.5, weight: .semibold, design: .default))
                .tracking(-0.2)
                .foregroundStyle(ObsidianTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.80)

            HStack(spacing: 4.5) {
                Circle()
                    .fill(regimeColor)
                    .frame(width: 5, height: 5)
                Text(l10n.regimeShortTag(analog.regime))
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(regimeColor)
                    .lineLimit(1)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(regimeColor.opacity(0.11), in: Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(regimeColor.opacity(0.24), lineWidth: 0.5)
            )

            Text(analog.lesson(isChinese: l10n.isChinese))
                .font(.system(size: 11.5, weight: .regular))
                .lineSpacing(2)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)

            if !winnersText.isEmpty || !losersText.isEmpty {
                HStack(spacing: 6) {
                    if !winnersText.isEmpty {
                        Text("▲ \(winnersText)")
                            .foregroundStyle(ObsidianTheme.emerald)
                    }
                    if !losersText.isEmpty {
                        Text("▼ \(losersText)")
                            .foregroundStyle(ObsidianTheme.crimson)
                    }
                }
                .font(.system(size: 8.8, weight: .semibold, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            }

            Button {
                viewModel.applyHistoricalAnalog(analog)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.down.circle.fill")
                        .font(.system(size: 10, weight: .semibold))
                    Text(l10n.analogApplyButton)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)
                }
                .foregroundStyle(ObsidianTheme.champagneInk)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
            }
            .buttonStyle(NoDimPillButtonStyle())
            .accessibilityIdentifier("analog_load_\(analog.id)")
        }
        .padding(13)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(ObsidianTheme.anodizedSlate)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.6)
        )
    }

    private var goldenConduitConnector: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [ObsidianTheme.champagne.opacity(0.42), ObsidianTheme.champagne],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1.4)
            Image(systemName: "chevron.right")
                .font(.system(size: 7.5, weight: .bold))
                .foregroundStyle(ObsidianTheme.champagne)
                .padding(.leading, -2)
        }
        .frame(width: horizontalSizeClass == .regular ? 28 : 16)
    }

    private func stageBadgeLabel(for stageIndex: Int) -> String {
        switch stageIndex {
        case 0:
            return l10n.isChinese ? "01 触发" : "01 TRIGGER"
        case 1:
            return l10n.isChinese ? "02 传导" : "02 CHANNEL"
        default:
            return l10n.isChinese ? "03 落点" : "03 IMPACT"
        }
    }

    private func transmissionNodeButton(
        node: TransmissionNode,
        isSelected: Bool
    ) -> some View {
        Button {
            HapticsManager.shared.playSelection()
            withAnimation(ObsidianTheme.horologySpring) {
                selectedTransmissionStage = node.stageIndex
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(isSelected ? ObsidianTheme.champagne : ObsidianTheme.textMuted.opacity(0.65))
                        .frame(width: 4.5, height: 4.5)
                    Text(stageBadgeLabel(for: node.stageIndex))
                        .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                        .tracking(0.35)
                        .foregroundStyle(isSelected ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }

                Text(node.title(isChinese: l10n.isChinese))
                    .font(.system(size: 11, weight: .semibold, design: .default))
                    .foregroundStyle(isSelected ? ObsidianTheme.textPrimary : ObsidianTheme.textSecondary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)
                    .frame(minHeight: 28, alignment: .topLeading)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 8.5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? ObsidianTheme.anodizedSlate : ObsidianTheme.bgDeep.opacity(0.55))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        isSelected ? ObsidianTheme.champagne : ObsidianTheme.hairline,
                        lineWidth: isSelected ? 1.05 : 0.6
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("transmission_node_\(node.stageIndex)")
    }

    private func expandedTransmissionDetailPanel(
        node: TransmissionNode,
        sim: StressSimulationResult
    ) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Text(stageBadgeLabel(for: node.stageIndex))
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagneInk)
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 2)
                    .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
                    .fixedSize()

                Text(node.title(isChinese: l10n.isChinese))
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)

                Spacer(minLength: 4)
            }

            Text(node.detail(isChinese: l10n.isChinese))
                .font(.system(size: 12, weight: .regular))
                .lineSpacing(2.6)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if !node.linkedAssets.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(node.linkedAssets) { asset in
                            transmissionLinkedAssetPill(asset: asset, sim: sim)
                        }
                    }
                    .padding(.vertical, 1)
                }
                .modifier(CardInsetHorizontalScrollModifier(cardPadding: 12, fadeWidth: 8))
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(ObsidianTheme.anodizedSlate)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.6)
        )
    }

    private func transmissionLinkedAssetPill(
        asset: MacroAssetID,
        sim: StressSimulationResult
    ) -> some View {
        let simulatedMove = sim.impulses.first(where: { $0.asset == asset })
        let moveText: String
        let moveColor: Color
        if !viewModel.shocks.isNeutral, let impulse = simulatedMove {
            moveText = impulseAnnotation(for: impulse)
            moveColor = ObsidianTheme.deltaColor(impulse.projectedReturnPercent)
        } else {
            let liveQuote = viewModel.quote(for: asset)
            moveText = MacroFormatting.primaryDelta(for: liveQuote)
            moveColor = ObsidianTheme.deltaColor(liveQuote.change1D)
        }

        return Button {
            viewModel.selectAsset(asset)
        } label: {
            HStack(spacing: 5) {
                Text(asset.shortTicker)
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                Text(moveText)
                    .font(.system(size: 9.2, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(moveColor)
                    .contentTransition(.numericText())
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5.5)
            .background(ObsidianTheme.milledGraphite, in: Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.55)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityIdentifier("transmission_asset_\(asset.shortTicker)")
    }

    private func isMixMatching(_ current: EducationalAssetMix, _ candidate: EducationalAssetMix) -> Bool {
        let lhs = current.normalized()
        let rhs = candidate.normalized()
        return abs(lhs.equitiesTech - rhs.equitiesTech) < 0.75
            && abs(lhs.goldCommodities - rhs.goldCommodities) < 0.75
            && abs(lhs.treasuriesCash - rhs.treasuriesCash) < 0.75
            && abs(lhs.digitalAssets - rhs.digitalAssets) < 0.75
    }

    private func portfolioTiltSolutionCard(solution: PortfolioTiltSolution) -> some View {
        let isApplied = isMixMatching(viewModel.educationalMix, solution.suggestedMix)
        let mixNorm = solution.suggestedMix.normalized()
        let delta = solution.improvementVsCurrentPercent
        let deltaTint: Color = abs(delta) < 0.05
            ? ObsidianTheme.textMuted
            : (delta > 0 ? ObsidianTheme.emerald : ObsidianTheme.crimson)

        let eqPct = MacroFormatting.safeInt(mixNorm.equitiesTech, min: 0, max: 100)
        let gldPct = MacroFormatting.safeInt(mixNorm.goldCommodities, min: 0, max: 100)
        let bndPct = MacroFormatting.safeInt(mixNorm.treasuriesCash, min: 0, max: 100)
        let digPct = MacroFormatting.safeInt(mixNorm.digitalAssets, min: 0, max: 100)
        let allocText = l10n.isChinese
            ? "权益 \(eqPct)% · 黄金 \(gldPct)% · 美债 \(bndPct)% · 数字 \(digPct)%"
            : "EQ \(eqPct)% · GLD \(gldPct)% · BND \(bndPct)% · DIG \(digPct)%"

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(solution.style(isChinese: l10n.isChinese))
                    .font(.system(size: 13, weight: .semibold, design: .default))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Spacer(minLength: 4)

                Text(MacroFormatting.signedPercent(solution.projectedImpactPercent, decimals: 1))
                    .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.deltaColor(solution.projectedImpactPercent))
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .fixedSize()

                Text("Δ \(MacroFormatting.signedPercent(delta, decimals: 1))")
                    .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(deltaTint)
                    .contentTransition(.numericText())
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 2)
                    .background(deltaTint.opacity(0.11), in: Capsule(style: .continuous))
                    .lineLimit(1)
                    .fixedSize()
            }

            Text(allocText)
                .font(.system(size: 9.2, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.champagne)
                .lineLimit(1)
                .minimumScaleFactor(0.76)

            Text(solution.rationale(isChinese: l10n.isChinese))
                .font(.system(size: 11.2, weight: .regular))
                .lineSpacing(2)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Spacer(minLength: 0)
                Button {
                    viewModel.applyEducationalMixSolution(solution)
                } label: {
                    HStack(spacing: 4.5) {
                        Image(systemName: isApplied ? "checkmark.circle.fill" : "slider.horizontal.3")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(l10n.tiltApplyMixButton)
                            .font(.system(size: 9.8, weight: .bold, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundStyle(isApplied ? ObsidianTheme.champagne : ObsidianTheme.champagneInk)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isApplied ? ObsidianTheme.champagne.opacity(0.14) : ObsidianTheme.champagne)
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.champagne, lineWidth: isApplied ? 0.75 : 0.0)
                    )
                    .fixedSize()
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityIdentifier("tilt_apply_\(solution.id)")
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(ObsidianTheme.anodizedSlate)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(
                    isApplied ? ObsidianTheme.champagne : ObsidianTheme.hairline,
                    lineWidth: isApplied ? 0.9 : 0.55
                )
        )
    }

    // MARK: - Compact 8-Category Filter Bar (All / Rates / Credit / FX / Vol / Cmdty / Equities / Crypto / Mega-Cap)

    private func stressCategoryFilterBar(
        selected: Binding<AssetCategory?>,
        totalCount: Int,
        idPrefix: String,
        cardPadding: CGFloat = 16
    ) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                stressCategoryChip(
                    title: "\(l10n.filterAll) (\(totalCount))",
                    isSelected: selected.wrappedValue == nil,
                    identifier: "\(idPrefix)all"
                ) {
                    HapticsManager.shared.playSelection()
                    withAnimation(ObsidianTheme.horologySpring) {
                        selected.wrappedValue = nil
                    }
                }

                ForEach(AssetCategory.allCases) { category in
                    stressCategoryChip(
                        title: l10n.categoryTitle(category),
                        isSelected: selected.wrappedValue == category,
                        identifier: "\(idPrefix)\(category.rawValue)"
                    ) {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            selected.wrappedValue = (selected.wrappedValue == category) ? nil : category
                        }
                    }
                }
            }
            .padding(.vertical, 1)
        }
        .modifier(CardInsetHorizontalScrollModifier(cardPadding: cardPadding, fadeWidth: 12))
    }

    private func stressCategoryChip(
        title: String,
        isSelected: Bool,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 9.8, weight: isSelected ? .bold : .medium, design: .monospaced))
                .tracking(0.3)
                .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(isSelected ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(isSelected ? ObsidianTheme.champagne : ObsidianTheme.hairline, lineWidth: 0.5)
                )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }

    // MARK: - Diverging Horizontal BarMark Impulse Chart (36 Benchmarks, 8-Category Filtered, Zero Overlap)

    private func impulseBarChartCard(sim: StressSimulationResult) -> some View {
        let allSorted = sim.impulsesSortedByReturn.filter { $0.projectedReturnPercent.isFinite }
        let sorted: [AssetImpulseResult] = {
            guard let filter = impulseCategoryFilter else { return allSorted }
            return allSorted.filter { $0.asset.category == filter }
        }()
        let maxAbs = sorted.compactMap { item -> Double? in
            let mag = abs(item.projectedReturnPercent)
            return mag.isFinite ? mag : nil
        }.max() ?? 0.0
        let rawBound = max(8.0, ceil(maxAbs * 1.52))
        let axisBound = (rawBound.isFinite && rawBound > 0.0) ? min(rawBound, 1000.0) : 8.0
        let rowHeight = sorted.count > 24 ? 26 : 28
        let chartHeight = CGFloat(max(sorted.count, 4) * rowHeight + 22)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(l10n.impulseChartTitle)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)
                Spacer(minLength: 4)
                Text("\(sorted.count) \(l10n.benchmarksLabel)")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.champagne)
                    .contentTransition(.numericText())
            }

            stressCategoryFilterBar(
                selected: $impulseCategoryFilter,
                totalCount: allSorted.count,
                idPrefix: "stress_impulse_cat_",
                cardPadding: 18
            )

            if let headline = sim.impactHeadline(isChinese: l10n.isChinese) {
                HStack(spacing: 7) {
                    Circle()
                        .fill(ObsidianTheme.champagne)
                        .frame(width: 5, height: 5)
                    Text(headline)
                        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                }
                HairlineDivider()
            } else if viewModel.shocks.isNeutral {
                Text(l10n.neutralImpulseHint)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                HairlineDivider()
            }

            Chart {
                RuleMark(x: .value("Zero", 0.0))
                    .lineStyle(StrokeStyle(lineWidth: 0.75))
                    .foregroundStyle(ObsidianTheme.hairlineStrong)

                ForEach(sorted) { item in
                    let safeReturn = item.projectedReturnPercent.isFinite
                        ? min(max(item.projectedReturnPercent, -axisBound), axisBound)
                        : 0.0
                    let positive = safeReturn >= 0
                    BarMark(
                        xStart: .value("Baseline", 0.0),
                        xEnd: .value("Impulse", safeReturn),
                        y: .value("Asset", item.asset.shortTicker)
                    )
                    .cornerRadius(3)
                    .foregroundStyle(
                        abs(safeReturn) < 0.05
                            ? ObsidianTheme.textMuted.opacity(0.4)
                            : (positive ? ObsidianTheme.emerald : ObsidianTheme.crimson)
                    )
                    .annotation(position: positive ? .trailing : .leading, alignment: .center, spacing: 5) {
                        Text(impulseAnnotation(for: item))
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .fixedSize()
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
                                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                                .monospacedDigit()
                                .fixedSize()
                                .foregroundStyle(ObsidianTheme.textMuted)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: sorted.map(\.asset.shortTicker)) { _ in
                    AxisValueLabel()
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
            }
            .frame(height: chartHeight)
            .padding(.trailing, 12)
            .accessibilityIdentifier("stress_impulse_chart")
        }
        .obsidianCard(padding: 18, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private func impulseAnnotation(for item: AssetImpulseResult) -> String {
        if let bps = item.projectedYieldBpsChange, bps.isFinite, abs(bps) >= 0.5 {
            return MacroFormatting.signedBps(bps, decimals: 0)
        }
        return MacroFormatting.signedPercent(item.projectedReturnPercent, decimals: 1)
    }

    // MARK: - Educational Multi-Asset Mix Sensitivity Simulator (Collapsible, Precision Faders)

    private func educationalMixSimulatorCard(mixResult: EducationalMixSensitivityResult) -> some View {
        let totalImpact = mixResult.totalImpactPercent
        let impactColor = ObsidianTheme.deltaColor(totalImpact)
        let norm = mixResult.normalizedMix

        return VStack(alignment: .leading, spacing: 12) {
            Button {
                HapticsManager.shared.playSelection()
                withAnimation(ObsidianTheme.horologySpring) {
                    isMixExpanded.toggle()
                }
            } label: {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(l10n.mixSimulatorTitle)
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .tracking(0.85)
                                .foregroundStyle(ObsidianTheme.champagne)
                                .lineLimit(1)
                                .minimumScaleFactor(0.80)

                            Text(l10n.mixSavedLocallyTag)
                                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                                .tracking(0.4)
                                .foregroundStyle(ObsidianTheme.textMuted)
                                .padding(.horizontal, 5.5)
                                .padding(.vertical, 1.5)
                                .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                                )
                                .fixedSize()
                        }

                        Text(l10n.mixSimulatorSubtitle)
                            .font(.system(size: 10, weight: .regular))
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }

                    Spacer(minLength: 6)

                    Text(MacroFormatting.signedPercent(totalImpact, decimals: 1))
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(impactColor)
                        .contentTransition(.numericText())

                    Image(systemName: isMixExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("stress_mix_toggle")

            // Compact 100% Stacked Allocation Hairline Bar
            GeometryReader { geo in
                let totalW = max(geo.size.width - 6, 20)
                HStack(spacing: 2) {
                    if norm.equitiesTech > 0.5 {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.champagne)
                            .frame(width: totalW * CGFloat(norm.equitiesTech / 100.0))
                    }
                    if norm.goldCommodities > 0.5 {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.champagneSoft.opacity(0.68))
                            .frame(width: totalW * CGFloat(norm.goldCommodities / 100.0))
                    }
                    if norm.treasuriesCash > 0.5 {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.textSecondary.opacity(0.65))
                            .frame(width: totalW * CGFloat(norm.treasuriesCash / 100.0))
                    }
                    if norm.digitalAssets > 0.5 {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.textMuted.opacity(0.85))
                            .frame(width: totalW * CGFloat(norm.digitalAssets / 100.0))
                    }
                }
            }
            .frame(height: 3.5)

            mixTemplatesAndDiversificationSection

            if let riskSummary = mixResult.riskSummaryLine(isChinese: l10n.isChinese) {
                let severityTint = drawdownSeverityColor(mixResult.drawdownSeverity)

                HStack(spacing: 7) {
                    Text(mixResult.drawdownSeverity.label(isChinese: l10n.isChinese))
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(0.4)
                        .foregroundStyle(severityTint)
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 2.5)
                        .background(severityTint.opacity(0.12), in: Capsule(style: .continuous))
                        .fixedSize()

                    Text(riskSummary)
                        .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6.5)
                .background(ObsidianTheme.anodizedSlate, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                )
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(l10n.mixRiskDriverTag): \(mixResult.drawdownSeverity.label(isChinese: l10n.isChinese)), \(riskSummary)")
                .accessibilityIdentifier("stress_mix_risk_strip")
            }

            riskBudgetSection

            if isMixExpanded {
                VStack(alignment: .leading, spacing: 12) {
                    HairlineDivider()

                    mixFaderRow(
                        bucket: .equitiesTech,
                        label: l10n.mixEquitiesLabel,
                        weight: norm.equitiesTech,
                        contribution: mixResult.equitiesContribution,
                        swatch: ObsidianTheme.champagne
                    )
                    mixFaderRow(
                        bucket: .goldCommodities,
                        label: l10n.mixCommoditiesLabel,
                        weight: norm.goldCommodities,
                        contribution: mixResult.commoditiesContribution,
                        swatch: ObsidianTheme.champagneSoft.opacity(0.68)
                    )
                    mixFaderRow(
                        bucket: .treasuriesCash,
                        label: l10n.mixTreasuriesLabel,
                        weight: norm.treasuriesCash,
                        contribution: mixResult.treasuriesContribution,
                        swatch: ObsidianTheme.textSecondary.opacity(0.65)
                    )
                    mixFaderRow(
                        bucket: .digitalAssets,
                        label: l10n.mixDigitalLabel,
                        weight: norm.digitalAssets,
                        contribution: mixResult.digitalContribution,
                        swatch: ObsidianTheme.textMuted
                    )

                    HairlineDivider()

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
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.champagne)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                                )
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                    }
                }
                .padding(.top, 2)
                .transition(.opacity)
            }
        }
        .obsidianCard(padding: 18, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private var mixTemplatesAndDiversificationSection: some View {
        let score = StressEngine.diversificationScore(mix: viewModel.educationalMix)
        let scoreTint: Color = score >= 75
            ? ObsidianTheme.emerald
            : (score >= 45 ? ObsidianTheme.champagne : ObsidianTheme.crimson)

        return VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .center, spacing: 6) {
                Text(t("MIX TEMPLATES", "配比模板"))
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .tracking(0.65)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)

                Spacer(minLength: 4)

                HStack(spacing: 4) {
                    Circle()
                        .fill(scoreTint)
                        .frame(width: 4.5, height: 4.5)
                    Text("\(t("DIV", "分散度")) \(score)/100")
                        .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                        .tracking(0.35)
                        .monospacedDigit()
                        .foregroundStyle(scoreTint)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                }
                .padding(.horizontal, 7.5)
                .padding(.vertical, 2.5)
                .background(scoreTint.opacity(0.12), in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(scoreTint.opacity(0.30), lineWidth: 0.5)
                )
                .fixedSize()
                .accessibilityElement(children: .combine)
                .accessibilityLabel(t("Diversification score \(score) of 100", "分散度评分 \(score) / 100"))
                .accessibilityIdentifier("stress_diversification_badge")
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6.5) {
                    ForEach(StressEngine.mixTemplates) { template in
                        let isSelected = isMixMatching(viewModel.educationalMix, template.mix)
                        let norm = template.mix.normalized()
                        let splitTag = "\(MacroFormatting.safeInt(norm.equitiesTech, min: 0, max: 100))/\(MacroFormatting.safeInt(norm.goldCommodities, min: 0, max: 100))/\(MacroFormatting.safeInt(norm.treasuriesCash, min: 0, max: 100))/\(MacroFormatting.safeInt(norm.digitalAssets, min: 0, max: 100))"
                        Button {
                            viewModel.applyMixTemplate(template)
                        } label: {
                            VStack(alignment: .leading, spacing: 1.5) {
                                Text(template.title(isChinese: l10n.isChinese))
                                    .font(.system(size: 10, weight: isSelected ? .bold : .semibold, design: .default))
                                    .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textPrimary)
                                    .lineLimit(1)
                                Text(splitTag)
                                    .font(.system(size: 8.2, weight: .medium, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundStyle(isSelected ? ObsidianTheme.champagneInk.opacity(0.80) : ObsidianTheme.textMuted)
                                    .lineLimit(1)
                            }
                            .fixedSize()
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5.5)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(isSelected ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(isSelected ? ObsidianTheme.champagne : ObsidianTheme.hairline, lineWidth: 0.55)
                            )
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier("stress_mix_tpl_\(template.id)")
                    }
                }
                .padding(.vertical, 1)
            }
            .modifier(CardInsetHorizontalScrollModifier(cardPadding: 18, fadeWidth: 12))
        }
    }

    private static let riskBudgetThresholds: [Double] = [5.0, 8.0, 12.0, 15.0]

    private var riskBudgetSection: some View {
        let eval = viewModel.riskBudgetEvaluation
        let isBreached = eval.isBreached
        let statusTint: Color = isBreached ? ObsidianTheme.crimson : ObsidianTheme.emerald
        let statusBadgeText = isBreached ? l10n.riskBudgetBreachedBadge : l10n.riskBudgetWithinBadge
        let safeUtilization = eval.utilizationRatio.isFinite ? eval.utilizationRatio : 0.0
        let utilizationClamped = min(max(safeUtilization, 0.0), 1.0)
        let utilizationPct = MacroFormatting.safeInt(max(safeUtilization, 0.0) * 100.0, min: 0, max: 999)
        let utilizationLabel = safeUtilization >= 1.5 ? "150%+" : "\(utilizationPct)%"
        let meterTint: Color = isBreached
            ? ObsidianTheme.crimson
            : (safeUtilization >= 0.78 ? ObsidianTheme.champagne : ObsidianTheme.emerald)
        let showAutoFit = isBreached || (eval.autoFitImpactPercent > eval.currentImpactPercent + 0.3)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 5.5) {
                    Image(systemName: isBreached ? "exclamationmark.shield.fill" : "checkmark.shield.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(statusTint)
                    Text(l10n.riskBudgetTitle)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(0.85)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                }

                Spacer(minLength: 4)

                HStack(spacing: 4) {
                    Circle()
                        .fill(statusTint)
                        .frame(width: 5, height: 5)
                    Text(statusBadgeText)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(0.4)
                        .foregroundStyle(statusTint)
                        .lineLimit(1)
                }
                .padding(.horizontal, 7.5)
                .padding(.vertical, 3)
                .background(statusTint.opacity(0.12), in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(statusTint.opacity(0.30), lineWidth: 0.5)
                )
                .fixedSize()
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(l10n.riskBudgetLimitLabel)
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .tracking(0.65)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)

                HStack(spacing: 7) {
                    ForEach(Self.riskBudgetThresholds, id: \.self) { limit in
                        let isSelected = abs(viewModel.maxDrawdownBudgetPercent - limit) < 0.25
                        let limitInt = MacroFormatting.safeInt(limit, min: 1, max: 100)
                        Button {
                            viewModel.setMaxDrawdownBudget(limit)
                        } label: {
                            Text("-\(limitInt)%")
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6.5)
                                .background(
                                    RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                        .fill(isSelected ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                        .strokeBorder(isSelected ? ObsidianTheme.champagne : ObsidianTheme.hairline, lineWidth: 0.55)
                                )
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                        .accessibilityLabel("\(l10n.riskBudgetLimitLabel) -\(limitInt)%")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier("risk_budget_chip_\(limitInt)")
                    }
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(MacroFormatting.signedPercent(eval.currentImpactPercent, decimals: 1))
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(isBreached ? ObsidianTheme.crimson : ObsidianTheme.deltaColor(eval.currentImpactPercent))
                        .contentTransition(.numericText())

                    Text("/")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)

                    Text(String(format: "-%.1f%%", eval.maxDrawdownPercent))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .contentTransition(.numericText())

                    Spacer(minLength: 4)

                    Text(utilizationLabel)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(meterTint)
                        .contentTransition(.numericText())
                }

                GeometryReader { geo in
                    let trackWidth = max(geo.size.width, 16)
                    let fillWidth = utilizationClamped <= 0.001
                        ? 0.0
                        : max(trackWidth * CGFloat(utilizationClamped), 4.0)

                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)
                            .frame(height: 5)
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                            )

                        Capsule(style: .continuous)
                            .fill(meterTint)
                            .frame(width: fillWidth, height: 5)
                            .animation(ObsidianTheme.horologySpring, value: utilizationClamped)

                        if isBreached {
                            Rectangle()
                                .fill(ObsidianTheme.crimson.opacity(0.92))
                                .frame(width: 1.5, height: 9)
                                .offset(x: max(trackWidth - 1.5, 0))
                        }
                    }
                    .frame(maxHeight: .infinity, alignment: .center)
                }
                .frame(height: 9)
            }

            Text(eval.guidance(isChinese: l10n.isChinese))
                .font(.system(size: 11, weight: .regular))
                .lineSpacing(2.2)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if showAutoFit {
                Button {
                    viewModel.applyRiskBudgetAutoFit()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "wand.and.stars")
                            .font(.system(size: 11, weight: .semibold))
                        Text(l10n.riskBudgetAutoFitButton)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                        Spacer(minLength: 4)
                        Text("→ \(MacroFormatting.signedPercent(eval.autoFitImpactPercent, decimals: 1))")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(ObsidianTheme.champagneInk.opacity(0.14), in: Capsule(style: .continuous))
                            .fixedSize()
                    }
                    .foregroundStyle(ObsidianTheme.champagneInk)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9.5)
                    .background(
                        LinearGradient(
                            colors: [ObsidianTheme.champagne, ObsidianTheme.champagneSoft],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                    )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityIdentifier("stress_risk_budget_autofit")
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(12)
        .background(ObsidianTheme.bgDeep.opacity(0.55), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    isBreached ? ObsidianTheme.crimson.opacity(0.36) : ObsidianTheme.hairline,
                    lineWidth: isBreached ? 0.75 : 0.55
                )
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stress_risk_budget_card")
    }

    private func drawdownSeverityColor(_ severity: EducationalDrawdownSeverity) -> Color {
        switch severity {
        case .severe: return ObsidianTheme.crimson
        case .elevated: return ObsidianTheme.crimson.opacity(0.90)
        case .moderate: return ObsidianTheme.champagne
        case .benign: return ObsidianTheme.emerald
        }
    }

    private func mixFaderRow(
        bucket: EducationalMixBucket,
        label: String,
        weight: Double,
        contribution: Double,
        swatch: Color
    ) -> some View {
        let weightPct = MacroFormatting.safeInt(weight, min: 0, max: 100)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Circle()
                    .fill(swatch)
                    .frame(width: 5.5, height: 5.5)
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                Spacer()
                Text("\(weightPct)%")
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .contentTransition(.numericText())
                Text("(\(MacroFormatting.signedPercent(contribution, decimals: 1)))")
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.deltaColor(contribution))
                    .contentTransition(.numericText())
                    .frame(minWidth: 50, alignment: .trailing)
            }

            PrecisionFaderControl(
                value: Binding(
                    get: { viewModel.educationalMix.weight(for: bucket) },
                    set: { viewModel.updateEducationalMix(bucket, to: $0) }
                ),
                range: 0...100,
                step: 1,
                accessibilityLabel: label,
                accessibilityValue: "\(weightPct)%, \(MacroFormatting.signedPercent(contribution, decimals: 1))",
                accessibilityHint: l10n.a11ySliderHint,
                showZeroNotch: false
            )
        }
    }

    // MARK: - Interactive 8x8 Correlation Matrix with Row/Column Crosshair Illumination

    private var correlationModeToggleBar: some View {
        let isRolling = viewModel.isRollingCorrelationMode
        return HStack(spacing: 3) {
            correlationModeSegment(
                title: t("Structural (8×8)", "结构基准 (8×8)"),
                isSelected: !isRolling,
                identifier: "stress_corr_structural"
            ) {
                guard viewModel.isRollingCorrelationMode else { return }
                HapticsManager.shared.playSelection()
                withAnimation(ObsidianTheme.horologySpring) {
                    viewModel.isRollingCorrelationMode = false
                }
            }

            correlationModeSegment(
                title: t("Live 30D Rolling", "实时 30D 滚动"),
                isSelected: isRolling,
                identifier: "stress_corr_rolling"
            ) {
                guard !viewModel.isRollingCorrelationMode else { return }
                HapticsManager.shared.playSelection()
                withAnimation(ObsidianTheme.horologySpring) {
                    viewModel.isRollingCorrelationMode = true
                }
            }
        }
        .padding(3)
        .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.55)
        )
    }

    private func correlationModeSegment(
        title: String,
        isSelected: Bool,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: isSelected ? .bold : .semibold, design: .monospaced))
                .tracking(0.25)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
                .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .padding(.horizontal, 8)
                .background(
                    Capsule(style: .continuous)
                        .fill(isSelected ? ObsidianTheme.champagne : Color.clear)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }

    private var correlationMatrixCard: some View {
        let isRolling = viewModel.isRollingCorrelationMode
        let assets = MacroAssetID.coreEight
        let insight: CorrelationInsight = isRolling
            ? StressEngine.rollingCorrelationInsight(
                row: viewModel.selectedCorrRow,
                col: viewModel.selectedCorrCol,
                snapshot: viewModel.snapshot
            )
            : viewModel.selectedCorrelationInsight
        let safeInsightCoeff = insight.coefficient.isFinite ? insight.coefficient : 0.0
        let insightCoefficient = abs(safeInsightCoeff) < 0.005 ? 0.0 : safeInsightCoeff
        let cellHeight: CGFloat = horizontalSizeClass == .regular ? 36 : 28

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(l10n.correlationMatrixTitle)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundStyle(ObsidianTheme.textMuted)
                Spacer()
                Text(l10n.correlationTapHint)
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            correlationModeToggleBar

            VStack(spacing: 3) {
                HStack(spacing: 3) {
                    Text("")
                        .frame(width: 34)
                    ForEach(assets) { col in
                        let isColActive = (viewModel.selectedCorrCol == col)
                        Text(shortMatrixHeader(col))
                            .font(.system(size: 8.5, weight: isColActive ? .bold : .medium, design: .monospaced))
                            .foregroundStyle(isColActive ? ObsidianTheme.champagne : ObsidianTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 2)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(isColActive ? ObsidianTheme.champagne.opacity(0.14) : Color.clear)
                            )
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                }

                ForEach(assets) { row in
                    let isRowActive = (viewModel.selectedCorrRow == row)
                    HStack(spacing: 3) {
                        Text(shortMatrixHeader(row))
                            .font(.system(size: 8.5, weight: isRowActive ? .bold : .medium, design: .monospaced))
                            .foregroundStyle(isRowActive ? ObsidianTheme.champagne : ObsidianTheme.textSecondary)
                            .frame(width: 34, alignment: .leading)
                            .padding(.vertical, 2)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(isRowActive ? ObsidianTheme.champagne.opacity(0.14) : Color.clear)
                            )
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        ForEach(assets) { col in
                            let rawR = isRolling
                                ? viewModel.cachedRollingCorrelation(row: row, col: col)
                                : StressEngine.correlation(between: row, and: col)
                            let safeR = rawR.isFinite ? rawR : 0.0
                            let r = abs(safeR) < 0.005 ? 0.0 : safeR
                            let isSelected = (viewModel.selectedCorrRow == row && viewModel.selectedCorrCol == col)
                            let isOnCrosshair = !isSelected && (viewModel.selectedCorrRow == row || viewModel.selectedCorrCol == col)
                            Button {
                                viewModel.selectCorrelation(row: row, col: col)
                            } label: {
                                Text(row == col ? "1.0" : String(format: "%+.2f", r).replacingOccurrences(of: "0.", with: "."))
                                    .font(.system(size: 8.5, weight: isSelected ? .bold : (isOnCrosshair ? .semibold : .medium), design: .monospaced))
                                    .foregroundStyle(isSelected ? ObsidianTheme.champagne : ObsidianTheme.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.65)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: cellHeight)
                                    .background(
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                                .fill(row == col ? ObsidianTheme.brushedTitanium : ObsidianTheme.correlationCellColor(r))
                                            if isOnCrosshair {
                                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                                    .fill(ObsidianTheme.champagne.opacity(0.08))
                                            }
                                        }
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                                            .strokeBorder(
                                                isSelected
                                                    ? ObsidianTheme.champagne
                                                    : (isOnCrosshair ? ObsidianTheme.champagne.opacity(0.45) : Color.clear),
                                                lineWidth: isSelected ? 1.4 : 0.75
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

            HairlineDivider()

            // Borderless Selected Pair Commentary
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text("\(insight.row.shortTicker) × \(insight.col.shortTicker)")
                        .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.champagne)
                    if isRolling {
                        Text(t("30D LIVE", "30日实时"))
                            .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                            .tracking(0.45)
                            .foregroundStyle(ObsidianTheme.cyan)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(ObsidianTheme.cyan.opacity(0.12), in: Capsule(style: .continuous))
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(ObsidianTheme.cyan.opacity(0.28), lineWidth: 0.5)
                            )
                            .fixedSize()
                    }
                    Spacer()
                    Text(String(format: "r = %+.2f", insightCoefficient))
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.deltaColor(insightCoefficient))
                        .contentTransition(.numericText())
                }

                Text(insight.explanation(isChinese: l10n.isChinese))
                    .font(.system(size: 12.5, weight: .regular))
                    .lineSpacing(2.5)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .obsidianCard(padding: 18, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stress_correlation_matrix")
    }

    private func shortMatrixHeader(_ asset: MacroAssetID) -> String {
        switch asset {
        case .us3m: return "3M"
        case .us5y: return "5Y"
        case .us10y: return "10Y"
        case .us30y: return "30Y"
        default: return asset.shortTicker
        }
    }

    // MARK: - Educational Simulation Disclaimer

    private var educationalDisclaimerCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 13))
                .foregroundStyle(ObsidianTheme.textMuted)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 3) {
                Text(l10n.stressDisclaimerTitle)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(0.6)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                Text(l10n.stressDisclaimerBody)
                    .font(.system(size: 11.5))
                    .lineSpacing(2)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .obsidianCard(padding: 14, cornerRadius: 16, background: ObsidianTheme.milledGraphite.opacity(0.8))
    }
}

// MARK: - Machined Shock Fader Row (Unified Satin Champagne Gold Track + Mathematical 0 Baseline)

@MainActor
private struct ShockFaderRow: View {
    let title: String
    let valueLabel: String
    let minLabel: String
    let maxLabel: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let hint: String
    let identifier: String
    var invertPolarity: Bool = false

    private var valueInk: Color {
        if abs(value) < 1e-6 {
            return ObsidianTheme.textSecondary
        }
        let isStressDirection = invertPolarity ? (value < 0) : (value > 0)
        return isStressDirection ? ObsidianTheme.crimson : ObsidianTheme.emerald
    }

    var body: some View {
        let zeroFrac = CGFloat(PrecisionFaderMath.baselineFraction(in: range))

        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 14.5, weight: .medium, design: .default))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer()
                Text(valueLabel)
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(valueInk)
                    .contentTransition(.numericText())
            }

            PrecisionFaderControl(
                value: $value,
                range: range,
                step: step,
                accessibilityLabel: title,
                accessibilityValue: valueLabel,
                accessibilityHint: hint,
                showZeroNotch: true
            )
            .accessibilityIdentifier(identifier)

            GeometryReader { geo in
                let usableW = max(geo.size.width - 22, 1)
                let zeroX = 11 + usableW * zeroFrac
                ZStack(alignment: .leading) {
                    HStack {
                        Text(minLabel)
                            .font(.system(size: 9, weight: .regular, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textMuted)
                        Spacer()
                        Text(maxLabel)
                            .font(.system(size: 9, weight: .regular, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textMuted)
                    }

                    if range.lowerBound < 0 && range.upperBound > 0 {
                        Text("0")
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .foregroundStyle(abs(value) < 1e-6 ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
                            .position(x: zeroX, y: geo.size.height * 0.5)
                    }
                }
            }
            .frame(height: 12)
        }
    }
}

/// Extends an inside-card horizontal `ScrollView` to 1pt inside the enclosing card's hairline border
/// while preserving aligned resting content margins and softly fading overflowing edges in alpha.
private struct CardInsetHorizontalScrollModifier: ViewModifier {
    let cardPadding: CGFloat
    let fadeWidth: CGFloat

    func body(content: Content) -> some View {
        let inset = max(cardPadding - 1, 0)
        let fade = min(fadeWidth, max(inset - 3, 0))
        content
            .contentMargins(.horizontal, inset, for: .scrollContent)
            .clipped()
            .mask {
                HStack(spacing: 0) {
                    LinearGradient(
                        colors: [Color.white.opacity(0), Color.white],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: fade)
                    Color.white
                    LinearGradient(
                        colors: [Color.white, Color.white.opacity(0)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: fade)
                }
            }
            .padding(.horizontal, -inset)
    }
}
