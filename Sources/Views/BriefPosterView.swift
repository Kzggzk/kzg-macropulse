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
    case large
    case lockCircular
    case lockRect
    case lockInline

    var id: String { rawValue }
}

@MainActor
public struct BriefPosterView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.colorScheme) private var colorScheme

    @State private var renderedPNGData: Data? = nil
    @State private var renderedPreviewImage: UIImage? = nil
    @State private var widgetPreviewMode: WidgetPreviewMode = .medium

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }

    private var posterElevationShadow: Color {
        colorScheme == .light
            ? ObsidianTheme.textPrimary.opacity(0.14)
            : ObsidianTheme.darkCarbonObsidian.opacity(0.65)
    }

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
            .onChange(of: viewModel.kzgSignatureEnabled) { _, _ in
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

    // MARK: - Morning Brief Swiss Monograph Poster Studio (3 Museum Editions + KZG Seal)

    private var posterShowcaseCard: some View {
        let theme = viewModel.posterTheme

        return VStack(spacing: 15) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center, spacing: 8) {
                    Text(l10n.posterThemeTitle)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    Button {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.kzgSignatureEnabled.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: viewModel.kzgSignatureEnabled ? "checkmark.seal.fill" : "seal")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text(l10n.posterKzgStampToggle)
                                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                .lineLimit(1)
                        }
                        .foregroundStyle(viewModel.kzgSignatureEnabled ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule(style: .continuous)
                                .fill(viewModel.kzgSignatureEnabled ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(viewModel.kzgSignatureEnabled ? ObsidianTheme.champagne : ObsidianTheme.hairline, lineWidth: 0.5)
                        )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityAddTraits(viewModel.kzgSignatureEnabled ? .isSelected : [])
                    .accessibilityHint(l10n.a11yKzgSignatureHint)
                    .accessibilityIdentifier("brief_kzg_stamp_toggle")

                    Text("1080 × 1350")
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                        .fixedSize()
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
                    theme: theme,
                    includeKzgSeal: viewModel.kzgSignatureEnabled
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
                .shadow(color: posterElevationShadow, radius: 16, y: 8)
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

    // MARK: - Interactive 6-Size Live Widget Preview Showcase (Home + Lock Screen)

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

            VStack(spacing: 7) {
                HStack(spacing: 7) {
                    widgetModeButton(title: l10n.widgetSizeSmall, mode: .small, id: "widget_preview_small")
                    widgetModeButton(title: l10n.widgetSizeMedium, mode: .medium, id: "widget_preview_medium")
                    widgetModeButton(title: l10n.widgetSizeLarge, mode: .large, id: "widget_preview_large")
                }
                HStack(spacing: 7) {
                    widgetModeButton(title: l10n.widgetSizeLockCircular, mode: .lockCircular, id: "widget_preview_lock_circular")
                    widgetModeButton(title: l10n.widgetSizeLockRect, mode: .lockRect, id: "widget_preview_lock_rect")
                    widgetModeButton(title: l10n.widgetSizeLockInline, mode: .lockInline, id: "widget_preview_lock_inline")
                }
            }

            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(ObsidianTheme.bgDeep)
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
                            isChinese: l10n.isChinese,
                            showKzgMark: viewModel.kzgSignatureEnabled
                        )
                    case .medium:
                        LiveWidgetMediumPreview(
                            snapshot: viewModel.snapshot,
                            assessment: viewModel.assessment,
                            isChinese: l10n.isChinese
                        )
                    case .large:
                        LiveWidgetLargePreview(
                            snapshot: viewModel.snapshot,
                            assessment: viewModel.assessment,
                            isChinese: l10n.isChinese,
                            showKzgMark: viewModel.kzgSignatureEnabled
                        )
                    case .lockCircular:
                        LiveWidgetLockCircularPreview(
                            assessment: viewModel.assessment,
                            isChinese: l10n.isChinese
                        )
                    case .lockRect:
                        LiveWidgetLockRectPreview(
                            snapshot: viewModel.snapshot,
                            assessment: viewModel.assessment,
                            isChinese: l10n.isChinese,
                            showKzgMark: viewModel.kzgSignatureEnabled
                        )
                    case .lockInline:
                        LiveWidgetLockInlinePreview(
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
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(selected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 4)
                .padding(.vertical, 7)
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
            theme: viewModel.posterTheme,
            includeKzgSeal: viewModel.kzgSignatureEnabled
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
        theme: PosterTheme = .obsidianGold,
        includeKzgSeal: Bool = true
    ) -> (image: UIImage?, pngData: Data?) {
        let content = MorningBriefPosterCanvas(
            snapshot: snapshot,
            assessment: assessment,
            nextEvent: nextEvent,
            l10n: l10n,
            theme: theme,
            includeKzgSeal: includeKzgSeal
        )
        let renderer = ImageRenderer(content: content)
        renderer.scale = 3.0
        renderer.proposedSize = ProposedViewSize(width: 360, height: 450)
        let image = renderer.uiImage
        return (image, image?.pngData())
    }
}

