import Charts
import SwiftUI

private enum AssetDuelSlot: Sendable {
    case primaryA
    case secondaryB
}

/// Head-to-head relative performance and ratio comparison studio across all 36 benchmarks.
@MainActor
public struct AssetDuelSheet: View {
    private let snapshot: MarketSnapshot
    private let isChinese: Bool
    private let onSelectAsset: (MacroAssetID) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var assetA: MacroAssetID
    @State private var assetB: MacroAssetID
    @State private var cachedResult: AssetDuelResult
    @State private var chartMode: DuelChartMode = .indexed100
    @State private var selectedDate: Date? = nil
    @State private var lastSnappedPointID: Int? = nil

    public init(
        initialAssetA: MacroAssetID,
        initialAssetB: MacroAssetID,
        snapshot: MarketSnapshot,
        isChinese: Bool,
        onSelectAsset: @escaping (MacroAssetID) -> Void
    ) {
        self.snapshot = snapshot
        self.isChinese = isChinese
        self.onSelectAsset = onSelectAsset
        self._assetA = State(initialValue: initialAssetA)
        self._assetB = State(initialValue: initialAssetB)
        self._cachedResult = State(
            initialValue: AssetDuelEngine.compare(assetA: initialAssetA, assetB: initialAssetB, snapshot: snapshot)
        )
    }

    private func t(_ en: String, _ zh: String) -> String {
        isChinese ? zh : en
    }

    private var isLight: Bool {
        colorScheme == .light
    }

    private var colorA: Color {
        ObsidianTheme.champagne
    }

    private var colorB: Color {
        ObsidianTheme.cyan
    }

    private var featuredPairs: [(MacroAssetID, MacroAssetID)] {
        AssetDuelEngine.featuredPairs
    }

    private func inspectedPoint(in result: AssetDuelResult) -> AssetDuelPoint? {
        guard let selectedDate, !result.points.isEmpty else { return nil }
        return result.points.min { lhs, rhs in
            abs(lhs.date.timeIntervalSince(selectedDate)) < abs(rhs.date.timeIntervalSince(selectedDate))
        }
    }

    private func indexedYDomain(for points: [AssetDuelPoint]) -> ClosedRange<Double> {
        let values = points.flatMap { [$0.normA, $0.normB] }.filter(\.isFinite) + [100.0]
        let minV = values.min() ?? 95.0
        let maxV = values.max() ?? 105.0
        let rawSpan = maxV - minV
        let span = rawSpan.isFinite ? max(rawSpan, 2.0) : 2.0
        let lower = minV - span * 0.16
        let upper = maxV + span * 0.16
        guard lower.isFinite && upper.isFinite && lower < upper else {
            return 90.0...110.0
        }
        return lower...upper
    }

    private func ratioYDomain(for points: [AssetDuelPoint]) -> ClosedRange<Double> {
        let values = points.map(\.ratioAB).filter(\.isFinite)
        guard let minV = values.min(), let maxV = values.max() else {
            return 0.9...1.1
        }
        let rawSpan = maxV - minV
        let minFloor = max(abs(minV) * 0.02, 0.0001)
        let span = rawSpan.isFinite ? max(rawSpan, minFloor) : minFloor
        let lower = minV - span * 0.16
        let upper = maxV + span * 0.16
        guard lower.isFinite && upper.isFinite && lower < upper else {
            return 0.9...1.1
        }
        return lower...upper
    }

    private var xAxisFormat: Date.FormatStyle {
        let locale = Locale(identifier: isChinese ? "zh_Hans" : "en_US")
        return Date.FormatStyle(locale: locale, calendar: Calendar(identifier: .gregorian)).month(.abbreviated).day()
    }

