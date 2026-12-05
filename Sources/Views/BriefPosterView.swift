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

private enum WidgetPreviewMode: String, CaseIterable, Identifiable {
    case small
    case medium
    case lockScreen

    var id: String { rawValue }
}

@MainActor
public struct BriefPosterView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var renderedPNGData: Data? = nil
    @State private var renderedPreviewImage: UIImage? = nil
    @State private var widgetPreviewMode: WidgetPreviewMode = .medium

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    headerRow
                    if horizontalSizeClass == .regular {
                        HStack(alignment: .top, spacing: 18) {
                            posterShowcaseCard
                                .frame(maxWidth: .infinity)
                            widgetShowcaseCard
                                .frame(maxWidth: .infinity)
                        }
                    } else {
                        posterShowcaseCard
                        widgetShowcaseCard
                    }
                    SettingsView(viewModel: viewModel)
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 44)
                .frame(maxWidth: horizontalSizeClass == .regular ? 1020 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $viewModel.showBriefPosterPreview) {
                FullPosterPreviewSheet(
                    viewModel: viewModel,
                    pngData: renderedPNGData,
                    previewImage: renderedPreviewImage
                )
                .environment(\.locale, viewModel.locale)
                .presentationBackground(ObsidianTheme.bgDeep)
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
            .onChange(of: viewModel.posterTheme) { _, _ in
                regeneratePoster()
            }
        }
    }

    private var headerRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(l10n.briefTitle)
                    .font(.system(size: 23, weight: .semibold, design: .default))
                    .tracking(-0.45)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                Text(l10n.briefSubtitle)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(0.6)
                    .foregroundStyle(ObsidianTheme.textMuted)
            }
            Spacer()
        }
    }

    // MARK: - Morning Brief Swiss Monograph Poster Studio (3 Museum Editions)

    private var posterShowcaseCard: some View {
        let theme = viewModel.posterTheme

        return VStack(spacing: 15) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(l10n.posterThemeTitle)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Spacer()
                    Text("1080 × 1350 · 3× PNG")
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.champagne)
                }

                HStack(spacing: 8) {
                    ForEach(PosterTheme.allCases) { option in
                        let selected = option == theme
                        Button {
                            viewModel.selectPosterTheme(option)
                        } label: {
                            HStack(spacing: 5.5) {
                                PosterThemeSwatch(theme: option, isSelected: selected)
                                Text(option.title(isChinese: l10n.isChinese))
                                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(selected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.76)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(selected ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(selected ? ObsidianTheme.champagne : ObsidianTheme.hairline, lineWidth: 0.5)
                            )
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                        .accessibilityLabel(option.title(isChinese: l10n.isChinese))
                        .accessibilityHint(l10n.a11yPosterThemeHint)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .accessibilityIdentifier("poster_theme_\(option.rawValue)")
                    }
                }
            }

            Button {
                HapticsManager.shared.playSelection()
                viewModel.showBriefPosterPreview = true
            } label: {
                ResponsivePosterDisplay(
                    previewImage: renderedPreviewImage,
                    snapshot: viewModel.snapshot,
                    assessment: viewModel.assessment,
                    nextEvent: viewModel.nextMajorEvent,
                    l10n: l10n,
                    theme: theme
                )
                .frame(maxWidth: 360)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [theme.brandAccent.opacity(0.45), theme.hairline],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 0.75
                        )
                )
                .shadow(color: ObsidianTheme.carbonObsidian.opacity(0.65), radius: 16, y: 8)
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
                            .font(.system(size: 11.5, weight: .semibold))
                        Text(l10n.previewPosterButton)
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    }
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(ObsidianTheme.anodizedSlate, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                    )
                }
                .buttonStyle(NoDimPillButtonStyle())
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
                                .font(.system(size: 11.5, weight: .semibold))
                            Text(l10n.sharePosterButton)
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        }
                        .foregroundStyle(ObsidianTheme.champagneInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            LinearGradient(
                                colors: [ObsidianTheme.champagne, ObsidianTheme.champagneSoft],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                    }
                    .accessibilityIdentifier("brief_share_button")
                } else {
                    HStack(spacing: 6) {
                        ProgressView()
                            .controlSize(.small)
                            .tint(ObsidianTheme.champagneInk)
                        Text(l10n.renderingPosterLabel)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.champagneInk)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(ObsidianTheme.champagne.opacity(0.65), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .obsidianCard(padding: 16, cornerRadius: 22, background: ObsidianTheme.milledGraphite)
    }

    // MARK: - Interactive Live Widget Preview Showcase Card (Unified Champagne Gold Chrome)

    private var widgetShowcaseCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Image(systemName: "square.grid.2x2")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                    Text(l10n.widgetShowcaseTitle)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
                Text(l10n.widgetShowcaseSubtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(ObsidianTheme.textMuted)
            }

            HStack(spacing: 8) {
                widgetModeButton(title: l10n.widgetSizeSmall, mode: .small, id: "widget_preview_small")
                widgetModeButton(title: l10n.widgetSizeMedium, mode: .medium, id: "widget_preview_medium")
                widgetModeButton(title: l10n.widgetSizeLock, mode: .lockScreen, id: "widget_preview_lock")
            }

            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(ObsidianTheme.carbonObsidian)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                    )

                Group {
                    switch widgetPreviewMode {
                    case .small:
                        LiveWidgetSmallPreview(
                            snapshot: viewModel.snapshot,
                            assessment: viewModel.assessment,
                            isChinese: l10n.isChinese
                        )
                    case .medium:
                        LiveWidgetMediumPreview(
                            snapshot: viewModel.snapshot,
                            assessment: viewModel.assessment,
                            isChinese: l10n.isChinese
                        )
                    case .lockScreen:
                        LiveWidgetLockScreenPreview(
                            snapshot: viewModel.snapshot,
                            assessment: viewModel.assessment,
                            isChinese: l10n.isChinese
                        )
                    }
                }
                .padding(.vertical, 18)
                .padding(.horizontal, 12)
            }
            .frame(maxWidth: .infinity)
        }
        .obsidianCard(padding: 16, cornerRadius: 22, background: ObsidianTheme.milledGraphite)
    }

    private func widgetModeButton(title: String, mode: WidgetPreviewMode, id: String) -> some View {
        let selected = widgetPreviewMode == mode
        return Button {
            HapticsManager.shared.playSelection()
            withAnimation(ObsidianTheme.horologySpring) {
                widgetPreviewMode = mode
            }
        } label: {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(selected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7.5)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(selected ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(selected ? ObsidianTheme.champagne : ObsidianTheme.hairline, lineWidth: 0.5)
                )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    @MainActor
    private func regeneratePoster() {
        let result = Self.renderPoster(
            snapshot: viewModel.snapshot,
            assessment: viewModel.assessment,
            nextEvent: viewModel.nextMajorEvent,
            l10n: l10n,
            theme: viewModel.posterTheme
        )
        renderedPreviewImage = result.image
        renderedPNGData = result.pngData
    }

    /// Renders the executive Morning Brief monograph card at scale 3.0 -> exact 1080×1350 px PNG.
    @MainActor
    public static func renderPoster(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        nextEvent: MacroEvent?,
        l10n: L10n,
        theme: PosterTheme = .obsidianGold
    ) -> (image: UIImage?, pngData: Data?) {
        let content = MorningBriefPosterCanvas(
            snapshot: snapshot,
            assessment: assessment,
            nextEvent: nextEvent,
            l10n: l10n,
            theme: theme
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
    let theme: PosterTheme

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
                        l10n: l10n,
                        theme: theme
                    )
                    .scaleEffect(scale, anchor: .topLeading)
                }
                .aspectRatio(360.0 / 450.0, contentMode: .fit)
            }
        }
    }
}

