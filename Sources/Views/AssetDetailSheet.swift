import Charts
import SwiftUI

@MainActor
public struct AssetDetailSheet: View {
    let asset: MacroAssetID
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedTimeframe: ChartTimeframe = .oneMonth
    @State private var loadedHistory: [PricePoint] = []
    @State private var loadedHistoryAsset: MacroAssetID? = nil
    @State private var isSeriesLive: Bool = false
    @State private var isLoadingSeries: Bool = false
    @State private var showEMA: Bool = true
    @State private var showVolatilityBand: Bool = true
    @State private var showSupportResistance: Bool = false
    @State private var isReturnMode: Bool = false
    @State private var selectedDate: Date? = nil
    @State private var lastSnappedTimestamp: TimeInterval? = nil
    @State private var draftNote: String = ""
    @State private var showNoteSavedToast: Bool = false
    @State private var noteSavedNonce: Int = 0
    @FocusState private var isNoteFocused: Bool

    private struct VolatilityBandPoint: Identifiable {
        let timestamp: TimeInterval
        let date: Date
        let mean: Double
        let upper: Double
        let lower: Double

        var id: TimeInterval { timestamp }
    }

    public init(asset: MacroAssetID, viewModel: MacroPulseViewModel) {
        self.asset = asset
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }
    private var quote: AssetQuote { viewModel.quote(for: asset) }
    private var isPinned: Bool { viewModel.isPinned(asset) }

    private func t(_ en: String, _ zh: String) -> String {
        l10n.isChinese ? zh : en
    }

    private var activeHistory: [PricePoint] {
        let rawHistory: [PricePoint]
        if loadedHistoryAsset == asset && loadedHistory.count >= 2 {
            rawHistory = loadedHistory
        } else {
            rawHistory = quote.history
        }
        return rawHistory.filter { $0.close.isFinite && $0.timestamp.isFinite }
    }

    private var baseEmaSeries: [PricePoint] {
        TechnicalIndicators.exponentialMovingAverage(points: activeHistory, period: 20)
    }

    private var emaSeries: [PricePoint] {
        guard showEMA else { return [] }
        return baseEmaSeries
    }

    private var volatilityBandSeries: [VolatilityBandPoint] {
        guard activeHistory.count >= 2, baseEmaSeries.count == activeHistory.count else {
            return []
        }

        let seedCount = min(5, activeHistory.count)
        let seedSlice = activeHistory.prefix(seedCount).map(\.close)
        let seedMean = seedSlice.reduce(0.0, +) / Double(max(seedSlice.count, 1))
        let seedVariance = seedSlice.reduce(0.0) { acc, val in
            let diff = val - seedMean
            return acc + diff * diff
        } / Double(max(seedSlice.count, 1))
        let seedSigma = sqrt(max(seedVariance, 0.0))

        var bands: [VolatilityBandPoint] = []
        bands.reserveCapacity(activeHistory.count)

        for idx in 0..<activeHistory.count {
            let point = activeHistory[idx]
            let ema = baseEmaSeries[idx].close
            let sigma: Double
            if idx < 2 {
                sigma = seedSigma
            } else {
                let start = max(0, idx - 19)
                let window = activeHistory[start...idx]
                let count = Double(window.count)
                let mean = window.reduce(0.0) { $0 + $1.close } / count
                let variance = window.reduce(0.0) { acc, item in
                    let diff = item.close - mean
                    return acc + diff * diff
                } / count
                sigma = sqrt(max(variance, 0.0))
            }
            let safeSigma = sigma.isFinite ? sigma : 0.0
            let upper = ema + safeSigma
            let rawLower = ema - safeSigma
            let lower = asset.unit == .percent ? rawLower : max(0.0, rawLower)
            bands.append(
                VolatilityBandPoint(
                    timestamp: point.timestamp,
                    date: point.date,
                    mean: ema,
                    upper: upper,
                    lower: lower
                )
            )
        }
        return bands
    }

    private var activeReturnPercent: Double {
        if selectedTimeframe == .oneMonth && (loadedHistoryAsset != asset || loadedHistory.isEmpty) {
            return quote.change30DPercent
        }
        return TechnicalIndicators.returnFromStartPercent(points: activeHistory)
    }

    private var inspectedPoint: PricePoint? {
        guard let selectedDate, !activeHistory.isEmpty else { return nil }
        return activeHistory.min { lhs, rhs in
            abs(lhs.date.timeIntervalSince(selectedDate)) < abs(rhs.date.timeIntervalSince(selectedDate))
        }
    }

    private var referenceEmaClose: Double? {
        guard !baseEmaSeries.isEmpty else { return nil }
        if let inspected = inspectedPoint {
            return baseEmaSeries.min {
                abs($0.timestamp - inspected.timestamp) < abs($1.timestamp - inspected.timestamp)
            }?.close
        }
        return baseEmaSeries.last?.close
    }

    private var inspectedEMAClose: Double? {
        guard showEMA else { return nil }
        return referenceEmaClose
    }

    private var activeVolatilitySigma: Double? {
        guard !volatilityBandSeries.isEmpty else { return nil }
        if let inspected = inspectedPoint {
            if let matched = volatilityBandSeries.min(by: {
                abs($0.timestamp - inspected.timestamp) < abs($1.timestamp - inspected.timestamp)
            }) {
                return matched.upper - matched.mean
            }
        }
        if let last = volatilityBandSeries.last {
            return last.upper - last.mean
        }
        return nil
    }

    private var spotVsEmaSpreadText: String {
        let spot = inspectedPoint?.close ?? quote.price
        guard let ema = referenceEmaClose, abs(ema) > 1e-9 else { return "--" }
        if asset.unit == .percent {
            return MacroFormatting.signedBps((spot - ema) * 100.0, decimals: 1)
        }
        let spreadPct = ((spot - ema) / ema) * 100.0
        return MacroFormatting.signedPercent(spreadPct, decimals: 2)
    }

    private var spotVsEmaSpreadColor: Color {
        let spot = inspectedPoint?.close ?? quote.price
        guard let ema = referenceEmaClose else { return ObsidianTheme.textSecondary }
        return ObsidianTheme.deltaColor(spot - ema)
    }

    private var sigmaWidthText: String {
        guard let sigma = activeVolatilitySigma, let ema = referenceEmaClose, sigma.isFinite else {
            return "--"
        }
        if asset.unit == .percent {
            return String(format: "±%.0f bps", sigma * 100.0)
        }
        guard abs(ema) > 1e-9 else { return "--" }
        return String(format: "±%.1f%%", (sigma / abs(ema)) * 100.0)
    }

    private var periodHighPoint: (index: Int, point: PricePoint)? {
        guard activeHistory.count >= 2 else { return nil }
        var bestIdx = 0
        var bestPt = activeHistory[0]
        for (idx, pt) in activeHistory.enumerated() where pt.close > bestPt.close {
            bestIdx = idx
            bestPt = pt
        }
        return (bestIdx, bestPt)
    }

    private var periodLowPoint: (index: Int, point: PricePoint)? {
        guard activeHistory.count >= 2 else { return nil }
        var bestIdx = 0
        var bestPt = activeHistory[0]
        for (idx, pt) in activeHistory.enumerated() where pt.close < bestPt.close {
            bestIdx = idx
            bestPt = pt
        }
        return (bestIdx, bestPt)
    }

    private var chartAccent: Color {
        ObsidianTheme.deltaColor(activeReturnPercent)
    }

    private var isCurrencyConvertedChart: Bool {
        !isReturnMode && CurrencyConversionEngine.supports(asset) && viewModel.preferredCurrency != .usd
    }

    private var chartCurrencyRate: Double {
        guard isCurrencyConvertedChart else { return 1.0 }
        let rate = CurrencyConversionEngine.ratePerUSD(for: viewModel.preferredCurrency, snapshot: viewModel.snapshot)
        return (rate.isFinite && rate > 0.0) ? rate : 1.0
    }

    private var baselineClose: Double? {
        activeHistory.first(where: { $0.close.isFinite })?.close
    }

    private var supportResistanceLevels: SupportResistanceLevels? {
        guard showSupportResistance else { return nil }
        return TechnicalIndicators.supportResistance(points: activeHistory)
    }

    private func chartValue(for rawClose: Double) -> Double {
        guard rawClose.isFinite else { return 0.0 }
        if isReturnMode {
            guard let base = baselineClose else { return 0.0 }
            if asset.unit == .percent {
                let bps = (rawClose - base) * 100.0
                return bps.isFinite ? bps : 0.0
            }
            guard abs(base) > 1e-9 else { return 0.0 }
            let pct = ((rawClose - base) / abs(base)) * 100.0
            return pct.isFinite ? pct : 0.0
        }
        let scaled = rawClose * chartCurrencyRate
        return scaled.isFinite ? scaled : rawClose
    }

