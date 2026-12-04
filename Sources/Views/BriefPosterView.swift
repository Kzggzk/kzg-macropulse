import SwiftUI
import UIKit
import UniformTypeIdentifiers

public struct MacroBriefPNG: Transferable, Sendable {
    public let pngData: Data

    public init(pngData: Data) {
        self.pngData = pngData
    }

    public static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in
            item.pngData
        }
    }
}

@MainActor
public struct BriefPosterView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var renderedPNGData: Data? = nil
    @State private var renderedPreviewImage: UIImage? = nil

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    headerRow
                    posterShowcaseCard
                    SettingsView(viewModel: viewModel)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 40)
                .frame(maxWidth: horizontalSizeClass == .regular ? 960 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $viewModel.showBriefPosterPreview) {
                FullPosterPreviewSheet(
                    snapshot: viewModel.snapshot,
                    assessment: viewModel.assessment,
                    nextEvent: viewModel.nextMajorEvent,
                    l10n: l10n,
                    pngData: renderedPNGData,
                    previewImage: renderedPreviewImage
                )
                .environment(\.locale, viewModel.locale)
            }
            .onAppear {
                regeneratePoster()
            }
            .onChange(of: viewModel.snapshot.updatedAt) { _, _ in
                regeneratePoster()
            }
            .onChange(of: viewModel.assessment.evaluatedAt) { _, _ in
                regeneratePoster()
            }
            .onChange(of: viewModel.language) { _, _ in
                regeneratePoster()
            }
        }
    }

    private var headerRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(ObsidianTheme.gold)
                        .frame(width: 4, height: 16)
                    Text(l10n.briefTitle)
                        .font(.system(.headline, design: .monospaced).weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
                Text(l10n.briefSubtitle)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
            }
            Spacer()
        }
    }

    private var posterShowcaseCard: some View {
        VStack(spacing: 14) {
            Button {
                HapticsManager.shared.playSelection()
                viewModel.showBriefPosterPreview = true
            } label: {
                ResponsivePosterDisplay(
                    previewImage: renderedPreviewImage,
                    snapshot: viewModel.snapshot,
                    assessment: viewModel.assessment,
                    nextEvent: viewModel.nextMajorEvent,
                    l10n: l10n
                )
                .frame(maxWidth: 360)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [ObsidianTheme.gold.opacity(0.55), ObsidianTheme.amber.opacity(0.22)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: Color.black.opacity(0.58), radius: 16, y: 7)
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("brief_poster_card")

            HStack(spacing: 10) {
                Button {
                    HapticsManager.shared.playSelection()
                    viewModel.showBriefPosterPreview = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 12, weight: .bold))
                        Text(l10n.previewPosterButton)
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                    }
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(ObsidianTheme.bgPanel, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.75)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("brief_preview_button")

                if let pngData = renderedPNGData, let previewImg = renderedPreviewImage {
                    ShareLink(
                        item: MacroBriefPNG(pngData: pngData),
                        preview: SharePreview(
                            "MacroPulse · \(l10n.posterMasthead)",
                            image: Image(uiImage: previewImg)
                        )
                    ) {
                        HStack(spacing: 6) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 12, weight: .bold))
                            Text(l10n.sharePosterButton)
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                        }
                        .foregroundStyle(ObsidianTheme.bgDeep)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(
                            LinearGradient(
                                colors: [ObsidianTheme.gold, ObsidianTheme.amber],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                        )
                    }
                    .accessibilityIdentifier("brief_share_button")
                } else {
                    HStack(spacing: 6) {
                        ProgressView()
                            .controlSize(.small)
                            .tint(ObsidianTheme.bgDeep)
                        Text(l10n.renderingPosterLabel)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.bgDeep)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(ObsidianTheme.amber.opacity(0.6), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
            }
        }
        .obsidianCard(padding: 14, cornerRadius: 16, accentBorder: ObsidianTheme.amberHairline)
    }

    @MainActor
    private func regeneratePoster() {
        let result = Self.renderPoster(
            snapshot: viewModel.snapshot,
            assessment: viewModel.assessment,
            nextEvent: viewModel.nextMajorEvent,
            l10n: l10n
        )
        renderedPreviewImage = result.image
        renderedPNGData = result.pngData
    }

    /// Renders the executive Morning Brief card at scale 3.0 -> exact 1080×1350 px PNG.
    @MainActor
    public static func renderPoster(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        nextEvent: MacroEvent?,
        l10n: L10n
    ) -> (image: UIImage?, pngData: Data?) {
        let content = MorningBriefPosterCanvas(
            snapshot: snapshot,
            assessment: assessment,
            nextEvent: nextEvent,
            l10n: l10n
        )
        let renderer = ImageRenderer(content: content)
        renderer.scale = 3.0
        renderer.proposedSize = ProposedViewSize(width: 360, height: 450)
        let image = renderer.uiImage
        return (image, image?.pngData())
    }
}

