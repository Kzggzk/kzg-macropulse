import Charts
import SwiftUI

@MainActor
public struct YieldCurveSheet: View {
    private let snapshot: MarketSnapshot
    private let isChinese: Bool
    private let onSelectAsset: (MacroAssetID) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedTenorLabel: String? = nil

    public init(
        snapshot: MarketSnapshot,
        isChinese: Bool,
        onSelectAsset: @escaping (MacroAssetID) -> Void
    ) {
        self.snapshot = snapshot
        self.isChinese = isChinese
        self.onSelectAsset = onSelectAsset
    }

    private func t(_ en: String, _ zh: String) -> String {
        isChinese ? zh : en
    }

    private var isLight: Bool {
        colorScheme == .light
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    public var body: some View {
        let curve = YieldCurveEngine.analyze(snapshot: snapshot)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    sheetHeader(curve: curve)
                    curveChartCard(curve: curve)
                    spreadMetricsGrid(curve: curve)
                    tenorLedgerSection(curve: curve)
                    narrativeCard(curve: curve)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 42)
                .frame(maxWidth: isRegularWidth ? 780 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(t("Yield Curve", "收益率曲线"))
                        .font(.system(size: 14, weight: .semibold, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Done", "完成")) {
                        dismiss()
                    }
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .accessibilityIdentifier("yield_curve_sheet_close")
                }
            }
            .toolbarBackground(ObsidianTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .presentationBackground(ObsidianTheme.bgDeep)
        .onChange(of: selectedTenorLabel) { oldValue, newValue in
            if newValue != nil && newValue != oldValue {
                HapticsManager.shared.playChartScrubTick()
            }
        }
    }

    // MARK: - Header

    private func sheetHeader(curve: YieldCurveSnapshot) -> some View {
        let accent = shapeAccent(for: curve.shape)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(t("US TREASURY TERM STRUCTURE", "美国国债期限结构"))
                        .font(ObsidianTypography.monographEyebrow)
                        .tracking(1.0)
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)

                    Text(t("Yield Curve", "美债收益率曲线"))
                        .font(ObsidianTypography.mastheadTitle)
                        .tracking(-0.35)
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                }

                Spacer(minLength: 6)

