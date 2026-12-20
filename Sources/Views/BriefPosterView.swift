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

public struct MacroBriefPDF: Transferable, Sendable {
    public let pdfData: Data

    public init(pdfData: Data) {
        self.pdfData = pdfData
    }

    public static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .pdf) { item in
            item.pdfData
        }
    }
}

private struct BriefPosterRenderKey: Hashable, Sendable {
    let snapshotUpdatedAt: TimeInterval
    let assessmentEvaluatedAt: TimeInterval
    let posterThemeRaw: String
    let languageRaw: String
    let kzgSignatureEnabled: Bool
    let alertRulesFingerprint: Int
    let nextEventID: String?

    @MainActor
    static func make(from viewModel: MacroPulseViewModel) -> BriefPosterRenderKey {
        var hasher = Hasher()
        hasher.combine(viewModel.alertRules.count)
        for rule in viewModel.alertRules {
            hasher.combine(rule.id)
            hasher.combine(rule.metric.rawValue)
            hasher.combine(rule.direction.rawValue)
            hasher.combine(rule.threshold.bitPattern)
            hasher.combine(rule.isEnabled)
        }
        return BriefPosterRenderKey(
            snapshotUpdatedAt: viewModel.snapshot.updatedAt.timeIntervalSince1970,
            assessmentEvaluatedAt: viewModel.assessment.evaluatedAt.timeIntervalSince1970,
            posterThemeRaw: viewModel.posterTheme.rawValue,
            languageRaw: viewModel.language.rawValue,
            kzgSignatureEnabled: viewModel.kzgSignatureEnabled,
            alertRulesFingerprint: hasher.finalize(),
            nextEventID: viewModel.nextMajorEvent?.id
        )
    }
}

private struct BriefPDFShareFile: Identifiable, Sendable {
    let id = UUID()
    let url: URL
}

@MainActor
private enum BriefPDFShareCache {
    private static var lastKey: BriefPosterRenderKey?
    private static var lastData: Data?

    static func cachedOrRenderedPDF(
        key: BriefPosterRenderKey,
        viewModel: MacroPulseViewModel
    ) -> Data? {
        if lastKey == key, let data = lastData, !data.isEmpty {
            return data
        }
        let rendered = BriefPosterView.renderExecutiveMonographPDF(
            snapshot: viewModel.snapshot,
            assessment: viewModel.assessment,
            nextEvent: viewModel.nextMajorEvent,
            l10n: viewModel.l10n,
            theme: viewModel.posterTheme,
            includeKzgSeal: viewModel.kzgSignatureEnabled,
            attribution: viewModel.regimeAttribution,
            triggeredAlerts: viewModel.triggeredAlerts,
            yieldCurve: viewModel.yieldCurve,
            movers: TopMoversEngine.rank(snapshot: viewModel.snapshot, mode: .oneDay, limit: 4)
        )
        if let rendered, !rendered.isEmpty {
            lastKey = key
            lastData = rendered
        }
        return rendered
    }
}

@MainActor
private struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