/// Displays the crisp 3× rendered poster image fitted smoothly to any iPhone/iPad width without clipping.
@MainActor
private struct ResponsivePosterDisplay: View {
    let previewImage: UIImage?
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let nextEvent: MacroEvent?
    let l10n: L10n
    let theme: PosterTheme
    let includeKzgSeal: Bool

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
                        theme: theme,
                        includeKzgSeal: includeKzgSeal
                    )
                    .scaleEffect(scale, anchor: .topLeading)
                }
                .aspectRatio(360.0 / 450.0, contentMode: .fit)
            }
        }
    }
}

// MARK: - Seamless Adaptive Full-Screen Poster Preview Sheet

@MainActor
private struct FullPosterPreviewSheet: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    let pngData: Data?
    let previewImage: UIImage?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private var l10n: L10n { viewModel.l10n }
    private var theme: PosterTheme { viewModel.posterTheme }

    private var sheetPosterShadow: Color {
        colorScheme == .light
            ? ObsidianTheme.textPrimary.opacity(0.16)
            : ObsidianTheme.darkCarbonObsidian.opacity(0.72)
    }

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
                        theme: theme,
                        includeKzgSeal: viewModel.kzgSignatureEnabled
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
                    .shadow(color: sheetPosterShadow, radius: 22, y: 10)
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
        }
        .preferredColorScheme(viewModel.preferredColorScheme)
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

@MainActor
public struct MorningBriefPosterCanvas: View {
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let nextEvent: MacroEvent?
    let l10n: L10n
    let theme: PosterTheme
    let includeKzgSeal: Bool

