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
                VStack(spacing: 18) {
                    headerRow
                    if horizontalSizeClass == .regular {
                        HStack(alignment: .top, spacing: 16) {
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
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 40)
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

    // MARK: - Morning Brief Poster Studio v2 (3 Museum-Grade Themes)

    private var posterShowcaseCard: some View {
        let theme = viewModel.posterTheme

        return VStack(spacing: 13) {
            // 3-Theme Studio Switcher
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(l10n.posterThemeTitle)
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .tracking(0.9)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Spacer()
                    Text("1080 × 1350 · 3× PNG")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.gold)
                }

                HStack(spacing: 7) {
                    ForEach(PosterTheme.allCases) { option in
                        let selected = option == theme
                        Button {
                            viewModel.selectPosterTheme(option)
                        } label: {
                            HStack(spacing: 5) {
                                ZStack {
                                    Circle()
                                        .fill(option.swatchPrimary)
                                        .frame(width: 12, height: 12)
                                    Circle()
                                        .strokeBorder(option.swatchAccent, lineWidth: 2)
                                        .frame(width: 12, height: 12)
                                }
                                Text(option.title(isChinese: l10n.isChinese))
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(selected ? ObsidianTheme.bgDeep : ObsidianTheme.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.76)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 7.5)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(selected ? ObsidianTheme.gold : ObsidianTheme.bgPanel)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(selected ? ObsidianTheme.gold : ObsidianTheme.hairlineStrong, lineWidth: 0.75)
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
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [theme.brandAccent.opacity(0.65), theme.secondaryAccent.opacity(0.24)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1.05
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

    // MARK: - Interactive Live Widget Preview Showcase Card

    private var widgetShowcaseCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Image(systemName: "square.grid.2x2.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(ObsidianTheme.violet)
                    Text(l10n.widgetShowcaseTitle)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
                Text(l10n.widgetShowcaseSubtitle)
                    .font(.system(size: 10.5))
                    .foregroundStyle(ObsidianTheme.textMuted)
            }

            HStack(spacing: 6) {
                widgetModeButton(title: l10n.widgetSizeSmall, mode: .small, id: "widget_preview_small")
                widgetModeButton(title: l10n.widgetSizeMedium, mode: .medium, id: "widget_preview_medium")
                widgetModeButton(title: l10n.widgetSizeLock, mode: .lockScreen, id: "widget_preview_lock")
            }

            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x0C1322), Color(hex: 0x090D16), Color(hex: 0x131926)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.75)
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
                .padding(.vertical, 16)
                .padding(.horizontal, 12)
            }
            .frame(maxWidth: .infinity)
        }
        .obsidianCard(padding: 14, cornerRadius: 16, accentBorder: ObsidianTheme.violet.opacity(0.32))
    }

    private func widgetModeButton(title: String, mode: WidgetPreviewMode, id: String) -> some View {
        let selected = widgetPreviewMode == mode
        return Button {
            HapticsManager.shared.playSelection()
            withAnimation(.easeInOut(duration: 0.2)) {
                widgetPreviewMode = mode
            }
        } label: {
            Text(title)
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .foregroundStyle(selected ? ObsidianTheme.bgDeep : ObsidianTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(selected ? ObsidianTheme.violet : ObsidianTheme.bgPanel)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(selected ? ObsidianTheme.violet : ObsidianTheme.hairline, lineWidth: 0.7)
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

    /// Renders the executive Morning Brief card at scale 3.0 -> exact 1080×1350 px PNG.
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

// MARK: - Full-Screen Poster Preview Sheet (With In-Sheet Theme Selector)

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
                VStack(spacing: 15) {
                    HStack(alignment: .center, spacing: 8) {
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                .fill(theme.brandAccent)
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

                    // In-Sheet Live Theme Switcher
                    HStack(spacing: 7) {
                        ForEach(PosterTheme.allCases) { option in
                            let selected = option == theme
                            Button {
                                viewModel.selectPosterTheme(option)
                            } label: {
                                HStack(spacing: 5) {
                                    Circle()
                                        .fill(option.swatchPrimary)
                                        .frame(width: 11, height: 11)
                                        .overlay(Circle().strokeBorder(option.swatchAccent, lineWidth: 1.8))
                                    Text(option.title(isChinese: l10n.isChinese))
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundStyle(selected ? ObsidianTheme.bgDeep : ObsidianTheme.textSecondary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 7)
                                .background(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(selected ? ObsidianTheme.gold : ObsidianTheme.bgElevated)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .strokeBorder(selected ? ObsidianTheme.gold : ObsidianTheme.hairlineStrong, lineWidth: 0.75)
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
                                    colors: [theme.brandAccent.opacity(0.68), theme.secondaryAccent.opacity(0.24)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 1.1
                            )
                    )
                    .shadow(color: theme.brandAccent.opacity(0.18), radius: 24, y: 8)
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
            .toolbarBackground(ObsidianTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .presentationBackground(ObsidianTheme.bgDeep)
    }
}

// MARK: - 360×450 pt (1080×1350 px @3x) 3-Theme Executive Poster Canvas + 30D Trajectory Trail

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

    public var body: some View {
        ZStack(alignment: .top) {
            theme.canvasBackground

            // Theme-matched editorial atmospheric blooms
            RadialGradient(
                colors: [
                    theme.brandAccent.opacity(theme.isLightPaper ? 0.10 : 0.18),
                    theme.secondaryAccent.opacity(theme.isLightPaper ? 0.03 : 0.06),
                    Color.clear
                ],
                center: .topTrailing,
                startRadius: 8,
                endRadius: 235
            )

            RadialGradient(
                colors: [regimeColor.opacity(theme.isLightPaper ? 0.06 : 0.10), Color.clear],
                center: .topLeading,
                startRadius: 6,
                endRadius: 200
            )

            VStack(alignment: .leading, spacing: 8) {
                // Top Edition Terminal Bar
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [theme.brandAccent, theme.secondaryAccent, theme.secondaryAccent.opacity(0.22)],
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
                            .foregroundStyle(theme.brandAccent)
                        Text(l10n.posterMasthead)
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .tracking(1.1)
                            .foregroundStyle(theme.secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 6)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(MacroFormatting.localizedFullDate(snapshot.updatedAt, isChinese: l10n.isChinese))
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(theme.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                        Text(l10n.freshnessLabel(snapshot.freshness))
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundStyle(snapshot.freshness.isLiveAny ? theme.positiveInk : theme.secondaryAccent)
                            .lineLimit(1)
                    }
                }

                // Regime Hero Strip with 30D Trajectory Mini Compass
                HStack(spacing: 10) {
                    miniQuadrantBadge
                        .frame(width: 56, height: 56)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 5) {
                            Text(assessment.regime.code)
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .tracking(0.6)
                                .foregroundStyle(regimeColor)
                                .lineLimit(1)
                            if let start = assessment.trajectory.first, start.regime != assessment.regime {
                                Text("· 30D \(String(start.regime.code.prefix(2)))→\(String(assessment.regime.code.prefix(2)))")
                                    .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(theme.brandAccent)
                                    .lineLimit(1)
                            }
                        }
                        Text(l10n.regimeTitle(assessment.regime))
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundStyle(theme.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)

                        HStack(spacing: 9) {
                            posterTriadPill(label: l10n.isChinese ? "流动" : "LIQ", value: "\(Int(assessment.liquidityScore.rounded()))", color: theme.positiveInk)
                            posterTriadPill(label: l10n.isChinese ? "增长" : "GRW", value: String(format: "%+.0f", assessment.growthScore), color: theme.isLightPaper ? Color(hex: 0x0369A1) : ObsidianTheme.cyan)
                            posterTriadPill(label: l10n.isChinese ? "压力" : "STR", value: "\(Int(assessment.stressScore.rounded()))", color: theme.secondaryAccent)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(9)
                .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [regimeColor.opacity(0.55), theme.brandAccent.opacity(0.22)],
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
                    .foregroundStyle(theme.mutedInk)

                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)],
                    spacing: 5
                ) {
                    ForEach(MacroAssetID.coreEight) { asset in
                        let quote = snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
                        let color = theme.deltaColor(quote.change1D)
                        HStack(spacing: 4) {
                            Text(asset.shortTicker)
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(theme.secondaryInk)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(MacroFormatting.price(quote.price, asset: asset, compact: true))
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(theme.primaryInk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.74)
                                Text(MacroFormatting.primaryDelta(for: quote))
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(color)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.82)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(theme.hairline, lineWidth: 0.6)
                        )
                    }
                }

                // Top 2 Divergence Signals
                Text(l10n.posterKeySignals)
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(theme.mutedInk)

                VStack(alignment: .leading, spacing: 5) {
                    ForEach(assessment.divergences.prefix(2)) { signal in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(theme.severityColor(signal.severity))
                                .frame(width: 5, height: 5)
                            Text(signal.code)
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(theme.brandAccent)
                                .lineLimit(1)
                                .fixedSize()
                            Text(l10n.divergenceTitle(signal))
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(theme.primaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                            Spacer(minLength: 2)
                            Text(signal.metricTag)
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(theme.secondaryInk)
                                .lineLimit(1)
                                .fixedSize()
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 7)
                .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(theme.hairline, lineWidth: 0.6)
                )

                // Next Tier-1 Catalyst Strip
                if let nextEvent {
                    HStack(spacing: 5) {
                        Text(l10n.posterNextEvent)
                            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(theme.brandAccent)
                            .lineLimit(1)
                            .fixedSize()
                        Text("·")
                            .foregroundStyle(theme.mutedInk)
                        Text("\(nextEvent.code) \(MacroFormatting.localizedShortDate(nextEvent.date, isChinese: l10n.isChinese))")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(theme.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                        Spacer(minLength: 4)
                        Text(nextEvent.historicalVolTag)
                            .font(.system(size: 8, weight: .medium, design: .monospaced))
                            .foregroundStyle(theme.secondaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(theme.panelBackground, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(theme.brandAccent.opacity(0.32), lineWidth: 0.65)
                    )
                }

                Spacer(minLength: 2)

                // Hairline divider + Footer Watermark
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [theme.brandAccent.opacity(0.40), theme.hairline, Color.clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 0.75)

                HStack {
                    Text(l10n.posterDisclaimer)
                        .font(.system(size: 7.5, weight: .medium))
                        .foregroundStyle(theme.mutedInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 6)
                    Text("MACROPULSE iOS")
                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.brandAccent.opacity(0.90))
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
            let axisInk = theme.isLightPaper ? Color(hex: 0x14181F).opacity(0.20) : Color.white.opacity(0.18)

            context.fill(Path(roundedRect: rect, cornerRadius: 8), with: .color(theme.canvasBackground))
            context.stroke(Path(roundedRect: rect, cornerRadius: 8), with: .color(theme.strongBorder), lineWidth: 0.75)

            // Subtle radar dial ring
            let ringR = min(rect.width, rect.height) * 0.34
            context.stroke(
                Path(ellipseIn: CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2)),
                with: .color(axisInk.opacity(0.65)),
                style: StrokeStyle(lineWidth: 0.5, dash: [2, 2])
            )

            var h = Path()
            h.move(to: CGPoint(x: rect.minX, y: center.y))
            h.addLine(to: CGPoint(x: rect.maxX, y: center.y))
            context.stroke(h, with: .color(axisInk), lineWidth: 0.6)

            var v = Path()
            v.move(to: CGPoint(x: center.x, y: rect.minY))
            v.addLine(to: CGPoint(x: center.x, y: rect.maxY))
            context.stroke(v, with: .color(axisInk), lineWidth: 0.6)

            // 30D Trajectory Trail inside poster mini compass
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
                    let r: CGFloat = idx == 0 ? 1.5 : 1.3
                    context.fill(
                        Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)),
                        with: .color(theme.brandAccent.opacity(0.35 + frac * 0.5))
                    )
                }
            }

            let nx = min(max(0.5 + assessment.coordinate.x * 0.34, 0.16), 0.84)
            let ny = min(max(0.5 - assessment.coordinate.y * 0.34, 0.16), 0.84)
            let px = rect.minX + rect.width * CGFloat(nx)
            let py = rect.minY + rect.height * CGFloat(ny)

            let halo = CGRect(x: px - 6.5, y: py - 6.5, width: 13, height: 13)
            context.fill(Path(ellipseIn: halo), with: .color(regimeColor.opacity(0.28)))

            let dot = CGRect(x: px - 3, y: py - 3, width: 6, height: 6)
            context.fill(Path(ellipseIn: dot), with: .color(regimeColor))

            let core = CGRect(x: px - 1.25, y: py - 1.25, width: 2.5, height: 2.5)
            context.fill(Path(ellipseIn: core), with: .color(Color.white.opacity(0.92)))
        }
    }

    private func posterTriadPill(label: String, value: String, color: Color) -> some View {
        HStack(spacing: 3) {
            Text(label)
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundStyle(theme.mutedInk)
            Text(value)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
        }
    }
}

// MARK: - In-App Live Widget Preview Renderers (Small / Medium / Lock Screen)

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
                    .frame(width: 6.5, height: 6.5)
                Text("MACROPULSE")
                    .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.gold)
                Spacer()
                Text(snapshot.freshness.isLiveAny ? (isChinese ? "实时" : "LIVE") : (isChinese ? "快照" : "SYNC"))
                    .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(snapshot.freshness.isLiveAny ? ObsidianTheme.emerald : ObsidianTheme.textMuted)
            }

            HStack(alignment: .center, spacing: 6) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isChinese ? assessment.regime.shortTagZH : assessment.regime.shortTagEN)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    Text(
                        isChinese
                            ? "流动 \(Int(assessment.liquidityScore.rounded())) · 压力 \(Int(assessment.stressScore.rounded()))"
                            : "LIQ \(Int(assessment.liquidityScore.rounded())) · STR \(Int(assessment.stressScore.rounded()))"
                    )
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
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
        .padding(12)
        .frame(width: 162, height: 162)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(ObsidianTheme.bgDeep)
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [regimeColor.opacity(0.18), Color.clear],
                            center: .topTrailing,
                            startRadius: 4,
                            endRadius: 110
                        )
                    )
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.9)
        )
        .shadow(color: Color.black.opacity(0.5), radius: 12, y: 5)
    }

    private func previewRow(label: String, quote: AssetQuote) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textSecondary)
            Spacer(minLength: 2)
            Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textPrimary)
            Text(MacroFormatting.primaryDelta(for: quote))
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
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

        HStack(spacing: 11) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(ObsidianTheme.amber)
                        .frame(width: 3, height: 11)
                    Text("MACROPULSE")
                        .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.gold)
                }

                LiveMiniTrajectoryDotDial(assessment: assessment, regimeColor: regimeColor)
                    .frame(height: 54)

                VStack(alignment: .leading, spacing: 2) {
                    Text(isChinese ? assessment.regime.shortTagZH : assessment.regime.shortTagEN)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(regimeColor)
                        .lineLimit(1)
                    Text(
                        isChinese
                            ? "流动 \(Int(assessment.liquidityScore.rounded())) · 增长 \(String(format: "%+.0f", assessment.growthScore))"
                            : "LIQ \(Int(assessment.liquidityScore.rounded())) · GRW \(String(format: "%+.0f", assessment.growthScore))"
                    )
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(ObsidianTheme.hairline)
                .frame(width: 0.75)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(isChinese ? "核心脉搏" : "CORE PULSE")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Spacer()
                    Text(snapshot.freshness.isLiveAny ? (isChinese ? "实时" : "LIVE") : (isChinese ? "缓存" : "CACHE"))
                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(snapshot.freshness.isLiveAny ? ObsidianTheme.emerald : ObsidianTheme.textMuted)
                }

                ForEach(benchmarks) { asset in
                    let q = quote(asset)
                    HStack(spacing: 4) {
                        Text(asset.shortTicker)
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .frame(width: 34, alignment: .leading)
                        Spacer(minLength: 2)
                        Text(MacroFormatting.price(q.price, asset: asset, compact: true))
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text(MacroFormatting.primaryDelta(for: q))
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.deltaColor(q.change1D))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(13)
        .frame(maxWidth: 328)
        .frame(height: 158)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(ObsidianTheme.bgDeep)
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [regimeColor.opacity(0.16), Color.clear],
                            center: .topLeading,
                            startRadius: 6,
                            endRadius: 180
                        )
                    )
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.9)
        )
        .shadow(color: Color.black.opacity(0.5), radius: 12, y: 5)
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
            // Accessory Rectangular Simulation
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text("MACROPULSE")
                        .font(.system(size: 9, weight: .heavy, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.gold)
                    Text("·")
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(isChinese ? assessment.regime.shortTagZH : assessment.regime.shortTagEN)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                }
                Text("10Y \(MacroFormatting.price(tnx.price, asset: .us10y))  VIX \(MacroFormatting.price(vix.price, asset: .vix))")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                Text("SPX \(MacroFormatting.price(spx.price, asset: .spx, compact: true)) (\(MacroFormatting.primaryDelta(for: spx)))")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.75)
            )

            // Accessory Circular Gauge Simulation
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.16), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: CGFloat(liq / 100.0))
                    .stroke(ObsidianTheme.gold, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text(isChinese ? "流" : "LIQ")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                    Text("\(Int(liq.rounded()))")
                        .font(.system(size: 14, weight: .heavy, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }
            }
            .frame(width: 58, height: 58)
            .padding(4)
            .background(Color.white.opacity(0.06), in: Circle())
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

            context.fill(Path(roundedRect: rect, cornerRadius: 8), with: .color(ObsidianTheme.bgElevated))
            context.stroke(Path(roundedRect: rect, cornerRadius: 8), with: .color(ObsidianTheme.hairlineStrong), lineWidth: 0.75)

            var h = Path()
            h.move(to: CGPoint(x: rect.minX, y: center.y))
            h.addLine(to: CGPoint(x: rect.maxX, y: center.y))
            context.stroke(h, with: .color(Color.white.opacity(0.16)), lineWidth: 0.6)

            var v = Path()
            v.move(to: CGPoint(x: center.x, y: rect.minY))
            v.addLine(to: CGPoint(x: center.x, y: rect.maxY))
            context.stroke(v, with: .color(Color.white.opacity(0.16)), lineWidth: 0.6)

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
                        Gradient(colors: [ObsidianTheme.gold.opacity(0.35), regimeColor.opacity(0.95)]),
                        startPoint: pts[0],
                        endPoint: pts[pts.count - 1]
                    ),
                    style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round)
                )
                for pt in pts.dropLast() {
                    context.fill(
                        Path(ellipseIn: CGRect(x: pt.x - 1.2, y: pt.y - 1.2, width: 2.4, height: 2.4)),
                        with: .color(ObsidianTheme.gold.opacity(0.62))
                    )
                }
            }

            let px = center.x + CGFloat(assessment.coordinate.x) * (rect.width * 0.36)
            let py = center.y - CGFloat(assessment.coordinate.y) * (rect.height * 0.36)
            context.fill(
                Path(ellipseIn: CGRect(x: px - 5.5, y: py - 5.5, width: 11, height: 11)),
                with: .color(regimeColor.opacity(0.30))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: px - 2.6, y: py - 2.6, width: 5.2, height: 5.2)),
                with: .color(regimeColor)
            )
        }
    }
}