                HStack(spacing: 5.5) {
                    Circle()
                        .fill(accent)
                        .frame(width: 5.5, height: 5.5)

                    Text(curve.shape.label(isChinese: isChinese))
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Capsule(style: .continuous)
                        .fill(accent.opacity(isLight ? 0.11 : 0.15))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(accent.opacity(0.32), lineWidth: 0.6)
                )
                .accessibilityIdentifier("yield_curve_shape_badge")
            }

            let summary = curve.shape.summary(isChinese: isChinese)
            if !summary.isEmpty {
                Text(summary)
                    .font(.system(size: 12.5, weight: .regular, design: .default))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - 4-Tenor Swift Chart Card

    private func curveChartCard(curve: YieldCurveSnapshot) -> some View {
        let points = curve.points.filter { $0.currentYield.isFinite && $0.prior30DYield.isFinite }
        let inspected = points.first { $0.label == selectedTenorLabel }
        let tenorOrder = points.map(\.label)
        let domain = curveYDomain(for: points)
        let gridColor = ObsidianTheme.textPrimary.opacity(isLight ? 0.09 : 0.07)
        let priorLineColor = ObsidianTheme.textSecondary.opacity(isLight ? 0.72 : 0.64)
        let slopeTint = spread10Y3MColor(curve.spread10Y3MBps)

        return VStack(alignment: .leading, spacing: 14) {
            // Hero readout strip (switches seamlessly when scrubbing a tenor)
            HStack(alignment: .lastTextBaseline, spacing: 10) {
                if let pt = inspected {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(pt.label) · \(pt.asset.shortTicker)")
                            .font(ObsidianTypography.monographEyebrow)
                            .tracking(0.8)
                            .foregroundStyle(ObsidianTheme.champagne)

                        Text(formatYield(pt.currentYield))
                            .font(ObsidianTypography.heroMetric)
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .contentTransition(.numericText())
                    }

                    Spacer(minLength: 6)

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(t("30D Ago", "30日前")) \(formatYield(pt.prior30DYield))")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textSecondary)

                        Text(MacroFormatting.signedBps(pt.change30DBps, decimals: 1))
                            .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.deltaColor(pt.change30DBps))
                            .contentTransition(.numericText())
                    }
                } else {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t("10Y – 3M BENCHMARK SLOPE", "10Y – 3M 基准斜率"))
                            .font(ObsidianTypography.monographEyebrow)
                            .tracking(0.8)
                            .foregroundStyle(ObsidianTheme.textMuted)

                        Text(MacroFormatting.signedBps(curve.spread10Y3MBps, decimals: 1))
                            .font(ObsidianTypography.heroMetric)
                            .monospacedDigit()
                            .foregroundStyle(slopeTint)
                            .contentTransition(.numericText())
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }

                    Spacer(minLength: 6)

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(t("30D SLOPE Δ", "30日斜率变化"))
                            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                            .tracking(0.6)
                            .foregroundStyle(ObsidianTheme.textMuted)

                        Text(MacroFormatting.signedBps(curve.spread10Y3MChange30DBps, decimals: 1))
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.deltaColor(curve.spread10Y3MChange30DBps))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5.5)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                    )
                }
            }

            // Legend row
            HStack(spacing: 14) {
                HStack(spacing: 5) {
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.champagne)
                        .frame(width: 14, height: 2.5)
                    Text(t("Today", "今日"))
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }

                HStack(spacing: 5) {
                    HStack(spacing: 2) {
                        Rectangle().fill(priorLineColor).frame(width: 5, height: 1.5)
                        Rectangle().fill(priorLineColor).frame(width: 5, height: 1.5)
                    }
                    Text(t("30D Ago", "30日前"))
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                }

                Spacer(minLength: 4)

                Text(inspected == nil ? t("Drag to inspect", "拖动查看点位") : t("Release to reset", "松开恢复总览"))
                    .font(.system(size: 9, weight: .regular, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)
            }

            // Swift Chart
            if points.count >= 2 {
                Chart {
                    // Subtle champagne area wash beneath Today's yield curve
                    ForEach(points) { pt in
                        AreaMark(
                            x: .value("Tenor", pt.label),
                            yStart: .value("Floor", domain.lowerBound),
                            yEnd: .value("Yield", pt.currentYield),
                            series: .value("CurveFill", "TodayFill")
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    ObsidianTheme.champagne.opacity(isLight ? 0.16 : 0.20),
                                    ObsidianTheme.champagne.opacity(0.01)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }

                    // 30D Ago dashed muted curve
                    ForEach(points) { pt in
                        LineMark(
                            x: .value("Tenor", pt.label),
                            y: .value("Yield", pt.prior30DYield),
                            series: .value("Curve", "Prior30D")
                        )
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 1.45, lineCap: .round, dash: [4, 3]))
                        .foregroundStyle(priorLineColor)

                        PointMark(
                            x: .value("Tenor", pt.label),
                            y: .value("Yield", pt.prior30DYield)
                        )
                        .symbolSize(22)
                        .foregroundStyle(priorLineColor)
                    }

                    // Active scrub guide
                    if let pt = inspected {
                        RuleMark(x: .value("Tenor", pt.label))
                            .lineStyle(StrokeStyle(lineWidth: 0.85, dash: [3, 3]))
                            .foregroundStyle(ObsidianTheme.champagne.opacity(0.70))
                    }

                    // Today solid Champagne curve + PointMarks
                    ForEach(points) { pt in
                        let isSelected = pt.label == selectedTenorLabel
                        let annotationPosition: AnnotationPosition = pt.currentYield >= pt.prior30DYield ? .top : .bottom
                        LineMark(
                            x: .value("Tenor", pt.label),
                            y: .value("Yield", pt.currentYield),
                            series: .value("Curve", "Today")
                        )
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 2.4, lineCap: .round))
                        .foregroundStyle(ObsidianTheme.champagne)

                        PointMark(
                            x: .value("Tenor", pt.label),
                            y: .value("Yield", pt.currentYield)
                        )
                        .symbolSize(isSelected ? 92 : 54)
                        .foregroundStyle(ObsidianTheme.champagne)
                        .annotation(position: annotationPosition, alignment: .center, spacing: 8) {
                            Text(formatYield(pt.currentYield))
                                .font(.system(size: isSelected ? 10 : 9, weight: .semibold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(isSelected ? ObsidianTheme.champagne : ObsidianTheme.textPrimary)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(ObsidianTheme.milledGraphite.opacity(0.92))
                                )
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(
                                            isSelected ? ObsidianTheme.champagneHairline : ObsidianTheme.hairline,
                                            lineWidth: 0.5
                                        )
                                )
                        }
                    }
                }
                .chartXScale(domain: tenorOrder)
                .chartYScale(domain: domain)
                .chartXSelection(value: $selectedTenorLabel)
                .chartLegend(.hidden)
                .chartXAxis {
                    AxisMarks(values: tenorOrder) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(gridColor)
                        AxisValueLabel()
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(gridColor)
                        AxisValueLabel {
                            if let rate = value.as(Double.self) {
                                Text(formatYield(rate))
                                    .font(ObsidianTypography.chartAxis)
                                    .monospacedDigit()
                                    .foregroundStyle(ObsidianTheme.textMuted)
                            }
                        }
                    }
                }
                .frame(height: isRegularWidth ? 256 : 220)
                .accessibilityIdentifier("yield_curve_chart")
            } else {
                Text(t("Insufficient tenor quotes to render curve.", "期限报价数据不足，暂无法绘制曲线。"))
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 140)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)
                    )
                    .accessibilityIdentifier("yield_curve_chart")
            }
        }
        .obsidianCard(
            padding: 16,
            cornerRadius: 22,
            accentBorder: curve.shape.isWarning ? shapeAccent(for: curve.shape).opacity(0.55) : nil,
            background: ObsidianTheme.milledGraphite
        )
    }

    // MARK: - 4 Spread Metric Cards

    private func spreadMetricsGrid(curve: YieldCurveSnapshot) -> some View {
        let card10Y3M = spreadMetricCard(
            code: "10Y–3M",
            caption: t("Recession Gauge", "经典衰退指标"),
            value: MacroFormatting.signedBps(curve.spread10Y3MBps, decimals: 1),
            tag: spreadStatusTag(curve.spread10Y3MBps, invertThreshold: -10.0, flatThreshold: 20.0),
            tint: spread10Y3MColor(curve.spread10Y3MBps),
            highlightBorder: curve.spread10Y3MBps < -10.0 ? ObsidianTheme.crimson.opacity(0.45) : nil
        )
        let card30Y5Y = spreadMetricCard(
            code: "30Y–5Y",
            caption: t("Long-End Slope", "长端斜率"),
            value: MacroFormatting.signedBps(curve.spread30Y5YBps, decimals: 1),
            tag: spreadStatusTag(curve.spread30Y5YBps, invertThreshold: 0.0, flatThreshold: 15.0),
            tint: spreadSlopeColor(curve.spread30Y5YBps, flatThreshold: 15.0),
            highlightBorder: nil
        )
        let card10Y5Y = spreadMetricCard(
            code: "10Y–5Y",
            caption: t("Belly-to-10Y", "中长端利差"),
            value: MacroFormatting.signedBps(curve.spread10Y5YBps, decimals: 1),
            tag: spreadStatusTag(curve.spread10Y5YBps, invertThreshold: 0.0, flatThreshold: 12.0),
            tint: spreadSlopeColor(curve.spread10Y5YBps, flatThreshold: 12.0),
            highlightBorder: nil
        )
        let cardButterfly = spreadMetricCard(
            code: t("BUTTERFLY", "蝶式曲率"),
            caption: "2×5Y − 3M − 30Y",
            value: MacroFormatting.signedBps(curve.butterflyBps, decimals: 1),
            tag: butterflyTag(curve.butterflyBps),
            tint: butterflyColor(curve.butterflyBps),
            highlightBorder: nil
        )

        return Group {
            if isRegularWidth {
                HStack(spacing: 10) {
                    card10Y3M
                    card30Y5Y
                    card10Y5Y
                    cardButterfly
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(spacing: 10) {
                    HStack(spacing: 10) {
                        card10Y3M
                        card30Y5Y
                    }
                    .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 10) {
                        card10Y5Y
                        cardButterfly
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func spreadMetricCard(
        code: String,
        caption: String,
        value: String,
        tag: String,
        tint: Color,
        highlightBorder: Color?
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Text(code)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(0.6)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)

                Spacer(minLength: 2)

                Text(tag)
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule(style: .continuous)
                            .fill(tint.opacity(isLight ? 0.11 : 0.14))
                    )
            }

            Text(value)
                .font(.system(size: 17, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
                .contentTransition(.numericText())

            Spacer(minLength: 0)

            Text(caption)
                .font(.system(size: 10, weight: .regular, design: .default))
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .obsidianCard(
            padding: 13,
            cornerRadius: 16,
            accentBorder: highlightBorder,
            background: ObsidianTheme.milledGraphite
        )
    }

    // MARK: - 4 Clickable Tenor Rows

    private func tenorLedgerSection(curve: YieldCurveSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(t("BENCHMARK TENORS", "基准期限明细"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(0.95)
                    .foregroundStyle(ObsidianTheme.textMuted)

                Spacer(minLength: 4)

                Text(t("Tap to open chart", "点击查看详情"))
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagne)
            }
            .padding(.horizontal, 2)

            VStack(spacing: 0) {
                ForEach(Array(curve.points.enumerated()), id: \.offset) { index, point in
                    if index > 0 {
                        HairlineDivider()
                            .padding(.horizontal, 14)
                    }
                    tenorRow(point: point)
                }
            }
            .obsidianCard(padding: 0, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
        }
    }

    private func tenorRow(point: YieldCurveTenorPoint) -> some View {
        let quote = snapshot.quote(for: point.asset)
        let change30DColor = ObsidianTheme.deltaColor(point.change30DBps)
        let displayName = isChinese ? point.asset.compactNameZH : point.asset.compactNameEN

        return Button {
            HapticsManager.shared.playSelection()
            onSelectAsset(point.asset)
        } label: {
            HStack(spacing: 12) {
                // Tenor pill medallion
                Text(point.label)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .frame(width: 44, height: 34)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(ObsidianTheme.champagne.opacity(isLight ? 0.11 : 0.13))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.6)
                    )

                VStack(alignment: .leading, spacing: 2.5) {
                    HStack(spacing: 6) {
                        Text(displayName)
                            .font(.system(size: 14, weight: .semibold, design: .default))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)

                        Text(point.asset.shortTicker)
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .lineLimit(1)
                    }

                    Text("\(t("30D ago", "30日前")) \(formatYield(point.prior30DYield)) · \(point.asset.yahooSymbol)")
                        .font(.system(size: 10.5, weight: .regular, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 2.5) {
                    Text(formatYield(point.currentYield))
                        .font(.system(size: 15.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)

                    HStack(spacing: 4) {
                        Text("30D")
                            .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textMuted)
                        Text(MacroFormatting.signedBps(point.change30DBps, decimals: 1))
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(change30DColor)
                            .lineLimit(1)
                    }

                    if let quote {
                        Text("1D \(MacroFormatting.signedBps(quote.change1DBps, decimals: 1))")
                            .font(.system(size: 9, weight: .medium, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .lineLimit(1)
                    }
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.textMuted.opacity(0.75))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityIdentifier("yield_curve_tenor_\(point.label)")
    }

    // MARK: - Bilingual Narrative Card

    private func narrativeCard(curve: YieldCurveSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)

                Text(t("DESK INTERPRETATION", "宏观曲线解读"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(0.95)
                    .foregroundStyle(ObsidianTheme.champagne)

                Spacer(minLength: 4)

                Text(curve.shape.label(isChinese: isChinese))
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
            }

            Text(curve.narrative(isChinese: isChinese))
                .font(ObsidianTypography.editorialBody)
                .foregroundStyle(ObsidianTheme.textPrimary.opacity(0.90))
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)

            HairlineDivider()
                .padding(.top, 2)

            Text(
                t(
                    "Educational term-structure snapshot derived from US Treasury benchmarks (3M, 5Y, 10Y, 30Y).",
                    "基于美债基准期限（3M、5Y、10Y、30Y）的宏观教学快照，仅供参考。"
                )
            )
            .font(.system(size: 10, weight: .regular, design: .default))
            .foregroundStyle(ObsidianTheme.textMuted)
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
        }
        .obsidianCard(
            padding: 16,
            cornerRadius: 20,
            accentBorder: ObsidianTheme.champagneHairline,
            background: ObsidianTheme.milledGraphite
        )
    }

    // MARK: - Helpers

    private func curveYDomain(for points: [YieldCurveTenorPoint]) -> ClosedRange<Double> {
        let values = points.flatMap { [$0.currentYield, $0.prior30DYield] }.filter(\.isFinite)
        guard let minV = values.min(), let maxV = values.max() else {
            return 0.0...6.0
        }
        let rawSpan = maxV - minV
        let span = rawSpan.isFinite ? max(rawSpan, 0.30) : 0.30
        let lowerPad = max(0.28, span * 0.32)
        let upperPad = max(0.28, span * 0.38)
        let lower = minV - lowerPad
        let upper = maxV + upperPad
        guard lower.isFinite && upper.isFinite && lower < upper else {
            return 0.0...6.0
        }
        return lower...upper
    }

    private func formatYield(_ value: Double) -> String {
        guard value.isFinite else { return "--" }
        let clean = abs(value) < 0.0005 ? 0.0 : value
        return String(format: "%.2f%%", clean)
    }

    private func shapeAccent(for shape: YieldCurveShape) -> Color {
        switch shape {
        case .normalSteep:
            return ObsidianTheme.emerald
        case .bullSteepener:
            return ObsidianTheme.cyan
        case .bearSteepener, .flat:
            return ObsidianTheme.champagne
        case .inverted:
            return ObsidianTheme.crimson
        }
    }

    private func spread10Y3MColor(_ bps: Double) -> Color {
        guard bps.isFinite else { return ObsidianTheme.textSecondary }
        if bps < -10.0 {
            return ObsidianTheme.crimson
        }
        if bps < 20.0 {
            return ObsidianTheme.champagne
        }
        return ObsidianTheme.emerald
    }

    private func spreadSlopeColor(_ bps: Double, flatThreshold: Double) -> Color {
        guard bps.isFinite else { return ObsidianTheme.textSecondary }
        if bps < 0.0 {
            return ObsidianTheme.crimson
        }
        if bps < flatThreshold {
            return ObsidianTheme.champagne
        }
        return ObsidianTheme.emerald
    }

    private func spreadStatusTag(_ bps: Double, invertThreshold: Double, flatThreshold: Double) -> String {
        guard bps.isFinite else { return "--" }
        if bps < invertThreshold {
            return t("Inverted", "倒挂")
        }
        if bps < flatThreshold {
            return t("Flat", "平坦")
        }
        return t("Steep", "正斜率")
    }

    private func butterflyColor(_ bps: Double) -> Color {
        guard bps.isFinite else { return ObsidianTheme.textSecondary }
        if abs(bps) < 5.0 {
            return ObsidianTheme.textSecondary
        }
        return bps > 0 ? ObsidianTheme.champagne : ObsidianTheme.cyan
    }

    private func butterflyTag(_ bps: Double) -> String {
        guard bps.isFinite else { return "--" }
        if abs(bps) < 5.0 {
            return t("Neutral", "中性")
        }
        return bps > 0 ? t("Humped", "中端凸起") : t("Concave", "中端凹陷")
    }
}