    public init(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        nextEvent: MacroEvent?,
        l10n: L10n,
        theme: PosterTheme = .obsidianGold,
        includeKzgSeal: Bool = true
    ) {
        self.snapshot = snapshot
        self.assessment = assessment
        self.nextEvent = nextEvent
        self.l10n = l10n
        self.theme = theme
        self.includeKzgSeal = includeKzgSeal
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

                // Editorial Masthead Typography + Optional KZG Monograph Seal
                HStack(alignment: .center, spacing: 6) {
                    VStack(alignment: .leading, spacing: 2.5) {
                        HStack(spacing: 6) {
                            Text("MACROPULSE")
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .tracking(2.3)
                                .foregroundStyle(theme.brandAccent)
                                .lineLimit(1)
                            if includeKzgSeal {
                                KZGMonographSeal(
                                    compact: true,
                                    isChinese: l10n.isChinese,
                                    accentColor: theme.brandAccent,
                                    inkColor: theme.primaryInk,
                                    surfaceColor: theme.cardBackground,
                                    hairlineColor: theme.strongBorder
                                )
                                .scaleEffect(0.78, anchor: .leading)
                                .frame(height: 16)
                            }
                        }
                        Text(l10n.posterMasthead)
                            .font(.system(size: 8, weight: .semibold, design: .monospaced))
                            .tracking(1.3)
                            .foregroundStyle(theme.secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    VStack(alignment: .trailing, spacing: 2.5) {
                        Text(MacroFormatting.localizedFullDate(snapshot.updatedAt, isChinese: l10n.isChinese))
                            .font(.system(size: 9.2, weight: .semibold, design: .monospaced))
                            .foregroundStyle(theme.primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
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
                        .font(.system(size: 7.0, weight: .regular))
                        .foregroundStyle(theme.mutedInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Spacer(minLength: 6)
                    Text(includeKzgSeal ? l10n.kzgMonographFooter : "MACROPULSE iOS")
                        .font(.system(size: 7.0, weight: .semibold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(theme.brandAccent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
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

// MARK: - In-App 6-Size Live Widget Preview Renderers (Adaptive Obsidian Dark & Swiss Ivory Light)

@MainActor
private struct LiveWidgetSmallPreview: View {
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let isChinese: Bool
    let showKzgMark: Bool
    @Environment(\.colorScheme) private var colorScheme

    private var regimeColor: Color { ObsidianTheme.regimeColor(assessment.regime) }

    private var widgetShadow: Color {
        colorScheme == .light
            ? ObsidianTheme.textPrimary.opacity(0.12)
            : ObsidianTheme.darkCarbonObsidian.opacity(0.6)
    }

    private func quote(_ asset: MacroAssetID) -> AssetQuote {
        snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
    }

    var body: some View {
        let tnx = quote(.us10y)
        let vix = quote(.vix)
        let spx = quote(.spx)

        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Circle()
                    .fill(regimeColor)
                    .frame(width: 5.5, height: 5.5)
                Text(showKzgMark ? "MACROPULSE · KZG" : "MACROPULSE")
                    .font(.system(size: 7.8, weight: .semibold, design: .monospaced))
                    .tracking(0.6)
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 2)
                Text(snapshot.freshness.isLiveAny ? (isChinese ? "实时" : "LIVE") : (isChinese ? "快照" : "SYNC"))
                    .font(.system(size: 7.0, weight: .semibold, design: .monospaced))
                    .foregroundStyle(snapshot.freshness.isLiveAny ? ObsidianTheme.emerald : ObsidianTheme.textMuted)
            }

            HStack(alignment: .center, spacing: 6) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isChinese ? assessment.regime.shortTagZH : assessment.regime.shortTagEN)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    Text(
                        isChinese
                            ? "流动 \(Int(assessment.liquidityScore.rounded())) · 压力 \(Int(assessment.stressScore.rounded()))"
                            : "LIQ \(Int(assessment.liquidityScore.rounded())) · STR \(Int(assessment.stressScore.rounded()))"
                    )
                    .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(regimeColor)
                    .lineLimit(1)
                }
                Spacer(minLength: 2)
                LiveMiniTrajectoryDotDial(assessment: assessment, regimeColor: regimeColor)
                    .frame(width: 26, height: 26)
            }

            Spacer(minLength: 1)

            VStack(spacing: 4) {
                previewRow(label: "US10Y", quote: tnx)
                previewRow(label: "VIX", quote: vix)
                previewRow(label: "SPX", quote: spx)
            }
        }
        .padding(12)
        .frame(width: 164, height: 164)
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
        .shadow(color: widgetShadow, radius: 12, y: 5)
    }

    private func previewRow(label: String, quote: AssetQuote) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textSecondary)
            Spacer(minLength: 2)
            Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.textPrimary)
            Text(MacroFormatting.primaryDelta(for: quote))
                .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.deltaColor(quote.change1D))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
    }
}

@MainActor
private struct LiveWidgetMediumPreview: View {
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let isChinese: Bool
    @Environment(\.colorScheme) private var colorScheme

    private var regimeColor: Color { ObsidianTheme.regimeColor(assessment.regime) }