// MARK: - Seamless Obsidian Full-Screen Poster Preview Sheet

@MainActor
private struct FullPosterPreviewSheet: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    let pngData: Data?
    let previewImage: UIImage?

    @Environment(\.dismiss) private var dismiss

    private var l10n: L10n { viewModel.l10n }
    private var theme: PosterTheme { viewModel.posterTheme }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(l10n.posterMasthead)
                            .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                            .tracking(1.1)
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                        Spacer(minLength: 6)
                        Text("1080 × 1350 · 3× PNG")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.champagne)
                            .lineLimit(1)
                            .fixedSize()
                    }
                    .frame(maxWidth: 360)

                    // In-Sheet Live Theme Switcher
                    HStack(spacing: 8) {
                        ForEach(PosterTheme.allCases) { option in
                            let selected = option == theme
                            Button {
                                viewModel.selectPosterTheme(option)
                            } label: {
                                HStack(spacing: 5.5) {
                                    PosterThemeSwatch(theme: option, isSelected: selected)
                                    Text(option.title(isChinese: l10n.isChinese))
                                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(selected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(selected ? ObsidianTheme.champagne : ObsidianTheme.milledGraphite)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(selected ? ObsidianTheme.champagne : ObsidianTheme.hairline, lineWidth: 0.5)
                                )
                            }
                            .buttonStyle(NoDimPillButtonStyle())
                            .accessibilityLabel(option.title(isChinese: l10n.isChinese))
                            .accessibilityHint(l10n.a11yPosterThemeHint)
                            .accessibilityAddTraits(selected ? .isSelected : [])
                            .accessibilityIdentifier("sheet_poster_theme_\(option.rawValue)")
                        }
                    }
                    .frame(maxWidth: 360)

                    ResponsivePosterDisplay(
                        previewImage: previewImage,
                        snapshot: viewModel.snapshot,
                        assessment: viewModel.assessment,
                        nextEvent: viewModel.nextMajorEvent,
                        l10n: l10n,
                        theme: theme
                    )
                    .frame(maxWidth: 360)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [theme.brandAccent.opacity(0.45), theme.hairline],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 0.75
                            )
                    )
                    .shadow(color: ObsidianTheme.carbonObsidian.opacity(0.72), radius: 22, y: 10)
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
                                    .font(.system(size: 13, weight: .semibold))
                                Text("\(l10n.sharePosterButton) · 1080×1350")
                                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                            }
                            .foregroundStyle(ObsidianTheme.champagneInk)
                            .frame(maxWidth: 360)
                            .padding(.vertical, 13.5)
                            .background(
                                LinearGradient(
                                    colors: [ObsidianTheme.champagne, ObsidianTheme.champagneSoft],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                            )
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 34)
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
                    .foregroundStyle(ObsidianTheme.champagne)
                    .accessibilityIdentifier("brief_preview_close")
                }
            }
            .toolbarBackground(ObsidianTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .presentationBackground(ObsidianTheme.bgDeep)
    }
}