    /// Returns 3 well-spaced strictly interior tick dates (or 2 for tiny series) so centered
    /// X-axis labels never collide with the trailing Y-axis or truncate to `"De..."`.
    private func xAxisDates(for points: [AssetDuelPoint]) -> [Date] {
        let pts = points.sorted { $0.date < $1.date }
        guard let first = pts.first else { return [] }
        guard let last = pts.last, pts.count >= 2 else { return [first.date] }
        let firstTS = first.date.timeIntervalSince1970
        let span = last.date.timeIntervalSince1970 - firstTS
        guard span > 0 else { return [first.date] }

        let fractions: [Double] = pts.count >= 6 ? [0.14, 0.48, 0.82] : [0.16, 0.82]
        var seen = Set<TimeInterval>()
        var ticks: [Date] = []
        ticks.reserveCapacity(fractions.count)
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
                ticks.append(Date(timeIntervalSince1970: chosen))
            }
        }
        return ticks.sorted()
    }

    private var contentMaxWidth: CGFloat {
        horizontalSizeClass == .regular ? 860 : .infinity
    }

    public var body: some View {
        let currentResult = cachedResult
        let currentInspected = inspectedPoint(in: currentResult)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    sheetHeader(result: currentResult)
                    featuredPairsRibbon
                    dualPickerBar
                    comparisonChartCard(result: currentResult, inspected: currentInspected)
                    scoreboardCard(result: currentResult)
                    summaryCard(result: currentResult)
                    educationalFootnote
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 42)
                .frame(maxWidth: contentMaxWidth)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(t("Asset Duel", "资产 PK 台"))
                        .font(.system(size: 14, weight: .semibold, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Done", "完成")) {
                        dismiss()
                    }
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .accessibilityIdentifier("duel_sheet_close")
                }
            }
            .toolbarBackground(ObsidianTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .presentationBackground(ObsidianTheme.bgDeep)
        .onChange(of: assetA) { _, newA in
            cachedResult = AssetDuelEngine.compare(assetA: newA, assetB: assetB, snapshot: snapshot)
        }
        .onChange(of: assetB) { _, newB in
            cachedResult = AssetDuelEngine.compare(assetA: assetA, assetB: newB, snapshot: snapshot)
        }
        .onChange(of: snapshot.updatedAt) { _, _ in
            cachedResult = AssetDuelEngine.compare(assetA: assetA, assetB: assetB, snapshot: snapshot)
        }
        .onChange(of: selectedDate) { _, newDate in
            guard let newDate else {
                lastSnappedPointID = nil
                return
            }
            if let nearest = currentResult.points.min(by: {
                abs($0.date.timeIntervalSince(newDate)) < abs($1.date.timeIntervalSince(newDate))
            }), nearest.id != lastSnappedPointID {
                lastSnappedPointID = nearest.id
                HapticsManager.shared.playChartScrubTick()
            }
        }
    }

    // MARK: - Header

    private func sheetHeader(result: AssetDuelResult) -> some View {
        let winnerTint = result.winnerAsset == assetA ? colorA : colorB
        let isSameAsset = assetA == assetB

        return HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(t("HEAD-TO-HEAD RELATIVE STRENGTH", "跨资产相对强弱对决"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(t("Asset Duel", "资产 PK 台"))
                    .font(ObsidianTypography.mastheadTitle)
                    .tracking(-0.35)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)
            }

            Spacer(minLength: 6)

            if !isSameAsset {
                HStack(spacing: 5) {
                    Circle()
                        .fill(winnerTint)
                        .frame(width: 5.5, height: 5.5)
                    Text(t("LEAD \(result.winnerAsset.shortTicker)", "领先 \(result.winnerAsset.shortTicker)"))
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                }
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 9.5)
                .padding(.vertical, 5.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(winnerTint.opacity(isLight ? 0.12 : 0.16))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(winnerTint.opacity(0.4), lineWidth: 0.6)
                )
            }
        }
    }

    // MARK: - Featured Pair Chips

    private var featuredPairsRibbon: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(featuredPairs.enumerated()), id: \.offset) { idx, pair in
                    let isExactMatch = assetA == pair.0 && assetB == pair.1
                    let isReverseMatch = assetA == pair.1 && assetB == pair.0
                    let isActive = isExactMatch || isReverseMatch

                    Button {
                        HapticsManager.shared.playSelection()
                        selectedDate = nil
                        lastSnappedPointID = nil
                        assetA = pair.0
                        assetB = pair.1
                    } label: {
                        Text("\(pair.0.shortTicker) vs \(pair.1.shortTicker)")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(
                                isExactMatch
                                    ? ObsidianTheme.champagneInk
                                    : (isReverseMatch ? ObsidianTheme.champagne : ObsidianTheme.textSecondary)
                            )
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isExactMatch ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(
                                        isActive ? ObsidianTheme.champagneHairline : ObsidianTheme.hairline,
                                        lineWidth: 0.6
                                    )
                            )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityAddTraits(isExactMatch ? .isSelected : [])
                    .accessibilityIdentifier("duel_pair_\(idx)")
                }
            }
            .padding(.vertical, 2)
        }
        .scrollClipDisabled(horizontalSizeClass != .regular)
    }

    // MARK: - Dual Asset Menu Pickers

    private var dualPickerBar: some View {
        HStack(spacing: 10) {
            assetPickerMenu(slot: .primaryA, selected: assetA, tint: colorA)

            Button {
                HapticsManager.shared.playSelection()
                selectedDate = nil
                lastSnappedPointID = nil
                let previousA = assetA
                assetA = assetB
                assetB = previousA
            } label: {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .frame(width: 34, height: 34)
                    .background(
                        Circle()
                            .fill(ObsidianTheme.anodizedSlate)
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.65)
                    )
            }
            .buttonStyle(NoDimPillButtonStyle())
            .accessibilityLabel(t("Swap assets", "互换对比资产"))
            .accessibilityIdentifier("duel_swap_button")

            assetPickerMenu(slot: .secondaryB, selected: assetB, tint: colorB)
        }
        .obsidianCard(padding: 12, cornerRadius: 18)
    }

    private func assetPickerMenu(slot: AssetDuelSlot, selected: MacroAssetID, tint: Color) -> some View {
        let quote = snapshot.quote(for: selected)
        let spotPrice = quote?.price ?? selected.fallbackPrice
        let priceText = MacroFormatting.price(spotPrice, asset: selected, compact: true)
        let slotTag = slot == .primaryA ? "A" : "B"

        return Menu {
            ForEach(AssetCategory.allCases) { category in
                let members = assets(in: category)
                if !members.isEmpty {
                    Section(category.title(isChinese: isChinese)) {
                        ForEach(members) { candidate in
                            Button {
                                applySelection(candidate, for: slot)
                            } label: {
                                let labelText = "\(candidate.shortTicker) · \(compactName(candidate))"
                                if candidate == selected {
                                    Label(labelText, systemImage: "checkmark")
                                } else {
                                    Text(labelText)
                                }
                            }
                        }
                    }
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(tint)
                        .frame(width: 6, height: 6)
                    Text(slotTag)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(tint)
                    Spacer(minLength: 2)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textMuted)
                }

                Text(selected.shortTicker)
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(compactName(selected))
                    .font(.system(size: 10.5, weight: .regular, design: .default))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(priceText)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(ObsidianTheme.anodizedSlate)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(tint.opacity(0.32), lineWidth: 0.65)
            )
        }
        .accessibilityIdentifier(slot == .primaryA ? "duel_picker_a" : "duel_picker_b")
    }

    private func applySelection(_ candidate: MacroAssetID, for slot: AssetDuelSlot) {
        HapticsManager.shared.playSelection()
        selectedDate = nil
        lastSnappedPointID = nil
        switch slot {
        case .primaryA:
            if candidate == assetB {
                assetB = assetA
            }
            assetA = candidate
        case .secondaryB:
            if candidate == assetA {
                assetA = assetB
            }
            assetB = candidate
        }
    }

    private func assets(in category: AssetCategory) -> [MacroAssetID] {
        MacroAssetID.allCases.filter { $0.category == category }
    }

    // MARK: - Chart Card

    private func comparisonChartCard(result: AssetDuelResult, inspected: AssetDuelPoint?) -> some View {
        let validPoints = result.points.filter {
            $0.normA.isFinite && $0.normB.isFinite && $0.ratioAB.isFinite
        }

        return VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    modeTogglePill
                    Spacer(minLength: 4)
                    chartLegend
                }
                VStack(alignment: .leading, spacing: 8) {
                    modeTogglePill
                    chartLegend
                }
            }

            scrubReadoutRow(result: result, inspected: inspected)

            if validPoints.count >= 2 {
                Group {
                    switch chartMode {
                    case .indexed100:
                        indexedComparisonChart(points: validPoints, inspected: inspected)
                    case .ratioAB:
                        ratioComparisonChart(result: result, points: validPoints, inspected: inspected)
                    }
                }
                .frame(height: horizontalSizeClass == .regular ? 280 : 236)
                .accessibilityIdentifier("duel_chart")
            } else {
                Text(t("Insufficient overlapping history to chart this pair.", "两项资产重叠历史数据不足，暂无法绘制对比曲线。"))
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(16)
                    .frame(maxWidth: .infinity, minHeight: 160)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)
                    )
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 20)
    }

    private var modeTogglePill: some View {
        HStack(spacing: 2.5) {
            ForEach(DuelChartMode.allCases) { mode in
                let isSelected = chartMode == mode
                let modeID = mode == .indexed100 ? "duel_mode_indexed" : "duel_mode_ratio"
                Button {
                    guard chartMode != mode else { return }
                    HapticsManager.shared.playSelection()
                    selectedDate = nil
                    lastSnappedPointID = nil
                    chartMode = mode
                } label: {
                    Text(mode.label(isChinese: isChinese))
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSelected ? ObsidianTheme.champagne : Color.clear)
                        )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier(modeID)
            }
        }
        .padding(3)
        .background(
            Capsule(style: .continuous)
                .fill(ObsidianTheme.anodizedSlate)
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.55)
        )
    }

    private var chartLegend: some View {
        HStack(spacing: 10) {
            if chartMode == .indexed100 {
                legendDot(label: assetA.shortTicker, color: colorA)
                legendDot(label: assetB.shortTicker, color: colorB)
            } else {
                legendDot(label: "\(assetA.shortTicker)/\(assetB.shortTicker)", color: colorA)
            }
        }
    }

    private func legendDot(label: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Capsule(style: .continuous)
                .fill(color)
                .frame(width: 10, height: 2.5)
            Text(label)
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textSecondary)
                .lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private func scrubReadoutRow(result: AssetDuelResult, inspected: AssetDuelPoint?) -> some View {
        HStack(spacing: 8) {
            if let point = inspected {
                Text(MacroFormatting.localizedShortDate(point.date, isChinese: isChinese))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)

                Spacer(minLength: 4)

                if chartMode == .indexed100 {
                    Text("\(assetA.shortTicker) \(String(format: "%.1f", point.normA))")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(colorA)
                    Text("\(assetB.shortTicker) \(String(format: "%.1f", point.normB))")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(colorB)
                } else {
                    Text(formatRatio(point.ratioAB))
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(colorA)
                }
            } else {
                Text(t("Drag chart to inspect values", "拖动图表查看逐日点位"))
                    .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(
                    chartMode == .indexed100
                        ? t("Day 0 = 100 · \(result.points.count) pts", "起点 = 100 · \(result.points.count) 交易日")
                        : t("Spot \(formatRatio(result.currentRatio))", "当前比值 \(formatRatio(result.currentRatio))")
                )
                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.textSecondary)
                .lineLimit(1)
            }
        }
    }

    private func indexedComparisonChart(points: [AssetDuelPoint], inspected: AssetDuelPoint?) -> some View {
        let domain = indexedYDomain(for: points)
        let gridColor = ObsidianTheme.chartGridline
        let tickDates = xAxisDates(for: points)

        return Chart {
            RuleMark(y: .value("Base", 100.0))
                .lineStyle(StrokeStyle(lineWidth: 0.75, dash: [3, 3]))
                .foregroundStyle(ObsidianTheme.textMuted.opacity(0.45))

            ForEach(points) { point in
                AreaMark(
                    x: .value("Date", point.date),
                    yStart: .value("Floor", domain.lowerBound),
                    yEnd: .value("AssetA", point.normA),
                    series: .value("AreaSeries", "AssetA")
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [colorA.opacity(isLight ? 0.12 : 0.14), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Date", point.date),
                    y: .value("AssetA", point.normA),
                    series: .value("Series", "AssetA")
                )
                .interpolationMethod(.catmullRom)
                .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                .foregroundStyle(colorA)

                LineMark(
                    x: .value("Date", point.date),
                    y: .value("AssetB", point.normB),
                    series: .value("Series", "AssetB")
                )
                .interpolationMethod(.catmullRom)
                .lineStyle(StrokeStyle(lineWidth: 2.0, lineCap: .round))
                .foregroundStyle(colorB)
            }

            if let inspected, inspected.normA.isFinite && inspected.normB.isFinite {
                RuleMark(x: .value("Selected", inspected.date))
                    .lineStyle(StrokeStyle(lineWidth: 0.8, dash: [4, 3]))
                    .foregroundStyle(ObsidianTheme.textSecondary.opacity(0.7))

                PointMark(
                    x: .value("SelectedA", inspected.date),
                    y: .value("SelectedNormA", inspected.normA)
                )
                .symbolSize(58)
                .foregroundStyle(colorA)

                PointMark(
                    x: .value("SelectedB", inspected.date),
                    y: .value("SelectedNormB", inspected.normB)
                )
                .symbolSize(58)
                .foregroundStyle(colorB)
            }
        }
        .chartYScale(domain: domain)
        .chartXSelection(value: $selectedDate)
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
                if let numeric = value.as(Double.self) {
                    AxisValueLabel {
                        Text(String(format: "%.0f", numeric))
                            .font(ObsidianTypography.chartAxis)
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textMuted)
                    }
                }
            }
        }
        .padding(.trailing, 4)
        .id("\(assetA.rawValue)_\(assetB.rawValue)_\(chartMode.rawValue)")
        .transaction { $0.animation = nil }
    }

    private func ratioComparisonChart(
        result: AssetDuelResult,
        points: [AssetDuelPoint],
        inspected: AssetDuelPoint?
    ) -> some View {
        let domain = ratioYDomain(for: points)
        let gridColor = ObsidianTheme.chartGridline
        let tickDates = xAxisDates(for: points)
        let startRatio = points.first?.ratioAB ?? result.currentRatio

        return Chart {
            if startRatio.isFinite {
                RuleMark(y: .value("StartRatio", startRatio))
                    .lineStyle(StrokeStyle(lineWidth: 0.75, dash: [3, 3]))
                    .foregroundStyle(ObsidianTheme.textMuted.opacity(0.45))
            }

            ForEach(points) { point in
                AreaMark(
                    x: .value("Date", point.date),
                    yStart: .value("Floor", domain.lowerBound),
                    yEnd: .value("Ratio", point.ratioAB),
                    series: .value("AreaSeries", "Ratio")
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [colorA.opacity(isLight ? 0.16 : 0.20), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Date", point.date),
                    y: .value("Ratio", point.ratioAB),
                    series: .value("Series", "Ratio")
                )
                .interpolationMethod(.catmullRom)
                .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                .foregroundStyle(colorA)
            }

            if let inspected, inspected.ratioAB.isFinite {
                RuleMark(x: .value("Selected", inspected.date))
                    .lineStyle(StrokeStyle(lineWidth: 0.8, dash: [4, 3]))
                    .foregroundStyle(ObsidianTheme.champagne.opacity(0.8))

                PointMark(
                    x: .value("SelectedRatioDate", inspected.date),
                    y: .value("SelectedRatioVal", inspected.ratioAB)
                )
                .symbolSize(64)
                .foregroundStyle(colorA)
            }
        }
        .chartYScale(domain: domain)
        .chartXSelection(value: $selectedDate)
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
                if let numeric = value.as(Double.self) {
                    AxisValueLabel {
                        Text(formatRatio(numeric))
                            .font(ObsidianTypography.chartAxis)
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textMuted)
                    }
                }
            }
        }
        .padding(.trailing, 4)
        .id("\(assetA.rawValue)_\(assetB.rawValue)_\(chartMode.rawValue)")
        .transaction { $0.animation = nil }
    }

    // MARK: - Side-by-Side Scoreboard

    private func scoreboardCard(result: AssetDuelResult) -> some View {
        let aLeads = assetA != assetB && result.winnerAsset == assetA
        let bLeads = assetA != assetB && result.winnerAsset == assetB
        let pearsonText = result.pearsonCorrelation.isFinite
            ? String(format: "%+.2f", result.pearsonCorrelation)
            : "--"
        let ratioCaption = "\(t("Ratio", "比值")) \(formatRatio(result.currentRatio)) (\(MacroFormatting.signedPercent(result.ratioChangePercent, decimals: 1)))"

        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                scoreboardCell(
                    dotColor: colorA,
                    label: t("Return A · \(assetA.shortTicker)", "A 区间涨跌 · \(assetA.shortTicker)"),
                    value: MacroFormatting.signedPercent(result.returnAPercent, decimals: 2),
                    valueColor: ObsidianTheme.deltaColor(result.returnAPercent),
                    caption: aLeads ? t("Outperforming", "阶段领先") : compactName(assetA),
                    captionColor: aLeads ? colorA : ObsidianTheme.textMuted
                )

                HairlineDivider(axis: .vertical)

                scoreboardCell(
                    dotColor: colorB,
                    label: t("Return B · \(assetB.shortTicker)", "B 区间涨跌 · \(assetB.shortTicker)"),
                    value: MacroFormatting.signedPercent(result.returnBPercent, decimals: 2),
                    valueColor: ObsidianTheme.deltaColor(result.returnBPercent),
                    caption: bLeads ? t("Outperforming", "阶段领先") : compactName(assetB),
                    captionColor: bLeads ? colorB : ObsidianTheme.textMuted
                )
            }
            .fixedSize(horizontal: false, vertical: true)

            HairlineDivider()

            HStack(spacing: 0) {
                scoreboardCell(
                    dotColor: nil,
                    label: t("Outperformance Δ%", "超额收益 Δ%"),
                    value: MacroFormatting.signedPercent(result.outperformanceAMinusB, decimals: 2),
                    valueColor: ObsidianTheme.deltaColor(result.outperformanceAMinusB),
                    caption: ratioCaption,
                    captionColor: ObsidianTheme.textMuted
                )

                HairlineDivider(axis: .vertical)

                scoreboardCell(
                    dotColor: nil,
                    label: t("Rolling Pearson r", "滚动相关系数 r"),
                    value: pearsonText,
                    valueColor: correlationInk(result.pearsonCorrelation),
                    caption: correlationCaption(result.pearsonCorrelation),
                    captionColor: ObsidianTheme.textMuted
                )
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .obsidianCard(padding: 0, cornerRadius: 20)
    }

    private func scoreboardCell(
        dotColor: Color?,
        label: String,
        value: String,
        valueColor: Color,
        caption: String,
        captionColor: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 4.5) {
                if let dotColor {
                    Circle()
                        .fill(dotColor)
                        .frame(width: 5.5, height: 5.5)
                }
                Text(label)
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .tracking(0.4)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }

            Text(value)
                .font(.system(size: 22, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .tracking(-0.4)
                .foregroundStyle(valueColor)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(caption)
                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(captionColor)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Bilingual Summary & Inspect Actions

    private func summaryCard(result: AssetDuelResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(t("QUANTITATIVE SYNTHESIS", "相对强弱摘要"))
                .font(ObsidianTypography.monographEyebrow)
                .tracking(0.8)
                .foregroundStyle(ObsidianTheme.champagne)

            Text(result.summary(isChinese: isChinese))
                .font(ObsidianTypography.editorialBody)
                .lineSpacing(4)
                .foregroundStyle(ObsidianTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            HairlineDivider()

            HStack(spacing: 10) {
                inspectAssetButton(assetA, tint: colorA)
                if assetB != assetA {
                    inspectAssetButton(assetB, tint: colorB)
                }
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 20)
    }

    private func inspectAssetButton(_ asset: MacroAssetID, tint: Color) -> some View {
        Button {
            HapticsManager.shared.playSelection()
            onSelectAsset(asset)
        } label: {
            HStack(spacing: 6) {
                Circle()
                    .fill(tint)
                    .frame(width: 6, height: 6)
                Text(t("Inspect \(asset.shortTicker)", "查看 \(asset.shortTicker)"))
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 2)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.textSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9.5)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(ObsidianTheme.anodizedSlate)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.6)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
    }

    private var educationalFootnote: some View {
        Text(
            t(
                "Historical relative performance for educational macro research only · Not investment advice.",
                "历史相对走势对比仅供宏观研究学习参考，不构成投资建议。"
            )
        )
        .font(.system(size: 9.5, weight: .regular, design: .monospaced))
        .foregroundStyle(ObsidianTheme.textMuted)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    // MARK: - Formatting Helpers

    private func compactName(_ asset: MacroAssetID) -> String {
        isChinese ? asset.compactNameZH : asset.compactNameEN
    }

    private func formatRatio(_ value: Double) -> String {
        guard value.isFinite else { return "--" }
        let absVal = abs(value)
        if absVal >= 1_000 {
            return MacroFormatting.grouped(value, decimals: 0)
        } else if absVal >= 10 {
            return MacroFormatting.grouped(value, decimals: 2)
        } else if absVal >= 0.1 {
            return String(format: "%.4f", value)
        } else {
            return String(format: "%.6f", value)
        }
    }

    private func correlationInk(_ r: Double) -> Color {
        guard r.isFinite else { return ObsidianTheme.textSecondary }
        if r >= 0.35 {
            return ObsidianTheme.emerald
        } else if r <= -0.35 {
            return ObsidianTheme.crimson
        }
        return ObsidianTheme.textPrimary
    }

    private func correlationCaption(_ r: Double) -> String {
        guard r.isFinite else { return t("Unavailable", "暂无数据") }
        let absR = abs(r)
        if absR >= 0.70 {
            return r > 0 ? t("Strong Co-Move", "强正相关") : t("Strong Inverse", "强负相关")
        } else if absR >= 0.35 {
            return r > 0 ? t("Moderate Positive", "中度正相关") : t("Moderate Inverse", "中度负相关")
        } else {
            return t("Low / Independent", "弱相关 / 独立")
        }
    }
}