    private var widgetShadow: Color {
        colorScheme == .light
            ? ObsidianTheme.textPrimary.opacity(0.12)
            : ObsidianTheme.darkCarbonObsidian.opacity(0.6)
    }

    private func quote(_ asset: MacroAssetID) -> AssetQuote {
        snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
    }

    var body: some View {
        let benchmarks: [MacroAssetID] = [.us10y, .dxy, .vix, .spx]
        let curveSpreadBps = (quote(.us10y).price - quote(.us3m).price) * 100.0

        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("MACROPULSE")
                    .font(.system(size: 8.8, weight: .semibold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.champagne)

                LiveMiniTrajectoryDotDial(assessment: assessment, regimeColor: regimeColor)
                    .frame(height: 52)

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
                    .font(.system(size: 8.4, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HairlineDivider(axis: .vertical)

            VStack(alignment: .leading, spacing: 5.5) {
                HStack(spacing: 4) {
                    Text("10Y-3M \(MacroFormatting.signedBps(curveSpreadBps, decimals: 0))")
                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(curveSpreadBps < 0 ? ObsidianTheme.crimson : ObsidianTheme.emerald)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(
                            (curveSpreadBps < 0 ? ObsidianTheme.crimson : ObsidianTheme.emerald).opacity(0.12),
                            in: Capsule(style: .continuous)
                        )
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Spacer(minLength: 2)
                    Text(snapshot.freshness.isLiveAny ? (isChinese ? "实时" : "LIVE") : (isChinese ? "缓存" : "CACHE"))
                        .font(.system(size: 7.2, weight: .semibold, design: .monospaced))
                        .foregroundStyle(snapshot.freshness.isLiveAny ? ObsidianTheme.emerald : ObsidianTheme.textMuted)
                }

                ForEach(benchmarks) { asset in
                    let q = quote(asset)
                    HStack(spacing: 4) {
                        Text(asset.shortTicker)
                            .font(.system(size: 8.8, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .frame(width: 34, alignment: .leading)
                        Spacer(minLength: 2)
                        Text(MacroFormatting.price(q.price, asset: asset, compact: true))
                            .font(.system(size: 9.8, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text(MacroFormatting.primaryDelta(for: q))
                            .font(.system(size: 7.8, weight: .semibold, design: .monospaced))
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
        .shadow(color: widgetShadow, radius: 12, y: 5)
    }
}

@MainActor
private struct LiveWidgetLargePreview: View {
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let isChinese: Bool
    let showKzgMark: Bool
    @Environment(\.colorScheme) private var colorScheme

    private var regimeColor: Color { ObsidianTheme.regimeColor(assessment.regime) }

    private var widgetShadow: Color {
        colorScheme == .light
            ? ObsidianTheme.textPrimary.opacity(0.12)
            : ObsidianTheme.darkCarbonObsidian.opacity(0.6)
    }

    private func quote(_ asset: MacroAssetID) -> AssetQuote {
        snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
    }

    var body: some View {
        let matrixAssets: [MacroAssetID] = [.us10y, .dxy, .vix, .gold, .ndx, .btc]
        let curveSpreadBps = (quote(.us10y).price - quote(.us3m).price) * 100.0
        let hyg = quote(.hyg)

        VStack(alignment: .leading, spacing: 10) {
            // Top Masthead + Regime Dial
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(regimeColor)
                            .frame(width: 5.5, height: 5.5)
                        Text(showKzgMark ? "MACROPULSE · KZG DESK" : "MACROPULSE")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .tracking(0.8)
                            .foregroundStyle(ObsidianTheme.champagne)
                            .lineLimit(1)
                    }
                    Text(isChinese ? assessment.regime.titleZH : assessment.regime.titleEN)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    HStack(spacing: 5) {
                        Text(assessment.regime.code)
                            .font(.system(size: 8, weight: .semibold, design: .monospaced))
                            .foregroundStyle(regimeColor)
                        if let first = assessment.trajectory.first {
                            Text("· 30D \(String(first.regime.code.prefix(2)))→\(String(assessment.regime.code.prefix(2)))")
                                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.textSecondary)
                        }
                    }
                }
                Spacer(minLength: 4)
                LiveMiniTrajectoryDotDial(assessment: assessment, regimeColor: regimeColor)
                    .frame(width: 48, height: 48)
            }

            HairlineDivider()

            // Middle 3-Column Triad + Curve/HYG Breadth Strip
            HStack(spacing: 0) {
                largeTriadCell(label: isChinese ? "流动性" : "LIQUIDITY", value: "\(Int(assessment.liquidityScore.rounded()))", tint: ObsidianTheme.textPrimary)
                HairlineDivider(axis: .vertical).frame(height: 22)
                largeTriadCell(label: isChinese ? "增长动能" : "GROWTH", value: String(format: "%+.0f", assessment.growthScore), tint: ObsidianTheme.textPrimary)
                HairlineDivider(axis: .vertical).frame(height: 22)
                largeTriadCell(label: isChinese ? "压力指数" : "STRESS", value: "\(Int(assessment.stressScore.rounded()))", tint: regimeColor)
            }

            HStack(spacing: 6) {
                HStack(spacing: 4) {
                    Text("10Y-3M")
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(MacroFormatting.signedBps(curveSpreadBps, decimals: 0))
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(curveSpreadBps < 0 ? ObsidianTheme.crimson : ObsidianTheme.emerald)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))

                HStack(spacing: 4) {
                    Text("HYG")
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Text(MacroFormatting.price(hyg.price, asset: .hyg, compact: true))
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                    Text(MacroFormatting.primaryDelta(for: hyg))
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.deltaColor(hyg.change1D))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))

                Spacer(minLength: 0)
            }

            HairlineDivider()

            // Bottom 6-Benchmark Live Matrix (2 Columns × 3 Rows)
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)],
                spacing: 6
            ) {
                ForEach(matrixAssets) { asset in
                    let q = quote(asset)
                    HStack(spacing: 4) {
                        Text(asset.shortTicker)
                            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                        Spacer(minLength: 2)
                        Text(MacroFormatting.price(q.price, asset: asset, compact: true))
                            .font(.system(size: 9.2, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Text(MacroFormatting.primaryDelta(for: q))
                            .font(.system(size: 7.8, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.deltaColor(q.change1D))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 5)
                    .background(ObsidianTheme.anodizedSlate, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }

            if let topDiv = assessment.divergences.first {
                HairlineDivider()
                HStack(spacing: 6) {
                    Circle()
                        .fill(ObsidianTheme.severityColor(topDiv.severity))
                        .frame(width: 4.5, height: 4.5)
                    Text(topDiv.code)
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.champagne)
                    Text(isChinese ? topDiv.titleZH : topDiv.titleEN)
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Text(topDiv.metricTag)
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
            }
        }
        .padding(15)
        .frame(maxWidth: 328)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(ObsidianTheme.milledGraphite)
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [regimeColor.opacity(0.09), Color.clear],
                            center: .topTrailing,
                            startRadius: 8,
                            endRadius: 210
                        )
                    )
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.5)
        )
        .shadow(color: widgetShadow, radius: 14, y: 6)
    }

    private func largeTriadCell(label: String, value: String, tint: Color) -> some View {
        VStack(alignment: .center, spacing: 2) {
            Text(label)
                .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity)
    }
}

@MainActor
private struct LiveWidgetLockCircularPreview: View {
    let assessment: RegimeAssessment
    let isChinese: Bool

