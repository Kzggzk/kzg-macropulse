import Charts
import SwiftUI

@MainActor
public struct SpreadRatioSheet: View {
    private let initialRatioID: MacroRatioID
    private let snapshot: MarketSnapshot
    private let isChinese: Bool
    private let onSelectAsset: (MacroAssetID) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedRatioID: MacroRatioID
    @State private var cachedAnalysis: SpreadRatioAnalysis
    @State private var selectedDate: Date? = nil
    @State private var lastSnappedPointID: Int? = nil

    public init(
        ratioID: MacroRatioID,
        snapshot: MarketSnapshot,
        isChinese: Bool,
        onSelectAsset: @escaping (MacroAssetID) -> Void
    ) {
        self.initialRatioID = ratioID
        self.snapshot = snapshot
        self.isChinese = isChinese
        self.onSelectAsset = onSelectAsset
        self._selectedRatioID = State(initialValue: ratioID)
        self._cachedAnalysis = State(initialValue: SpreadRatioEngine.analyze(ratioID, snapshot: snapshot))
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
        let analysis = cachedAnalysis

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    sheetHeader(analysis: analysis)
                        .padding(.horizontal, 20)

                    ratioSwitcherStrip

                    VStack(alignment: .leading, spacing: 18) {
                        heroMetricsCard(analysis: analysis)
                        ratioChartCard(analysis: analysis)
                        legsJumpSection(ratioID: analysis.ratioID)
                        interpretationCard(analysis: analysis)
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.top, 12)
                .padding(.bottom, 42)
                .frame(maxWidth: isRegularWidth ? 820 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(t("Spreads & Ratios", "利差与比值"))
                        .font(.system(size: 14, weight: .semibold, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Done", "完成")) {
                        dismiss()
                    }
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .accessibilityIdentifier("spread_ratio_sheet_close")
                }
            }
            .toolbarBackground(ObsidianTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .presentationBackground(ObsidianTheme.bgDeep)
        .onChange(of: initialRatioID) { _, newValue in
            selectedRatioID = newValue
            selectedDate = nil
            lastSnappedPointID = nil
        }
        .onChange(of: selectedRatioID) { _, newRatio in
            cachedAnalysis = SpreadRatioEngine.analyze(newRatio, snapshot: snapshot)
        }
        .onChange(of: snapshot.updatedAt) { _, _ in
            cachedAnalysis = SpreadRatioEngine.analyze(selectedRatioID, snapshot: snapshot)
        }
        .onChange(of: selectedDate) { _, newDate in
            let snappedID = inspectedPoint(in: analysis.series, date: newDate)?.id
            if snappedID != nil && snappedID != lastSnappedPointID {
                HapticsManager.shared.playChartScrubTick()
            }
            lastSnappedPointID = snappedID
        }
    }

    // MARK: - Header

    private func sheetHeader(analysis: SpreadRatioAnalysis) -> some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(t("CROSS-ASSET SPREAD & RATIO", "跨资产利差与比值透视"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(analysis.ratioID.title(isChinese: isChinese))
                    .font(ObsidianTypography.mastheadTitle)
                    .tracking(-0.35)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.84)
            }

            Spacer(minLength: 6)

            Text(analysis.ratioID.shortCode)
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .tracking(0.5)
                .foregroundStyle(ObsidianTheme.champagne)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.anodizedSlate)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.6)
                )
        }
    }

    // MARK: - 8-Ratio Switcher Pills

    private var ratioSwitcherStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(MacroRatioID.allCases) { ratio in
                        let isSelected = ratio == selectedRatioID
                        Button {
                            guard ratio != selectedRatioID else { return }
                            HapticsManager.shared.playSelection()
                            selectedDate = nil
                            lastSnappedPointID = nil
                            selectedRatioID = ratio
                        } label: {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.champagne.opacity(0.65))
                                    .frame(width: 4.5, height: 4.5)

                                Text(ratio.shortCode)
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isSelected ? ObsidianTheme.champagne : ObsidianTheme.milledGraphite)
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(
                                        isSelected ? ObsidianTheme.champagne : ObsidianTheme.hairlineStrong,
                                        lineWidth: 0.6
                                    )
                            )
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                        .id(ratio)
                        .accessibilityLabel(ratio.title(isChinese: isChinese))
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier("spread_ratio_pill_\(ratio.rawValue)")
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 2)
            }
            .onAppear {
                proxy.scrollTo(selectedRatioID, anchor: .center)
            }
            .onChange(of: selectedRatioID) { _, newRatio in
                withAnimation(ObsidianMotion.horologySnap) {
                    proxy.scrollTo(newRatio, anchor: .center)
                }
            }
        }
    }

    // MARK: - Hero Value, 30D Change, Z-Score & Percentile Bar

    private func heroMetricsCard(analysis: SpreadRatioAnalysis) -> some View {
        let inspected = inspectedPoint(in: analysis.series, date: selectedDate)
        let changeColor = analysis.isPositiveChange ? ObsidianTheme.emerald : ObsidianTheme.crimson
        let safeZ = analysis.zScore30D.isFinite ? (abs(analysis.zScore30D) < 0.005 ? 0.0 : analysis.zScore30D) : 0.0
        let zColor = zScoreColor(safeZ)
        let clampedPct = min(max(analysis.percentile30D, 0), 100)
        let pctFraction = Double(clampedPct) / 100.0
        let displayValue = inspected.map { formatSeriesValue($0.value, ratioID: analysis.ratioID) }
            ?? analysis.formattedCurrent

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    if let pt = inspected {
                        Text("\(t("INSPECTING", "查看日期")) · \(MacroFormatting.localizedShortDate(pt.date, isChinese: isChinese))")
                            .font(ObsidianTypography.monographEyebrow)
                            .tracking(0.75)
                            .foregroundStyle(ObsidianTheme.champagne)
                    } else {
                        Text(
                            analysis.ratioID == .copperGold
                                ? t("CURRENT READING · ×1000", "当前读数 · ×1000")
                                : t("CURRENT READING", "当前读数")
                        )
                            .font(ObsidianTypography.monographEyebrow)
                            .tracking(0.75)
                            .foregroundStyle(ObsidianTheme.textMuted)
                    }

                    Text(displayValue)
                        .font(.system(size: 34, weight: .light, design: .default))
                        .tracking(-0.8)
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)

                    HStack(spacing: 6) {
                        Text(t("30D", "30日"))
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textMuted)

                        Text(analysis.change30DFormatted)
                            .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(changeColor)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 6)

                // Z-Score medallion
                VStack(alignment: .trailing, spacing: 3) {
                    Text(t("30D Z-SCORE", "30日 Z-分位"))
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .tracking(0.65)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)

                    Text(formatZScore(safeZ))
                        .font(.system(size: 19, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(zColor)
                        .contentTransition(.numericText())
                        .lineLimit(1)

                    Text(zScoreTag(safeZ))
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(zColor)
                        .lineLimit(1)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(zColor.opacity(isLight ? 0.09 : 0.12))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(zColor.opacity(0.28), lineWidth: 0.6)
                )
            }

            HairlineDivider()

            // 30D Percentile Range Bar
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(t("30D PERCENTILE RANGE", "30日区间分位"))
                        .font(ObsidianTypography.monographEyebrow)
                        .tracking(0.75)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    Text(percentileTag(clampedPct))
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textSecondary)

                    Text("\(clampedPct)%")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.champagne)
                        .contentTransition(.numericText())
                }

                GeometryReader { geo in
                    let width = geo.size.width.isFinite ? max(geo.size.width, 1.0) : 1.0
                    let pipSize: CGFloat = 12.0
                    let fillWidth = max(pipSize * 0.5, width * CGFloat(pctFraction))
                    let pipOffset = min(max(width * CGFloat(pctFraction) - pipSize * 0.5, 0), max(width - pipSize, 0))

                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)
                            .frame(height: 6)
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                            )

                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        ObsidianTheme.champagne.opacity(0.35),
                                        ObsidianTheme.champagne
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: min(fillWidth, width), height: 6)

                        // Quartile reference hairlines (25% / 50% / 75%)
                        ForEach([0.25, 0.50, 0.75], id: \.self) { tick in
                            Rectangle()
                                .fill(ObsidianTheme.textMuted.opacity(0.38))
                                .frame(width: 0.75, height: 10)
                                .offset(x: width * CGFloat(tick))
                        }

                        // Machined position pip
                        Circle()
                            .fill(ObsidianTheme.champagne)
                            .frame(width: pipSize, height: pipSize)
                            .overlay(
                                Circle()
                                    .strokeBorder(ObsidianTheme.milledGraphite, lineWidth: 2)
                            )
                            .offset(x: pipOffset)
                    }
                    .frame(height: 16)
                }
                .frame(height: 16)

                HStack {
                    Text("\(t("LOW", "低")) \(formatSeriesValue(analysis.min30D, ratioID: analysis.ratioID))")
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)

                    Spacer()

                    Text(t("50%", "中位"))
                        .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted.opacity(0.75))

                    Spacer()

                    Text("\(t("HIGH", "高")) \(formatSeriesValue(analysis.max30D, ratioID: analysis.ratioID))")
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                }
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 22, background: ObsidianTheme.milledGraphite)
    }

    // MARK: - 30D Swift Chart (±1σ Band + 20D EMA)

    private func ratioChartCard(analysis: SpreadRatioAnalysis) -> some View {
        let series = analysis.series.filter {
            $0.value.isFinite && $0.ema20.isFinite && $0.upperBand.isFinite && $0.lowerBand.isFinite
        }
        let inspected = inspectedPoint(in: series, date: selectedDate)
        let lineAccent = analysis.isPositiveChange ? ObsidianTheme.emerald : ObsidianTheme.crimson
        let gridColor = ObsidianTheme.textPrimary.opacity(isLight ? 0.09 : 0.07)
        let domain = chartYDomain(for: analysis)
        let tickDates = xAxisDates(for: series)
        let latestEMA = inspected?.ema20 ?? series.last?.ema20

        return VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    chartLegendItems(shortCode: analysis.ratioID.shortCode, lineAccent: lineAccent)
                    Spacer(minLength: 4)
                    chartLegendTrailing(inspected: inspected, ratioID: analysis.ratioID)
                }
                VStack(alignment: .leading, spacing: 6) {
                    chartLegendItems(shortCode: analysis.ratioID.shortCode, lineAccent: lineAccent)
                    chartLegendTrailing(inspected: inspected, ratioID: analysis.ratioID)
                }
            }

            if series.count >= 2 {
                Chart {
                    // 1. ±1σ shaded volatility envelope
                    ForEach(series) { pt in
                        AreaMark(
                            x: .value("Date", pt.date),
                            yStart: .value("LowerBand", pt.lowerBand),
                            yEnd: .value("UpperBand", pt.upperBand),
                            series: .value("AreaSeries", "SigmaBand")
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(ObsidianTheme.champagne.opacity(isLight ? 0.14 : 0.11))

                        LineMark(
                            x: .value("Date", pt.date),
                            y: .value("UpperBand", pt.upperBand),
                            series: .value("Series", "SigmaUpper")
                        )
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 0.6, dash: [2, 3]))
                        .foregroundStyle(ObsidianTheme.champagne.opacity(isLight ? 0.38 : 0.28))

                        LineMark(
                            x: .value("Date", pt.date),
                            y: .value("LowerBand", pt.lowerBand),
                            series: .value("Series", "SigmaLower")
                        )
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 0.6, dash: [2, 3]))
                        .foregroundStyle(ObsidianTheme.champagne.opacity(isLight ? 0.38 : 0.28))
                    }

                    // 2. 20D EMA dashed Champagne line
                    ForEach(series) { pt in
                        LineMark(
                            x: .value("Date", pt.date),
                            y: .value("EMA20", pt.ema20),
                            series: .value("Series", "EMA20")
                        )
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 1.35, lineCap: .round, dash: [5, 3]))
                        .foregroundStyle(ObsidianTheme.champagne.opacity(isLight ? 0.94 : 0.88))
                    }

                    // 3. Primary 30D ratio series line
                    ForEach(series) { pt in
                        LineMark(
                            x: .value("Date", pt.date),
                            y: .value("Ratio", pt.value),
                            series: .value("Series", "Ratio")
                        )
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 2.1, lineCap: .round))
                        .foregroundStyle(lineAccent)
                    }

                    // 4. Interactive scrub indicator
                    if let pt = inspected {
                        RuleMark(x: .value("Date", pt.date))
                            .lineStyle(StrokeStyle(lineWidth: 0.85, dash: [4, 3]))
                            .foregroundStyle(ObsidianTheme.champagne.opacity(0.84))

                        PointMark(
                            x: .value("Date", pt.date),
                            y: .value("Ratio", pt.value)
                        )
                        .symbolSize(72)
                        .foregroundStyle(ObsidianTheme.champagne)

                        PointMark(
                            x: .value("Date", pt.date),
                            y: .value("EMA20", pt.ema20)
                        )
                        .symbolSize(26)
                        .foregroundStyle(ObsidianTheme.textSecondary)
                    }
                }
                .chartYScale(domain: domain)
                .chartXSelection(value: $selectedDate)
                .chartLegend(.hidden)
                .chartXAxis {
                    AxisMarks(position: .bottom, values: tickDates) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(gridColor)
                        if let date = value.as(Date.self) {
                            AxisValueLabel {
                                Text(date, format: xAxisFormat)
                                    .font(ObsidianTypography.chartAxis)
                                    .foregroundStyle(ObsidianTheme.textMuted)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(gridColor)
                        AxisValueLabel {
                            if let num = value.as(Double.self) {
                                Text(formatAxisValue(num, ratioID: analysis.ratioID))
                                    .font(ObsidianTypography.chartAxis)
                                    .monospacedDigit()
                                    .foregroundStyle(ObsidianTheme.textMuted)
                            }
                        }
                    }
                }
                .padding(.trailing, 4)
                .frame(height: isRegularWidth ? 264 : 224)
                .id(selectedRatioID)
                .transaction { $0.animation = nil }
                .accessibilityIdentifier("spread_ratio_chart")
            } else {
                Text(t("Insufficient 30D history for this ratio.", "该比值 30 日历史序列不足。"))
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 150)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)
                    )
                    .accessibilityIdentifier("spread_ratio_chart")
            }

            HairlineDivider()

            HStack(spacing: 0) {
                telemetryCell(
                    label: t("30D MIN", "30日最低"),
                    value: formatSeriesValue(analysis.min30D, ratioID: analysis.ratioID),
                    color: ObsidianTheme.textPrimary
                )
                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 2)
                telemetryCell(
                    label: t("20D EMA", "20日均线"),
                    value: latestEMA.map { formatSeriesValue($0, ratioID: analysis.ratioID) } ?? "--",
                    color: ObsidianTheme.champagne
                )
                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 2)
                telemetryCell(
                    label: t("30D MAX", "30日最高"),
                    value: formatSeriesValue(analysis.max30D, ratioID: analysis.ratioID),
                    color: ObsidianTheme.textPrimary
                )
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .obsidianCard(padding: 16, cornerRadius: 22, background: ObsidianTheme.milledGraphite)
    }

    private func chartLegendItems(shortCode: String, lineAccent: Color) -> some View {
        HStack(spacing: 12) {
            HStack(spacing: 4.5) {
                Capsule(style: .continuous)
                    .fill(lineAccent)
                    .frame(width: 12, height: 2.2)
                Text(shortCode)
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
            }

            HStack(spacing: 4.5) {
                HStack(spacing: 1.5) {
                    Rectangle().fill(ObsidianTheme.champagne).frame(width: 4.5, height: 1.5)
                    Rectangle().fill(ObsidianTheme.champagne).frame(width: 4.5, height: 1.5)
                }
                Text("EMA20")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
            }

            HStack(spacing: 4.5) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(ObsidianTheme.champagne.opacity(isLight ? 0.24 : 0.20))
                    .overlay(
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .strokeBorder(ObsidianTheme.champagne.opacity(0.45), lineWidth: 0.5)
                    )
                    .frame(width: 11, height: 7)
                Text("±1σ")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
            }
        }
    }

    @ViewBuilder
    private func chartLegendTrailing(inspected: RatioDataPoint?, ratioID: MacroRatioID) -> some View {
        if let pt = inspected {
            Text("EMA \(formatSeriesValue(pt.ema20, ratioID: ratioID))")
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.champagne)
                .lineLimit(1)
        } else {
            Text(t("Drag to inspect", "拖动查看"))
                .font(.system(size: 9, weight: .regular, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
        }
    }

    private func telemetryCell(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 8, weight: .medium, design: .monospaced))
                .tracking(0.45)
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.76)

            Text(value)
                .font(ObsidianTypography.chartCallout)
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 1-Tap Leg A / Leg B Jump Chips

    private func legsJumpSection(ratioID: MacroRatioID) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(t("UNDERLYING BENCHMARK LEGS", "底层基准腿 · 一键穿透"))
                .font(ObsidianTypography.monographEyebrow)
                .tracking(0.95)
                .foregroundStyle(ObsidianTheme.textMuted)
                .padding(.horizontal, 2)

            if let legB = ratioID.legB {
                HStack(spacing: 10) {
                    legChip(
                        asset: ratioID.legA,
                        roleLabel: ratioID == .curve10Y3M ? t("LEG A · LONG", "A腿 · 长端") : t("LEG A · NUM", "A腿 · 分子")
                    )
                    legChip(
                        asset: legB,
                        roleLabel: ratioID == .curve10Y3M ? t("LEG B · SHORT", "B腿 · 短端") : t("LEG B · DENOM", "B腿 · 分母")
                    )
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                legChip(
                    asset: ratioID.legA,
                    roleLabel: t("PRIMARY BENCHMARK", "核心基准资产")
                )
            }
        }
    }

    private func legChip(asset: MacroAssetID, roleLabel: String) -> some View {
        let quote = snapshot.quote(for: asset)
        let accent = ObsidianTheme.categoryAccent(asset.category)
        let name = isChinese ? asset.compactNameZH : asset.compactNameEN

        return Button {
            HapticsManager.shared.playSelection()
            onSelectAsset(asset)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text(roleLabel)
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .tracking(0.55)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)

                    Spacer(minLength: 2)

                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                }

                HStack(spacing: 6) {
                    Text(asset.shortTicker)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(accent)
                        .lineLimit(1)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule(style: .continuous)
                                .fill(accent.opacity(isLight ? 0.12 : 0.16))
                        )

                    Text(name)
                        .font(.system(size: 12.5, weight: .semibold, design: .default))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }

                if let quote {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(MacroFormatting.price(quote.price, asset: asset, compact: true))
                            .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)

                        Spacer(minLength: 2)

                        Text(formattedAssetDelta(quote))
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.deltaColor(quote.change1D))
                            .lineLimit(1)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .obsidianCard(
                padding: 13,
                cornerRadius: 16,
                accentBorder: ObsidianTheme.hairlineStrong,
                background: ObsidianTheme.milledGraphite
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityIdentifier("spread_ratio_leg_\(asset.shortTicker)")
    }

    // MARK: - Bilingual Interpretation Card

    private func interpretationCard(analysis: SpreadRatioAnalysis) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)

                Text(t("MACRO INTERPRETATION", "宏观信号解读"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(0.95)
                    .foregroundStyle(ObsidianTheme.champagne)
            }

            Text(analysis.interpretation(isChinese: isChinese))
                .font(ObsidianTypography.editorialBody)
                .foregroundStyle(ObsidianTheme.textPrimary.opacity(0.90))
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(
            padding: 16,
            cornerRadius: 20,
            accentBorder: ObsidianTheme.champagneHairline,
            background: ObsidianTheme.milledGraphite
        )
    }

    // MARK: - Helpers

    private func inspectedPoint(in series: [RatioDataPoint], date: Date?) -> RatioDataPoint? {
        guard let date, !series.isEmpty else { return nil }
        return series.min { lhs, rhs in
            abs(lhs.date.timeIntervalSince(date)) < abs(rhs.date.timeIntervalSince(date))
        }
    }

    private func chartYDomain(for analysis: SpreadRatioAnalysis) -> ClosedRange<Double> {
        let values = analysis.series.flatMap { [$0.value, $0.ema20, $0.upperBand, $0.lowerBand] }
            .filter(\.isFinite)
        guard let minV = values.min(), let maxV = values.max() else {
            return 0.0...1.0
        }
        let safeCurrent = analysis.currentValue.isFinite ? abs(analysis.currentValue) : 0.0
        let rawSpan = maxV - minV
        let minFloor = max(safeCurrent * 0.02, 0.0001)
        let span = rawSpan.isFinite ? max(rawSpan, minFloor) : minFloor
        let lower = minV - span * 0.16
        let upper = maxV + span * 0.16
        guard lower.isFinite && upper.isFinite && lower < upper else {
            return 0.0...1.0
        }
        return lower...upper
    }

    private var xAxisFormat: Date.FormatStyle {
        let locale = Locale(identifier: isChinese ? "zh_Hans" : "en_US")
        return Date.FormatStyle(locale: locale, calendar: Calendar(identifier: .gregorian)).month(.abbreviated).day()
    }

    /// Returns 3 well-spaced strictly interior tick dates (or 2 for tiny series) so centered
    /// X-axis labels never collide with the trailing Y-axis or truncate to `"De..."`.
    private func xAxisDates(for series: [RatioDataPoint]) -> [Date] {
        let pts = series.sorted { $0.date < $1.date }
        guard let first = pts.first else { return [] }
        guard let last = pts.last, pts.count >= 2 else { return [first.date] }
        let firstTS = first.date.timeIntervalSince1970
        let span = last.date.timeIntervalSince1970 - firstTS
        guard span > 0 else { return [first.date] }

        let fractions: [Double] = pts.count >= 6 ? [0.14, 0.48, 0.82] : [0.16, 0.82]
        var seen = Set<TimeInterval>()
        var result: [Date] = []
        result.reserveCapacity(fractions.count)
        for frac in fractions {
            let target = firstTS + span * frac
            let chosen: TimeInterval
            if let nearest = pts.min(by: {
                abs($0.date.timeIntervalSince1970 - target) < abs($1.date.timeIntervalSince1970 - target)
            }) {
                let nearestTS = nearest.date.timeIntervalSince1970
                let norm = (nearestTS - firstTS) / span
                chosen = (norm >= 0.08 && norm <= 0.86 && abs(norm - frac) <= 0.08)
                    ? nearestTS
                    : target
            } else {
                chosen = target
            }
            if seen.insert(chosen).inserted {
                result.append(Date(timeIntervalSince1970: chosen))
            }
        }
        return result.sorted()
    }

    private func zScoreColor(_ z: Double) -> Color {
        if abs(z) >= 1.75 {
            return ObsidianTheme.crimson
        }
        if abs(z) >= 1.0 {
            return ObsidianTheme.champagne
        }
        return ObsidianTheme.cyan
    }

    private func zScoreTag(_ z: Double) -> String {
        if z >= 1.75 {
            return t("Stretched High", "显著偏高")
        }
        if z <= -1.75 {
            return t("Stretched Low", "显著偏低")
        }
        if z >= 1.0 {
            return t("Above Mean", "高于均值")
        }
        if z <= -1.0 {
            return t("Below Mean", "低于均值")
        }
        return t("Near Mean", "均值附近")
    }

    private func percentileTag(_ pct: Int) -> String {
        if pct >= 80 {
            return t("Elevated", "高位区")
        }
        if pct <= 20 {
            return t("Compressed", "低位区")
        }
        return t("Balanced", "中性区")
    }

    private func formatZScore(_ z: Double) -> String {
        guard z.isFinite else { return "0.00σ" }
        let cleaned = abs(z) < 0.005 ? 0.0 : z
        let sign = cleaned > 0.0 ? "+" : ""
        return "\(sign)\(String(format: "%.2fσ", cleaned))"
    }

    private func formattedAssetDelta(_ quote: AssetQuote) -> String {
        MacroFormatting.primaryDelta(for: quote)
    }

    private func formatSeriesValue(_ value: Double, ratioID: MacroRatioID) -> String {
        guard value.isFinite else { return "--" }
        let clean = abs(value) < 1e-9 ? 0.0 : value
        switch ratioID {
        case .curve10Y3M:
            let normalized = abs(clean) < 0.5 ? 0.0 : clean
            return MacroFormatting.signedBps(normalized, decimals: 0)
        case .goldSilver:
            return String(format: "%.1fx", clean)
        case .copperGold:
            return String(format: "%.2f", clean)
        case .rutSpx, .hygLqd, .tipTlt:
            return String(format: "%.4f", clean)
        case .usdjpyCarry:
            return "¥" + MacroFormatting.grouped(clean, decimals: 2)
        case .hygCredit:
            return "$" + MacroFormatting.grouped(clean, decimals: 2)
        }
    }

    private func formatAxisValue(_ value: Double, ratioID: MacroRatioID) -> String {
        guard value.isFinite else { return "--" }
        let clean = abs(value) < 1e-9 ? 0.0 : value
        switch ratioID {
        case .curve10Y3M:
            let normalized = abs(clean) < 0.5 ? 0.0 : clean
            return String(format: "%.0f", normalized)
        case .goldSilver:
            return String(format: "%.0fx", clean)
        case .copperGold:
            return String(format: "%.2f", clean)
        case .rutSpx, .hygLqd, .tipTlt:
            return String(format: "%.3f", clean)
        case .usdjpyCarry:
            return String(format: "%.1f", clean)
        case .hygCredit:
            return String(format: "%.1f", clean)
        }
    }
}
