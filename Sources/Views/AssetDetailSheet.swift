import Charts
import SwiftUI

@MainActor
public struct AssetDetailSheet: View {
    let asset: MacroAssetID
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var selectedDate: Date? = nil
    @State private var lastSnappedTimestamp: TimeInterval? = nil

    public init(asset: MacroAssetID, viewModel: MacroPulseViewModel) {
        self.asset = asset
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }
    private var quote: AssetQuote { viewModel.quote(for: asset) }
    private var history: [PricePoint] { quote.history }

    private var inspectedPoint: PricePoint? {
        guard let selectedDate, !history.isEmpty else { return nil }
        return history.min { lhs, rhs in
            abs(lhs.date.timeIntervalSince(selectedDate)) < abs(rhs.date.timeIntervalSince(selectedDate))
        }
    }

    private var chartAccent: Color {
        ObsidianTheme.deltaColor(quote.change30DPercent)
    }

    private var yDomain: ClosedRange<Double> {
        let values = history.map(\.close) + [quote.price]
        let minV = values.min() ?? quote.price
        let maxV = values.max() ?? quote.price
        let span = max(maxV - minV, max(abs(quote.price) * 0.01, 0.01))
        return (minV - span * 0.14)...(maxV + span * 0.14)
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
            .toolbarBackground(ObsidianTheme.bgElevated, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .onChange(of: selectedDate) { _, newDate in
            guard let newDate else {
                lastSnappedTimestamp = nil
                return
            }
            if let nearest = history.min(by: {
                abs($0.date.timeIntervalSince(newDate)) < abs($1.date.timeIntervalSince(newDate))
            }), nearest.timestamp != lastSnappedTimestamp {
                lastSnappedTimestamp = nearest.timestamp
                HapticsManager.shared.playChartScrubTick()
            }
        }
    }

    // MARK: - Hero Readout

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
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(ObsidianTheme.bgPanel, in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.65)
                )

                Spacer(minLength: 6)

                HStack(spacing: 5) {
                    Circle()
                        .fill(quote.source.isLive ? ObsidianTheme.emerald : ObsidianTheme.textSecondary)
                        .frame(width: 5.5, height: 5.5)
                        .shadow(color: quote.source.isLive ? ObsidianTheme.emerald.opacity(0.85) : .clear, radius: 3)
                    Text(l10n.sourceLabel(quote.source))
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(quote.source.isLive ? ObsidianTheme.emerald : ObsidianTheme.textSecondary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(ObsidianTheme.bgPanel, in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder((quote.source.isLive ? ObsidianTheme.emerald : ObsidianTheme.textSecondary).opacity(0.28), lineWidth: 0.65)
                )
            }

            Text(l10n.assetName(asset))
                .font(.system(.title2, design: .default).weight(.bold))
                .foregroundStyle(ObsidianTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)

            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(MacroFormatting.price(displayPrice, asset: asset, compact: false))
                    .font(.system(size: 34, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .contentTransition(.numericText())

                if let inspected = inspectedPoint {
                    let baseFirst = history.first?.close ?? quote.previousClose
                    let scrubDeltaPct = baseFirst > 0 ? ((inspected.close - baseFirst) / baseFirst) * 100.0 : 0.0
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(l10n.inspectingDateLabel) · \(formattedShortDate(inspected.date))")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.amber)
                        Text(MacroFormatting.signedPercent(scrubDeltaPct))
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.deltaColor(scrubDeltaPct))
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

    // MARK: - Interactive 30D Chart with Scrubbing

    private var interactiveChartCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(l10n.dragChartHint)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                Spacer()
                Text("\(l10n.thirtyDayLabel): \(MacroFormatting.signedPercent(quote.change30DPercent))")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(chartAccent)
            }

            if history.count >= 2 {
                Chart {
                    ForEach(history) { point in
                        AreaMark(
                            x: .value("Date", point.date),
                            yStart: .value("Floor", yDomain.lowerBound),
                            yEnd: .value("Close", point.close)
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [chartAccent.opacity(0.30), chartAccent.opacity(0.02)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                        LineMark(
                            x: .value("Date", point.date),
                            y: .value("Close", point.close)
                        )
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                        .foregroundStyle(chartAccent)
                    }

                    if let inspected = inspectedPoint {
                        RuleMark(x: .value("Selected", inspected.date))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            .foregroundStyle(ObsidianTheme.amber.opacity(0.8))

                        PointMark(
                            x: .value("Selected", inspected.date),
                            y: .value("SelectedClose", inspected.close)
                        )
                        .symbolSize(75)
                        .foregroundStyle(ObsidianTheme.gold)
                    }
                }
                .chartYScale(domain: yDomain)
                .chartXSelection(value: $selectedDate)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(ObsidianTheme.hairline)
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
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
                .frame(height: 220)
                .accessibilityIdentifier("asset_detail_chart")
            } else {
                Text(l10n.insufficientHistoryText)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
                    .background(ObsidianTheme.bgPanel, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .obsidianCard(padding: 14, cornerRadius: 15, accentBorder: chartAccent.opacity(0.28))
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