    var body: some View {
        let stress = min(max(assessment.stressScore, 0.0), 100.0)
        let qCode = String(assessment.regime.code.prefix(2))
        let regimeColor = ObsidianTheme.regimeColor(assessment.regime)

        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .stroke(ObsidianTheme.hairlineStrong, lineWidth: 5.5)
                Circle()
                    .trim(from: 0, to: CGFloat(stress / 100.0))
                    .stroke(regimeColor, style: StrokeStyle(lineWidth: 5.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 1) {
                    Text(qCode)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.champagne)
                    Text("\(Int(stress.rounded()))")
                        .font(.system(size: 17, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                    Text(isChinese ? "压力" : "STR")
                        .font(.system(size: 7.2, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
            }
            .frame(width: 74, height: 74)
            .padding(8)
            .background(ObsidianTheme.milledGraphite, in: Circle())
            .overlay(Circle().strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.6))

            Text(isChinese ? "锁屏圆形 · 象限与压力环" : "LOCK CIRCULAR · REGIME & STRESS GAUGE")
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .tracking(0.5)
                .foregroundStyle(ObsidianTheme.textMuted)
        }
        .padding(.vertical, 8)
    }
}

@MainActor
private struct LiveWidgetLockRectPreview: View {
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let isChinese: Bool
    let showKzgMark: Bool

    private func quote(_ asset: MacroAssetID) -> AssetQuote {
        snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
    }

    var body: some View {
        let tnx = quote(.us10y)
        let vix = quote(.vix)
        let curveSpreadBps = (tnx.price - quote(.us3m).price) * 100.0
        let qCode = String(assessment.regime.code.prefix(2))
        let conf = Int(assessment.confidence.rounded())

        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                Text("\(qCode) \(isChinese ? assessment.regime.shortTagZH : assessment.regime.shortTagEN)")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                if showKzgMark {
                    Text("· KZG")
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                Spacer(minLength: 4)
                Text("\(conf)%")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textMuted)
            }

            Text(
                isChinese
                    ? "流动 \(Int(assessment.liquidityScore.rounded())) · 增长 \(String(format: "%+.0f", assessment.growthScore)) · 压力 \(Int(assessment.stressScore.rounded()))"
                    : "LIQ \(Int(assessment.liquidityScore.rounded())) · GRW \(String(format: "%+.0f", assessment.growthScore)) · STR \(Int(assessment.stressScore.rounded()))"
            )
            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
            .monospacedDigit()
            .foregroundStyle(ObsidianTheme.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.82)

            Text("10Y \(MacroFormatting.price(tnx.price, asset: .us10y)) · VIX \(MacroFormatting.price(vix.price, asset: .vix)) · 10Y-3M \(MacroFormatting.signedBps(curveSpreadBps, decimals: 0))")
                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: 278, alignment: .leading)
        .background(ObsidianTheme.milledGraphite, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.6)
        )
        .padding(.vertical, 10)
    }
}

@MainActor
private struct LiveWidgetLockInlinePreview: View {
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let isChinese: Bool