/// Crisp 12×12pt miniature material swatch card (zero radio-dot ambiguity).
private struct PosterThemeSwatch: View {
    let theme: PosterTheme
    let isSelected: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 3.5, style: .continuous)
            .fill(theme.swatchPrimary)
            .frame(width: 12, height: 12)
            .overlay(
                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                    .strokeBorder(
                        isSelected ? ObsidianTheme.champagneInk.opacity(0.65) : theme.swatchAccent,
                        lineWidth: 1.4
                    )
            )
            .overlay(alignment: .top) {
                Capsule(style: .continuous)
                    .fill(theme.swatchAccent)
                    .frame(width: 6, height: 1.5)
                    .padding(.top, 2.2)
            }
    }
}

// MARK: - 360×450 pt (1080×1350 px @3x) Financial Times / Swiss Monograph Poster Canvas

public struct MorningBriefPosterCanvas: View {
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let nextEvent: MacroEvent?
    let l10n: L10n
    let theme: PosterTheme

    public init(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        nextEvent: MacroEvent?,
        l10n: L10n,
        theme: PosterTheme = .obsidianGold
    ) {
        self.snapshot = snapshot
        self.assessment = assessment
        self.nextEvent = nextEvent
        self.l10n = l10n
        self.theme = theme
    }

    private var regimeColor: Color {
        theme.regimeColor(assessment.regime)
    }

    private var benchmarkPairs: [(MacroAssetID, MacroAssetID)] {
        let core = MacroAssetID.coreEight
        var rows: [(MacroAssetID, MacroAssetID)] = []
        var idx = 0
        while idx + 1 < core.count {
            rows.append((core[idx], core[idx + 1]))
            idx += 2
        }
        return rows
    }