    private func formattedChartReadout(rawClose: Double) -> String {
        guard rawClose.isFinite else { return "--" }
        if isReturnMode {
            let val = chartValue(for: rawClose)
            if asset.unit == .percent {
                return MacroFormatting.signedBps(val, decimals: 1)
            }
            return MacroFormatting.signedPercent(val, decimals: 1)
        }
        if isCurrencyConvertedChart {
            let converted = rawClose * chartCurrencyRate
            let symbol = viewModel.preferredCurrency.symbol
            if abs(converted) >= 1_000_000.0 {
                return "\(symbol)\(String(format: "%.2fM", converted / 1_000_000.0))"
            }
            if abs(converted) >= 1_000.0 {
                return "\(symbol)\(MacroFormatting.grouped(converted, decimals: 0))"
            }
            if abs(converted) >= 100.0 {
                return "\(symbol)\(MacroFormatting.grouped(converted, decimals: 1))"
            }
            return "\(symbol)\(MacroFormatting.grouped(converted, decimals: 2))"
        }
        return MacroFormatting.price(rawClose, asset: asset, compact: true)
    }

    private func formattedReturnAxisLabel(_ value: Double) -> String {
        guard value.isFinite else { return "" }
        let rounded = abs(value) < 0.05 ? 0.0 : value
        if asset.unit == .percent {
            if rounded == 0.0 { return "0bp" }
            if abs(rounded) < 1.0 {
                return String(format: "%+.1fbp", rounded)
            }
            return String(format: "%+.0fbp", rounded)
        }
        if rounded == 0.0 { return "0%" }
        if abs(rounded) >= 100.0 {
            return String(format: "%+.0f%%", rounded)
        }
        return String(format: "%+.1f%%", rounded)
    }

    private func formattedConvertedAxisLabel(_ value: Double) -> String {
        guard value.isFinite else { return "" }
        if abs(value) >= 1_000_000.0 {
            return String(format: "%.1fM", value / 1_000_000.0)
        }
        if abs(value) >= 100.0 {
            return MacroFormatting.grouped(value, decimals: 0)
        }
        if abs(value) >= 10.0 {
            return MacroFormatting.grouped(value, decimals: 1)
        }
        return MacroFormatting.grouped(value, decimals: 2)
    }

    private func formattedScrubDelta(for rawClose: Double, fallbackPercent: Double) -> String {
        if isReturnMode && asset.unit == .percent {
            return MacroFormatting.signedBps(chartValue(for: rawClose), decimals: 1)
        }
        if isReturnMode {
            return MacroFormatting.signedPercent(chartValue(for: rawClose), decimals: 1)
        }
        return MacroFormatting.signedPercent(fallbackPercent)
    }

    private var activeReturnReadout: String {
        if isReturnMode && asset.unit == .percent,
           let base = baselineClose,
           let last = activeHistory.last(where: { $0.close.isFinite })?.close {
            return MacroFormatting.signedBps((last - base) * 100.0, decimals: 1)
        }
        return MacroFormatting.signedPercent(activeReturnPercent, decimals: isReturnMode ? 1 : 2)
    }

    private var yDomain: ClosedRange<Double> {
        var baseValues = activeHistory.map { chartValue(for: $0.close) }
            + emaSeries.map { chartValue(for: $0.close) }
        if isReturnMode {
            baseValues.append(0.0)
        } else {
            baseValues.append(chartValue(for: quote.price))
        }
        if showVolatilityBand {
            baseValues.append(
                contentsOf: volatilityBandSeries.flatMap { [chartValue(for: $0.lower), chartValue(for: $0.upper)] }
            )
        }
        if let sr = supportResistanceLevels {
            baseValues.append(contentsOf: [chartValue(for: sr.low), chartValue(for: sr.high)])
        }
        let finiteValues = baseValues.filter(\.isFinite)
        let rawFallback = isReturnMode ? 0.0 : chartValue(for: quote.price)
        let fallback = rawFallback.isFinite ? rawFallback : 0.0
        let minV = finiteValues.min() ?? fallback
        let maxV = finiteValues.max() ?? fallback
        let minSpan: Double
        if isReturnMode {
            minSpan = asset.unit == .percent ? 5.0 : 0.5
        } else {
            minSpan = max(abs(fallback) * 0.01, 0.01)
        }
        let span = max(maxV - minV, minSpan)
        let lower = minV - span * 0.18
        let upper = maxV + span * 0.18
        if lower.isFinite && upper.isFinite && lower < upper {
            return lower...upper
        }
        return (fallback - 1.0)...(fallback + 1.0)
    }

    private var loadTaskID: String {
        "\(asset.rawValue)_\(selectedTimeframe.rawValue)"
    }

    private var xAxisFormat: Date.FormatStyle {
        let locale = Locale(identifier: l10n.isChinese ? "zh_Hans" : "en_US")
        if selectedTimeframe == .oneWeek {
            return Date.FormatStyle(locale: locale).weekday(.abbreviated).hour()
        }
        return Date.FormatStyle(locale: locale).month(.abbreviated).day()
    }

    /// Returns 3 well-spaced strictly interior tick dates (or 2 for tiny series) so centered
    /// X-axis labels never collide with the trailing Y-axis or truncate to `"De..."`.
    private var xAxisDates: [Date] {
        let pts = activeHistory.sorted { $0.timestamp < $1.timestamp }
        guard let first = pts.first else { return [] }
        guard let last = pts.last, pts.count >= 2 else { return [first.date] }
        let span = last.timestamp - first.timestamp
        guard span > 0 else { return [first.date] }

        let fractions: [Double] = pts.count >= 6 ? [0.14, 0.48, 0.82] : [0.16, 0.82]
        var seen = Set<TimeInterval>()
        var result: [Date] = []
        result.reserveCapacity(fractions.count)
        for frac in fractions {
            let target = first.timestamp + span * frac
            let chosen: TimeInterval
            if let nearest = pts.min(by: { abs($0.timestamp - target) < abs($1.timestamp - target) }) {
                let norm = (nearest.timestamp - first.timestamp) / span
                chosen = (norm >= 0.08 && norm <= 0.86 && abs(norm - frac) <= 0.08)
                    ? nearest.timestamp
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

    public var body: some View {
        NavigationStack {
            ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Color.clear
                            .frame(height: 0)
                            .id("asset_detail_top")
                        if let previousAsset = viewModel.assetNavigationStack.last {
                            peerBreadcrumbBackPill(previousAsset: previousAsset)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                        heroPriceHeader
                        interactiveChartCard
                        statisticalExtremesRibbon
                        duelAssetCTAButton
                        macroSensitivityCard
                        peerCorrelationWebSection
                        privateThesisNoteCard
                        regimePlaybookCard
                        macroDriverCard
                        thirtyDayRangeCard
                        unifiedMetricsLedger
                        stressDriverCTAButton
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 42)
                    .frame(maxWidth: horizontalSizeClass == .regular ? 780 : .infinity)
                    .frame(maxWidth: .infinity)
                }
                .background(ObsidianTheme.bgDeep.ignoresSafeArea())
                .onChange(of: asset) { _, newAsset in
                    selectedDate = nil
                    lastSnappedTimestamp = nil
                    loadedHistory = []
                    loadedHistoryAsset = nil
                    draftNote = viewModel.note(for: newAsset)
                    showNoteSavedToast = false
                    noteSavedNonce = 0
                    isNoteFocused = false
                    withAnimation(.easeOut(duration: 0.25)) {
                        scrollProxy.scrollTo("asset_detail_top", anchor: .top)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(l10n.closeButton) {
                        dismiss()
                    }
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .accessibilityIdentifier("asset_detail_close")
                }
            }
            .toolbarBackground(ObsidianTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .preferredColorScheme(viewModel.preferredColorScheme)
        .presentationBackground(ObsidianTheme.bgDeep)
        .onAppear {
            draftNote = viewModel.note(for: asset)
        }
        .task(id: loadTaskID) {
            await fetchSelectedTimeframe()
        }
        .task(id: noteSavedNonce) {
            guard noteSavedNonce > 0 else { return }
            try? await Task.sleep(for: .seconds(1.8))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                showNoteSavedToast = false
            }
        }
        .onChange(of: draftNote) { _, newValue in
            if showNoteSavedToast && newValue != viewModel.note(for: asset) {
                withAnimation(.easeOut(duration: 0.16)) {
                    showNoteSavedToast = false
                }
            }
        }
        .onChange(of: selectedDate) { _, newDate in
            guard let newDate else {
                lastSnappedTimestamp = nil
                return
            }
            if let nearest = activeHistory.min(by: {
                abs($0.date.timeIntervalSince(newDate)) < abs($1.date.timeIntervalSince(newDate))
            }), nearest.timestamp != lastSnappedTimestamp {
                lastSnappedTimestamp = nearest.timestamp
                HapticsManager.shared.playChartScrubTick()
            }
        }
    }

    private func fetchSelectedTimeframe() async {
        let targetAsset = asset
        selectedDate = nil
        lastSnappedTimestamp = nil
        if selectedTimeframe == .oneMonth && quote.history.count >= 5 {
            loadedHistory = quote.history
            loadedHistoryAsset = targetAsset
            isSeriesLive = quote.source.isLive
            isLoadingSeries = false
            return
        }
        isLoadingSeries = true
        let result = await viewModel.loadTimeframeHistory(for: targetAsset, timeframe: selectedTimeframe)
        guard !Task.isCancelled, targetAsset == asset else { return }
        withAnimation(.easeInOut(duration: 0.22)) {
            loadedHistory = result.points
            loadedHistoryAsset = targetAsset
            isSeriesLive = result.isLive
            isLoadingSeries = false
        }
    }

    // MARK: - v1.04 Recursive Asset Breadcrumb Back Pill

    private func peerBreadcrumbBackPill(previousAsset: MacroAssetID) -> some View {
        let depth = viewModel.assetNavigationStack.count
        return HStack(spacing: 8) {
            Button {
                selectedDate = nil
                lastSnappedTimestamp = nil
                viewModel.popPeerAsset()
            } label: {
                HStack(spacing: 5.5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 10, weight: .bold))
                    Text("\(l10n.detailBackToPrevAsset) \(previousAsset.shortTicker)")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .lineLimit(1)
                    if depth > 1 {
                        Text("· \(depth)")
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .opacity(0.75)
                    }
                }
                .foregroundStyle(ObsidianTheme.champagne)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(ObsidianTheme.champagne.opacity(0.11), in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.6)
                )
            }
            .buttonStyle(NoDimPillButtonStyle())
            .accessibilityLabel("\(l10n.detailBackToPrevAsset) \(l10n.assetName(previousAsset))")
            .accessibilityIdentifier("asset_detail_back_peer")

            Spacer(minLength: 4)

            if depth > 1 {
                let trailText = viewModel.assetNavigationStack.suffix(2).map(\.shortTicker).joined(separator: " › ")
                Text("\(trailText) › \(asset.shortTicker)")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
        }
    }

    // MARK: - Editorial Hero Price Header

    private var heroPriceHeader: some View {
        let displayPrice = inspectedPoint?.close ?? quote.price
        let deltaColor = ObsidianTheme.deltaColor(quote.change1D)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 6) {
                Text(l10n.categoryTitle(asset.category))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.champagne)

                Text("·")
                    .foregroundStyle(ObsidianTheme.textMuted)

                Text(asset.shortTicker)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)