    private func quote(_ asset: MacroAssetID) -> AssetQuote {
        snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
    }

    var body: some View {
        let tnx = quote(.us10y)
        let vix = quote(.vix)
        let qCode = String(assessment.regime.code.prefix(2))
        let shortName = isChinese ? String(assessment.regime.shortTagZH.prefix(2)) : assessment.regime.shortTagEN

        VStack(spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                Text("\(qCode) \(shortName) · 10Y \(MacroFormatting.price(tnx.price, asset: .us10y)) · VIX \(MacroFormatting.price(vix.price, asset: .vix))")
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(ObsidianTheme.milledGraphite, in: Capsule(style: .continuous))
            .overlay(Capsule(style: .continuous).strokeBorder(ObsidianTheme.hairlineStrong, lineWidth: 0.6))

            Text("09:41")
                .font(.system(size: 40, weight: .light, design: .default))
                .tracking(-1.0)
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.textMuted.opacity(0.65))
        }
        .padding(.vertical, 6)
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
            context.stroke(h, with: .color(ObsidianTheme.hairlineStrong), lineWidth: 0.5)

            var v = Path()
            v.move(to: CGPoint(x: center.x, y: center.y - ringR))
            v.addLine(to: CGPoint(x: center.x, y: center.y + ringR))
            context.stroke(v, with: .color(ObsidianTheme.hairlineStrong), lineWidth: 0.5)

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