    public var body: some View {
        ZStack(alignment: .top) {
            theme.canvasBackground

            // Subtle museum atmospheric corner sheen
            RadialGradient(
                colors: [
                    theme.brandAccent.opacity(theme.isLightPaper ? 0.06 : 0.09),
                    Color.clear
                ],
                center: .topTrailing,
                startRadius: 8,
                endRadius: 230
            )

            VStack(alignment: .leading, spacing: 0) {
                // 0.5pt Financial Times Double-Rule Editorial Masthead
                VStack(spacing: 2) {
                    Rectangle()
                        .fill(theme.brandAccent)
                        .frame(height: 1.5)
                    Rectangle()
                        .fill(theme.brandAccent.opacity(0.45))
                        .frame(height: 0.5)
                }

                // Editorial Masthead Typography
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2.5) {
                        Text("MACROPULSE")
                            .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                            .tracking(2.6)
                            .foregroundStyle(theme.brandAccent)
                        Text(l10n.posterMasthead)
                            .font(.system(size: 8, weight: .semibold, design: .monospaced))
                            .tracking(1.3)
                            .foregroundStyle(theme.secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 6)
                    VStack(alignment: .trailing, spacing: 2.5) {
                        Text(MacroFormatting.localizedFullDate(snapshot.updatedAt, isChinese: l10n.isChinese))
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(theme.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                        Text(l10n.freshnessLabel(snapshot.freshness))
                            .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                            .tracking(0.8)
                            .foregroundStyle(snapshot.freshness.isLiveAny ? theme.positiveInk : theme.mutedInk)
                            .lineLimit(1)
                    }
                }
                .padding(.top, 9)
                .padding(.bottom, 10)

                Rectangle()
                    .fill(theme.hairline)
                    .frame(height: 0.5)

                // Borderless Regime Monograph Strip + Engraved Mini Compass
                HStack(spacing: 12) {
                    miniQuadrantBadge
                        .frame(width: 56, height: 56)

                    VStack(alignment: .leading, spacing: 4.5) {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(regimeColor)
                                .frame(width: 4.5, height: 4.5)
                            Text(assessment.regime.code)
                                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                                .tracking(0.8)
                                .foregroundStyle(regimeColor)
                                .lineLimit(1)
                            if let start = assessment.trajectory.first, start.regime != assessment.regime {
                                Text("· 30D \(String(start.regime.code.prefix(2)))→\(String(assessment.regime.code.prefix(2)))")
                                    .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(theme.brandAccent)
                                    .lineLimit(1)
                            }
                        }

                        Text(l10n.regimeTitle(assessment.regime))
                            .font(.system(size: 17, weight: .semibold, design: .default))
                            .tracking(-0.3)
                            .foregroundStyle(theme.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.76)

                        HStack(spacing: 10) {
                            posterTriadReadout(
                                label: l10n.isChinese ? "流动" : "LIQ",
                                value: "\(Int(assessment.liquidityScore.rounded()))",
                                color: theme.primaryInk
                            )
                            Rectangle()
                                .fill(theme.hairline)
                                .frame(width: 0.5, height: 9)
                            posterTriadReadout(
                                label: l10n.isChinese ? "增长" : "GRW",
                                value: String(format: "%+.0f", assessment.growthScore),
                                color: theme.primaryInk
                            )
                            Rectangle()
                                .fill(theme.hairline)
                                .frame(width: 0.5, height: 9)
                            posterTriadReadout(
                                label: l10n.isChinese ? "压力" : "STR",
                                value: "\(Int(assessment.stressScore.rounded()))",
                                color: regimeColor
                            )
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 10.5)

                Rectangle()
                    .fill(theme.hairline)
                    .frame(height: 0.5)

                // Hairline-Divided 2-Column Benchmark Ledger (ZERO 8 Stacked Pill Boxes)
                Text(l10n.posterCoreBenchmarks)
                    .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                    .tracking(1.3)
                    .foregroundStyle(theme.mutedInk)
                    .padding(.top, 9)
                    .padding(.bottom, 5)

                VStack(spacing: 0) {
                    ForEach(Array(benchmarkPairs.enumerated()), id: \.offset) { rowIdx, pair in
                        if rowIdx > 0 {
                            Rectangle()
                                .fill(theme.hairline)
                                .frame(height: 0.5)
                        }
                        HStack(spacing: 0) {
                            posterBenchmarkCell(asset: pair.0)
                                .padding(.trailing, 10)
                            Rectangle()
                                .fill(theme.hairline)
                                .frame(width: 0.5, height: 25)
                            posterBenchmarkCell(asset: pair.1)
                                .padding(.leading, 10)
                        }
                        .padding(.vertical, 5.2)
                    }
                }

                Rectangle()
                    .fill(theme.hairline)
                    .frame(height: 0.5)
                    .padding(.top, 4.5)

                // Borderless Active Divergence Signals
                Text(l10n.posterKeySignals)
                    .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                    .tracking(1.3)
                    .foregroundStyle(theme.mutedInk)
                    .padding(.top, 9)
                    .padding(.bottom, 5.5)

                VStack(alignment: .leading, spacing: 5.5) {
                    ForEach(assessment.divergences.prefix(2)) { signal in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(theme.severityColor(signal.severity))
                                .frame(width: 4.5, height: 4.5)
                            Text(signal.code)
                                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                                .foregroundStyle(theme.brandAccent)
                                .lineLimit(1)
                                .fixedSize()
                            Text(l10n.divergenceTitle(signal))
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(theme.primaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.80)
                            Spacer(minLength: 4)
                            Text(signal.metricTag)
                                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(theme.secondaryInk)
                                .lineLimit(1)
                                .fixedSize()
                        }
                    }
                }
                .padding(.bottom, 8)

                // Hairline-Separated Next Tier-1 Catalyst Row
                if let nextEvent {
                    Rectangle()
                        .fill(theme.hairline)
                        .frame(height: 0.5)

                    HStack(spacing: 5) {
                        Text(l10n.posterNextEvent)
                            .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                            .tracking(0.6)
                            .foregroundStyle(theme.brandAccent)
                            .lineLimit(1)
                            .fixedSize()
                        Text("·")
                            .foregroundStyle(theme.mutedInk)
                        Text("\(nextEvent.eyebrowTag) \(MacroFormatting.localizedShortDate(nextEvent.date, isChinese: l10n.isChinese))")
                            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(theme.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                        Spacer(minLength: 4)
                        Text(nextEvent.historicalVolTag)
                            .font(.system(size: 8, weight: .regular, design: .monospaced))
                            .foregroundStyle(theme.secondaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .padding(.vertical, 8)
                }

                Spacer(minLength: 4)

                // Editorial Footer Rule + Colophon
                Rectangle()
                    .fill(theme.brandAccent.opacity(0.42))
                    .frame(height: 0.5)
                    .padding(.bottom, 6.5)

                HStack {
                    Text(l10n.posterDisclaimer)
                        .font(.system(size: 7.2, weight: .regular))
                        .foregroundStyle(theme.mutedInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 6)
                    Text("MACROPULSE iOS")
                        .font(.system(size: 7.2, weight: .semibold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(theme.brandAccent)
                        .lineLimit(1)
                        .fixedSize()
                }
            }
            .padding(.horizontal, 19)
            .padding(.vertical, 16)
        }
        .frame(width: 360, height: 450)
    }

    private func posterBenchmarkCell(asset: MacroAssetID) -> some View {
        let quote = snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
        let color = theme.deltaColor(quote.change1D)

        return HStack(alignment: .center, spacing: 4) {
            Text(asset.shortTicker)
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(theme.secondaryInk)
                .lineLimit(1)
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 1) {
                Text(MacroFormatting.price(quote.price, asset: asset, compact: true))
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.primaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.74)
                Text(MacroFormatting.primaryDelta(for: quote))
                    .font(.system(size: 8.2, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var miniQuadrantBadge: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 2, dy: 2)
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let axisInk = theme.isLightPaper ? Color(hex: 0x171614).opacity(0.16) : Color.white.opacity(0.14)
            let outerR = min(rect.width, rect.height) * 0.48
            let innerR = outerR * 0.56

            // Engraved circular sapphire dial rings (zero boxy rectangle)
            context.stroke(
                Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)),
                with: .color(theme.strongBorder),
                lineWidth: 0.65
            )
            context.stroke(
                Path(ellipseIn: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2)),
                with: .color(axisInk.opacity(0.7)),
                style: StrokeStyle(lineWidth: 0.45, dash: [2, 2])
            )

            var h = Path()
            h.move(to: CGPoint(x: center.x - outerR, y: center.y))
            h.addLine(to: CGPoint(x: center.x + outerR, y: center.y))
            context.stroke(h, with: .color(axisInk), lineWidth: 0.5)

            var v = Path()
            v.move(to: CGPoint(x: center.x, y: center.y - outerR))
            v.addLine(to: CGPoint(x: center.x, y: center.y + outerR))
            context.stroke(v, with: .color(axisInk), lineWidth: 0.5)

            // 30D Trajectory Trail inside engraved mini dial
            let pts: [CGPoint] = assessment.trajectory.map { stop in
                let nx = min(max(0.5 + stop.coordinate.x * 0.34, 0.16), 0.84)
                let ny = min(max(0.5 - stop.coordinate.y * 0.34, 0.16), 0.84)
                return CGPoint(
                    x: rect.minX + rect.width * CGFloat(nx),
                    y: rect.minY + rect.height * CGFloat(ny)
                )
            }
            if pts.count >= 2 {
                var trail = Path()
                trail.move(to: pts[0])
                for pt in pts.dropFirst() {
                    trail.addLine(to: pt)
                }
                context.stroke(
                    trail,
                    with: .linearGradient(
                        Gradient(colors: [theme.brandAccent.opacity(0.35), regimeColor.opacity(0.95)]),
                        startPoint: pts[0],
                        endPoint: pts[pts.count - 1]
                    ),
                    style: StrokeStyle(lineWidth: 1.35, lineCap: .round, lineJoin: .round)
                )
                for (idx, pt) in pts.dropLast().enumerated() {
                    let frac = Double(idx + 1) / Double(pts.count)
                    let r: CGFloat = idx == 0 ? 1.4 : 1.15
                    context.fill(
                        Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)),
                        with: .color(theme.brandAccent.opacity(0.38 + frac * 0.48))
                    )
                }
            }

            let nx = min(max(0.5 + assessment.coordinate.x * 0.34, 0.16), 0.84)
            let ny = min(max(0.5 - assessment.coordinate.y * 0.34, 0.16), 0.84)
            let px = rect.minX + rect.width * CGFloat(nx)
            let py = rect.minY + rect.height * CGFloat(ny)

            let halo = CGRect(x: px - 6.0, y: py - 6.0, width: 12, height: 12)
            context.fill(Path(ellipseIn: halo), with: .color(regimeColor.opacity(0.24)))

            let dot = CGRect(x: px - 2.8, y: py - 2.8, width: 5.6, height: 5.6)
            context.fill(Path(ellipseIn: dot), with: .color(regimeColor))

            let core = CGRect(x: px - 1.1, y: py - 1.1, width: 2.2, height: 2.2)
            context.fill(Path(ellipseIn: core), with: .color(Color.white.opacity(0.92)))
        }
    }