@MainActor
private struct BriefPDFExportButton: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    let compact: Bool

    @State private var isExporting: Bool = false
    @State private var shareFile: BriefPDFShareFile? = nil

    private var l10n: L10n { viewModel.l10n }
    private func t(_ en: String, _ zh: String) -> String { l10n.isChinese ? zh : en }

    var body: some View {
        Button {
            guard !isExporting else { return }
            HapticsManager.shared.playSelection()
            isExporting = true
            let key = BriefPosterRenderKey.make(from: viewModel)
            Task { @MainActor in
                await Task.yield()
                defer { isExporting = false }
                guard let data = BriefPDFShareCache.cachedOrRenderedPDF(key: key, viewModel: viewModel),
                      !data.isEmpty else {
                    return
                }
                let filename = l10n.isChinese ? "MacroPulse_宏观研报_3P.pdf" : "MacroPulse_Executive_Monograph_3P.pdf"
                let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
                do {
                    try data.write(to: tempURL, options: .atomic)
                    viewModel.recordPDFExport()
                    shareFile = BriefPDFShareFile(url: tempURL)
                } catch {
                    return
                }
            }
        } label: {
            if compact {
                HStack(spacing: 7) {
                    if isExporting {
                        ProgressView()
                            .controlSize(.small)
                            .tint(ObsidianTheme.champagne)
                    } else {
                        Image(systemName: "doc.richtext.fill")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(ObsidianTheme.champagne)
                    }
                    Text(isExporting ? t("Preparing PDF...", "正在生成 PDF...") : t("Export 3-Page PDF", "导出 3页 PDF 研报"))
                        .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    Spacer(minLength: 4)
                    Text("3P · PDF")
                        .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.champagne)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(ObsidianTheme.champagne.opacity(0.11), in: Capsule(style: .continuous))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                        )
                        .fixedSize()
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(ObsidianTheme.anodizedSlate, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.65)
                )
            } else {
                HStack(spacing: 8) {
                    if isExporting {
                        ProgressView()
                            .controlSize(.small)
                            .tint(ObsidianTheme.champagne)
                    } else {
                        Image(systemName: "doc.richtext.fill")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(ObsidianTheme.champagne)
                    }
                    Text(isExporting ? t("Preparing PDF...", "正在生成 PDF...") : "\(t("Export 3-Page PDF", "导出 3页 PDF 研报")) · 3P")
                        .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }
                .frame(maxWidth: 360)
                .padding(.vertical, 12.5)
                .background(ObsidianTheme.milledGraphite, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.75)
                )
            }
        }
        .buttonStyle(NoDimPillButtonStyle())
        .disabled(isExporting)
        .accessibilityIdentifier("brief_export_pdf_button")
        .sheet(item: $shareFile) { file in
            ActivityShareSheet(items: [file.url])
                .presentationDetents([.medium, .large])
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

    @State private var cachedRenderKey: BriefPosterRenderKey? = nil
    @State private var cachedImages: [BriefPosterPage: UIImage] = [:]
    @State private var cachedPNGData: [BriefPosterPage: Data] = [:]
    @State private var widgetPreviewMode: WidgetPreviewMode = .medium

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }

    private func t(_ en: String, _ zh: String) -> String {
        l10n.isChinese ? zh : en
    }

    private var renderKey: BriefPosterRenderKey {
        BriefPosterRenderKey.make(from: viewModel)
    }

    private var activePreviewImage: UIImage? {
        guard cachedRenderKey == renderKey else { return nil }
        return cachedImages[viewModel.briefPosterPage]
    }

    private var activePNGData: Data? {
        guard cachedRenderKey == renderKey else { return nil }
        return cachedPNGData[viewModel.briefPosterPage]
    }

    fileprivate static func pageMasthead(for page: BriefPosterPage, l10n: L10n) -> String {
        switch page {
        case .executivePulse:
            return l10n.posterMasthead
        case .attributionScorecard:
            return l10n.briefScorecardHeader
        case .yieldAndMovers:
            return l10n.isChinese ? "美债曲线与跨资产异动" : "YIELD CURVE & TOP MOVERS"
        }
    }

    fileprivate static func pageShareTitle(for page: BriefPosterPage, l10n: L10n) -> String {
        "MacroPulse · \(pageMasthead(for: page, l10n: l10n))"
    }

    fileprivate static func pdfDocumentTitle(l10n: L10n) -> String {
        l10n.isChinese ? "宏观脉搏 3页机构研报" : "MacroPulse 3-Page Executive Monograph"
    }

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
            .task(id: renderKey) {
                let targetKey = renderKey
                let activePage = viewModel.briefPosterPage
                let shouldRenderImmediately = cachedRenderKey != targetKey || cachedImages[activePage] == nil
                if !shouldRenderImmediately {
                    try? await Task.sleep(for: .milliseconds(80))
                    guard !Task.isCancelled else { return }
                }
                if cachedRenderKey != targetKey {
                    cachedImages.removeAll(keepingCapacity: false)
                    cachedPNGData.removeAll(keepingCapacity: false)
                    cachedRenderKey = targetKey
                }
                ensurePageRendered(viewModel.briefPosterPage, for: targetKey)
            }
            .onChange(of: viewModel.briefPosterPage) { _, newPage in
                ensurePageRendered(newPage, for: renderKey)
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

    // MARK: - Morning Brief Swiss Monograph Poster Studio (3-Page × 3 Museum Editions + KZG Seal)

    private var posterShowcaseCard: some View {
        let theme = viewModel.posterTheme
        let activePage = viewModel.briefPosterPage
        let shareTitle = Self.pageShareTitle(for: activePage, l10n: l10n)

        return VStack(spacing: 14) {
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

                // 3-Page Executive Brief Switcher (Page 1 · Pulse / Page 2 · Scorecard / Page 3 · Yield & Movers)
                BriefPosterPagePicker(
                    selectedPage: activePage,
                    l10n: l10n,
                    pulseIdentifier: "brief_page_pulse",
                    scorecardIdentifier: "brief_page_scorecard",
                    yieldMoversIdentifier: "brief_page_yieldAndMovers",
                    containerBackground: ObsidianTheme.bgDeep
                ) { chosen in
                    guard viewModel.briefPosterPage != chosen else { return }
                    HapticsManager.shared.playSelection()
                    viewModel.briefPosterPage = chosen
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
                            .transaction {
                                $0.animation = nil
                                $0.disablesAnimations = true
                            }
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                        .transaction {
                            $0.animation = nil
                            $0.disablesAnimations = true
                        }
                        .accessibilityLabel(option.title(isChinese: l10n.isChinese))
                        .accessibilityHint(l10n.a11yPosterThemeHint)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .accessibilityIdentifier("poster_theme_\(option.rawValue)")
                    }
                }
            }

            Button {
                viewModel.openBriefPosterPreview()
            } label: {
                ResponsivePosterDisplay(
                    previewImage: activePreviewImage,
                    snapshot: viewModel.snapshot,
                    assessment: viewModel.assessment,
                    attribution: viewModel.regimeAttribution,
                    yieldCurve: viewModel.yieldCurve,
                    nextEvent: viewModel.nextMajorEvent,
                    triggeredAlerts: viewModel.triggeredAlerts,
                    l10n: l10n,
                    theme: theme,
                    includeKzgSeal: viewModel.kzgSignatureEnabled,
                    page: activePage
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
                    viewModel.openBriefPosterPreview()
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

                if let pngData = activePNGData, let previewImg = activePreviewImage {
                    ShareLink(
                        item: MacroBriefPNG(pngData: pngData),
                        preview: SharePreview(
                            shareTitle,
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

            BriefPDFExportButton(viewModel: viewModel, compact: true)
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
    private func ensurePageRendered(_ page: BriefPosterPage, for key: BriefPosterRenderKey) {
        guard cachedRenderKey == key else { return }
        guard cachedImages[page] == nil else { return }

        let rendered: (image: UIImage?, pngData: Data?) = autoreleasepool {
            let image = renderSinglePageImage(page)
            let png = image?.pngData()
            return (image, png)
        }
        guard cachedRenderKey == key else { return }
        if let image = rendered.image {
            cachedImages[page] = image
        }
        if let png = rendered.pngData {
            cachedPNGData[page] = png
        }
    }

    @MainActor
    private func renderSinglePageImage(_ page: BriefPosterPage) -> UIImage? {
        switch page {
        case .executivePulse:
            return Self.renderPage1Image(
                snapshot: viewModel.snapshot,
                assessment: viewModel.assessment,
                nextEvent: viewModel.nextMajorEvent,
                l10n: l10n,
                theme: viewModel.posterTheme,
                includeKzgSeal: viewModel.kzgSignatureEnabled
            )
        case .attributionScorecard:
            return Self.renderPage2Image(
                snapshot: viewModel.snapshot,
                assessment: viewModel.assessment,
                attribution: viewModel.regimeAttribution,
                nextEvent: viewModel.nextMajorEvent,
                triggeredAlerts: viewModel.triggeredAlerts,
                l10n: l10n,
                theme: viewModel.posterTheme,
                includeKzgSeal: viewModel.kzgSignatureEnabled
            )
        case .yieldAndMovers:
            let movers = TopMoversEngine.rank(snapshot: viewModel.snapshot, mode: .oneDay, limit: 4)
            return Self.renderPage3Image(
                snapshot: viewModel.snapshot,
                yieldCurve: viewModel.yieldCurve,
                movers: movers,
                l10n: l10n,
                theme: viewModel.posterTheme,
                includeKzgSeal: viewModel.kzgSignatureEnabled
            )
        }
    }

    /// Renders Page 1 (Executive Pulse), Page 2 (Attribution Scorecard), or Page 3 (Yield Curve & Movers)
    /// at scale 3.0 -> exact 1080×1350 px PNG.
    @MainActor
    public static func renderPoster(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        nextEvent: MacroEvent?,
        l10n: L10n,
        theme: PosterTheme = .obsidianGold,
        includeKzgSeal: Bool = true,
        page: BriefPosterPage = .executivePulse,
        attribution: RegimeAttributionReport? = nil,
        triggeredAlerts: [MacroAlertEvaluation] = [],
        yieldCurve: YieldCurveSnapshot? = nil,
        movers: TopMoversSummary? = nil
    ) -> (image: UIImage?, pngData: Data?) {
        switch page {
        case .executivePulse:
            return autoreleasepool {
                let image = renderPage1Image(
                    snapshot: snapshot,
                    assessment: assessment,
                    nextEvent: nextEvent,
                    l10n: l10n,
                    theme: theme,
                    includeKzgSeal: includeKzgSeal
                )
                return (image, image?.pngData())
            }

        case .attributionScorecard:
            let report = attribution ?? RegimeAttributionEngine.analyze(snapshot: snapshot, assessment: assessment)
            return renderScorecard(
                snapshot: snapshot,
                assessment: assessment,
                attribution: report,
                nextEvent: nextEvent,
                triggeredAlerts: triggeredAlerts,
                l10n: l10n,
                theme: theme,
                includeKzgSeal: includeKzgSeal
            )

        case .yieldAndMovers:
            let curve = yieldCurve ?? YieldCurveEngine.analyze(snapshot: snapshot)
            let summary = movers ?? TopMoversEngine.rank(snapshot: snapshot, mode: .oneDay, limit: 4)
            return renderYieldAndMovers(
                snapshot: snapshot,
                yieldCurve: curve,
                movers: summary,
                l10n: l10n,
                theme: theme,
                includeKzgSeal: includeKzgSeal
            )
        }
    }

    /// Renders Page 2 (Regime Attribution & Risk Scorecard) at scale 3.0 -> exact 1080×1350 px PNG.
    @MainActor
    public static func renderScorecard(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        attribution: RegimeAttributionReport,
        nextEvent: MacroEvent?,
        triggeredAlerts: [MacroAlertEvaluation],
        l10n: L10n,
        theme: PosterTheme = .obsidianGold,
        includeKzgSeal: Bool = true
    ) -> (image: UIImage?, pngData: Data?) {
        autoreleasepool {
            let image = renderPage2Image(
                snapshot: snapshot,
                assessment: assessment,
                attribution: attribution,
                nextEvent: nextEvent,
                triggeredAlerts: triggeredAlerts,
                l10n: l10n,
                theme: theme,
                includeKzgSeal: includeKzgSeal
            )
            return (image, image?.pngData())
        }
    }

    /// Renders Page 3 (Yield Curve & Top Movers) at scale 3.0 -> exact 1080×1350 px PNG.
    @MainActor
    public static func renderYieldAndMovers(
        snapshot: MarketSnapshot,
        yieldCurve: YieldCurveSnapshot,
        movers: TopMoversSummary,
        l10n: L10n,
        theme: PosterTheme = .obsidianGold,
        includeKzgSeal: Bool = true
    ) -> (image: UIImage?, pngData: Data?) {
        autoreleasepool {
            let image = renderPage3Image(
                snapshot: snapshot,
                yieldCurve: yieldCurve,
                movers: movers,
                l10n: l10n,
                theme: theme,
                includeKzgSeal: includeKzgSeal
            )
            return (image, image?.pngData())
        }
    }

    /// Renders a crisp 3-page institutional PDF monograph (Page 1: Executive Pulse, Page 2: Attribution Scorecard, Page 3: Yield Curve & Top Movers).
    /// Renders all SwiftUI canvases sequentially OUTSIDE `UIGraphicsPDFRenderer.pdfData` at 2× retina into compact JPEG buffers
    /// inside isolated `autoreleasepool` scopes so `ImageRenderer` never nests inside an active `CGPDFContext` and peak RAM stays tiny.
    @MainActor
    public static func renderExecutiveMonographPDF(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        nextEvent: MacroEvent? = nil,
        l10n: L10n,
        theme: PosterTheme = .obsidianGold,
        includeKzgSeal: Bool = true,
        attribution: RegimeAttributionReport? = nil,
        triggeredAlerts: [MacroAlertEvaluation] = [],
        yieldCurve: YieldCurveSnapshot? = nil,
        movers: TopMoversSummary? = nil
    ) -> Data? {
        let pdfScale: CGFloat = 2.0
        let report = attribution ?? RegimeAttributionEngine.analyze(snapshot: snapshot, assessment: assessment)
        let curve = yieldCurve ?? YieldCurveEngine.analyze(snapshot: snapshot)
        let summary = movers ?? TopMoversEngine.rank(snapshot: snapshot, mode: .oneDay, limit: 4)

        var encodedPages: [Data] = []
        encodedPages.reserveCapacity(3)

        autoreleasepool {
            if let page1Image = renderPage1Image(
                snapshot: snapshot,
                assessment: assessment,
                nextEvent: nextEvent,
                l10n: l10n,
                theme: theme,
                includeKzgSeal: includeKzgSeal,
                scale: pdfScale
            ),
               let compressed = page1Image.jpegData(compressionQuality: 0.92) {
                encodedPages.append(compressed)
            }
        }
        autoreleasepool {
            if let page2Image = renderPage2Image(
                snapshot: snapshot,
                assessment: assessment,
                attribution: report,
                nextEvent: nextEvent,
                triggeredAlerts: triggeredAlerts,
                l10n: l10n,
                theme: theme,
                includeKzgSeal: includeKzgSeal,
                scale: pdfScale
            ),
               let compressed = page2Image.jpegData(compressionQuality: 0.92) {
                encodedPages.append(compressed)
            }
        }
        autoreleasepool {
            if let page3Image = renderPage3Image(
                snapshot: snapshot,
                yieldCurve: curve,
                movers: summary,
                l10n: l10n,
                theme: theme,
                includeKzgSeal: includeKzgSeal,
                scale: pdfScale
            ),
               let compressed = page3Image.jpegData(compressionQuality: 0.92) {
                encodedPages.append(compressed)
            }
        }

        guard encodedPages.count == 3 else { return nil }

        let pageBounds = CGRect(x: 0, y: 0, width: 360, height: 450)
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: pdfDocumentTitle(l10n: l10n),
            kCGPDFContextCreator as String: "MacroPulse"
        ]
        var renderedPageCount = 0
        let data = autoreleasepool {
            let renderer = UIGraphicsPDFRenderer(bounds: pageBounds, format: format)
            return renderer.pdfData { context in
                for pageData in encodedPages {
                    autoreleasepool {
                        if let pageImage = UIImage(data: pageData) {
                            context.beginPage()
                            pageImage.draw(in: pageBounds)
                            renderedPageCount += 1
                        }
                    }
                }
            }
        }
        return (renderedPageCount == 3 && !data.isEmpty) ? data : nil
    }

    @MainActor
    fileprivate static func renderPage1Image(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        nextEvent: MacroEvent?,
        l10n: L10n,
        theme: PosterTheme,
        includeKzgSeal: Bool,
        scale: CGFloat = 3.0
    ) -> UIImage? {
        autoreleasepool {
            let content = MorningBriefPosterCanvas(
                snapshot: snapshot,
                assessment: assessment,
                nextEvent: nextEvent,
                l10n: l10n,
                theme: theme,
                includeKzgSeal: includeKzgSeal
            )
            let renderer = ImageRenderer(content: content)
            renderer.scale = scale
            renderer.proposedSize = ProposedViewSize(width: 360, height: 450)
            return renderer.uiImage
        }
    }

    @MainActor
    fileprivate static func renderPage2Image(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        attribution: RegimeAttributionReport,
        nextEvent: MacroEvent?,
        triggeredAlerts: [MacroAlertEvaluation],
        l10n: L10n,
        theme: PosterTheme,
        includeKzgSeal: Bool,
        scale: CGFloat = 3.0
    ) -> UIImage? {
        autoreleasepool {
            let content = MacroBriefScorecardCanvas(
                snapshot: snapshot,
                assessment: assessment,
                attribution: attribution,
                nextEvent: nextEvent,
                triggeredAlerts: triggeredAlerts,
                l10n: l10n,
                theme: theme,
                includeKzgSeal: includeKzgSeal
            )
            let renderer = ImageRenderer(content: content)
            renderer.scale = scale
            renderer.proposedSize = ProposedViewSize(width: 360, height: 450)
            return renderer.uiImage
        }
    }

    @MainActor
    fileprivate static func renderPage3Image(
        snapshot: MarketSnapshot,
        yieldCurve: YieldCurveSnapshot,
        movers: TopMoversSummary,
        l10n: L10n,
        theme: PosterTheme,
        includeKzgSeal: Bool,
        scale: CGFloat = 3.0
    ) -> UIImage? {
        autoreleasepool {
            let content = MacroBriefYieldMoversCanvas(
                snapshot: snapshot,
                yieldCurve: yieldCurve,
                movers: movers,
                l10n: l10n,
                theme: theme,
                includeKzgSeal: includeKzgSeal
            )
            let renderer = ImageRenderer(content: content)
            renderer.scale = scale
            renderer.proposedSize = ProposedViewSize(width: 360, height: 450)
            return renderer.uiImage
        }
    }
}

/// Sleek 3-pill horological page switcher shared between BriefPosterView and FullPosterPreviewSheet.
@MainActor
private struct BriefPosterPagePicker: View {
    let selectedPage: BriefPosterPage
    let l10n: L10n
    let pulseIdentifier: String
    let scorecardIdentifier: String
    let yieldMoversIdentifier: String
    let containerBackground: Color
    let onSelect: (BriefPosterPage) -> Void

    private func t(_ en: String, _ zh: String) -> String {
        l10n.isChinese ? zh : en
    }

    var body: some View {
        HStack(spacing: 4) {
            ForEach(BriefPosterPage.allCases) { page in
                let isSelected = page == selectedPage

                Button {
                    onSelect(page)
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: iconName(for: page))
                            .font(.system(size: 8.8, weight: .semibold))
                        Text(pillLabel(for: page))
                            .font(.system(size: 9.2, weight: .semibold, design: .monospaced))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 7.5)
                    .background(
                        RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                            .fill(isSelected ? ObsidianTheme.champagne : Color.clear)
                    )
                    .transaction {
                        $0.animation = nil
                        $0.disablesAnimations = true
                    }
                }
                .buttonStyle(NoDimPillButtonStyle())
                .transaction {
                    $0.animation = nil
                    $0.disablesAnimations = true
                }
                .accessibilityLabel(accessibilityTitle(for: page))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier(identifier(for: page))
            }
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(containerBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                )
        )
    }

    private func iconName(for page: BriefPosterPage) -> String {
        switch page {
        case .executivePulse:
            return "doc.richtext"
        case .attributionScorecard:
            return "chart.bar.doc.horizontal"
        case .yieldAndMovers:
            return "chart.xyaxis.line"
        }
    }

    private func identifier(for page: BriefPosterPage) -> String {
        switch page {
        case .executivePulse:
            return pulseIdentifier
        case .attributionScorecard:
            return scorecardIdentifier
        case .yieldAndMovers:
            return yieldMoversIdentifier
        }
    }

    private func pillLabel(for page: BriefPosterPage) -> String {
        switch page {
        case .executivePulse:
            return t("01 · Pulse", "01 宏观总览")
        case .attributionScorecard:
            return t("02 · Score", "02 归因预警")
        case .yieldAndMovers:
            return t("03 · Curve", "03 曲线异动")
        }
    }

    private func accessibilityTitle(for page: BriefPosterPage) -> String {
        switch page {
        case .executivePulse:
            return l10n.briefPagePulseTitle
        case .attributionScorecard:
            return l10n.briefPageScorecardTitle
        case .yieldAndMovers:
            return t("Page 3 · Yield & Movers", "第3页 · 曲线与异动")
        }
    }
}

/// Displays the crisp 3× rendered poster image fitted smoothly to any iPhone/iPad width without clipping.
@MainActor
private struct ResponsivePosterDisplay: View {
    let previewImage: UIImage?
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let attribution: RegimeAttributionReport
    let yieldCurve: YieldCurveSnapshot
    let nextEvent: MacroEvent?
    let triggeredAlerts: [MacroAlertEvaluation]
    let l10n: L10n
    let theme: PosterTheme
    let includeKzgSeal: Bool
    let page: BriefPosterPage

    var body: some View {
        Group {
            if let previewImage {
                Image(uiImage: previewImage)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(360.0 / 450.0, contentMode: .fit)
            } else {
                GeometryReader { geo in
                    let rawScale = geo.size.width.isFinite ? (geo.size.width / 360.0) : 1.0
                    let scale = max(0.05, min(1.0, rawScale))
                    Group {
                        switch page {
                        case .executivePulse:
                            MorningBriefPosterCanvas(
                                snapshot: snapshot,
                                assessment: assessment,
                                nextEvent: nextEvent,
                                l10n: l10n,
                                theme: theme,
                                includeKzgSeal: includeKzgSeal
                            )
                        case .attributionScorecard:
                            MacroBriefScorecardCanvas(
                                snapshot: snapshot,
                                assessment: assessment,
                                attribution: attribution,
                                nextEvent: nextEvent,
                                triggeredAlerts: triggeredAlerts,
                                l10n: l10n,
                                theme: theme,
                                includeKzgSeal: includeKzgSeal
                            )
                        case .yieldAndMovers:
                            MacroBriefYieldMoversCanvas(
                                snapshot: snapshot,
                                yieldCurve: yieldCurve,
                                movers: TopMoversEngine.rank(snapshot: snapshot, mode: .oneDay, limit: 4),
                                l10n: l10n,
                                theme: theme,
                                includeKzgSeal: includeKzgSeal
                            )
                        }
                    }
                    .scaleEffect(scale, anchor: .topLeading)
                }
                .aspectRatio(360.0 / 450.0, contentMode: .fit)
            }
        }
    }
}

// MARK: - Seamless Adaptive Full-Screen Poster Preview Sheet

@MainActor
struct FullPosterPreviewSheet: View {
    @ObservedObject var viewModel: MacroPulseViewModel

    @State private var cachedRenderKey: BriefPosterRenderKey? = nil
    @State private var cachedImages: [BriefPosterPage: UIImage] = [:]
    @State private var cachedPNGData: [BriefPosterPage: Data] = [:]

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }
    private var theme: PosterTheme { viewModel.posterTheme }
    private var activePage: BriefPosterPage { viewModel.briefPosterPage }

    private var renderKey: BriefPosterRenderKey {
        BriefPosterRenderKey.make(from: viewModel)
    }

    private var previewImage: UIImage? {
        guard cachedRenderKey == renderKey else { return nil }
        return cachedImages[activePage]
    }

    private var pngData: Data? {
        guard cachedRenderKey == renderKey else { return nil }
        return cachedPNGData[activePage]
    }

    private func t(_ en: String, _ zh: String) -> String {
        l10n.isChinese ? zh : en
    }

    private var sheetPosterShadow: Color {
        colorScheme == .light
            ? ObsidianTheme.textPrimary.opacity(0.16)
            : ObsidianTheme.darkCarbonObsidian.opacity(0.72)
    }

    @MainActor
    private func ensureSheetPageRendered(_ page: BriefPosterPage, for key: BriefPosterRenderKey) {
        guard cachedRenderKey == key, cachedImages[page] == nil else { return }
        let rendered: (image: UIImage?, pngData: Data?) = autoreleasepool {
            let image: UIImage?
            switch page {
            case .executivePulse:
                image = BriefPosterView.renderPage1Image(
                    snapshot: viewModel.snapshot,
                    assessment: viewModel.assessment,
                    nextEvent: viewModel.nextMajorEvent,
                    l10n: l10n,
                    theme: viewModel.posterTheme,
                    includeKzgSeal: viewModel.kzgSignatureEnabled
                )
            case .attributionScorecard:
                image = BriefPosterView.renderPage2Image(
                    snapshot: viewModel.snapshot,
                    assessment: viewModel.assessment,
                    attribution: viewModel.regimeAttribution,
                    nextEvent: viewModel.nextMajorEvent,
                    triggeredAlerts: viewModel.triggeredAlerts,
                    l10n: l10n,
                    theme: viewModel.posterTheme,
                    includeKzgSeal: viewModel.kzgSignatureEnabled
                )
            case .yieldAndMovers:
                let movers = TopMoversEngine.rank(snapshot: viewModel.snapshot, mode: .oneDay, limit: 4)
                image = BriefPosterView.renderPage3Image(
                    snapshot: viewModel.snapshot,
                    yieldCurve: viewModel.yieldCurve,
                    movers: movers,
                    l10n: l10n,
                    theme: viewModel.posterTheme,
                    includeKzgSeal: viewModel.kzgSignatureEnabled
                )
            }
            return (image, image?.pngData())
        }
        guard cachedRenderKey == key else { return }
        if let image = rendered.image {
            cachedImages[page] = image
        }
        if let png = rendered.pngData {
            cachedPNGData[page] = png
        }
    }

    var body: some View {
        let mastheadLabel = BriefPosterView.pageMasthead(for: activePage, l10n: l10n)
        let shareTitle = BriefPosterView.pageShareTitle(for: activePage, l10n: l10n)

        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(mastheadLabel)
                            .font(.system(size: 11.2, weight: .semibold, design: .monospaced))
                            .tracking(1.0)
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.74)
                        Spacer(minLength: 6)
                        Text("1080 × 1350 · 3× PNG")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.champagne)
                            .lineLimit(1)
                            .fixedSize()
                    }
                    .frame(maxWidth: 360)

                    // In-Sheet 3-Page Switcher (Page 1 · Pulse / Page 2 · Scorecard / Page 3 · Yield & Movers)
                    BriefPosterPagePicker(
                        selectedPage: activePage,
                        l10n: l10n,
                        pulseIdentifier: "sheet_brief_page_pulse",
                        scorecardIdentifier: "sheet_brief_page_scorecard",
                        yieldMoversIdentifier: "sheet_brief_page_yieldAndMovers",
                        containerBackground: ObsidianTheme.milledGraphite
                    ) { chosen in
                        guard viewModel.briefPosterPage != chosen else { return }
                        HapticsManager.shared.playSelection()
                        viewModel.briefPosterPage = chosen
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
                                .transaction {
                                    $0.animation = nil
                                    $0.disablesAnimations = true
                                }
                            }
                            .buttonStyle(NoDimPillButtonStyle())
                            .transaction {
                                $0.animation = nil
                                $0.disablesAnimations = true
                            }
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
                        attribution: viewModel.regimeAttribution,
                        yieldCurve: viewModel.yieldCurve,
                        nextEvent: viewModel.nextMajorEvent,
                        triggeredAlerts: viewModel.triggeredAlerts,
                        l10n: l10n,
                        theme: theme,
                        includeKzgSeal: viewModel.kzgSignatureEnabled,
                        page: activePage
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

                    VStack(spacing: 10) {
                        if let pngData, let previewImage {
                            ShareLink(
                                item: MacroBriefPNG(pngData: pngData),
                                preview: SharePreview(
                                    shareTitle,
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

                        BriefPDFExportButton(viewModel: viewModel, compact: false)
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
            .task(id: renderKey) {
                let targetKey = renderKey
                if cachedRenderKey != targetKey {
                    cachedImages.removeAll(keepingCapacity: false)
                    cachedPNGData.removeAll(keepingCapacity: false)
                    cachedRenderKey = targetKey
                }
                ensureSheetPageRendered(viewModel.briefPosterPage, for: targetKey)
            }
            .onChange(of: viewModel.briefPosterPage) { _, newPage in
                ensureSheetPageRendered(newPage, for: renderKey)
            }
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
                        HStack(spacing: 4) {
                            Text(l10n.freshnessLabel(snapshot.freshness))
                                .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                                .tracking(0.8)
                                .foregroundStyle(snapshot.freshness.isLiveAny ? theme.positiveInk : theme.mutedInk)
                                .lineLimit(1)
                            Text("01 / 03")
                                .font(.system(size: 6.8, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(theme.brandAccent)
                                .padding(.horizontal, 4.5)
                                .padding(.vertical, 1.2)
                                .background(
                                    theme.brandAccent.opacity(theme.isLightPaper ? 0.12 : 0.16),
                                    in: Capsule(style: .continuous)
                                )
                                .fixedSize()
                        }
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
                                value: "\(MacroFormatting.safeInt(assessment.liquidityScore, min: 0, max: 100))",
                                color: theme.primaryInk
                            )
                            Rectangle()
                                .fill(theme.hairline)
                                .frame(width: 0.5, height: 9)
                            posterTriadReadout(
                                label: l10n.isChinese ? "增长" : "GRW",
                                value: assessment.growthScore.isFinite ? String(format: "%+.0f", assessment.growthScore) : "--",
                                color: theme.primaryInk
                            )
                            Rectangle()
                                .fill(theme.hairline)
                                .frame(width: 0.5, height: 9)
                            posterTriadReadout(
                                label: l10n.isChinese ? "压力" : "STR",
                                value: "\(MacroFormatting.safeInt(assessment.stressScore, min: 0, max: 100))",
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
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(l10n.posterCoreBenchmarks)
                        .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                        .tracking(1.3)
                        .foregroundStyle(theme.mutedInk)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text("\(snapshot.totalCount) \(l10n.benchmarksLabel)")
                        .font(.system(size: 7.0, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(theme.brandAccent)
                        .lineLimit(1)
                        .fixedSize()
                }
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
                let rawX = stop.coordinate.x.isFinite ? stop.coordinate.x : 0.0
                let rawY = stop.coordinate.y.isFinite ? stop.coordinate.y : 0.0
                let nx = min(max(0.5 + rawX * 0.34, 0.16), 0.84)
                let ny = min(max(0.5 - rawY * 0.34, 0.16), 0.84)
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

            let curX = assessment.coordinate.x.isFinite ? assessment.coordinate.x : 0.0
            let curY = assessment.coordinate.y.isFinite ? assessment.coordinate.y : 0.0
            let nx = min(max(0.5 + curX * 0.34, 0.16), 0.84)
            let ny = min(max(0.5 - curY * 0.34, 0.16), 0.84)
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

// MARK: - Page 2: 360×450 pt (1080×1350 px @3x) Regime Attribution & Risk Scorecard Canvas

@MainActor
public struct MacroBriefScorecardCanvas: View {
    let snapshot: MarketSnapshot
    let assessment: RegimeAssessment
    let attribution: RegimeAttributionReport
    let nextEvent: MacroEvent?
    let triggeredAlerts: [MacroAlertEvaluation]
    let l10n: L10n
    let theme: PosterTheme
    let includeKzgSeal: Bool

    public init(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        attribution: RegimeAttributionReport,
        nextEvent: MacroEvent?,
        triggeredAlerts: [MacroAlertEvaluation],
        l10n: L10n,
        theme: PosterTheme = .obsidianGold,
        includeKzgSeal: Bool = true
    ) {
        self.snapshot = snapshot
        self.assessment = assessment
        self.attribution = attribution
        self.nextEvent = nextEvent
        self.triggeredAlerts = triggeredAlerts
        self.l10n = l10n
        self.theme = theme
        self.includeKzgSeal = includeKzgSeal
    }

    private var regimeColor: Color {
        theme.regimeColor(assessment.regime)
    }

    private var topFactorDrivers: [RegimeFactorContribution] {
        let combined = (
            attribution.liquidityFactors
            + attribution.growthFactors
            + attribution.stressFactors
        )
        .filter { abs($0.pointsDelta) >= 0.1 }
        .sorted { lhs, rhs in
            if abs(abs(lhs.pointsDelta) - abs(rhs.pointsDelta)) > 1e-6 {
                return abs(lhs.pointsDelta) > abs(rhs.pointsDelta)
            }
            return lhs.id < rhs.id
        }

        var selected: [RegimeFactorContribution] = []
        var seenAssets: Set<MacroAssetID> = []
        for factor in combined {
            if !seenAssets.contains(factor.asset) {
                selected.append(factor)
                seenAssets.insert(factor.asset)
                if selected.count == 4 { break }
            }
        }
        if selected.count < 4 {
            let selectedIDs = Set(selected.map(\.id))
            for factor in combined where !selectedIDs.contains(factor.id) {
                selected.append(factor)
                if selected.count == 4 { break }
            }
        }
        return selected
    }

    private var maxDriverMagnitude: Double {
        max(topFactorDrivers.map { abs($0.pointsDelta) }.max() ?? 10.0, 1.0)
    }

    public var body: some View {
        ZStack(alignment: .top) {
            theme.canvasBackground

            // Subtle museum atmospheric corner sheen matching Page 1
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
                doubleRuleMasthead
                headerSection
                sectionHairline
                factorDriversSection
                sectionHairline
                flipTriggersSection

                if let nextEvent {
                    sectionHairline
                    catalystSection(nextEvent)
                }

                sectionHairline
                alertsWatchSection

                Spacer(minLength: 3)

                footerSection
            }
            .padding(.horizontal, 19)
            .padding(.vertical, 14)
        }
        .frame(width: 360, height: 450)
    }

    // MARK: - Scorecard Sections

    private var doubleRuleMasthead: some View {
        VStack(spacing: 2) {
            Rectangle()
                .fill(theme.brandAccent)
                .frame(height: 1.5)
            Rectangle()
                .fill(theme.brandAccent.opacity(0.45))
                .frame(height: 0.5)
        }
    }

    private var sectionHairline: some View {
        Rectangle()
            .fill(theme.hairline)
            .frame(height: 0.5)
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .center, spacing: 5) {
                Text(includeKzgSeal ? "MACROPULSE · KZG DESK" : "MACROPULSE")
                    .font(.system(size: 10.8, weight: .bold, design: .monospaced))
                    .tracking(1.5)
                    .foregroundStyle(theme.brandAccent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)

                Spacer(minLength: 4)

                Text(MacroFormatting.localizedFullDate(snapshot.updatedAt, isChinese: l10n.isChinese))
                    .font(.system(size: 8.2, weight: .semibold, design: .monospaced))
                    .foregroundStyle(theme.primaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)

                Text("02 / 03")
                    .font(.system(size: 7.0, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.brandAccent)
                    .padding(.horizontal, 4.5)
                    .padding(.vertical, 1.5)
                    .background(
                        theme.brandAccent.opacity(theme.isLightPaper ? 0.12 : 0.16),
                        in: Capsule(style: .continuous)
                    )
                    .fixedSize()
            }

            HStack(alignment: .center, spacing: 6) {
                Text(l10n.briefScorecardHeader)
                    .font(.system(size: 7.3, weight: .semibold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(theme.secondaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Spacer(minLength: 4)

                if includeKzgSeal {
                    KZGMonographSeal(
                        compact: true,
                        isChinese: l10n.isChinese,
                        accentColor: theme.brandAccent,
                        inkColor: theme.primaryInk,
                        surfaceColor: theme.cardBackground,
                        hairlineColor: theme.strongBorder
                    )
                    .scaleEffect(0.66, anchor: .trailing)
                    .frame(height: 13)
                }
            }

            HStack(alignment: .center, spacing: 6) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(regimeColor)
                        .frame(width: 4.5, height: 4.5)
                    Text("\(String(assessment.regime.code.prefix(2))) · \(l10n.regimeShortTag(assessment.regime))")
                        .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                        .foregroundStyle(regimeColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .padding(.horizontal, 6.5)
                .padding(.vertical, 2.5)
                .background(
                    regimeColor.opacity(theme.isLightPaper ? 0.12 : 0.15),
                    in: Capsule(style: .continuous)
                )

                Spacer(minLength: 4)

                HStack(spacing: 6) {
                    scorecardTriadChip(
                        label: "L",
                        value: "\(MacroFormatting.safeInt(assessment.liquidityScore, min: 0, max: 100))",
                        color: theme.primaryInk
                    )
                    Rectangle()
                        .fill(theme.hairline)
                        .frame(width: 0.5, height: 8.5)
                    scorecardTriadChip(
                        label: "G",
                        value: formattedSignedInt(assessment.growthScore, suffix: ""),
                        color: theme.primaryInk
                    )
                    Rectangle()
                        .fill(theme.hairline)
                        .frame(width: 0.5, height: 8.5)
                    scorecardTriadChip(
                        label: "S",
                        value: "\(MacroFormatting.safeInt(assessment.stressScore, min: 0, max: 100))",
                        color: regimeColor
                    )
                }
            }
        }
        .padding(.top, 7)
        .padding(.bottom, 7)
    }

    private var factorDriversSection: some View {
        let drivers = topFactorDrivers
        let maxMag = maxDriverMagnitude

        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(
                    l10n.isChinese
                        ? "核心量化因子驱动 (TOP 4 · \(snapshot.totalCount) 项)"
                        : "TOP FACTOR DRIVERS (\(snapshot.totalCount) BENCH)"
                )
                .font(.system(size: 7.1, weight: .semibold, design: .monospaced))
                .tracking(1.0)
                .foregroundStyle(theme.mutedInk)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
                Spacer(minLength: 4)
                Text(l10n.isChinese ? "分值贡献" : "PTS IMPACT")
                    .font(.system(size: 6.7, weight: .semibold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(theme.mutedInk)
                    .lineLimit(1)
                    .fixedSize()
            }

            VStack(spacing: 3.5) {
                ForEach(drivers) { factor in
                    factorDriverRow(factor: factor, maxMagnitude: maxMag)
                }
            }
        }
        .padding(.vertical, 6.5)
    }

    private func factorDriverRow(factor: RegimeFactorContribution, maxMagnitude: Double) -> some View {
        let tint = factorTint(factor)
        let dimColor = dimensionTint(factor.dimension)

        return HStack(spacing: 5) {
            Text(dimensionCode(factor.dimension))
                .font(.system(size: 6.8, weight: .bold, design: .monospaced))
                .foregroundStyle(dimColor)
                .frame(width: 22, alignment: .center)
                .padding(.vertical, 1.5)
                .background(
                    dimColor.opacity(theme.isLightPaper ? 0.11 : 0.15),
                    in: RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                )

            Text(factor.label(isChinese: l10n.isChinese))
                .font(.system(size: 8.4, weight: .medium))
                .foregroundStyle(theme.primaryInk)
                .lineLimit(1)
                .minimumScaleFactor(0.76)

            Text(factor.observedTag)
                .font(.system(size: 7.4, weight: .regular, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(theme.mutedInk)
                .lineLimit(1)
                .minimumScaleFactor(0.78)

            Spacer(minLength: 3)

            signedPointBar(
                points: factor.pointsDelta,
                maxMagnitude: maxMagnitude,
                tint: tint
            )

            Text(formattedSignedOneDecimal(factor.pointsDelta, suffix: ""))
                .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(tint)
                .frame(width: 31, alignment: .trailing)
                .lineLimit(1)
        }
        .frame(height: 15.5)
    }

    private var flipTriggersSection: some View {
        let topTriggers = Array(attribution.flipTriggers.prefix(2))

        return VStack(alignment: .leading, spacing: 4) {
            Text(l10n.briefFlipTriggersHeader)
                .font(.system(size: 7.1, weight: .semibold, design: .monospaced))
                .tracking(1.1)
                .foregroundStyle(theme.mutedInk)
                .lineLimit(1)

            VStack(alignment: .leading, spacing: 4.5) {
                ForEach(topTriggers) { trigger in
                    let targetColor = theme.regimeColor(trigger.targetRegime)
                    VStack(alignment: .leading, spacing: 1.5) {
                        HStack(spacing: 4.5) {
                            Circle()
                                .fill(targetColor)
                                .frame(width: 4.0, height: 4.0)
                            Text("\(String(trigger.targetRegime.code.prefix(2))) · \(l10n.regimeTitle(trigger.targetRegime))")
                                .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                                .foregroundStyle(targetColor)
                                .lineLimit(1)
                                .minimumScaleFactor(0.80)
                            Spacer(minLength: 4)
                            Text(flipGapSummary(trigger))
                                .font(.system(size: 7.1, weight: .semibold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(theme.mutedInk)
                                .lineLimit(1)
                                .fixedSize()
                        }

                        Text(trigger.condition(isChinese: l10n.isChinese))
                            .font(.system(size: 7.5, weight: .regular))
                            .foregroundStyle(theme.secondaryInk)
                            .lineLimit(2)
                            .minimumScaleFactor(0.80)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(.vertical, 6.5)
    }

    private func catalystSection(_ event: MacroEvent) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(l10n.posterNextEvent)
                    .font(.system(size: 7.0, weight: .semibold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(theme.brandAccent)
                    .lineLimit(1)
                    .fixedSize()
                Text("·")
                    .font(.system(size: 7.2, weight: .semibold))
                    .foregroundStyle(theme.mutedInk)
                Text(event.eyebrowTag)
                    .font(.system(size: 7.4, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.primaryInk)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(MacroFormatting.localizedDateTime(event.date, isChinese: l10n.isChinese))
                    .font(.system(size: 7.4, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.secondaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }

            Text(event.title(isChinese: l10n.isChinese))
                .font(.system(size: 8.6, weight: .semibold))
                .foregroundStyle(theme.primaryInk)
                .lineLimit(1)
                .minimumScaleFactor(0.78)

            fourFactorShockRow(event.shockProfile.shocks)
        }
        .padding(.vertical, 6)
    }

    private var alertsWatchSection: some View {
        let activeAlerts = Array(triggeredAlerts.prefix(2))

        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(l10n.briefAlertsSummaryHeader)
                    .font(.system(size: 7.1, weight: .semibold, design: .monospaced))
                    .tracking(1.1)
                    .foregroundStyle(theme.mutedInk)
                    .lineLimit(1)

                Spacer(minLength: 4)

                if !triggeredAlerts.isEmpty {
                    Text(
                        l10n.isChinese
                            ? "\(triggeredAlerts.count) 项触发"
                            : "\(triggeredAlerts.count) TRIGGERED"
                    )
                    .font(.system(size: 6.9, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.negativeInk)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1.5)
                    .background(
                        theme.negativeInk.opacity(theme.isLightPaper ? 0.11 : 0.16),
                        in: Capsule(style: .continuous)
                    )
                    .fixedSize()
                } else {
                    Text(l10n.isChinese ? "常态区间" : "ALL NORMAL")
                        .font(.system(size: 6.9, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.positiveInk)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(
                            theme.positiveInk.opacity(theme.isLightPaper ? 0.11 : 0.15),
                            in: Capsule(style: .continuous)
                        )
                        .fixedSize()
                }
            }

            if !activeAlerts.isEmpty {
                VStack(spacing: 3.5) {
                    ForEach(Array(activeAlerts.enumerated()), id: \.offset) { idx, alert in
                        let rowTint = idx == 0 ? theme.negativeInk : theme.brandAccent
                        HStack(spacing: 5) {
                            Circle()
                                .fill(rowTint)
                                .frame(width: 4.5, height: 4.5)

                            Text(alert.rule.metric.shortCode)
                                .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(rowTint)
                                .lineLimit(1)
                                .fixedSize()

                            Text(alert.rule.title(isChinese: l10n.isChinese))
                                .font(.system(size: 8.1, weight: .medium))
                                .foregroundStyle(theme.primaryInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.76)

                            Spacer(minLength: 4)

                            Text("\(alert.formattedCurrent) \(alert.rule.direction.symbol) \(alert.formattedThreshold)")
                                .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(rowTint)
                                .lineLimit(1)
                                .fixedSize()
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3.5)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(rowTint.opacity(theme.isLightPaper ? 0.08 : 0.11))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .strokeBorder(rowTint.opacity(0.24), lineWidth: 0.5)
                                )
                        )
                    }
                }
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 9.0, weight: .semibold))
                        .foregroundStyle(theme.positiveInk)
                    Text(l10n.briefNoActiveAlertsText)
                        .font(.system(size: 8.2, weight: .medium))
                        .foregroundStyle(theme.secondaryInk)
                        .lineLimit(2)
                        .minimumScaleFactor(0.80)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(theme.cardBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(theme.positiveInk.opacity(0.26), lineWidth: 0.5)
                        )
                )
            }
        }
        .padding(.top, 6)
        .padding(.bottom, 4)
    }

    private var footerSection: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(theme.brandAccent.opacity(0.42))
                .frame(height: 0.5)
                .padding(.bottom, 5.5)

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
    }

    // MARK: - Scorecard Subcomponents

    private func scorecardTriadChip(label: String, value: String, color: Color) -> some View {
        HStack(spacing: 2.5) {
            Text(label)
                .font(.system(size: 7.4, weight: .semibold, design: .monospaced))
                .foregroundStyle(theme.mutedInk)
            Text(value)
                .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(color)
        }
    }

    private func dimensionCode(_ dim: RegimeScoreDimension) -> String {
        switch dim {
        case .liquidity: return l10n.isChinese ? "流" : "LIQ"
        case .growth: return l10n.isChinese ? "增" : "GRW"
        case .stress: return l10n.isChinese ? "压" : "STR"
        }
    }

    private func dimensionTint(_ dim: RegimeScoreDimension) -> Color {
        switch dim {
        case .liquidity: return theme.brandAccent
        case .growth: return theme.positiveInk
        case .stress: return theme.negativeInk
        }
    }

    private func factorTint(_ factor: RegimeFactorContribution) -> Color {
        switch factor.dimension {
        case .stress:
            return factor.pointsDelta >= 0 ? theme.negativeInk : theme.positiveInk
        case .liquidity, .growth:
            return factor.pointsDelta >= 0 ? theme.positiveInk : theme.negativeInk
        }
    }

    private func signedPointBar(
        points: Double,
        maxMagnitude: Double,
        tint: Color
    ) -> some View {
        let safePoints = points.isFinite ? points : 0.0
        let safeMax = (maxMagnitude.isFinite && maxMagnitude > 1.0) ? maxMagnitude : 1.0
        let ratio = min(max(abs(safePoints) / safeMax, 0.08), 1.0)
        let halfWidth: CGFloat = 25.0
        let fillWidth = max(halfWidth * CGFloat(ratio), 2.5)
        let isPositive = safePoints >= 0.0

        return ZStack(alignment: .center) {
            Capsule(style: .continuous)
                .fill(theme.panelBackground)
                .frame(width: halfWidth * 2.0, height: 4.0)

            HStack(spacing: 0) {
                if isPositive {
                    Color.clear
                        .frame(width: halfWidth, height: 1.0)
                    Capsule(style: .continuous)
                        .fill(tint)
                        .frame(width: fillWidth, height: 4.0)
                    Spacer(minLength: 0)
                } else {
                    Spacer(minLength: 0)
                    Capsule(style: .continuous)
                        .fill(tint)
                        .frame(width: fillWidth, height: 4.0)
                    Color.clear
                        .frame(width: halfWidth, height: 1.0)
                }
            }
            .frame(width: halfWidth * 2.0, height: 4.0)

            Rectangle()
                .fill(theme.strongBorder)
                .frame(width: 0.6, height: 7.0)
        }
        .frame(width: halfWidth * 2.0, height: 7.0)
    }

    private func flipGapSummary(_ trigger: RegimeFlipTrigger) -> String {
        var parts: [String] = []
        if abs(trigger.liquidityGap) >= 0.5 {
            parts.append("L \(formattedSignedInt(trigger.liquidityGap, suffix: ""))")
        }
        if abs(trigger.growthGap) >= 0.5 {
            parts.append("G \(formattedSignedInt(trigger.growthGap, suffix: ""))")
        }
        if parts.isEmpty {
            return "→ \(String(trigger.targetRegime.code.prefix(2)))"
        }
        return parts.joined(separator: " · ")
    }

    private func fourFactorShockRow(_ shocks: ShockParameters) -> some View {
        HStack(spacing: 4) {
            shockBadgePill(
                label: "10Y",
                valueText: formattedSignedInt(shocks.rateShockBps, suffix: "bp"),
                value: shocks.rateShockBps
            )
            shockBadgePill(
                label: "WTI",
                valueText: formattedSignedInt(shocks.oilShockPercent, suffix: "%"),
                value: shocks.oilShockPercent
            )
            shockBadgePill(
                label: "VIX",
                valueText: formattedSignedInt(shocks.vixShockPoints, suffix: ""),
                value: shocks.vixShockPoints
            )
            shockBadgePill(
                label: "DXY",
                valueText: formattedSignedOneDecimal(shocks.dxyShockPercent, suffix: "%"),
                value: shocks.dxyShockPercent
            )
            if abs(shocks.creditShockBps) >= 0.5 {
                shockBadgePill(
                    label: "HY",
                    valueText: formattedSignedInt(shocks.creditShockBps, suffix: "bp"),
                    value: shocks.creditShockBps
                )
            }
            if abs(shocks.fxCarryShockPercent) >= 0.05 {
                shockBadgePill(
                    label: "JPY",
                    valueText: formattedSignedOneDecimal(shocks.fxCarryShockPercent, suffix: "%"),
                    value: shocks.fxCarryShockPercent
                )
            }
        }
    }

    private func shockBadgePill(label: String, valueText: String, value: Double) -> some View {
        let valueColor: Color
        if abs(value) < 0.05 {
            valueColor = theme.mutedInk
        } else if value > 0 {
            valueColor = theme.brandAccent
        } else {
            valueColor = theme.positiveInk
        }

        return HStack(spacing: 2.5) {
            Text(label)
                .font(.system(size: 6.9, weight: .semibold, design: .monospaced))
                .foregroundStyle(theme.mutedInk)
                .lineLimit(1)
            Text(valueText)
                .font(.system(size: 7.3, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 4)
        .padding(.vertical, 3)
        .background(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(theme.panelBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(theme.hairline, lineWidth: 0.5)
                )
        )
    }

    private func formattedSignedInt(_ value: Double, suffix: String) -> String {
        guard value.isFinite else { return "--" }
        let rounded = MacroFormatting.safeInt(value)
        if rounded == 0 { return "0\(suffix)" }
        return rounded > 0 ? "+\(rounded)\(suffix)" : "\(rounded)\(suffix)"
    }

    private func formattedSignedOneDecimal(_ value: Double, suffix: String) -> String {
        guard value.isFinite else { return "--" }
        let clean = abs(value) < 0.05 ? 0.0 : value
        if clean == 0.0 { return "0.0\(suffix)" }
        let sign = clean > 0 ? "+" : ""
        return "\(sign)\(String(format: "%.1f", clean))\(suffix)"
    }
}

// MARK: - Page 3: 360×450 pt (1080×1350 px @3x) Yield Curve & Top 1D Movers Canvas

@MainActor
public struct MacroBriefYieldMoversCanvas: View {
    let snapshot: MarketSnapshot
    let yieldCurve: YieldCurveSnapshot
    let movers: TopMoversSummary
    let l10n: L10n
    let theme: PosterTheme
    let includeKzgSeal: Bool

    public init(
        snapshot: MarketSnapshot,
        yieldCurve: YieldCurveSnapshot,
        movers: TopMoversSummary,
        l10n: L10n,
        theme: PosterTheme = .obsidianGold,
        includeKzgSeal: Bool = true
    ) {
        self.snapshot = snapshot
        self.yieldCurve = yieldCurve
        self.movers = movers
        self.l10n = l10n
        self.theme = theme
        self.includeKzgSeal = includeKzgSeal
    }

    private func t(_ en: String, _ zh: String) -> String {
        l10n.isChinese ? zh : en
    }

    private var cyanInk: Color {
        theme.isLightPaper ? Color(hex: 0x2F6680) : ObsidianTheme.darkCyan
    }

    private var yDomain: (lower: Double, upper: Double) {
        let values = yieldCurve.points.flatMap { [$0.currentYield, $0.prior30DYield] }.filter(\.isFinite)
        guard let minV = values.min(), let maxV = values.max(), maxV > 0.001 else {
            return (0.0, 5.0)
        }
        let span = max(maxV - minV, 0.30)
        let lower = max(0.0, minV - span * 0.24)
        let upper = maxV + span * 0.28
        return (lower, upper)
    }

    public var body: some View {
        ZStack(alignment: .top) {
            theme.canvasBackground

            // Subtle museum atmospheric corner sheen matching Pages 1 & 2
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
                doubleRuleMasthead
                headerSection
                sectionHairline
                yieldCurveSection
                sectionHairline
                topMoversSection

                Spacer(minLength: 4)

                footerSection
            }
            .padding(.horizontal, 19)
            .padding(.vertical, 14)
        }
        .frame(width: 360, height: 450)
    }

    // MARK: - Page 3 Sections

    private var doubleRuleMasthead: some View {
        VStack(spacing: 2) {
            Rectangle()
                .fill(theme.brandAccent)
                .frame(height: 1.5)
            Rectangle()
                .fill(theme.brandAccent.opacity(0.45))
                .frame(height: 0.5)
        }
    }

    private var sectionHairline: some View {
        Rectangle()
            .fill(theme.hairline)
            .frame(height: 0.5)
    }

    private var headerSection: some View {
        let shapeTint = shapeColor(yieldCurve.shape)
        let slopeShiftColor = abs(yieldCurve.spread10Y3MChange30DBps) < 0.5
            ? theme.mutedInk
            : (yieldCurve.spread10Y3MChange30DBps > 0 ? theme.brandAccent : theme.negativeInk)

        return VStack(alignment: .leading, spacing: 3.5) {
            HStack(alignment: .center, spacing: 5) {
                Text(includeKzgSeal ? "MACROPULSE · KZG DESK" : "MACROPULSE")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .tracking(1.3)
                    .foregroundStyle(theme.brandAccent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Spacer(minLength: 4)

                Text(MacroFormatting.localizedDateTime(snapshot.updatedAt, isChinese: l10n.isChinese))
                    .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.primaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text("03 / 03")
                    .font(.system(size: 6.8, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.brandAccent)
                    .padding(.horizontal, 4.5)
                    .padding(.vertical, 1.5)
                    .background(
                        theme.brandAccent.opacity(theme.isLightPaper ? 0.12 : 0.16),
                        in: Capsule(style: .continuous)
                    )
                    .fixedSize()
            }

            HStack(alignment: .center, spacing: 6) {
                Text(t("PAGE 03 / 03 · YIELD CURVE & MOVERS", "第 03 / 03 页 · 曲线与异动"))
                    .font(.system(size: 7.1, weight: .semibold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(theme.secondaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.74)

                Spacer(minLength: 4)

                if includeKzgSeal {
                    KZGMonographSeal(
                        compact: true,
                        isChinese: l10n.isChinese,
                        accentColor: theme.brandAccent,
                        inkColor: theme.primaryInk,
                        surfaceColor: theme.cardBackground,
                        hairlineColor: theme.strongBorder
                    )
                    .scaleEffect(0.66, anchor: .trailing)
                    .frame(height: 13)
                }
            }

            HStack(alignment: .center, spacing: 6) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(shapeTint)
                        .frame(width: 4.5, height: 4.5)
                    Text(yieldCurve.shape.label(isChinese: l10n.isChinese))
                        .font(.system(size: 7.9, weight: .bold, design: .monospaced))
                        .foregroundStyle(shapeTint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)
                }
                .padding(.horizontal, 6.5)
                .padding(.vertical, 2.5)
                .background(
                    shapeTint.opacity(theme.isLightPaper ? 0.12 : 0.15),
                    in: Capsule(style: .continuous)
                )

                Spacer(minLength: 4)

                HStack(spacing: 4) {
                    Text(t("30D 10Y-3M", "30日利差"))
                        .font(.system(size: 7.0, weight: .semibold, design: .monospaced))
                        .foregroundStyle(theme.mutedInk)
                        .lineLimit(1)
                    Text(compactSignedBps(yieldCurve.spread10Y3MChange30DBps))
                        .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(slopeShiftColor)
                        .lineLimit(1)
                        .fixedSize()
                }
            }
        }
        .padding(.top, 6)
        .padding(.bottom, 6)
    }

    private var yieldCurveSection: some View {
        let domain = yDomain
        let midYield = (domain.lower + domain.upper) * 0.5
        let chartHeight: CGFloat = 60
        let priorLegendInk = theme.secondaryInk.opacity(theme.isLightPaper ? 0.68 : 0.76)

        return VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .center, spacing: 6) {
                Text(t("U.S. TREASURY YIELD CURVE", "美国国债收益率曲线"))
                    .font(.system(size: 7.1, weight: .semibold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(theme.mutedInk)
                    .lineLimit(1)

                Spacer(minLength: 4)

                HStack(spacing: 8) {
                    HStack(spacing: 3.5) {
                        Capsule(style: .continuous)
                            .fill(theme.brandAccent)
                            .frame(width: 9, height: 1.8)
                        Text(t("TODAY", "今日"))
                            .font(.system(size: 6.4, weight: .semibold, design: .monospaced))
                            .foregroundStyle(theme.primaryInk)
                            .lineLimit(1)
                    }

                    HStack(spacing: 3.5) {
                        HStack(spacing: 1.5) {
                            Capsule(style: .continuous)
                                .fill(priorLegendInk)
                                .frame(width: 3.5, height: 1.3)
                            Capsule(style: .continuous)
                                .fill(priorLegendInk)
                                .frame(width: 3.5, height: 1.3)
                        }
                        Text(t("30D AGO", "30日前"))
                            .font(.system(size: 6.4, weight: .semibold, design: .monospaced))
                            .foregroundStyle(theme.secondaryInk)
                            .lineLimit(1)
                    }
                }
                .fixedSize()
            }

            VStack(spacing: 5) {
                HStack(alignment: .center, spacing: 6) {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(formatYield(domain.upper))
                        Spacer(minLength: 0)
                        Text(formatYield(midYield))
                        Spacer(minLength: 0)
                        Text(formatYield(domain.lower))
                    }
                    .font(.system(size: 6.4, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.secondaryInk)
                    .frame(width: 28, height: chartHeight)

                    yieldCurveCanvas(domain: domain)
                        .frame(height: chartHeight)
                }

                Rectangle()
                    .fill(theme.hairline)
                    .frame(height: 0.5)

                HStack(alignment: .center, spacing: 6) {
                    Text(t("TENOR", "期限"))
                        .font(.system(size: 5.9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(theme.secondaryInk)
                        .frame(width: 28, alignment: .trailing)

                    HStack(spacing: 0) {
                        ForEach(yieldCurve.points) { point in
                            VStack(spacing: 1) {
                                Text(point.label)
                                    .font(.system(size: 7.0, weight: .bold, design: .monospaced))
                                    .foregroundStyle(theme.secondaryInk)
                                Text(formatYield(point.currentYield))
                                    .font(.system(size: 8.4, weight: .bold, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundStyle(theme.primaryInk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.80)
                                Text(compactSignedBps(point.change30DBps))
                                    .font(.system(size: 6.5, weight: .semibold, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundStyle(theme.deltaColor(point.change30DBps))
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(theme.cardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(theme.hairline, lineWidth: 0.5)
                    )
            )

            // 4-Stat Spread Readout Strip
            HStack(spacing: 5) {
                spreadStatCell(
                    label: "10Y-3M",
                    value: compactSignedBps(yieldCurve.spread10Y3MBps),
                    tint: spread10Y3MColor(yieldCurve.spread10Y3MBps)
                )
                spreadStatCell(
                    label: "30Y-5Y",
                    value: compactSignedBps(yieldCurve.spread30Y5YBps),
                    tint: spreadSlopeColor(yieldCurve.spread30Y5YBps, flatThreshold: 15.0)
                )
                spreadStatCell(
                    label: "10Y-5Y",
                    value: compactSignedBps(yieldCurve.spread10Y5YBps),
                    tint: spreadSlopeColor(yieldCurve.spread10Y5YBps, flatThreshold: 10.0)
                )
                spreadStatCell(
                    label: t("BUTTERFLY", "蝶式"),
                    value: compactSignedBps(yieldCurve.butterflyBps),
                    tint: butterflyColor(yieldCurve.butterflyBps)
                )
            }
        }
        .padding(.vertical, 6.5)
    }

    /// Synchronous pure SwiftUI Canvas/Path plot for reliable ImageRenderer & PDF output.
    private func yieldCurveCanvas(domain: (lower: Double, upper: Double)) -> some View {
        let points = yieldCurve.points
        let gridInk = theme.isLightPaper
            ? Color(hex: 0x171614).opacity(0.11)
            : Color.white.opacity(0.09)
        let priorInk = theme.secondaryInk.opacity(theme.isLightPaper ? 0.68 : 0.76)
        let accentInk = theme.brandAccent
        let fillTop = theme.brandAccent.opacity(theme.isLightPaper ? 0.14 : 0.19)
        let pinCore = theme.cardBackground

        return Canvas { context, size in
            let padY: CGFloat = 6.0
            let plotHeight = max(size.height - padY * 2.0, 1.0)
            let span = max(domain.upper - domain.lower, 0.01)

            func yPosition(for value: Double) -> CGFloat {
                let safe = value.isFinite ? value : domain.lower
                let fraction = min(max((safe - domain.lower) / span, 0.0), 1.0)
                return padY + CGFloat(1.0 - fraction) * plotHeight
            }

            // Horizontal hairline gridlines
            for step in 0...2 {
                let y = padY + plotHeight * CGFloat(step) * 0.5
                var line = Path()
                line.move(to: CGPoint(x: 0, y: y))
                line.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(
                    line,
                    with: .color(gridInk),
                    style: StrokeStyle(lineWidth: 0.5, dash: step == 1 ? [2.0, 2.5] : [])
                )
            }

            guard !points.isEmpty else { return }

            var priorCoords: [CGPoint] = []
            var todayCoords: [CGPoint] = []
            priorCoords.reserveCapacity(points.count)
            todayCoords.reserveCapacity(points.count)

            for (index, point) in points.enumerated() {
                let x = (CGFloat(index) + 0.5) / CGFloat(points.count) * size.width
                priorCoords.append(CGPoint(x: x, y: yPosition(for: point.prior30DYield)))
                todayCoords.append(CGPoint(x: x, y: yPosition(for: point.currentYield)))

                // Subtle vertical tenor guide matching the 4-column readout row below
                var guide = Path()
                guide.move(to: CGPoint(x: x, y: padY))
                guide.addLine(to: CGPoint(x: x, y: padY + plotHeight))
                context.stroke(guide, with: .color(gridInk.opacity(0.65)), lineWidth: 0.45)
            }

            // Subtle shift connectors between 30D Ago and Today
            for index in 0..<points.count {
                let prior = priorCoords[index]
                let today = todayCoords[index]
                if abs(prior.y - today.y) > 2.5 {
                    var connector = Path()
                    connector.move(to: prior)
                    connector.addLine(to: today)
                    context.stroke(connector, with: .color(accentInk.opacity(0.26)), lineWidth: 0.65)
                }
            }

            // 30D Ago dashed curve
            if let firstPrior = priorCoords.first, priorCoords.count >= 2 {
                var priorPath = Path()
                priorPath.move(to: firstPrior)
                for coord in priorCoords.dropFirst() {
                    priorPath.addLine(to: coord)
                }
                context.stroke(
                    priorPath,
                    with: .color(priorInk),
                    style: StrokeStyle(lineWidth: 1.25, lineCap: .round, lineJoin: .round, dash: [3.5, 2.5])
                )
            }
            for coord in priorCoords {
                let r: CGFloat = 1.9
                context.fill(
                    Path(ellipseIn: CGRect(x: coord.x - r, y: coord.y - r, width: r * 2, height: r * 2)),
                    with: .color(priorInk)
                )
            }

            // Today gradient wash & solid curve
            if let firstToday = todayCoords.first, let lastToday = todayCoords.last, todayCoords.count >= 2 {
                var areaPath = Path()
                areaPath.move(to: firstToday)
                for coord in todayCoords.dropFirst() {
                    areaPath.addLine(to: coord)
                }
                areaPath.addLine(to: CGPoint(x: lastToday.x, y: padY + plotHeight))
                areaPath.addLine(to: CGPoint(x: firstToday.x, y: padY + plotHeight))
                areaPath.closeSubpath()
                context.fill(
                    areaPath,
                    with: .linearGradient(
                        Gradient(colors: [fillTop, Color.clear]),
                        startPoint: CGPoint(x: 0, y: padY),
                        endPoint: CGPoint(x: 0, y: padY + plotHeight)
                    )
                )

                var todayPath = Path()
                todayPath.move(to: firstToday)
                for coord in todayCoords.dropFirst() {
                    todayPath.addLine(to: coord)
                }
                context.stroke(
                    todayPath,
                    with: .color(accentInk),
                    style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)
                )
            }

            // Today tenor pins
            for coord in todayCoords {
                context.fill(
                    Path(ellipseIn: CGRect(x: coord.x - 4.4, y: coord.y - 4.4, width: 8.8, height: 8.8)),
                    with: .color(accentInk.opacity(0.22))
                )
                context.fill(
                    Path(ellipseIn: CGRect(x: coord.x - 2.5, y: coord.y - 2.5, width: 5.0, height: 5.0)),
                    with: .color(accentInk)
                )
                context.fill(
                    Path(ellipseIn: CGRect(x: coord.x - 1.0, y: coord.y - 1.0, width: 2.0, height: 2.0)),
                    with: .color(pinCore)
                )
            }
        }
    }

    private func spreadStatCell(label: String, value: String, tint: Color) -> some View {
        VStack(spacing: 1.5) {
            Text(label)
                .font(.system(size: 6.4, weight: .semibold, design: .monospaced))
                .tracking(0.4)
                .foregroundStyle(theme.secondaryInk)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(value)
                .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 4)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(theme.panelBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(theme.hairline, lineWidth: 0.5)
                )
        )
    }

    private var topMoversSection: some View {
        let gainers = Array(movers.gainers.prefix(4))
        let losers = Array(movers.losers.prefix(4))

        return VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .center, spacing: 6) {
                Text(t(
                    "TOP 1D MOVERS (\(snapshot.totalCount) BENCH)",
                    "单日领涨领跌（\(snapshot.totalCount) 项基准）"
                ))
                .font(.system(size: 7.1, weight: .semibold, design: .monospaced))
                .tracking(1.0)
                .foregroundStyle(theme.mutedInk)
                .lineLimit(1)
                .minimumScaleFactor(0.80)

                Spacer(minLength: 4)

                HStack(spacing: 3.5) {
                    Text("\(movers.advancingCount)▲")
                        .foregroundStyle(theme.positiveInk)
                    Text("·")
                        .foregroundStyle(theme.mutedInk)
                    Text("\(movers.decliningCount)▼")
                        .foregroundStyle(theme.negativeInk)
                }
                .font(.system(size: 6.9, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize()
            }

            HStack(alignment: .top, spacing: 0) {
                moverColumn(
                    title: t("TOP 4 GAINERS", "领涨 TOP 4"),
                    items: gainers,
                    isGainer: true
                )
                .padding(.trailing, 9)
                .frame(maxWidth: .infinity)

                Rectangle()
                    .fill(theme.hairline)
                    .frame(width: 0.5, height: 108)

                moverColumn(
                    title: t("TOP 4 LOSERS", "领跌 TOP 4"),
                    items: losers,
                    isGainer: false
                )
                .padding(.leading, 9)
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.top, 6.5)
        .padding(.bottom, 3)
    }

    private func moverColumn(title: String, items: [RankedMover], isGainer: Bool) -> some View {
        let accent = isGainer ? theme.positiveInk : theme.negativeInk

        return VStack(alignment: .leading, spacing: 3.5) {
            HStack(spacing: 4) {
                Circle()
                    .fill(accent)
                    .frame(width: 4, height: 4)
                Text(title)
                    .font(.system(size: 6.8, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(accent)
                    .lineLimit(1)
            }

            if items.isEmpty {
                Text(t("No movers recorded", "暂无异动标的"))
                    .font(.system(size: 7.4, weight: .regular))
                    .foregroundStyle(theme.mutedInk)
                    .padding(.vertical, 10)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { idx, mover in
                        if idx > 0 {
                            Rectangle()
                                .fill(theme.hairline)
                                .frame(height: 0.5)
                        }
                        HStack(alignment: .center, spacing: 4) {
                            Text("\(idx + 1)")
                                .font(.system(size: 6.7, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(theme.mutedInk)
                                .frame(width: 9, alignment: .leading)

                            VStack(alignment: .leading, spacing: 0.5) {
                                Text(mover.asset.shortTicker)
                                    .font(.system(size: 8.3, weight: .bold, design: .monospaced))
                                    .foregroundStyle(theme.primaryInk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.80)
                                Text(l10n.assetCompactName(mover.asset))
                                    .font(.system(size: 6.3, weight: .regular))
                                    .foregroundStyle(theme.mutedInk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.74)
                            }

                            Spacer(minLength: 2)

                            VStack(alignment: .trailing, spacing: 0.5) {
                                Text(mover.formattedMetric)
                                    .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundStyle(accent)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.76)
                                Text(MacroFormatting.price(mover.quote.price, asset: mover.asset, compact: true))
                                    .font(.system(size: 6.3, weight: .medium, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundStyle(theme.secondaryInk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                            }
                        }
                        .padding(.vertical, 2.3)
                    }
                }
            }
        }
    }

    private var footerSection: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(theme.brandAccent.opacity(0.42))
                .frame(height: 0.5)
                .padding(.bottom, 5.5)

            HStack {
                Text(t(
                    "36 Benchmarks · 8 Asset Classes · Informational Only",
                    "36 项基准 · 8 大资产类别 · 仅供信息参考"
                ))
                .font(.system(size: 6.6, weight: .regular))
                .foregroundStyle(theme.mutedInk)
                .lineLimit(1)
                .minimumScaleFactor(0.74)

                Spacer(minLength: 6)

                Text(includeKzgSeal ? "KZG · EDITION 1.07" : "MACROPULSE · EDITION 1.07")
                    .font(.system(size: 6.7, weight: .semibold, design: .monospaced))
                    .tracking(0.55)
                    .foregroundStyle(theme.brandAccent)
                    .lineLimit(1)
                    .fixedSize()
            }
        }
    }

    // MARK: - Formatting & Palette Helpers

    private func shapeColor(_ shape: YieldCurveShape) -> Color {
        switch shape {
        case .normalSteep:
            return theme.positiveInk
        case .bullSteepener:
            return cyanInk
        case .bearSteepener, .flat:
            return theme.brandAccent
        case .inverted:
            return theme.negativeInk
        }
    }

    private func spread10Y3MColor(_ bps: Double) -> Color {
        guard bps.isFinite else { return theme.secondaryInk }
        if bps < -10.0 { return theme.negativeInk }
        if bps < 20.0 { return theme.brandAccent }
        return theme.positiveInk
    }

    private func spreadSlopeColor(_ bps: Double, flatThreshold: Double) -> Color {
        guard bps.isFinite else { return theme.secondaryInk }
        if bps < 0.0 { return theme.negativeInk }
        if bps < flatThreshold { return theme.brandAccent }
        return theme.positiveInk
    }

    private func butterflyColor(_ bps: Double) -> Color {
        guard bps.isFinite else { return theme.secondaryInk }
        if abs(bps) < 5.0 { return theme.secondaryInk }
        return bps > 0 ? theme.brandAccent : cyanInk
    }

    private func formatYield(_ value: Double) -> String {
        guard value.isFinite else { return "--" }
        let clean = abs(value) < 0.0005 ? 0.0 : value
        return String(format: "%.2f%%", clean)
    }

    private func compactSignedBps(_ bps: Double) -> String {
        guard bps.isFinite else { return "--" }
        let rounded = MacroFormatting.safeInt(bps)
        if rounded == 0 { return "0bp" }
        return rounded > 0 ? "+\(rounded)bp" : "\(rounded)bp"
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
        let liqInt = MacroFormatting.safeInt(assessment.liquidityScore, min: 0, max: 100)
        let strInt = MacroFormatting.safeInt(assessment.stressScore, min: 0, max: 100)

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
                            ? "流动 \(liqInt) · 压力 \(strInt)"
                            : "LIQ \(liqInt) · STR \(strInt)"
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
        let liqInt = MacroFormatting.safeInt(assessment.liquidityScore, min: 0, max: 100)
        let grwText = assessment.growthScore.isFinite ? String(format: "%+.0f", assessment.growthScore) : "--"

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
                            ? "流动 \(liqInt) · 增长 \(grwText)"
                            : "LIQ \(liqInt) · GRW \(grwText)"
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
                        Text("· \(snapshot.totalCount)")
                            .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textMuted)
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
                largeTriadCell(label: isChinese ? "流动性" : "LIQUIDITY", value: "\(MacroFormatting.safeInt(assessment.liquidityScore, min: 0, max: 100))", tint: ObsidianTheme.textPrimary)
                HairlineDivider(axis: .vertical).frame(height: 22)
                largeTriadCell(label: isChinese ? "增长动能" : "GROWTH", value: assessment.growthScore.isFinite ? String(format: "%+.0f", assessment.growthScore) : "--", tint: ObsidianTheme.textPrimary)
                HairlineDivider(axis: .vertical).frame(height: 22)
                largeTriadCell(label: isChinese ? "压力指数" : "STRESS", value: "\(MacroFormatting.safeInt(assessment.stressScore, min: 0, max: 100))", tint: regimeColor)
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

                Spacer(minLength: 2)

                if !assessment.breadthMetrics.isEmpty {
                    Text(isChinese ? "\(assessment.breadthMetrics.count)项广度" : "\(assessment.breadthMetrics.count) GAUGES")
                        .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                        .fixedSize()
                }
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
        let rawStress = assessment.stressScore.isFinite ? assessment.stressScore : 0.0
        let stress = min(max(rawStress, 0.0), 100.0)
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
                    Text("\(MacroFormatting.safeInt(stress, min: 0, max: 100))")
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
        let conf = MacroFormatting.safeInt(assessment.confidence, min: 0, max: 100)
        let liqInt = MacroFormatting.safeInt(assessment.liquidityScore, min: 0, max: 100)
        let grwText = assessment.growthScore.isFinite ? String(format: "%+.0f", assessment.growthScore) : "--"
        let strInt = MacroFormatting.safeInt(assessment.stressScore, min: 0, max: 100)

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
                    ? "流动 \(liqInt) · 增长 \(grwText) · 压力 \(strInt)"
                    : "LIQ \(liqInt) · GRW \(grwText) · STR \(strInt)"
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
            guard size.width.isFinite, size.height.isFinite, size.width > 4, size.height > 4 else { return }
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)
            guard rect.width > 2, rect.height > 2 else { return }
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let ringR = min(rect.width, rect.height) * 0.46
            guard ringR.isFinite, ringR > 0.5 else { return }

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

            let pts: [CGPoint] = assessment.trajectory.compactMap { stop in
                guard stop.coordinate.x.isFinite, stop.coordinate.y.isFinite else { return nil }
                let cx = min(max(stop.coordinate.x, -1.0), 1.0)
                let cy = min(max(stop.coordinate.y, -1.0), 1.0)
                return CGPoint(
                    x: center.x + CGFloat(cx) * (rect.width * 0.36),
                    y: center.y - CGFloat(cy) * (rect.height * 0.36)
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

            let safeX = assessment.coordinate.x.isFinite ? min(max(assessment.coordinate.x, -1.0), 1.0) : 0.0
            let safeY = assessment.coordinate.y.isFinite ? min(max(assessment.coordinate.y, -1.0), 1.0) : 0.0
            let px = center.x + CGFloat(safeX) * (rect.width * 0.36)
            let py = center.y - CGFloat(safeY) * (rect.height * 0.36)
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

