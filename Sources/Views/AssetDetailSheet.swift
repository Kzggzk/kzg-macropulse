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
                    VStack(alignment: .leading, spacing: 16) {
                        Color.clear
                            .frame(height: 0)
                            .id("asset_detail_top")
                        heroPriceHeader
                        interactiveChartCard
                        thirtyDayRangeCard
                        keyMetricsGrid
                        macroDriverCard
                        correlatedPeersSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 38)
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
                    .foregroundStyle(ObsidianTheme.amber)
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

    // MARK: - Hero Readout + Watchlist Pin Button

    private var heroPriceHeader: some View {
        let displayPrice = inspectedPoint?.close ?? quote.price
        let deltaColor = ObsidianTheme.deltaColor(quote.change1D)
        let catColor = ObsidianTheme.categoryAccent(asset.category)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 7) {
                Text(l10n.categoryTitle(asset.category))
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(catColor)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(catColor.opacity(0.15), in: Capsule(style: .continuous))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(catColor.opacity(0.32), lineWidth: 0.6)
                    )

                HStack(spacing: 5) {
                    Text(asset.shortTicker)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.amber)
                    Text("·")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(asset.yahooSymbol)
                        .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(ObsidianTheme.bgPanel, in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.65)
                )

                Spacer(minLength: 4)

                Button {
                    viewModel.togglePin(asset)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: isPinned ? "star.fill" : "star")
                            .font(.system(size: 10.5, weight: .bold))
                        Text(isPinned ? l10n.pinnedAssetAction : l10n.pinAssetAction)
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundStyle(isPinned ? ObsidianTheme.bgDeep : ObsidianTheme.gold)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isPinned ? ObsidianTheme.gold : ObsidianTheme.gold.opacity(0.12))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.gold.opacity(0.45), lineWidth: 0.7)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("asset_detail_pin_button")
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(l10n.assetName(asset))
                    .font(.system(.title2, design: .default).weight(.bold))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)

                Spacer(minLength: 6)

                HStack(spacing: 4) {
                    Circle()
                        .fill(quote.source.isLive ? ObsidianTheme.emerald : ObsidianTheme.textSecondary)
                        .frame(width: 5.5, height: 5.5)
                    Text(l10n.sourceLabel(quote.source))
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(quote.source.isLive ? ObsidianTheme.emerald : ObsidianTheme.textSecondary)
                }
            }

            HStack(alignment: .center, spacing: 10) {
                Text(MacroFormatting.price(displayPrice, asset: asset, compact: false))
                    .font(.system(size: 33, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                if let inspected = inspectedPoint {
                    let scrubDeltaPct = TechnicalIndicators.returnFromStartPercent(
                        points: activeHistory,
                        targetClose: inspected.close
                    )
                    let scrubColor = ObsidianTheme.deltaColor(scrubDeltaPct)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(l10n.inspectingDateLabel) · \(formattedShortDate(inspected.date))")
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.amber)
                        HStack(spacing: 4) {
                            Text(MacroFormatting.signedPercent(scrubDeltaPct))
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(scrubColor)
                            Text(l10n.fromStartLabel)
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.textMuted)
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(scrubColor.opacity(0.14), in: Capsule(style: .continuous))
                    }
                } else {
                    Text(MacroFormatting.primaryDelta(for: quote))
                        .font(.system(.subheadline, design: .monospaced).weight(.bold))
                        .foregroundStyle(deltaColor)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3.5)
                        .background(deltaColor.opacity(0.15), in: Capsule(style: .continuous))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(deltaColor.opacity(0.32), lineWidth: 0.7)
                        )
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
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(isSelected ? ObsidianTheme.bgDeep : ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSelected ? ObsidianTheme.gold : Color.clear)
                        )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("chart_tf_\(tf.rawValue)")
            }
        }
        .padding(3)
        .background(ObsidianTheme.bgPanel, in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.7)
        )
    }

    private var emaTogglePill: some View {
        Button {
            HapticsManager.shared.playSelection()
            withAnimation(.easeInOut(duration: 0.2)) {
                showEMA.toggle()
            }
        } label: {
            HStack(spacing: 4) {
                Capsule()
                    .fill(showEMA ? ObsidianTheme.gold : ObsidianTheme.textMuted)
                    .frame(width: 10, height: 2.5)
                Text(l10n.ema20Label)
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(showEMA ? ObsidianTheme.gold : ObsidianTheme.textMuted)
                    .lineLimit(1)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5.5)
            .background(
                Capsule(style: .continuous)
                    .fill(showEMA ? ObsidianTheme.gold.opacity(0.14) : ObsidianTheme.bgPanel)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(showEMA ? ObsidianTheme.gold.opacity(0.45) : ObsidianTheme.hairline, lineWidth: 0.7)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(showEMA ? .isSelected : [])
        .accessibilityIdentifier("chart_ema_toggle")
    }

    private var interactiveChartCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Timeframe Segmented Control + 20D EMA Toggle (Dynamic Type ViewThatFits resilient)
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

            // Status / Period Return / Live EMA readout strip
            HStack(spacing: 8) {
                if isLoadingSeries {
                    HStack(spacing: 5) {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(ObsidianTheme.amber)
                        Text(l10n.loadingSeriesLabel)
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textMuted)
                    }
                } else {
                    Text(l10n.dragChartHint)
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                Spacer(minLength: 4)

                if let emaVal = inspectedEMAClose {
                    Text("EMA \(MacroFormatting.price(emaVal, asset: asset, compact: true))")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.gold)
                        .lineLimit(1)
                }

                Text("\(selectedTimeframe.label(isChinese: l10n.isChinese)): \(MacroFormatting.signedPercent(activeReturnPercent))")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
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
                                colors: [chartAccent.opacity(0.28), chartAccent.opacity(0.02)],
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
                        .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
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
                            .lineStyle(StrokeStyle(lineWidth: 1.45, lineCap: .round, dash: [5, 3]))
                            .foregroundStyle(ObsidianTheme.gold.opacity(0.90))
                        }
                    }

                    if let inspected = inspectedPoint {
                        RuleMark(x: .value("Selected", inspected.date))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            .foregroundStyle(ObsidianTheme.amber.opacity(0.85))

                        PointMark(
                            x: .value("Selected", inspected.date),
                            y: .value("SelectedClose", inspected.close)
                        )
                        .symbolSize(78)
                        .foregroundStyle(ObsidianTheme.gold)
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
                    .background(ObsidianTheme.bgPanel, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            HStack {
                Text(isSeriesLive ? l10n.timeframeLiveTag : l10n.timeframeOfflineTag)
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(isSeriesLive ? ObsidianTheme.emerald : ObsidianTheme.textMuted)
                Spacer()
                Text("\(activeHistory.count) pts · \(selectedTimeframe.yahooRange)/\(selectedTimeframe.yahooInterval)")
                    .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
            }
        }
        .obsidianCard(padding: 14, cornerRadius: 15, accentBorder: chartAccent.opacity(0.30))
    }

    // MARK: - 30-Day Range Bar

    private var thirtyDayRangeCard: some View {
        let pctPos = Int((quote.rangePosition30D * 100.0).rounded())

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(l10n.thirtyDayRangeTitle)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.textMuted)
                Spacer()
                Text("\(l10n.currentPositionLabel) \(pctPos)%")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.gold)
            }

            GeometryReader { geo in
                let width = max(geo.size.width, 10)
                let markerX = width * CGFloat(quote.rangePosition30D)
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [ObsidianTheme.crimson.opacity(0.45), ObsidianTheme.amber.opacity(0.55), ObsidianTheme.emerald.opacity(0.65)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: 6)

                    Circle()
                        .fill(ObsidianTheme.gold)
                        .frame(width: 14, height: 14)
                        .overlay(Circle().strokeBorder(ObsidianTheme.bgDeep, lineWidth: 2))
                        .shadow(color: ObsidianTheme.amber.opacity(0.7), radius: 5)
                        .offset(x: min(max(markerX - 7, 0), width - 14))
                }
            }
            .frame(height: 16)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.low30DLabel)
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(MacroFormatting.price(quote.low30D, asset: asset, compact: false))
                        .font(.system(.caption, design: .monospaced).weight(.semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(l10n.high30DLabel)
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(MacroFormatting.price(quote.high30D, asset: asset, compact: false))
                        .font(.system(.caption, design: .monospaced).weight(.semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
            }
        }
        .obsidianCard(padding: 14, cornerRadius: 14)
    }

    // MARK: - Key Metrics Grid

    private var keyMetricsGrid: some View {
        let cols = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        return LazyVGrid(columns: cols, spacing: 10) {
            metricBox(
                label: l10n.previousCloseLabel,
                value: MacroFormatting.price(quote.previousClose, asset: asset, compact: false),
                color: ObsidianTheme.textPrimary
            )
            metricBox(
                label: l10n.change1DLabel,
                value: MacroFormatting.primaryDelta(for: quote),
                color: ObsidianTheme.deltaColor(quote.change1D)
            )
            metricBox(
                label: l10n.change30DLabel,
                value: MacroFormatting.signedPercent(quote.change30DPercent),
                color: ObsidianTheme.deltaColor(quote.change30DPercent)
            )
            metricBox(
                label: l10n.feedSourceLabel,
                value: l10n.sourceLabel(quote.source),
                color: quote.source.isLive ? ObsidianTheme.emerald : ObsidianTheme.textSecondary
            )
        }
    }

    private func metricBox(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)
            Text(value)
                .font(.system(.subheadline, design: .monospaced).weight(.bold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(padding: 12, cornerRadius: 12)
    }

    // MARK: - Macro Driver Card

    private var macroDriverCard: some View {
        HStack(alignment: .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(ObsidianTheme.amber)
                .frame(width: 3.5)

            VStack(alignment: .leading, spacing: 5) {
                Text(l10n.macroDriverTitle)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.amber)

                Text(l10n.driverSummary(asset))
                    .font(.system(.subheadline, design: .default))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .obsidianCard(padding: 14, cornerRadius: 14, accentBorder: ObsidianTheme.amberHairline)
    }

    // MARK: - Correlated Peers

    private var correlatedPeersSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(l10n.correlatedPeersTitle)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(ObsidianTheme.textSecondary)

            HStack(spacing: 10) {
                ForEach(asset.correlatedPeers) { peer in
                    let peerQuote = viewModel.quote(for: peer)
                    let peerColor = ObsidianTheme.deltaColor(peerQuote.change1D)
                    Button {
                        viewModel.selectAsset(peer)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(peer.shortTicker)
                                .font(.system(.caption, design: .monospaced).weight(.bold))
                                .foregroundStyle(ObsidianTheme.textPrimary)
                            Text(MacroFormatting.price(peerQuote.price, asset: peer, compact: true))
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text(MacroFormatting.primaryDelta(for: peerQuote))
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(peerColor)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .obsidianCard(padding: 10, cornerRadius: 12)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func formattedShortDate(_ date: Date) -> String {
        MacroFormatting.localizedShortDate(date, isChinese: l10n.isChinese)
    }
}