    private func posterTriadReadout(label: String, value: String, color: Color) -> some View {
        HStack(spacing: 3.5) {
            Text(label)
                .font(.system(size: 7.8, weight: .medium, design: .monospaced))
                .foregroundStyle(theme.mutedInk)
            Text(value)
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(color)
        }
    }
}

// MARK: - In-App Live Widget Preview Renderers (Carbon Obsidian + Champagne Gold)

private struct LiveWidgetSmallPreview: View {
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let isChinese: Bool

    private var regimeColor: Color { ObsidianTheme.regimeColor(assessment.regime) }

    private func quote(_ asset: MacroAssetID) -> AssetQuote {
        snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
    }

    var body: some View {
        let tnx = quote(.us10y)
        let vix = quote(.vix)

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Circle()
                    .fill(regimeColor)
                    .frame(width: 5.5, height: 5.5)
                Text("MACROPULSE")
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.champagne)
                Spacer()
                Text(snapshot.freshness.isLiveAny ? (isChinese ? "实时" : "LIVE") : (isChinese ? "快照" : "SYNC"))
                    .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(snapshot.freshness.isLiveAny ? ObsidianTheme.emerald : ObsidianTheme.textMuted)
            }

            HStack(alignment: .center, spacing: 6) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isChinese ? assessment.regime.shortTagZH : assessment.regime.shortTagEN)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    Text(
                        isChinese
                            ? "流动 \(Int(assessment.liquidityScore.rounded())) · 压力 \(Int(assessment.stressScore.rounded()))"
                            : "LIQ \(Int(assessment.liquidityScore.rounded())) · STR \(Int(assessment.stressScore.rounded()))"
                    )
                    .font(.system(size: 8.8, weight: .medium, design: .monospaced))
                    .foregroundStyle(regimeColor)
                    .lineLimit(1)
                }
                Spacer(minLength: 2)
                LiveMiniTrajectoryDotDial(assessment: assessment, regimeColor: regimeColor)
                    .frame(width: 26, height: 26)
            }

            Spacer(minLength: 2)

            VStack(spacing: 5) {
                previewRow(label: "US10Y", quote: tnx)
                previewRow(label: "VIX", quote: vix)
            }
        }
        .padding(13)
        .frame(width: 162, height: 162)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(ObsidianTheme.milledGraphite)
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [regimeColor.opacity(0.11), Color.clear],
                            center: .topTrailing,
                            startRadius: 4,
                            endRadius: 110
                        )
                    )
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.5)
        )
        .shadow(color: ObsidianTheme.carbonObsidian.opacity(0.6), radius: 12, y: 5)
    }

    private func previewRow(label: String, quote: AssetQuote) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textSecondary)
            Spacer(minLength: 2)
            Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.textPrimary)
            Text(MacroFormatting.primaryDelta(for: quote))
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.deltaColor(quote.change1D))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }
}