                Text("·")
                    .foregroundStyle(ObsidianTheme.textMuted)

                Text(asset.yahooSymbol)
                    .font(.system(size: 10, weight: .regular, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 6)

                Button {
                    viewModel.togglePin(asset)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: isPinned ? "star.fill" : "star")
                            .font(.system(size: 10, weight: .semibold))
                        Text(isPinned ? l10n.pinnedAssetAction : l10n.pinAssetAction)
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundStyle(isPinned ? ObsidianTheme.champagneInk : ObsidianTheme.champagne)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isPinned ? ObsidianTheme.champagne : ObsidianTheme.milledGraphite)
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                    )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityIdentifier("asset_detail_pin_button")
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(l10n.assetName(asset))
                    .font(ObsidianTypography.mastheadTitle)
                    .tracking(-0.3)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)

                Spacer(minLength: 6)

                HStack(spacing: 4.5) {
                    Circle()
                        .fill(quote.source.isLive ? ObsidianTheme.emerald : ObsidianTheme.textMuted)
                        .frame(width: 5, height: 5)
                    Text(l10n.sourceLabel(quote.source))
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(quote.source.isLive ? ObsidianTheme.emerald : ObsidianTheme.textSecondary)
                }
            }

            HStack(alignment: .lastTextBaseline, spacing: 12) {
                Text(MacroFormatting.price(displayPrice, asset: asset, compact: false))
                    .font(.system(size: 38, weight: .light, design: .default))
                    .tracking(-0.9)
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)

                if let inspected = inspectedPoint {
                    let scrubDeltaPct = TechnicalIndicators.returnFromStartPercent(
                        points: activeHistory,
                        targetClose: inspected.close
                    )
                    let scrubSignal = isReturnMode ? chartValue(for: inspected.close) : scrubDeltaPct
                    let scrubColor = ObsidianTheme.deltaColor(scrubSignal)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(l10n.inspectingDateLabel) · \(formattedShortDate(inspected.date))")
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.champagne)
                        HStack(spacing: 4) {
                            Text(formattedScrubDelta(for: inspected.close, fallbackPercent: scrubDeltaPct))
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(scrubColor)
                            Text(l10n.fromStartLabel)
                                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.textMuted)
                        }
                    }
                } else {
                    Text(MacroFormatting.primaryDelta(for: quote))
                        .font(.system(size: 15, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(deltaColor)
                }
            }

            if CurrencyConversionEngine.supports(asset) {
                multiCurrencyValuationBar(priceUSD: displayPrice)
            }
        }
    }

    private func multiCurrencyValuationBar(priceUSD: Double) -> some View {
        let activeCurrency = viewModel.preferredCurrency
        let isConverted = activeCurrency != .usd

        return VStack(alignment: .leading, spacing: 8) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 8) {
                    Text(l10n.currencyOverlayLabel)
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)

                    Spacer(minLength: 4)

                    currencySelectorPills
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(l10n.currencyOverlayLabel)
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)

                    currencySelectorPills
                }
            }

            if isConverted {
                let conversion = CurrencyConversionEngine.convert(
                    asset: asset,
                    priceUSD: priceUSD,
                    snapshot: viewModel.snapshot,
                    to: activeCurrency
                )
                let gramCaption = conversion.gramCaption(isChinese: l10n.isChinese)

                HairlineDivider()
                    .transition(.identity)

                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2.5) {
                        Text(conversion.formattedPrice)
                            .font(.system(size: 20, weight: .semibold, design: .monospaced))
                            .tracking(-0.4)
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.76)
                            .contentTransition(.numericText())

                        if !conversion.fxRateCaption.isEmpty {
                            Text(conversion.fxRateCaption)
                                .font(.system(size: 9, weight: .medium, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(ObsidianTheme.textMuted)
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                        }
                    }

                    Spacer(minLength: 4)

                    if let gramCaption, !gramCaption.isEmpty {
                        VStack(alignment: .trailing, spacing: 1.5) {
                            Text(l10n.currencyGoldGramTag)
                                .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                                .tracking(0.6)
                                .foregroundStyle(ObsidianTheme.champagne)
                                .lineLimit(1)

                            Text(gramCaption)
                                .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(ObsidianTheme.champagne)
                                .lineLimit(1)
                                .minimumScaleFactor(0.80)
                                .contentTransition(.numericText())
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5.5)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(ObsidianTheme.champagne.opacity(0.12))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.7)
                        )
                        .accessibilityIdentifier("detail_currency_gram_badge")
                    }
                }
                .transition(.identity)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(ObsidianTheme.milledGraphite)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    isConverted ? ObsidianTheme.champagneHairline : ObsidianTheme.hairline,
                    lineWidth: 0.6
                )
        )
        .padding(.top, 4)
        .transaction { $0.animation = nil }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("detail_currency_bar")
    }

    private var currencySelectorPills: some View {
        HStack(spacing: 2.5) {
            ForEach(DisplayCurrency.allCases) { curr in
                let isSelected = viewModel.preferredCurrency == curr
                Button {
                    selectedDate = nil
                    lastSnappedTimestamp = nil
                    viewModel.selectPreferredCurrency(curr)
                } label: {
                    Text(curr.code)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSelected ? ObsidianTheme.champagne : Color.clear)
                        )
                        .transaction {
                            $0.animation = nil
                            $0.disablesAnimations = true
                        }
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityLabel(curr.label(isChinese: l10n.isChinese))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("detail_currency_\(curr.rawValue)")
            }
        }
        .padding(2.5)
        .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
        )
        .transaction {
            $0.animation = nil
            $0.disablesAnimations = true
        }
    }

    // MARK: - Multi-Timeframe Interactive Chart + 20D EMA + ±1σ Volatility Envelope

    private var timeframeControlPill: some View {
        HStack(spacing: 3) {
            ForEach(ChartTimeframe.allCases) { tf in
                let isSelected = selectedTimeframe == tf
                Button {
                    guard selectedTimeframe != tf else { return }
                    selectedDate = nil
                    lastSnappedTimestamp = nil
                    HapticsManager.shared.playSelection()
                    selectedTimeframe = tf
                } label: {
                    Text(tf.label(isChinese: l10n.isChinese))
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .padding(.horizontal, 9.5)
                        .padding(.vertical, 5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSelected ? ObsidianTheme.champagne : Color.clear)
                        )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("chart_tf_\(tf.rawValue)")
            }
        }
        .padding(3)
        .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
        )
    }

    private var emaTogglePill: some View {
        Button {
            HapticsManager.shared.playSelection()
            withAnimation(ObsidianTheme.horologySpring) {
                showEMA.toggle()
            }
        } label: {
            HStack(spacing: 4.5) {
                Capsule()
                    .fill(showEMA ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
                    .frame(width: 10, height: 2)
                Text(l10n.ema20Label)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(showEMA ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
                    .lineLimit(1)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5.5)
            .background(
                Capsule(style: .continuous)
                    .fill(showEMA ? ObsidianTheme.champagne.opacity(0.10) : ObsidianTheme.anodizedSlate)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(showEMA ? ObsidianTheme.champagneHairline : ObsidianTheme.hairline, lineWidth: 0.5)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(showEMA ? .isSelected : [])
        .accessibilityIdentifier("chart_ema_toggle")
    }

    private var volatilityBandTogglePill: some View {
        Button {
            HapticsManager.shared.playSelection()
            withAnimation(ObsidianTheme.horologySpring) {
                showVolatilityBand.toggle()
            }
        } label: {
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(showVolatilityBand ? ObsidianTheme.champagne.opacity(0.28) : ObsidianTheme.textMuted.opacity(0.18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .strokeBorder(showVolatilityBand ? ObsidianTheme.champagne : ObsidianTheme.textMuted, lineWidth: 0.7)
                    )
                    .frame(width: 9, height: 7)
                Text("±1σ")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(showVolatilityBand ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
                    .lineLimit(1)
            }
            .padding(.horizontal, 8.5)
            .padding(.vertical, 5.5)
            .background(
                Capsule(style: .continuous)
                    .fill(showVolatilityBand ? ObsidianTheme.champagne.opacity(0.10) : ObsidianTheme.anodizedSlate)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(showVolatilityBand ? ObsidianTheme.champagneHairline : ObsidianTheme.hairline, lineWidth: 0.5)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityLabel(l10n.volatilityBandLabel)
        .accessibilityAddTraits(showVolatilityBand ? .isSelected : [])
        .accessibilityIdentifier("asset_chart_band_toggle")
    }

    private var supportResistanceTogglePill: some View {
        Button {
            HapticsManager.shared.playSelection()
            withAnimation(ObsidianTheme.horologySpring) {
                showSupportResistance.toggle()
            }
        } label: {
            HStack(spacing: 4) {
                VStack(spacing: 1.5) {
                    Capsule()
                        .fill(showSupportResistance ? ObsidianTheme.crimson : ObsidianTheme.textMuted)
                        .frame(width: 9, height: 1.25)
                    Capsule()
                        .fill(showSupportResistance ? ObsidianTheme.champagne : ObsidianTheme.textMuted.opacity(0.75))
                        .frame(width: 9, height: 1.25)
                    Capsule()
                        .fill(showSupportResistance ? ObsidianTheme.emerald : ObsidianTheme.textMuted)
                        .frame(width: 9, height: 1.25)
                }
                Text(t("S/R", "支撑阻力"))
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(showSupportResistance ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
                    .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 8.5)
            .padding(.vertical, 5.5)
            .background(
                Capsule(style: .continuous)
                    .fill(showSupportResistance ? ObsidianTheme.champagne.opacity(0.10) : ObsidianTheme.anodizedSlate)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(showSupportResistance ? ObsidianTheme.champagneHairline : ObsidianTheme.hairline, lineWidth: 0.5)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityLabel(t("Support and resistance levels", "支撑与阻力位"))
        .accessibilityAddTraits(showSupportResistance ? .isSelected : [])
        .accessibilityIdentifier("detail_sr_toggle")
    }

    private var returnModeTogglePill: some View {
        let priceLabel: String = {
            if asset.unit == .percent {
                return t("Yield", "利率")
            }
            if CurrencyConversionEngine.supports(asset) && viewModel.preferredCurrency != .usd {
                return viewModel.preferredCurrency.code
            }
            return t("Price", "价位")
        }()
        let returnLabel = asset.unit == .percent ? "bp" : "%"

        return Button {
            selectedDate = nil
            lastSnappedTimestamp = nil
            HapticsManager.shared.playSelection()
            isReturnMode.toggle()
        } label: {
            HStack(spacing: 2) {
                Text(priceLabel)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(!isReturnMode ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .padding(.horizontal, 7.5)
                    .padding(.vertical, 4)
                    .background(
                        Capsule(style: .continuous)
                            .fill(!isReturnMode ? ObsidianTheme.champagne : Color.clear)
                    )
                Text(returnLabel)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(isReturnMode ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .padding(.horizontal, 7.5)
                    .padding(.vertical, 4)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isReturnMode ? ObsidianTheme.champagne : Color.clear)
                    )
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(2.5)
            .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(isReturnMode ? ObsidianTheme.champagneHairline : ObsidianTheme.hairline, lineWidth: 0.5)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .transaction { $0.animation = nil }
        .accessibilityLabel(t("Toggle price and cumulative return mode", "切换价格与累计涨跌幅模式"))
        .accessibilityValue(
            isReturnMode
                ? (asset.unit == .percent ? t("Basis points change", "基点变动") : t("Return percent", "累计收益率"))
                : priceLabel
        )
        .accessibilityAddTraits(isReturnMode ? .isSelected : [])
        .accessibilityIdentifier("detail_return_mode_toggle")
    }

    private func srAnnotationBadge(tag: String, value: String, color: Color) -> some View {
        Text("\(tag) \(value)")
            .font(.system(size: 8, weight: .semibold, design: .monospaced))
            .monospacedDigit()
            .foregroundStyle(color)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 4.5)
            .padding(.vertical, 1)
            .background(ObsidianTheme.milledGraphite.opacity(0.90), in: Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(color.opacity(0.32), lineWidth: 0.5)
            )
    }

    @ChartContentBuilder
    private func supportResistanceMarks(levels: SupportResistanceLevels) -> some ChartContent {
        RuleMark(y: .value("Resistance", chartValue(for: levels.high)))
            .lineStyle(StrokeStyle(lineWidth: 0.9, dash: [4, 3]))
            .foregroundStyle(ObsidianTheme.crimson.opacity(0.65))
            .annotation(position: .top, alignment: .leading, spacing: 2) {
                srAnnotationBadge(
                    tag: t("RES", "阻力"),
                    value: formattedChartReadout(rawClose: levels.high),
                    color: ObsidianTheme.crimson
                )
            }

        if levels.high - levels.low > 1e-9 {
            RuleMark(y: .value("Fib50", chartValue(for: levels.fib50)))
                .lineStyle(StrokeStyle(lineWidth: 0.85, dash: [2, 3]))
                .foregroundStyle(ObsidianTheme.champagne.opacity(0.55))
                .annotation(position: .top, alignment: .leading, spacing: 2) {
                    srAnnotationBadge(
                        tag: "FIB 50%",
                        value: formattedChartReadout(rawClose: levels.fib50),
                        color: ObsidianTheme.champagne
                    )
                }

            RuleMark(y: .value("Support", chartValue(for: levels.low)))
                .lineStyle(StrokeStyle(lineWidth: 0.9, dash: [4, 3]))
                .foregroundStyle(ObsidianTheme.emerald.opacity(0.65))
                .annotation(position: .top, alignment: .leading, spacing: 2) {
                    srAnnotationBadge(
                        tag: t("SUP", "支撑"),
                        value: formattedChartReadout(rawClose: levels.low),
                        color: ObsidianTheme.emerald
                    )
                }
        }
    }

    private func annotationAlignment(for index: Int, total: Int) -> Alignment {
        let frac = Double(index) / Double(max(total - 1, 1))
        if frac < 0.26 {
            return .leading
        }
        if frac > 0.74 {
            return .trailing
        }
        return .center
    }

    private var interactiveChartCard: some View {
        let isLight = colorScheme == .light
        let gridLineColor = ObsidianTheme.textPrimary.opacity(isLight ? 0.09 : 0.07)
        let domain = yDomain
        let tickDates = xAxisDates
        let srLevels = supportResistanceLevels

        return VStack(alignment: .leading, spacing: 11) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) {
                    timeframeControlPill
                    Spacer(minLength: 4)
                    HStack(spacing: 5) {
                        emaTogglePill
                        volatilityBandTogglePill
                        supportResistanceTogglePill
                        returnModeTogglePill
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        timeframeControlPill
                        Spacer(minLength: 4)
                        returnModeTogglePill
                    }
                    HStack(spacing: 6) {
                        emaTogglePill
                        volatilityBandTogglePill
                        supportResistanceTogglePill
                        Spacer(minLength: 0)
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    timeframeControlPill
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            emaTogglePill
                            volatilityBandTogglePill
                            supportResistanceTogglePill
                            returnModeTogglePill
                        }
                    }
                }
            }

            HStack(spacing: 8) {
                if isLoadingSeries {
                    HStack(spacing: 5) {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(ObsidianTheme.champagne)
                        Text(l10n.loadingSeriesLabel)
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textMuted)
                    }
                } else {
                    Text(l10n.dragChartHint)
                        .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }

                Spacer(minLength: 4)

                if let emaVal = inspectedEMAClose {
                    Text("EMA \(formattedChartReadout(rawClose: emaVal))")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                }

                if let inspected = inspectedPoint, isReturnMode {
                    let inspectedVal = chartValue(for: inspected.close)
                    Text(formattedChartReadout(rawClose: inspected.close))
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.deltaColor(inspectedVal))
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                } else {
                    Text("\(selectedTimeframe.label(isChinese: l10n.isChinese)) \(activeReturnReadout)")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(chartAccent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                }
            }
            .transaction { $0.animation = nil }

            if activeHistory.count >= 2 {
                let bands = showVolatilityBand ? volatilityBandSeries : []
                Chart {
                    if isReturnMode {
                        RuleMark(y: .value("Baseline", 0.0))
                            .lineStyle(StrokeStyle(lineWidth: 0.9, dash: [3, 3]))
                            .foregroundStyle(ObsidianTheme.hairlineStrong)
                    }

                    if bands.count >= 2 {
                        ForEach(bands) { band in
                            let lowerY = chartValue(for: band.lower)
                            let upperY = chartValue(for: band.upper)
                            AreaMark(
                                x: .value("Date", band.date),
                                yStart: .value("SigmaLow", lowerY),
                                yEnd: .value("SigmaHigh", upperY),
                                series: .value("AreaSeries", "VolatilityBand")
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(ObsidianTheme.champagne.opacity(isLight ? 0.14 : 0.10))

                            LineMark(
                                x: .value("Date", band.date),
                                y: .value("SigmaUpper", upperY),
                                series: .value("Series", "SigmaUpper")
                            )
                            .interpolationMethod(.catmullRom)
                            .lineStyle(StrokeStyle(lineWidth: 0.65, dash: [2, 3]))
                            .foregroundStyle(ObsidianTheme.champagne.opacity(isLight ? 0.42 : 0.30))

                            LineMark(
                                x: .value("Date", band.date),
                                y: .value("SigmaLower", lowerY),
                                series: .value("Series", "SigmaLower")
                            )
                            .interpolationMethod(.catmullRom)
                            .lineStyle(StrokeStyle(lineWidth: 0.65, dash: [2, 3]))
                            .foregroundStyle(ObsidianTheme.champagne.opacity(isLight ? 0.42 : 0.30))
                        }
                    }

                    ForEach(activeHistory) { point in
                        let plotY = chartValue(for: point.close)
                        AreaMark(
                            x: .value("Date", point.date),
                            yStart: .value("Floor", domain.lowerBound),
                            yEnd: .value("Close", plotY),
                            series: .value("AreaSeries", "PriceFill")
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [chartAccent.opacity(isLight ? 0.16 : 0.20), chartAccent.opacity(0.01)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                        LineMark(
                            x: .value("Date", point.date),
                            y: .value("Close", plotY),
                            series: .value("Series", "Price")
                        )
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 2.0, lineCap: .round))
                        .foregroundStyle(chartAccent)
                    }

                    if showEMA {
                        ForEach(emaSeries) { emaPoint in
                            LineMark(
                                x: .value("Date", emaPoint.date),
                                y: .value("EMA", chartValue(for: emaPoint.close)),
                                series: .value("Series", "20D EMA")
                            )
                            .interpolationMethod(.catmullRom)
                            .lineStyle(StrokeStyle(lineWidth: 1.35, lineCap: .round, dash: [5, 3]))
                            .foregroundStyle(ObsidianTheme.champagne.opacity(isLight ? 0.94 : 0.88))
                        }
                    }

                    if let srLevels {
                        supportResistanceMarks(levels: srLevels)
                    }

                    if inspectedPoint == nil && !showSupportResistance,
                       let high = periodHighPoint,
                       let low = periodLowPoint,
                       high.point.timestamp != low.point.timestamp {
                        PointMark(
                            x: .value("HighDate", high.point.date),
                            y: .value("HighClose", chartValue(for: high.point.close))
                        )
                        .symbolSize(24)
                        .foregroundStyle(ObsidianTheme.emerald)
                        .annotation(
                            position: .top,
                            alignment: annotationAlignment(for: high.index, total: activeHistory.count),
                            spacing: 4,
                            overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                        ) {
                            Text("H \(formattedChartReadout(rawClose: high.point.close))")
                                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(ObsidianTheme.emerald)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(ObsidianTheme.milledGraphite.opacity(0.92), in: Capsule(style: .continuous))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(ObsidianTheme.emerald.opacity(0.32), lineWidth: 0.5)
                                )
                        }

                        PointMark(
                            x: .value("LowDate", low.point.date),
                            y: .value("LowClose", chartValue(for: low.point.close))
                        )
                        .symbolSize(24)
                        .foregroundStyle(ObsidianTheme.crimson)
                        .annotation(
                            position: .bottom,
                            alignment: annotationAlignment(for: low.index, total: activeHistory.count),
                            spacing: 4,
                            overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                        ) {
                            Text("L \(formattedChartReadout(rawClose: low.point.close))")
                                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(ObsidianTheme.crimson)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(ObsidianTheme.milledGraphite.opacity(0.92), in: Capsule(style: .continuous))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(ObsidianTheme.crimson.opacity(0.32), lineWidth: 0.5)
                                )
                        }
                    }

                    if let inspected = inspectedPoint {
                        RuleMark(x: .value("Selected", inspected.date))
                            .lineStyle(StrokeStyle(lineWidth: 0.85, dash: [4, 3]))
                            .foregroundStyle(ObsidianTheme.champagne.opacity(0.84))

                        PointMark(
                            x: .value("Selected", inspected.date),
                            y: .value("SelectedClose", chartValue(for: inspected.close))
                        )
                        .symbolSize(72)
                        .foregroundStyle(ObsidianTheme.champagne)
                    }
                }
                .chartYScale(domain: domain)
                .chartXSelection(value: $selectedDate)
                .chartXAxis {
                    AxisMarks(position: .bottom, values: tickDates) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(gridLineColor)
                        if let date = value.as(Date.self) {
                            AxisValueLabel(centered: false, anchor: .top, collisionResolution: .greedy) {
                                Text(date, format: xAxisFormat)
                                    .font(ObsidianTypography.chartAxis)
                                    .foregroundStyle(ObsidianTheme.textMuted)
                                    .lineLimit(1)
                                    .fixedSize()
                            }
                        }
                    }
                }
                .chartYAxis {
                    if isReturnMode || isCurrencyConvertedChart {
                        AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                .foregroundStyle(gridLineColor)
                            if let numeric = value.as(Double.self) {
                                AxisValueLabel {
                                    Text(
                                        isReturnMode
                                            ? formattedReturnAxisLabel(numeric)
                                            : formattedConvertedAxisLabel(numeric)
                                    )
                                    .font(ObsidianTypography.chartAxis)
                                    .monospacedDigit()
                                    .foregroundStyle(ObsidianTheme.textMuted)
                                    .lineLimit(1)
                                    .fixedSize()
                                }
                            }
                        }
                    } else {
                        AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { _ in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                .foregroundStyle(gridLineColor)
                            AxisValueLabel()
                                .font(ObsidianTypography.chartAxis)
                                .foregroundStyle(ObsidianTheme.textMuted)
                        }
                    }
                }
                .padding(.trailing, 4)
                .id("\(asset.rawValue)_\(viewModel.preferredCurrency.rawValue)_\(isReturnMode)")
                .transition(.identity)
                .transaction { $0.animation = nil }
                .frame(height: 224)
                .accessibilityIdentifier("asset_detail_chart")
            } else {
                Text(l10n.insufficientHistoryText)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
                    .background(ObsidianTheme.anodizedSlate, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            HairlineDivider()

            // Technical Spread & Volatility Callout Strip
            HStack(spacing: 0) {
                chartTelemetryCell(
                    label: l10n.spotVsEmaLabel,
                    value: spotVsEmaSpreadText,
                    color: spotVsEmaSpreadColor
                )
                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 2)
                chartTelemetryCell(
                    label: l10n.volatilityBandLabel,
                    value: sigmaWidthText,
                    color: ObsidianTheme.champagne
                )
                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 2)
                chartTelemetryCell(
                    label: l10n.rangePercentileLabel,
                    value: "\(MacroFormatting.safeInt(quote.rangePosition30D * 100.0, min: 0, max: 100))%",
                    color: ObsidianTheme.textPrimary
                )
            }
            .fixedSize(horizontal: false, vertical: true)

            HairlineDivider()

            HStack(spacing: 8) {
                Text(isSeriesLive ? l10n.timeframeLiveTag : l10n.timeframeOfflineTag)
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .tracking(0.6)
                    .foregroundStyle(isSeriesLive ? ObsidianTheme.emerald : ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 4)
                Text(
                    "\(activeHistory.count) pts · \(selectedTimeframe.yahooRange)/\(selectedTimeframe.yahooInterval)"
                        + (isCurrencyConvertedChart ? " · \(viewModel.preferredCurrency.code)" : "")
                )
                .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .contentTransition(.identity)
            }
            .padding(.horizontal, 2)
            .transaction { $0.animation = nil }
        }
        .obsidianCard(padding: 16, cornerRadius: 22, background: ObsidianTheme.milledGraphite)
    }

    private func chartTelemetryCell(label: String, value: String, color: Color) -> some View {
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
                .minimumScaleFactor(0.80)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
    }

    // MARK: - Machined 30-Day Trading Range Bar (Monochrome Champagne Language)

    private var thirtyDayRangeCard: some View {
        let pctPos = MacroFormatting.safeInt(quote.rangePosition30D * 100.0, min: 0, max: 100)

        return VStack(alignment: .leading, spacing: 11) {
            HStack {
                Text(l10n.thirtyDayRangeTitle)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundStyle(ObsidianTheme.textMuted)
                Spacer()
                Text("\(l10n.currentPositionLabel) \(pctPos)%")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.champagne)
            }

            GeometryReader { geo in
                let rawWidth = geo.size.width.isFinite ? geo.size.width : 11
                let width = max(rawWidth, 11)
                let rawPos = quote.rangePosition30D.isFinite ? quote.rangePosition30D : 0.0
                let clampedPos = CGFloat(min(max(rawPos, 0.0), 1.0))
                let markerX = width * clampedPos
                let fillWidth = max(markerX, 3)
                let dotOffsetX = min(max(markerX - 5.5, 0), max(width - 11, 0))
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.anodizedSlate)
                        .frame(height: 3)

                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [ObsidianTheme.champagneSoft.opacity(0.45), ObsidianTheme.champagne],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: fillWidth.isFinite ? fillWidth : 3, height: 3)

                    Circle()
                        .fill(ObsidianTheme.textPrimary)
                        .frame(width: 11, height: 11)
                        .overlay(Circle().strokeBorder(ObsidianTheme.champagne, lineWidth: 1.5))
                        .offset(x: dotOffsetX.isFinite ? dotOffsetX : 0)
                }
            }
            .frame(height: 14)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.low30DLabel)
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(MacroFormatting.price(quote.low30D, asset: asset, compact: false))
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(l10n.high30DLabel)
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(MacroFormatting.price(quote.high30D, asset: asset, compact: false))
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    // MARK: - Unified 2×2 Hairline-Divided Stat Ledger (Replaces 4 Heavy Boxed Cards)

    private var unifiedMetricsLedger: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ledgerCell(
                    label: l10n.previousCloseLabel,
                    value: MacroFormatting.price(quote.previousClose, asset: asset, compact: false),
                    color: ObsidianTheme.textPrimary
                )
                HairlineDivider(axis: .vertical)
                ledgerCell(
                    label: l10n.change1DLabel,
                    value: MacroFormatting.primaryDelta(for: quote),
                    color: ObsidianTheme.deltaColor(quote.change1D)
                )
            }
            .fixedSize(horizontal: false, vertical: true)

            HairlineDivider()

            HStack(spacing: 0) {
                ledgerCell(
                    label: l10n.change30DLabel,
                    value: MacroFormatting.signedPercent(quote.change30DPercent),
                    color: ObsidianTheme.deltaColor(quote.change30DPercent)
                )
                HairlineDivider(axis: .vertical)
                ledgerCell(
                    label: l10n.feedSourceLabel,
                    value: l10n.sourceLabel(quote.source),
                    color: quote.source.isLive ? ObsidianTheme.emerald : ObsidianTheme.textSecondary
                )
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .obsidianCard(padding: 0, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private func ledgerCell(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(ObsidianTheme.textMuted)
            Text(value)
                .font(.system(size: 17, weight: .semibold, design: .default))
                .tracking(-0.3)
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    // MARK: - Editorial Macro Driver Card

    private var macroDriverCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(l10n.macroDriverTitle)
                .font(ObsidianTypography.monographEyebrow)
                .tracking(1.0)
                .foregroundStyle(ObsidianTheme.champagne)

            Text(l10n.driverSummary(asset))
                .font(ObsidianTypography.editorialBody)
                .lineSpacing(3.5)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    // MARK: - 4-Quadrant Institutional Regime Playbook

    private var orderedPlaybookRegimes: [MacroRegime] {
        [.expansion, .stagflation, .panicFlush, .reflation]
    }

    private var regimePlaybookCard: some View {
        let liveRegime = viewModel.assessment.regime
        let liveColor = ObsidianTheme.regimeColor(liveRegime)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                Text(l10n.regimePlaybookTitle)
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Spacer(minLength: 4)

                HStack(spacing: 4) {
                    Circle()
                        .fill(liveColor)
                        .frame(width: 5, height: 5)
                    Text(liveRegime.code)
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(liveColor)
                        .lineLimit(1)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(liveColor.opacity(0.10), in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(liveColor.opacity(0.24), lineWidth: 0.5)
                )
            }

            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(orderedPlaybookRegimes.enumerated()), id: \.element.id) { idx, regime in
                    if idx > 0 {
                        HairlineDivider()
                            .padding(.vertical, 8)
                    }
                    playbookQuadrantRow(regime: regime, isCurrent: regime == liveRegime)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
        .accessibilityIdentifier("asset_regime_playbook")
    }

    private func playbookQuadrantRow(regime: MacroRegime, isCurrent: Bool) -> some View {
        let quadrantColor = ObsidianTheme.regimeColor(regime)

        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 6) {
                if isCurrent {
                    ZStack {
                        Circle()
                            .fill(ObsidianTheme.champagne.opacity(0.24))
                            .frame(width: 12, height: 12)
                        Circle()
                            .fill(ObsidianTheme.champagne)
                            .frame(width: 6, height: 6)
                    }
                } else {
                    Circle()
                        .fill(quadrantColor.opacity(0.75))
                        .frame(width: 5, height: 5)
                }

                Text(regime.code)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(0.45)
                    .foregroundStyle(isCurrent ? ObsidianTheme.champagne : quadrantColor)
                    .lineLimit(1)

                Text("·")
                    .foregroundStyle(ObsidianTheme.textMuted)

                Text(l10n.regimeTitle(regime))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isCurrent ? ObsidianTheme.textPrimary : ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)

                Spacer(minLength: 4)

                if isCurrent {
                    Text(l10n.currentLabel)
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(ObsidianTheme.champagneInk)
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 2.5)
                        .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
                        .fixedSize(horizontal: true, vertical: false)
                }
            }

            Text(asset.regimePlaybook(for: regime, isChinese: l10n.isChinese))
                .font(.system(size: 12.5, weight: .regular))
                .lineSpacing(3.2)
                .foregroundStyle(isCurrent ? ObsidianTheme.textPrimary : ObsidianTheme.textSecondary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(isCurrent ? 10 : 2)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isCurrent ? ObsidianTheme.anodizedSlate.opacity(0.75) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isCurrent ? ObsidianTheme.champagneHairline : Color.clear, lineWidth: 0.5)
        )
    }

    // MARK: - v1.06 1-Tap Duel vs Any Asset (PK) CTA

    private var duelAssetCTAButton: some View {
        Button {
            viewModel.openDuelFromAssetDetail(asset)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "arrow.left.arrow.right.circle")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                VStack(alignment: .leading, spacing: 2) {
                    Text(t("Duel \(asset.shortTicker) vs Any Asset", "\(asset.shortTicker) 跨资产 1v1 对比"))
                        .font(.system(size: 13.5, weight: .semibold, design: .default))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                    Text(t("Base-100 · A/B Ratio · Pearson r", "基期 100 · 比值曲线 · 相关性"))
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                Text("PK")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .tracking(0.6)
                    .foregroundStyle(ObsidianTheme.champagne)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(ObsidianTheme.champagne.opacity(0.12), in: Capsule(style: .continuous))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.6)
                    )
                Image(systemName: "chevron.right")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(ObsidianTheme.champagne.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(ObsidianTheme.champagne.opacity(0.55), lineWidth: 1.0)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityLabel(t("Duel \(l10n.assetName(asset)) against another asset", "将 \(l10n.assetName(asset)) 与其他资产进行 1v1 对比"))
        .accessibilityIdentifier("detail_duel_button")
    }

    // MARK: - v1.06 Private Thesis Note Inline Editor (On-Device, IME-Safe)

    private var privateThesisNoteCard: some View {
        let maxLen = PersonalDeskStore.maxNoteLength
        let savedNote = viewModel.note(for: asset)
        let normalizedDraft = String(
            draftNote
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .prefix(maxLen)
        )
        let hasChanges = normalizedDraft != savedNote || draftNote.count > maxLen
        let canClear = !draftNote.isEmpty || viewModel.hasNote(for: asset)
        let isOverLimit = draftNote.count > maxLen
        let counterColor: Color = {
            if isOverLimit { return ObsidianTheme.crimson }
            if draftNote.count >= maxLen - 40 { return ObsidianTheme.champagne }
            return ObsidianTheme.textMuted
        }()
        let placeholderText = t(
            "Log your macro thesis, key catalysts, or observation levels for \(asset.shortTicker)...",
            "记录 \(asset.shortTicker) 的宏观逻辑、关键催化或观察点位..."
        )

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                Text(t("PRIVATE THESIS NOTE", "私人投研笔记"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)

                Spacer(minLength: 4)

                if showNoteSavedToast {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 10, weight: .semibold))
                        Text(t("Saved", "已保存"))
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundStyle(ObsidianTheme.emerald)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(ObsidianTheme.emerald.opacity(0.12), in: Capsule(style: .continuous))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.emerald.opacity(0.32), lineWidth: 0.5)
                    )
                    .transition(.opacity)
                } else {
                    HStack(spacing: 3.5) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 8.5, weight: .semibold))
                        Text(t("On-Device", "仅存本地"))
                            .font(.system(size: 9, weight: .medium, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .transition(.opacity)
                }
            }

            // Direct binding avoids truncating active Chinese IME marked text; clamping occurs on save.
            TextField(
                placeholderText,
                text: $draftNote,
                prompt: Text(placeholderText).foregroundStyle(ObsidianTheme.textMuted),
                axis: .vertical
            )
            .focused($isNoteFocused)
            .lineLimit(2...4)
            .font(.system(size: 13, weight: .regular, design: .default))
            .lineSpacing(2.5)
            .foregroundStyle(ObsidianTheme.textPrimary)
            .tint(ObsidianTheme.champagne)
            .submitLabel(.done)
            .onSubmit {
                savePrivateNote()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(ObsidianTheme.anodizedSlate)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        isOverLimit
                            ? ObsidianTheme.crimson.opacity(0.65)
                            : (isNoteFocused ? ObsidianTheme.champagneHairline : ObsidianTheme.hairline),
                        lineWidth: isNoteFocused || isOverLimit ? 0.9 : 0.6
                    )
            )
            .accessibilityLabel(t("Private thesis note for \(l10n.assetName(asset))", "\(l10n.assetName(asset)) 的私人投研笔记"))
            .accessibilityIdentifier("detail_note_editor")

            HStack(alignment: .center, spacing: 8) {
                Text("\(draftNote.count) / \(maxLen)")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(counterColor)
                    .lineLimit(1)

                if isOverLimit {
                    Text(t("Trimmed on save", "保存时截断"))
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.crimson)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Button {
                    clearPrivateNote()
                } label: {
                    Text(t("Clear", "清空"))
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(ObsidianTheme.anodizedSlate)
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                        )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .disabled(!canClear)
                .opacity(canClear ? 1.0 : 0.45)
                .accessibilityIdentifier("detail_note_clear_button")

                Button {
                    savePrivateNote()
                } label: {
                    Text(t("Save", "保存"))
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(hasChanges ? ObsidianTheme.champagneInk : ObsidianTheme.champagne)
                        .lineLimit(1)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(hasChanges ? ObsidianTheme.champagne : ObsidianTheme.champagne.opacity(0.14))
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                        )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .disabled(!hasChanges)
                .opacity(hasChanges ? 1.0 : 0.60)
                .accessibilityIdentifier("detail_note_save_button")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("detail_note_card")
    }

    private func savePrivateNote() {
        let trimmed = String(
            draftNote
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .prefix(PersonalDeskStore.maxNoteLength)
        )
        draftNote = trimmed
        viewModel.saveNote(trimmed, for: asset)
        isNoteFocused = false
        if !trimmed.isEmpty {
            withAnimation(.easeOut(duration: 0.18)) {
                showNoteSavedToast = true
            }
            noteSavedNonce += 1
        } else {
            withAnimation(.easeOut(duration: 0.16)) {
                showNoteSavedToast = false
            }
            noteSavedNonce = 0
        }
    }

    private func clearPrivateNote() {
        let hadUnsavedOnly = !draftNote.isEmpty && !viewModel.hasNote(for: asset)
        draftNote = ""
        viewModel.saveNote("", for: asset)
        if hadUnsavedOnly {
            HapticsManager.shared.playSelection()
        }
        isNoteFocused = false
        withAnimation(.easeOut(duration: 0.16)) {
            showNoteSavedToast = false
        }
        noteSavedNonce = 0
    }

    // MARK: - 1-Tap Stress-Test Asset Driver CTA

    private var stressDriverCTAButton: some View {
        Button {
            viewModel.applyAssetDriverStress(asset)
            dismiss()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 14, weight: .semibold))
                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.stressTestAssetDriverButton)
                        .font(.system(size: 13.5, weight: .semibold, design: .default))
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                    Text("\(asset.shortTicker) · \(l10n.stressLabTitle)")
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .opacity(0.82)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                Image(systemName: "arrow.right")
                    .font(.system(size: 12.5, weight: .semibold))
            }
            .foregroundStyle(ObsidianTheme.champagneInk)
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity)
            .background(ObsidianTheme.champagne, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityIdentifier("asset_stress_driver_button")
    }

    // MARK: - v1.04/v1.06 Statistical Extremes Grid (RSI-14, 30D Z-Score, Annualized Vol, Max DD)

    private var statisticalExtremesRibbon: some View {
        let rsi = TechnicalIndicators.relativeStrengthIndex(points: activeHistory, period: 14)
        let zScore = TechnicalIndicators.zScore30D(points: quote.history, spotPrice: quote.price)
        let annVol = TechnicalIndicators.annualizedVolatilityPercent(points: activeHistory)
        let maxDD = TechnicalIndicators.maxDrawdownPercent(points: activeHistory)
        let clampedDD = maxDD.isFinite ? min(maxDD, 0.0) : 0.0

        let rsiColor: Color = {
            if rsi >= 70.0 { return ObsidianTheme.crimson }
            if rsi <= 30.0 { return ObsidianTheme.emerald }
            return ObsidianTheme.champagne
        }()
        let rsiTag: String = {
            if rsi >= 70.0 { return l10n.detailRsiOverbought }
            if rsi <= 30.0 { return l10n.detailRsiOversold }
            return l10n.detailRsiNeutral
        }()

        let zColor: Color = {
            if abs(zScore) < 1.5 { return ObsidianTheme.textPrimary }
            let isStretchedUp = zScore > 0
            if asset.isTighteningIndicator {
                return isStretchedUp ? ObsidianTheme.crimson : ObsidianTheme.emerald
            }
            return isStretchedUp ? ObsidianTheme.emerald : ObsidianTheme.crimson
        }()
        let zTag: String = abs(zScore) >= 1.5
            ? (l10n.isChinese ? "统计偏离极值" : "Extreme Band")
            : (l10n.isChinese ? "常态分布区间" : "Normal Band")

        let volColor: Color = {
            if annVol >= 30.0 { return ObsidianTheme.crimson }
            if annVol >= 15.0 { return ObsidianTheme.champagne }
            return ObsidianTheme.emerald
        }()
        let volTag: String = l10n.isChinese ? "252日年化" : "252D Ann."

        let maxDDColor: Color = {
            if abs(clampedDD) < 0.05 { return ObsidianTheme.textMuted }
            if clampedDD <= -3.0 { return ObsidianTheme.crimson }
            return ObsidianTheme.textSecondary
        }()
        let maxDDText = abs(clampedDD) < 0.05 ? "0.0%" : String(format: "%.1f%%", clampedDD)
        let maxDDTag = t("\(selectedTimeframe.labelEN) Peak-Trough", "\(selectedTimeframe.labelZH) 峰谷回撤")

        return VStack(alignment: .leading, spacing: 10) {
            Text(l10n.detailStatExtremesTitle)
                .font(ObsidianTypography.monographEyebrow)
                .tracking(1.0)
                .foregroundStyle(ObsidianTheme.champagne)
                .lineLimit(1)
                .minimumScaleFactor(0.84)

            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    statExtremeCell(
                        label: l10n.detailRsiLabel,
                        value: String(format: "%.1f", rsi),
                        subtitle: rsiTag,
                        color: rsiColor
                    )
                    HairlineDivider(axis: .vertical)
                        .padding(.vertical, 4)
                    statExtremeCell(
                        label: l10n.detailZScoreLabel,
                        value: String(format: "%+.2fσ", zScore),
                        subtitle: zTag,
                        color: zColor
                    )
                }
                .fixedSize(horizontal: false, vertical: true)

                HairlineDivider()
                    .padding(.vertical, 8)

                HStack(spacing: 0) {
                    statExtremeCell(
                        label: l10n.detailAnnVolLabel,
                        value: String(format: "%.1f%%", annVol),
                        subtitle: volTag,
                        color: volColor
                    )
                    HairlineDivider(axis: .vertical)
                        .padding(.vertical, 4)
                    statExtremeCell(
                        label: t("MAX DD", "最大回撤"),
                        value: maxDDText,
                        subtitle: maxDDTag,
                        color: maxDDColor
                    )
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("detail_max_drawdown")
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .obsidianCard(padding: 15, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("asset_stat_extremes")
    }

    private func statExtremeCell(label: String, value: String, subtitle: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .tracking(0.55)
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.76)

            Text(value)
                .font(.system(size: 20, weight: .semibold, design: .default))
                .tracking(-0.45)
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
                .contentTransition(.numericText())

            Text(subtitle)
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundStyle(color.opacity(0.88))
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 2)
    }

    // MARK: - v1.04 Interactive Macro Sensitivity Card ("What Moves <Ticker>?")

    private var macroSensitivityCard: some View {
        let sensitivities = StressEngine.singleFactorSensitivity(for: asset)
        let finiteMoves = sensitivities.map { abs($0.estimatedMovePercent) }.filter(\.isFinite)
        let maxAbs = max(finiteMoves.max() ?? 1.0, 1.0)
        let titleQuestion = l10n.isChinese
            ? "什么驱动 \(asset.shortTicker)？"
            : "What Moves \(asset.shortTicker)?"

        return VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 2.5) {
                    Text(l10n.detailMacroSensitivityTitle)
                        .font(ObsidianTypography.monographEyebrow)
                        .tracking(1.0)
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)

                    Text(titleQuestion)
                        .font(ObsidianTypography.editorialSubhead)
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                }

                Spacer(minLength: 4)

                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
            }

            Text(l10n.detailMacroSensitivityHint)
                .font(.system(size: 10, weight: .regular))
                .foregroundStyle(ObsidianTheme.textMuted)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 0) {
                ForEach(Array(sensitivities.enumerated()), id: \.element.id) { idx, item in
                    if idx > 0 {
                        HairlineDivider()
                            .padding(.vertical, 7)
                    }
                    macroSensitivityRow(item: item, maxAbs: maxAbs)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("asset_macro_sensitivity")
    }

    private func macroSensitivityRow(item: MacroFactorSensitivity, maxAbs: Double) -> some View {
        let move = item.estimatedMovePercent.isFinite ? item.estimatedMovePercent : 0.0
        let safeMaxAbs = (maxAbs.isFinite && maxAbs > 1e-6) ? maxAbs : 1.0
        let barColor = ObsidianTheme.deltaColor(move)
        let rawFrac = abs(move) / safeMaxAbs
        let frac = rawFrac.isFinite ? min(max(rawFrac, 0.05), 1.0) : 0.05
        let factorTitle = l10n.isChinese ? item.factorZH : item.factorEN

        return Button {
            viewModel.applyFactorSensitivityShock(item, for: asset)
            dismiss()
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .center, spacing: 7) {
                    Text(factorTitle)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)

                    Text(item.shockBadge)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 2)
                        .background(ObsidianTheme.champagne.opacity(0.11), in: Capsule(style: .continuous))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                        )

                    Spacer(minLength: 4)

                    Text(MacroFormatting.signedPercent(move, decimals: 1))
                        .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(barColor)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .contentTransition(.numericText())

                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textMuted)
                }

                GeometryReader { geo in
                    let rawW = geo.size.width.isFinite ? geo.size.width : 20
                    let totalW = max(rawW, 20)
                    let halfW = totalW * 0.5
                    let rawBarW = max(halfW * CGFloat(frac), 3)
                    let barW = rawBarW.isFinite ? rawBarW : 3
                    let rawOffsetX = move >= 0 ? halfW : (halfW - barW)
                    let offsetX = rawOffsetX.isFinite ? rawOffsetX : halfW

                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)
                        Capsule(style: .continuous)
                            .fill(barColor)
                            .frame(width: barW)
                            .offset(x: offsetX)
                        Rectangle()
                            .fill(ObsidianTheme.hairlineStrong)
                            .frame(width: 0.75, height: 6)
                            .offset(x: halfW - 0.375)
                    }
                }
                .frame(height: 3.5)
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(factorTitle) \(item.shockBadge), \(MacroFormatting.signedPercent(move, decimals: 1))")
        .accessibilityIdentifier("asset_sensitivity_\(item.id)")
    }

    // MARK: - v1.04 Interactive Peer Correlation Web (Recursive Rabbit-Hole Explorer)

    private var peerCorrelationWebSection: some View {
        let relationships = MacroAssetID.peerRelationships(for: asset)
        let rowStarts = Array(stride(from: 0, to: relationships.count, by: 2))

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(l10n.detailPeerWebTitle)
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)
                Spacer(minLength: 4)
                Text("\(relationships.count)")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagne)
            }

            Text(l10n.detailPeerWebHint)
                .font(.system(size: 10, weight: .regular))
                .foregroundStyle(ObsidianTheme.textMuted)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 10) {
                ForEach(rowStarts, id: \.self) { start in
                    let left = relationships[start]
                    HStack(alignment: .top, spacing: 10) {
                        peerCorrelationChip(
                            peer: left.peer,
                            correlation: left.correlation,
                            rationale: l10n.isChinese ? left.rationaleZH : left.rationaleEN
                        )
                        if start + 1 < relationships.count {
                            let right = relationships[start + 1]
                            peerCorrelationChip(
                                peer: right.peer,
                                correlation: right.correlation,
                                rationale: l10n.isChinese ? right.rationaleZH : right.rationaleEN
                            )
                        } else {
                            Color.clear
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("asset_peer_web")
    }

    private func peerCorrelationChip(
        peer: MacroAssetID,
        correlation: Double,
        rationale: String
    ) -> some View {
        let peerQuote = viewModel.quote(for: peer)
        let deltaColor = ObsidianTheme.deltaColor(peerQuote.change1D)
        let corrColor = correlation >= 0 ? ObsidianTheme.emerald : ObsidianTheme.crimson
        let corrText = String(format: "r %+.2f", correlation)

        return Button {
            selectedDate = nil
            lastSnappedTimestamp = nil
            viewModel.drillIntoPeerAsset(peer)
        } label: {
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .center, spacing: 4) {
                    Text(peer.shortTicker)
                        .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    Spacer(minLength: 2)

                    Text(corrText)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(corrColor)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(corrColor.opacity(0.12), in: Capsule(style: .continuous))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(corrColor.opacity(0.30), lineWidth: 0.5)
                        )
                }

                Text(l10n.assetCompactName(peer))
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(MacroFormatting.price(peerQuote.price, asset: peer, compact: true))
                        .font(.system(size: 13.5, weight: .semibold, design: .default))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)

                    Spacer(minLength: 2)

                    Text(MacroFormatting.primaryDelta(for: peerQuote))
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(deltaColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }

                HairlineDivider()

                HStack(alignment: .bottom, spacing: 4) {
                    Text(rationale)
                        .font(.system(size: 9.5, weight: .regular))
                        .lineSpacing(1.8)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 2)

                    Image(systemName: "arrow.right.circle")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .obsidianCard(padding: 12, cornerRadius: 16, background: ObsidianTheme.milledGraphite)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(l10n.assetName(peer)), \(corrText), \(MacroFormatting.primaryDelta(for: peerQuote))")
        .accessibilityHint(l10n.detailPeerWebHint)
        .accessibilityIdentifier("asset_peer_chip_\(peer.shortTicker)")
    }

    private func formattedShortDate(_ date: Date) -> String {
        MacroFormatting.localizedShortDate(date, isChinese: l10n.isChinese)
    }
}

