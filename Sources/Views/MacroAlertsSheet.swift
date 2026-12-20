import SwiftUI

@MainActor
public struct MacroAlertsSheet: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var isComposerExpanded: Bool = false
    @State private var selectedMetric: MacroAlertMetric = .us10y
    @State private var selectedDirection: MacroAlertDirection = .aboveOrEqual
    @State private var thresholdValue: Double = MacroAlertMetric.us10y.defaultSuggestedThreshold
    @State private var thresholdText: String = ""
    @State private var customRuleTitle: String = ""

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }
    private var evaluations: [MacroAlertEvaluation] { viewModel.alertEvaluations }
    private var triggeredCount: Int { evaluations.filter(\.isTriggered).count }
    private var activeCount: Int { evaluations.filter { $0.rule.isEnabled }.count }

    private var currentSelectedMetricValue: Double {
        MacroAlertEngine.currentValue(
            for: selectedMetric,
            snapshot: viewModel.snapshot,
            assessment: viewModel.assessment
        )
    }

    private var resolvedThreshold: Double {
        if let parsed = MacroFormatting.parseLocalizedThreshold(thresholdText) {
            return parsed
        }
        return thresholdValue.isFinite ? min(max(thresholdValue, -1_000_000.0), 1_000_000.0) : 0.0
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    sheetHeader
                    addRuleToggleButton
                    if isComposerExpanded {
                        addRuleComposerCard
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                    rulesLedgerSection
                    resetDefaultsFooter
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 42)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(l10n.alertsTitle)
                        .font(.system(size: 14, weight: .semibold, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(l10n.closeButton) {
                        dismiss()
                    }
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .accessibilityIdentifier("alerts_sheet_close")
                }
            }
            .toolbarBackground(ObsidianTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .preferredColorScheme(viewModel.preferredColorScheme)
        .presentationBackground(ObsidianTheme.bgDeep)
        .onAppear {
            if thresholdText.isEmpty {
                seedThreshold(for: selectedMetric)
            }
        }
        .onChange(of: selectedMetric) { _, newMetric in
            seedThreshold(for: newMetric)
        }
    }

    // MARK: - Header & Status Counter

    private var sheetHeader: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(l10n.alertsSubtitle)
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(l10n.alertsTitle)
                    .font(ObsidianTypography.mastheadTitle)
                    .tracking(-0.35)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)
            }

            Spacer(minLength: 6)

            let hasTriggered = triggeredCount > 0
            let pillTint = hasTriggered ? ObsidianTheme.crimson : ObsidianTheme.emerald
            HStack(spacing: 5) {
                Circle()
                    .fill(pillTint)
                    .frame(width: 5.5, height: 5.5)
                Text(
                    l10n.isChinese
                        ? "\(triggeredCount) 触发 / \(activeCount) 启用"
                        : "\(triggeredCount) Triggered / \(activeCount) Active"
                )
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(hasTriggered ? ObsidianTheme.crimson : ObsidianTheme.textPrimary)
                .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 9.5)
            .padding(.vertical, 5.5)
            .background(
                Capsule(style: .continuous)
                    .fill(hasTriggered ? ObsidianTheme.crimson.opacity(0.12) : ObsidianTheme.anodizedSlate)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(
                        hasTriggered ? ObsidianTheme.crimson.opacity(0.35) : ObsidianTheme.hairline,
                        lineWidth: 0.6
                    )
            )
        }
    }

    // MARK: - Collapsible Add Watch Rule Trigger & Composer

    private var addRuleToggleButton: some View {
        Button {
            HapticsManager.shared.playSelection()
            withAnimation(ObsidianTheme.horologySpring) {
                isComposerExpanded.toggle()
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: isComposerExpanded ? "minus.circle.fill" : "plus.circle.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                Text(l10n.alertsAddRuleButton)
                    .font(.system(size: 13, weight: .semibold, design: .default))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                Spacer()
                Image(systemName: isComposerExpanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(ObsidianTheme.bgElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        isComposerExpanded ? ObsidianTheme.champagne : ObsidianTheme.champagneHairline,
                        lineWidth: isComposerExpanded ? 0.8 : 0.6
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityIdentifier("alerts_add_toggle")
    }

    private var derivedAlertMetrics: [MacroAlertMetric] {
        MacroAlertMetric.allCases.filter { !isDirectAssetMetric($0) }
    }

    private func alertMetrics(for category: AssetCategory) -> [MacroAlertMetric] {
        MacroAlertMetric.allCases.filter { metric in
            guard isDirectAssetMetric(metric), let asset = metric.linkedAsset else { return false }
            return asset.category == category
        }
    }

    private func isDirectAssetMetric(_ metric: MacroAlertMetric) -> Bool {
        switch metric {
        case .yieldCurve10Y3M, .goldSilverRatio, .macroStressScore:
            return false
        default:
            return metric.linkedAsset != nil
        }
    }

    private func metricSectionHeader(title: String, count: Int) -> String {
        "\(title) · \(count)"
    }

    private func metricCategoryLabel(for metric: MacroAlertMetric) -> String {
        if isDirectAssetMetric(metric), let asset = metric.linkedAsset {
            return l10n.categoryTitle(asset.category)
        }
        return l10n.alertsDerivedGaugesSection
    }

    private func metricCompactTitle(_ metric: MacroAlertMetric) -> String {
        switch metric {
        case .yieldCurve10Y3M:
            return l10n.isChinese ? "10Y-3M 曲线" : "10Y–3M Curve"
        case .goldSilverRatio:
            return l10n.isChinese ? "金银比" : "Gold / Silver"
        case .macroStressScore:
            return l10n.isChinese ? "宏观压力分" : "Macro Stress"
        default:
            if let asset = metric.linkedAsset {
                return l10n.isChinese ? asset.compactNameZH : asset.compactNameEN
            }
            return metric.displayName(isChinese: l10n.isChinese)
        }
    }

    private func metricMenuSubtitle(_ metric: MacroAlertMetric) -> String {
        let value = MacroAlertEngine.currentValue(
            for: metric,
            snapshot: viewModel.snapshot,
            assessment: viewModel.assessment
        )
        return "\(metricCompactTitle(metric)) · \(formattedMetricDisplay(value, for: metric))"
    }

    private var addRuleComposerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            // 1. Metric Picker + Live Reading (Grouped across 39 institutional metrics: 3 derived + 8 asset classes)
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(l10n.alertsMetricLabel)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(0.85)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Spacer(minLength: 4)
                    Text("\(l10n.alertsCurrentValueLabel): \(formattedMetricDisplay(currentSelectedMetricValue, for: selectedMetric))")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                        .contentTransition(.numericText())
                }

                Menu {
                    let derived = derivedAlertMetrics
                    if !derived.isEmpty {
                        Section(metricSectionHeader(title: l10n.alertsDerivedGaugesSection, count: derived.count)) {
                            ForEach(derived) { metric in
                                metricMenuButton(metric)
                            }
                        }
                    }

                    ForEach(AssetCategory.allCases) { category in
                        let items = alertMetrics(for: category)
                        if !items.isEmpty {
                            Section(metricSectionHeader(title: l10n.categoryTitle(category), count: items.count)) {
                                ForEach(items) { metric in
                                    metricMenuButton(metric)
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        Text(selectedMetric.shortCode)
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.champagneInk)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(.horizontal, 7.5)
                            .padding(.vertical, 3.5)
                            .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))

                        VStack(alignment: .leading, spacing: 1.5) {
                            Text(selectedMetric.displayName(isChinese: l10n.isChinese))
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(ObsidianTheme.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                                .multilineTextAlignment(.leading)

                            Text(metricCategoryLabel(for: selectedMetric))
                                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                .tracking(0.45)
                                .foregroundStyle(ObsidianTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                        }

                        Spacer(minLength: 4)

                        Text("\(MacroAlertMetric.allCases.count)")
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(.horizontal, 6.5)
                            .padding(.vertical, 2.5)
                            .background(ObsidianTheme.bgElevated, in: Capsule(style: .continuous))
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                            )

                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.6)
                    )
                    .contentShape(Rectangle())
                }
                .menuOrder(.fixed)
                .accessibilityIdentifier("alerts_metric_picker")
            }

            HairlineDivider()

            // 2. Direction Segmented Toggle (≥ / ≤)
            VStack(alignment: .leading, spacing: 6) {
                Text(l10n.alertsConditionLabel)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(0.85)
                    .foregroundStyle(ObsidianTheme.textMuted)

                HStack(spacing: 4) {
                    directionSegmentButton(.aboveOrEqual)
                    directionSegmentButton(.belowOrEqual)
                }
                .padding(3)
                .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                )
            }

            HairlineDivider()

            // 3. Threshold Stepper & Text Field
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(l10n.alertsThresholdLabel)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(0.85)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Spacer()
                    Text("\(selectedDirection.symbol) \(formattedMetricDisplay(resolvedThreshold, for: selectedMetric))")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }

                HStack(spacing: 8) {
                    Button {
                        stepThreshold(by: -1)
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(ObsidianTheme.champagne)
                            .frame(width: 38, height: 38)
                            .background(ObsidianTheme.anodizedSlate, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.6)
                            )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityLabel(l10n.isChinese ? "调低阈值" : "Decrease threshold")

                    TextField(
                        "",
                        text: $thresholdText,
                        prompt: Text(formatEditableNumber(selectedMetric.defaultSuggestedThreshold, step: selectedMetric.stepSize))
                            .foregroundStyle(ObsidianTheme.textMuted)
                    )
                    .keyboardType(.numbersAndPunctuation)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8.5)
                    .background(ObsidianTheme.bgDeep, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.6)
                    )
                    .accessibilityIdentifier("alerts_threshold_field")

                    Button {
                        stepThreshold(by: 1)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(ObsidianTheme.champagne)
                            .frame(width: 38, height: 38)
                            .background(ObsidianTheme.anodizedSlate, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.6)
                            )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityLabel(l10n.isChinese ? "调高阈值" : "Increase threshold")
                }
            }

            // 4. Optional Rule Title
            VStack(alignment: .leading, spacing: 6) {
                Text(l10n.alertsOptionalTitleLabel)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(0.85)
                    .foregroundStyle(ObsidianTheme.textMuted)

                TextField(
                    "",
                    text: $customRuleTitle,
                    prompt: Text(l10n.alertsOptionalTitlePlaceholder).foregroundStyle(ObsidianTheme.textMuted)
                )
                .font(.system(size: 13))
                .foregroundStyle(ObsidianTheme.textPrimary)
                .padding(.horizontal, 11)
                .padding(.vertical, 9)
                .background(ObsidianTheme.bgDeep, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.6)
                )
            }

            // 5. Save CTA
            Button {
                saveCustomRule()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                    Text(l10n.alertsSaveRuleButton)
                        .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                }
                .foregroundStyle(ObsidianTheme.champagneInk)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(ObsidianTheme.champagne, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(NoDimPillButtonStyle())
            .accessibilityIdentifier("alerts_save_rule")
        }
        .obsidianCard(
            padding: 16,
            cornerRadius: 18,
            accentBorder: ObsidianTheme.champagneHairline,
            background: ObsidianTheme.bgElevated
        )
    }

    private func metricMenuButton(_ metric: MacroAlertMetric) -> some View {
        let isSelected = metric == selectedMetric
        return Button {
            HapticsManager.shared.playSelection()
            selectedMetric = metric
        } label: {
            Text(metric.shortCode)
            Text(metricMenuSubtitle(metric))
            if isSelected {
                Image(systemName: "checkmark")
            }
        }
        .accessibilityIdentifier("alerts_metric_option_\(metric.rawValue)")
    }

    private func directionSegmentButton(_ direction: MacroAlertDirection) -> some View {
        let isSelected = selectedDirection == direction
        return Button {
            HapticsManager.shared.playSelection()
            withAnimation(.easeInOut(duration: 0.16)) {
                selectedDirection = direction
            }
        } label: {
            HStack(spacing: 5) {
                Text(direction.symbol)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                Text(direction.label(isChinese: l10n.isChinese))
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7.5)
            .background(
                Capsule(style: .continuous)
                    .fill(isSelected ? ObsidianTheme.champagne : Color.clear)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Rules Ledger

    private var rulesLedgerSection: some View {
        Group {
            if evaluations.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "bell.slash")
                        .font(.system(size: 22, weight: .light))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(l10n.alertsEmptyTitle)
                        .font(ObsidianTypography.editorialBody)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity)
                .obsidianCard(padding: 24, cornerRadius: 18, background: ObsidianTheme.bgElevated)
            } else {
                VStack(spacing: 12) {
                    ForEach(evaluations) { evaluation in
                        alertRuleCard(evaluation)
                    }
                }
            }
        }
    }

    private func alertRuleCard(_ evaluation: MacroAlertEvaluation) -> some View {
        let isEnabled = evaluation.rule.isEnabled
        let isTriggered = evaluation.isTriggered
        let statusTint: Color = {
            if !isEnabled { return ObsidianTheme.textMuted }
            return isTriggered ? ObsidianTheme.crimson : ObsidianTheme.champagne
        }()
        let statusText: String = {
            if !isEnabled { return l10n.alertsPausedBadge }
            return isTriggered ? l10n.alertsTriggeredBadge : l10n.alertsArmedBadge
        }()

        return VStack(alignment: .leading, spacing: 11) {
            // Top bar: status badge + metric code + toggle + delete
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 4.5) {
                    Circle()
                        .fill(statusTint)
                        .frame(width: 5.5, height: 5.5)
                    Text(statusText)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(0.45)
                        .foregroundStyle(statusTint)
                        .lineLimit(1)
                }
                .padding(.horizontal, 7.5)
                .padding(.vertical, 3)
                .background(statusTint.opacity(isEnabled ? 0.12 : 0.08), in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(statusTint.opacity(isEnabled ? 0.30 : 0.16), lineWidth: 0.5)
                )

                Text(evaluation.rule.metric.shortCode)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                    )

                Spacer(minLength: 4)

                Toggle(
                    "",
                    isOn: Binding(
                        get: { evaluation.rule.isEnabled },
                        set: { _ in
                            viewModel.toggleAlertRule(id: evaluation.id)
                        }
                    )
                )
                .labelsHidden()
                .tint(ObsidianTheme.champagne)
                .scaleEffect(0.86)
                .accessibilityLabel(evaluation.rule.title(isChinese: l10n.isChinese))

                Button {
                    viewModel.deleteAlertRule(id: evaluation.id)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .frame(width: 30, height: 30)
                        .background(ObsidianTheme.anodizedSlate, in: Circle())
                        .overlay(Circle().strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5))
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityLabel(l10n.isChinese ? "删除监控规则" : "Delete alert rule")
            }

            // Title & metric name
            VStack(alignment: .leading, spacing: 2.5) {
                Text(evaluation.rule.title(isChinese: l10n.isChinese))
                    .font(.system(size: 14.5, weight: .semibold, design: .default))
                    .foregroundStyle(isEnabled ? ObsidianTheme.textPrimary : ObsidianTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(evaluation.rule.metric.displayName(isChinese: l10n.isChinese))
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)
            }

            HairlineDivider()

            // Live reading vs Target threshold + Inspect Asset action
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.alertsCurrentValueLabel)
                        .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                        .tracking(0.55)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(sanitizedAlertDisplay(evaluation.formattedCurrent, metric: evaluation.rule.metric, value: evaluation.currentValue))
                        .font(.system(size: 15, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(isTriggered ? ObsidianTheme.crimson : ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                        .contentTransition(.numericText())
                }

                HairlineDivider(axis: .vertical)
                    .frame(height: 26)

                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.alertsThresholdLabel)
                        .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                        .tracking(0.55)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text("\(evaluation.rule.direction.symbol) \(sanitizedAlertDisplay(evaluation.formattedThreshold, metric: evaluation.rule.metric, value: evaluation.rule.threshold))")
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(isEnabled ? ObsidianTheme.champagne : ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }

                Spacer(minLength: 4)

                if let linkedAsset = evaluation.linkedAsset {
                    Button {
                        inspectAsset(linkedAsset)
                    } label: {
                        HStack(spacing: 4) {
                            Text(linkedAsset.shortTicker)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 9, weight: .semibold))
                        }
                        .foregroundStyle(ObsidianTheme.champagne)
                        .padding(.horizontal, 9.5)
                        .padding(.vertical, 6)
                        .background(ObsidianTheme.champagne.opacity(0.10), in: Capsule(style: .continuous))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                        )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityLabel("\(l10n.alertsInspectAssetLabel) \(linkedAsset.shortTicker)")
                }
            }
        }
        .opacity(isEnabled ? 1.0 : 0.72)
        .obsidianCard(
            padding: 15,
            cornerRadius: 18,
            accentBorder: isTriggered ? ObsidianTheme.crimson.opacity(0.45) : nil,
            background: ObsidianTheme.bgElevated
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("alert_rule_row_\(evaluation.id)")
    }

    // MARK: - Reset Footer

    private var resetDefaultsFooter: some View {
        Button {
            viewModel.resetAlertRules()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 11, weight: .semibold))
                Text(l10n.alertsResetDefaults)
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
            }
            .foregroundStyle(ObsidianTheme.champagne)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(ObsidianTheme.bgElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.6)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityIdentifier("alerts_reset_button")
    }

    // MARK: - Helpers

    private func seedThreshold(for metric: MacroAlertMetric) {
        let suggested = metric.defaultSuggestedThreshold
        thresholdValue = suggested
        thresholdText = formatEditableNumber(suggested, step: metric.stepSize)
    }

    private func stepThreshold(by directionMultiplier: Double) {
        HapticsManager.shared.playSelection()
        let step = selectedMetric.stepSize
        let rawNext = resolvedThreshold + (directionMultiplier * step)
        let boundedNext = rawNext.isFinite ? min(max(rawNext, -1_000_000.0), 1_000_000.0) : 0.0
        let precision = roundingScale(for: step)
        let scaled = boundedNext * precision
        let rounded = scaled.isFinite ? (scaled.rounded() / precision) : boundedNext
        let safeRounded = rounded.isFinite ? min(max(rounded, -1_000_000.0), 1_000_000.0) : boundedNext
        thresholdValue = safeRounded
        thresholdText = formatEditableNumber(safeRounded, step: step)
    }

    private func saveCustomRule() {
        let threshold = resolvedThreshold
        let safeTitle = String(
            customRuleTitle
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .prefix(48)
        )
        viewModel.addCustomAlertRule(
            metric: selectedMetric,
            direction: selectedDirection,
            threshold: threshold,
            title: safeTitle
        )
        customRuleTitle = ""
        withAnimation(ObsidianTheme.horologySpring) {
            isComposerExpanded = false
        }
    }

    private func inspectAsset(_ asset: MacroAssetID) {
        viewModel.openAssetFromSheet(asset)
    }

    private func decimalPlaces(for step: Double) -> Int {
        let magnitude = abs(step)
        guard magnitude > 0, magnitude.isFinite else { return 0 }
        var scale = 1.0
        for places in 0...4 {
            let scaled = magnitude * scale
            if abs(scaled - scaled.rounded()) < 1e-6 {
                return places
            }
            scale *= 10.0
        }
        return 2
    }

    private func roundingScale(for step: Double) -> Double {
        let places = decimalPlaces(for: step)
        var scale = 1.0
        if places > 0 {
            for _ in 0..<places {
                scale *= 10.0
            }
        }
        return scale
    }

    private func formattedMetricDisplay(_ value: Double, for metric: MacroAlertMetric) -> String {
        sanitizedAlertDisplay(metric.formatValue(value), metric: metric, value: value)
    }

    private func sanitizedAlertDisplay(_ raw: String, metric: MacroAlertMetric, value: Double) -> String {
        if (metric == .yieldCurve10Y3M && value.isFinite && abs(value) < 0.5)
            || raw == "+0 bps"
            || raw == "-0 bps" {
            return "0 bps"
        }
        return raw
    }

    private func formatEditableNumber(_ value: Double, step: Double) -> String {
        let decimals = decimalPlaces(for: step)
        let normalized = abs(value) < 1e-9 ? 0.0 : value
        return String(format: "%.\(decimals)f", locale: Locale(identifier: "en_US_POSIX"), normalized)
    }
}