/// Displays the crisp 3× rendered poster image fitted smoothly to any iPhone/iPad width without clipping.
private struct ResponsivePosterDisplay: View {
    let previewImage: UIImage?
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let nextEvent: MacroEvent?
    let l10n: L10n

    var body: some View {
        Group {
            if let previewImage {
                Image(uiImage: previewImage)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(360.0 / 450.0, contentMode: .fit)
            } else {
                GeometryReader { geo in
                    let scale = min(1.0, geo.size.width / 360.0)
                    MorningBriefPosterCanvas(
                        snapshot: snapshot,
                        assessment: assessment,
                        nextEvent: nextEvent,
                        l10n: l10n
                    )
                    .scaleEffect(scale, anchor: .topLeading)
                }
                .aspectRatio(360.0 / 450.0, contentMode: .fit)
            }
        }
    }
}

// MARK: - Full-Screen Poster Preview Sheet

private struct FullPosterPreviewSheet: View {
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let nextEvent: MacroEvent?
    let l10n: L10n
    let pngData: Data?
    let previewImage: UIImage?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack(alignment: .center, spacing: 8) {
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                .fill(ObsidianTheme.gold)
                                .frame(width: 3.5, height: 14)
                            Text(l10n.posterMasthead)
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .tracking(1.0)
                                .foregroundStyle(ObsidianTheme.textPrimary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 6)
                        Text("1080 × 1350 · 3× PNG")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.gold)
                            .lineLimit(1)
                            .fixedSize()
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(ObsidianTheme.gold.opacity(0.12), in: Capsule(style: .continuous))
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(ObsidianTheme.gold.opacity(0.35), lineWidth: 0.7)
                            )
                    }
                    .frame(maxWidth: 360)

                    ResponsivePosterDisplay(
                        previewImage: previewImage,
                        snapshot: snapshot,
                        assessment: assessment,
                        nextEvent: nextEvent,
                        l10n: l10n
                    )
                    .frame(maxWidth: 360)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [ObsidianTheme.gold.opacity(0.62), ObsidianTheme.amber.opacity(0.24)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 1.1
                            )
                    )
                    .shadow(color: ObsidianTheme.amber.opacity(0.18), radius: 24, y: 8)
                    .accessibilityIdentifier("brief_full_poster_canvas")

                    if let pngData, let previewImage {
                        ShareLink(
                            item: MacroBriefPNG(pngData: pngData),
                            preview: SharePreview(
                                "MacroPulse · \(l10n.posterMasthead)",
                                image: Image(uiImage: previewImage)
                            )
                        ) {
                            HStack(spacing: 8) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 13, weight: .bold))
                                Text("\(l10n.sharePosterButton) · 1080×1350")
                                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                            }
                            .foregroundStyle(ObsidianTheme.bgDeep)
                            .frame(maxWidth: 360)
                            .padding(.vertical, 13)
                            .background(
                                LinearGradient(
                                    colors: [ObsidianTheme.gold, ObsidianTheme.amber],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 30)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(l10n.closeButton) {
                        dismiss()
                    }
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.amber)
                    .accessibilityIdentifier("brief_preview_close")
                }
            }
            .toolbarBackground(ObsidianTheme.bgElevated, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - 360×450 pt (1080×1350 px @3x) Bloomberg Black-Gold Poster Canvas

public struct MorningBriefPosterCanvas: View {
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let nextEvent: MacroEvent?
    let l10n: L10n

    public init(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        nextEvent: MacroEvent?,
        l10n: L10n
    ) {
        self.snapshot = snapshot
        self.assessment = assessment
        self.nextEvent = nextEvent
        self.l10n = l10n
    }

    private var regimeColor: Color {
        ObsidianTheme.regimeColor(assessment.regime)
    }

    public var body: some View {
        ZStack(alignment: .top) {
            ObsidianTheme.bgDeep

            // Institutional obsidian-gold radial atmospheric blooms
            RadialGradient(
                colors: [ObsidianTheme.gold.opacity(0.18), ObsidianTheme.amber.opacity(0.06), Color.clear],
                center: .topTrailing,
                startRadius: 8,
                endRadius: 235
            )

            RadialGradient(
                colors: [regimeColor.opacity(0.10), Color.clear],
                center: .topLeading,
                startRadius: 6,
                endRadius: 200
            )

            VStack(alignment: .leading, spacing: 8) {
                // Top Gold Terminal Bar
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [ObsidianTheme.gold, ObsidianTheme.amber, ObsidianTheme.amber.opacity(0.22)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 2.5)

                // Masthead
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("MACROPULSE")
                            .font(.system(size: 13.5, weight: .heavy, design: .monospaced))
                            .tracking(2.2)
                            .foregroundStyle(ObsidianTheme.gold)
                        Text(l10n.posterMasthead)
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .tracking(1.1)
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 6)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(MacroFormatting.localizedFullDate(snapshot.updatedAt, isChinese: l10n.isChinese))
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                        Text(l10n.freshnessLabel(snapshot.freshness))
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundStyle(snapshot.freshness.isLiveAny ? ObsidianTheme.emerald : ObsidianTheme.amber)
                            .lineLimit(1)
                    }
                }

                // Regime Hero Strip with Mini Vector Compass
                HStack(spacing: 10) {
                    miniQuadrantBadge
                        .frame(width: 54, height: 54)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(assessment.regime.code)
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .tracking(0.6)
                            .foregroundStyle(regimeColor)
                            .lineLimit(1)
                        Text(l10n.regimeTitle(assessment.regime))
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)

                        HStack(spacing: 9) {
                            posterTriadPill(label: l10n.isChinese ? "流动" : "LIQ", value: "\(Int(assessment.liquidityScore.rounded()))", color: ObsidianTheme.emerald)
                            posterTriadPill(label: l10n.isChinese ? "增长" : "GRW", value: String(format: "%+.0f", assessment.growthScore), color: ObsidianTheme.cyan)
                            posterTriadPill(label: l10n.isChinese ? "压力" : "STR", value: "\(Int(assessment.stressScore.rounded()))", color: ObsidianTheme.amber)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(9)
                .background(ObsidianTheme.bgElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [regimeColor.opacity(0.55), ObsidianTheme.gold.opacity(0.18)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.9
                        )
                )

                // Core 8-Asset Benchmark 2x4 Grid
                Text(l10n.posterCoreBenchmarks)
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.textMuted)

                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)],
                    spacing: 5
                ) {
                    ForEach(MacroAssetID.coreEight) { asset in
                        let quote = snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
                        let color = ObsidianTheme.deltaColor(quote.change1D)
                        HStack(spacing: 4) {
                            Text(asset.shortTicker)
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.textSecondary)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(MacroFormatting.price(quote.price, asset: asset, compact: true))
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(ObsidianTheme.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.82)
                                Text(MacroFormatting.primaryDelta(for: quote))
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(color)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.82)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(ObsidianTheme.bgElevated, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.55)
                        )
                    }
                }

                // Top 2 Divergence Signals
                Text(l10n.posterKeySignals)
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.textMuted)

                VStack(alignment: .leading, spacing: 5) {
                    ForEach(assessment.divergences.prefix(2)) { signal in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(ObsidianTheme.severityColor(signal.severity))
                                .frame(width: 5, height: 5)
                            Text(signal.code)
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.gold)
                                .lineLimit(1)
                                .fixedSize()
                            Text(l10n.divergenceTitle(signal))
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(ObsidianTheme.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                            Spacer(minLength: 2)
                            Text(signal.metricTag)
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.textSecondary)
                                .lineLimit(1)
                                .fixedSize()
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 7)
                .background(ObsidianTheme.bgElevated, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.55)
                )

                // Next Tier-1 Catalyst Strip
                if let nextEvent {
                    HStack(spacing: 5) {
                        Text(l10n.posterNextEvent)
                            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.amber)
                            .lineLimit(1)
                            .fixedSize()
                        Text("·")
                            .foregroundStyle(ObsidianTheme.textMuted)
                        Text("\(nextEvent.code) \(MacroFormatting.localizedShortDate(nextEvent.date, isChinese: l10n.isChinese))")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                        Spacer(minLength: 4)
                        Text(nextEvent.historicalVolTag)
                            .font(.system(size: 8, weight: .medium, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(ObsidianTheme.bgPanel, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(ObsidianTheme.amberHairline.opacity(0.6), lineWidth: 0.6)
                    )
                }

                Spacer(minLength: 2)

                // Gold hairline divider + Footer Watermark
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [ObsidianTheme.gold.opacity(0.32), ObsidianTheme.hairline, Color.clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 0.75)

                HStack {
                    Text(l10n.posterDisclaimer)
                        .font(.system(size: 7.5, weight: .medium))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 6)
                    Text("MACROPULSE iOS")
                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.gold.opacity(0.85))
                        .lineLimit(1)
                        .fixedSize()
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
        }
        .frame(width: 360, height: 450)
    }

    private var miniQuadrantBadge: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 2, dy: 2)
            let center = CGPoint(x: rect.midX, y: rect.midY)

            context.fill(Path(roundedRect: rect, cornerRadius: 8), with: .color(ObsidianTheme.bgDeep))
            context.stroke(Path(roundedRect: rect, cornerRadius: 8), with: .color(ObsidianTheme.hairlineStrong), lineWidth: 0.75)

            var h = Path()
            h.move(to: CGPoint(x: rect.minX, y: center.y))
            h.addLine(to: CGPoint(x: rect.maxX, y: center.y))
            context.stroke(h, with: .color(Color.white.opacity(0.18)), lineWidth: 0.6)

            var v = Path()
            v.move(to: CGPoint(x: center.x, y: rect.minY))
            v.addLine(to: CGPoint(x: center.x, y: rect.maxY))
            context.stroke(v, with: .color(Color.white.opacity(0.18)), lineWidth: 0.6)

            let nx = min(max(0.5 + assessment.coordinate.x * 0.34, 0.18), 0.82)
            let ny = min(max(0.5 - assessment.coordinate.y * 0.34, 0.18), 0.82)
            let px = rect.minX + rect.width * CGFloat(nx)
            let py = rect.minY + rect.height * CGFloat(ny)

            let halo = CGRect(x: px - 6.5, y: py - 6.5, width: 13, height: 13)
            context.fill(Path(ellipseIn: halo), with: .color(regimeColor.opacity(0.32)))

            let dot = CGRect(x: px - 3, y: py - 3, width: 6, height: 6)
            context.fill(Path(ellipseIn: dot), with: .color(regimeColor))

            let core = CGRect(x: px - 1.25, y: py - 1.25, width: 2.5, height: 2.5)
            context.fill(Path(ellipseIn: core), with: .color(Color.white.opacity(0.88)))
        }
    }

    private func posterTriadPill(label: String, value: String, color: Color) -> some View {
        HStack(spacing: 3) {
            Text(label)
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)
            Text(value)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
        }
    }
}