private struct LiveWidgetMediumPreview: View {
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let isChinese: Bool

    private var regimeColor: Color { ObsidianTheme.regimeColor(assessment.regime) }

    private func quote(_ asset: MacroAssetID) -> AssetQuote {
        snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
    }

    var body: some View {
        let benchmarks: [MacroAssetID] = [.us10y, .dxy, .vix, .spx]

        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 7) {
                Text("MACROPULSE")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.champagne)

                LiveMiniTrajectoryDotDial(assessment: assessment, regimeColor: regimeColor)
                    .frame(height: 54)

                VStack(alignment: .leading, spacing: 2) {
                    Text(isChinese ? assessment.regime.shortTagZH : assessment.regime.shortTagEN)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(regimeColor)
                        .lineLimit(1)
                    Text(
                        isChinese
                            ? "流动 \(Int(assessment.liquidityScore.rounded())) · 增长 \(String(format: "%+.0f", assessment.growthScore))"
                            : "LIQ \(Int(assessment.liquidityScore.rounded())) · GRW \(String(format: "%+.0f", assessment.growthScore))"
                    )
                    .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HairlineDivider(axis: .vertical)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(isChinese ? "核心脉搏" : "CORE PULSE")
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .tracking(0.6)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Spacer()
                    Text(snapshot.freshness.isLiveAny ? (isChinese ? "实时" : "LIVE") : (isChinese ? "缓存" : "CACHE"))
                        .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(snapshot.freshness.isLiveAny ? ObsidianTheme.emerald : ObsidianTheme.textMuted)
                }

