import Charts
import SwiftUI

@MainActor
public struct AssetDetailSheet: View {
    let asset: MacroAssetID
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTimeframe: ChartTimeframe = .oneMonth
    @State private var loadedHistory: [PricePoint] = []
    @State private var isSeriesLive: Bool = false
    @State private var isLoadingSeries: Bool = false
    @State private var showEMA: Bool = true
    @State private var selectedDate: Date? = nil
    @State private var lastSnappedTimestamp: TimeInterval? = nil

    public init(asset: MacroAssetID, viewModel: MacroPulseViewModel) {
        self.asset = asset
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }
    private var quote: AssetQuote { viewModel.quote(for: asset) }
    private var isPinned: Bool { viewModel.isPinned(asset) }

    private var activeHistory: [PricePoint] {
        if loadedHistory.count >= 2 {
            return loadedHistory
        }
        return quote.history
    }

    private var emaSeries: [PricePoint] {
        guard showEMA else { return [] }
        return TechnicalIndicators.exponentialMovingAverage(points: activeHistory, period: 20)
    }

    private var activeReturnPercent: Double {
        if selectedTimeframe == .oneMonth && loadedHistory.isEmpty {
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

    private var inspectedEMAClose: Double? {
        guard showEMA, !emaSeries.isEmpty else { return nil }
        if let inspected = inspectedPoint {
            return emaSeries.min {
                abs($0.timestamp - inspected.timestamp) < abs($1.timestamp - inspected.timestamp)
            }?.close
        }
        return emaSeries.last?.close
    }

    private var chartAccent: Color {
        ObsidianTheme.deltaColor(activeReturnPercent)
    }

    private var yDomain: ClosedRange<Double> {
        let baseValues = activeHistory.map(\.close) + emaSeries.map(\.close) + [quote.price]
        let minV = baseValues.min() ?? quote.price
        let maxV = baseValues.max() ?? quote.price
        let span = max(maxV - minV, max(abs(quote.price) * 0.01, 0.01))
        return (minV - span * 0.14)...(maxV + span * 0.14)
    }

    private var loadTaskID: String {
        "\(asset.rawValue)_\(selectedTimeframe.rawValue)"
    }

    private var xAxisFormat: Date.FormatStyle {
        selectedTimeframe == .oneWeek
            ? .dateTime.weekday(.abbreviated).hour()
            : .dateTime.month(.abbreviated).day()
    }

    public var body: some View {
        NavigationStack {
            ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Color.clear
                            .frame(height: 0)
                            .id("asset_detail_top")
                        heroPriceHeader
                        interactiveChartCard
                        thirtyDayRangeCard
                        unifiedMetricsLedger
                        macroDriverCard
                        correlatedPeersSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 42)
                }
                .background(ObsidianTheme.bgDeep.ignoresSafeArea())
                .onChange(of: asset) { _, _ in
                    selectedDate = nil
                    lastSnappedTimestamp = nil
                    loadedHistory = []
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
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .presentationBackground(ObsidianTheme.bgDeep)
        .task(id: loadTaskID) {
            await fetchSelectedTimeframe()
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
        selectedDate = nil
        lastSnappedTimestamp = nil
        if selectedTimeframe == .oneMonth && quote.history.count >= 5 {
            loadedHistory = quote.history
            isSeriesLive = quote.source.isLive
            isLoadingSeries = false
            return
        }
        isLoadingSeries = true
        let result = await viewModel.loadTimeframeHistory(for: asset, timeframe: selectedTimeframe)
        guard !Task.isCancelled else { return }
        withAnimation(.easeInOut(duration: 0.22)) {
            loadedHistory = result.points
            isSeriesLive = result.isLive
            isLoadingSeries = false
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
                    .font(.system(size: 22, weight: .semibold, design: .default))
                    .tracking(-0.35)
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
                    let scrubColor = ObsidianTheme.deltaColor(scrubDeltaPct)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(l10n.inspectingDateLabel) · \(formattedShortDate(inspected.date))")
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.champagne)
                        HStack(spacing: 4) {
                            Text(MacroFormatting.signedPercent(scrubDeltaPct))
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
        }
    }

    // MARK: - Multi-Timeframe Interactive Chart + 20D EMA Technical Overlay

    private var timeframeControlPill: some View {
        HStack(spacing: 3) {
            ForEach(ChartTimeframe.allCases) { tf in
                let isSelected = selectedTimeframe == tf
                Button {
                    guard selectedTimeframe != tf else { return }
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

    private var interactiveChartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    timeframeControlPill
                    Spacer(minLength: 4)
                    emaTogglePill
                }
                VStack(alignment: .leading, spacing: 8) {
                    timeframeControlPill
                    emaTogglePill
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
                        .minimumScaleFactor(0.8)
                }

                Spacer(minLength: 4)

                if let emaVal = inspectedEMAClose {
                    Text("EMA \(MacroFormatting.price(emaVal, asset: asset, compact: true))")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                }

                Text("\(selectedTimeframe.label(isChinese: l10n.isChinese)) \(MacroFormatting.signedPercent(activeReturnPercent))")
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(chartAccent)
                    .lineLimit(1)
            }

            if activeHistory.count >= 2 {
                Chart {
                    ForEach(activeHistory) { point in
                        AreaMark(
                            x: .value("Date", point.date),
                            yStart: .value("Floor", yDomain.lowerBound),
                            yEnd: .value("Close", point.close)
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [chartAccent.opacity(0.20), chartAccent.opacity(0.01)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                        LineMark(
                            x: .value("Date", point.date),
                            y: .value("Close", point.close),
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
                                y: .value("EMA", emaPoint.close),
                                series: .value("Series", "20D EMA")
                            )
                            .interpolationMethod(.catmullRom)
                            .lineStyle(StrokeStyle(lineWidth: 1.35, lineCap: .round, dash: [5, 3]))
                            .foregroundStyle(ObsidianTheme.champagne.opacity(0.88))
                        }
                    }

                    if let inspected = inspectedPoint {
                        RuleMark(x: .value("Selected", inspected.date))
                            .lineStyle(StrokeStyle(lineWidth: 0.85, dash: [4, 3]))
                            .foregroundStyle(ObsidianTheme.champagne.opacity(0.80))

                        PointMark(
                            x: .value("Selected", inspected.date),
                            y: .value("SelectedClose", inspected.close)
                        )
                        .symbolSize(72)
                        .foregroundStyle(ObsidianTheme.champagne)
                    }
                }
                .chartYScale(domain: yDomain)
                .chartXSelection(value: $selectedDate)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(ObsidianTheme.hairline)
                        AxisValueLabel(format: xAxisFormat)
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textMuted)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(ObsidianTheme.hairline)
                        AxisValueLabel()
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textMuted)
                    }
                }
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

            HStack {
                Text(isSeriesLive ? l10n.timeframeLiveTag : l10n.timeframeOfflineTag)
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .tracking(0.6)
                    .foregroundStyle(isSeriesLive ? ObsidianTheme.emerald : ObsidianTheme.textMuted)
                Spacer()
                Text("\(activeHistory.count) pts · \(selectedTimeframe.yahooRange)/\(selectedTimeframe.yahooInterval)")
                    .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 22, background: ObsidianTheme.milledGraphite)
    }

    // MARK: - Machined 30-Day Trading Range Bar (Monochrome Champagne Language)

    private var thirtyDayRangeCard: some View {
        let pctPos = Int((quote.rangePosition30D * 100.0).rounded())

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
                let width = max(geo.size.width, 10)
                let clampedPos = min(max(CGFloat(quote.rangePosition30D), 0.0), 1.0)
                let markerX = width * clampedPos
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
                        .frame(width: max(markerX, 3), height: 3)

                    Circle()
                        .fill(ObsidianTheme.textPrimary)
                        .frame(width: 11, height: 11)
                        .overlay(Circle().strokeBorder(ObsidianTheme.champagne, lineWidth: 1.5))
                        .offset(x: min(max(markerX - 5.5, 0), width - 11))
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
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .tracking(1.0)
                .foregroundStyle(ObsidianTheme.champagne)

            Text(l10n.driverSummary(asset))
                .font(.system(size: 13.5, weight: .regular))
                .lineSpacing(3.5)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    // MARK: - Unified Correlated Peers Ledger Strip

    private var correlatedPeersSection: some View {
        let peers = asset.correlatedPeers
        return VStack(alignment: .leading, spacing: 10) {
            Text(l10n.correlatedPeersTitle)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .tracking(1.0)
                .foregroundStyle(ObsidianTheme.textSecondary)

            HStack(spacing: 0) {
                ForEach(Array(peers.enumerated()), id: \.element.id) { idx, peer in
                    if idx > 0 {
                        HairlineDivider(axis: .vertical)
                            .padding(.vertical, 4)
                    }
                    let peerQuote = viewModel.quote(for: peer)
                    let peerColor = ObsidianTheme.deltaColor(peerQuote.change1D)
                    Button {
                        viewModel.selectAsset(peer)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(peer.shortTicker)
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.textPrimary)
                            Text(MacroFormatting.price(peerQuote.price, asset: peer, compact: true))
                                .font(.system(size: 13.5, weight: .medium, design: .default))
                                .monospacedDigit()
                                .foregroundStyle(ObsidianTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text(MacroFormatting.primaryDelta(for: peerQuote))
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(peerColor)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .obsidianCard(padding: 2, cornerRadius: 18, background: ObsidianTheme.milledGraphite)
        }
    }

    private func formattedShortDate(_ date: Date) -> String {
        MacroFormatting.localizedShortDate(date, isChinese: l10n.isChinese)
    }
}