                ForEach(benchmarks) { asset in
                    let q = quote(asset)
                    HStack(spacing: 4) {
                        Text(asset.shortTicker)
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .frame(width: 34, alignment: .leading)
                        Spacer(minLength: 2)
                        Text(MacroFormatting.price(q.price, asset: asset, compact: true))
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text(MacroFormatting.primaryDelta(for: q))
                            .font(.system(size: 8, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.deltaColor(q.change1D))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .frame(maxWidth: 328)
        .frame(height: 158)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(ObsidianTheme.milledGraphite)
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [regimeColor.opacity(0.10), Color.clear],
                            center: .topLeading,
                            startRadius: 6,
                            endRadius: 180
                        )
                    )
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.5)
        )
        .shadow(color: ObsidianTheme.carbonObsidian.opacity(0.6), radius: 12, y: 5)
    }
}

private struct LiveWidgetLockScreenPreview: View {
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let isChinese: Bool

    private func quote(_ asset: MacroAssetID) -> AssetQuote {
        snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
    }

    var body: some View {
        let tnx = quote(.us10y)
        let vix = quote(.vix)
        let spx = quote(.spx)
        let liq = min(max(assessment.liquidityScore, 0.0), 100.0)

        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text("MACROPULSE")
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.champagne)
                    Text("·")
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(isChinese ? assessment.regime.shortTagZH : assessment.regime.shortTagEN)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                }
                Text("10Y \(MacroFormatting.price(tnx.price, asset: .us10y))  VIX \(MacroFormatting.price(vix.price, asset: .vix))")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                Text("SPX \(MacroFormatting.price(spx.price, asset: .spx, compact: true)) (\(MacroFormatting.primaryDelta(for: spx)))")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(ObsidianTheme.milledGraphite, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.5)
            )

            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.12), lineWidth: 4.5)
                Circle()
                    .trim(from: 0, to: CGFloat(liq / 100.0))
                    .stroke(ObsidianTheme.champagne, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text(isChinese ? "流" : "LIQ")
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                    Text("\(Int(liq.rounded()))")
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
            }
            .frame(width: 58, height: 58)
            .padding(4)
            .background(ObsidianTheme.milledGraphite, in: Circle())
        }
        .padding(.vertical, 10)
    }
}

private struct LiveMiniTrajectoryDotDial: View {
    let assessment: RegimeAssessment
    let regimeColor: Color

    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let ringR = min(rect.width, rect.height) * 0.46

            context.stroke(
                Path(ellipseIn: CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2)),
                with: .color(ObsidianTheme.hairlineStrong),
                lineWidth: 0.6
            )

            var h = Path()
            h.move(to: CGPoint(x: center.x - ringR, y: center.y))
            h.addLine(to: CGPoint(x: center.x + ringR, y: center.y))
            context.stroke(h, with: .color(Color.white.opacity(0.12)), lineWidth: 0.5)

            var v = Path()
            v.move(to: CGPoint(x: center.x, y: center.y - ringR))
            v.addLine(to: CGPoint(x: center.x, y: center.y + ringR))
            context.stroke(v, with: .color(Color.white.opacity(0.12)), lineWidth: 0.5)

            let pts: [CGPoint] = assessment.trajectory.map { stop in
                CGPoint(
                    x: center.x + CGFloat(stop.coordinate.x) * (rect.width * 0.36),
                    y: center.y - CGFloat(stop.coordinate.y) * (rect.height * 0.36)
                )
            }
            if pts.count >= 2 {
                var trail = Path()
                trail.move(to: pts[0])
                for pt in pts.dropFirst() {
                    trail.addLine(to: pt)
                }
                context.stroke(
                    trail,
                    with: .linearGradient(
                        Gradient(colors: [ObsidianTheme.champagne.opacity(0.35), regimeColor.opacity(0.95)]),
                        startPoint: pts[0],
                        endPoint: pts[pts.count - 1]
                    ),
                    style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round)
                )
                for pt in pts.dropLast() {
                    context.fill(
                        Path(ellipseIn: CGRect(x: pt.x - 1.1, y: pt.y - 1.1, width: 2.2, height: 2.2)),
                        with: .color(ObsidianTheme.champagne.opacity(0.62))
                    )
                }
            }

            let px = center.x + CGFloat(assessment.coordinate.x) * (rect.width * 0.36)
            let py = center.y - CGFloat(assessment.coordinate.y) * (rect.height * 0.36)
            context.fill(
                Path(ellipseIn: CGRect(x: px - 5.2, y: py - 5.2, width: 10.4, height: 10.4)),
                with: .color(regimeColor.opacity(0.28))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: px - 2.5, y: py - 2.5, width: 5.0, height: 5.0)),
                with: .color(regimeColor)
            )
        }
    }
}
