import SwiftUI

/// Full-height swipeable 5-card luxury editorial morning briefing story deck.
@MainActor
public struct MorningRitualSheet: View {
    private let slides: [RitualSlide]
    private let alreadyCheckedInToday: Bool
    private let streak: Int
    private let isChinese: Bool
    private let onCompleteCheckIn: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var currentIndex: Int = 0
    @State private var didCheckInLocally: Bool = false

    public init(
        slides: [RitualSlide],
        alreadyCheckedInToday: Bool,
        streak: Int,
        isChinese: Bool,
        onCompleteCheckIn: @escaping () -> Void
    ) {
        self.slides = slides
        self.alreadyCheckedInToday = alreadyCheckedInToday
        self.streak = streak
        self.isChinese = isChinese
        self.onCompleteCheckIn = onCompleteCheckIn
    }

    private func t(_ en: String, _ zh: String) -> String {
        isChinese ? zh : en
    }

    private var isLight: Bool {
        colorScheme == .light
    }

    private var isCheckedIn: Bool {
        alreadyCheckedInToday || didCheckInLocally
    }

    private var displayedStreak: Int {
        if didCheckInLocally && !alreadyCheckedInToday {
            return max(streak + 1, 1)
        }
        return streak
    }

    private var segmentCount: Int {
        max(slides.count, 5)
    }

    private var lastSlideIndex: Int {
        max(slides.count - 1, 0)
    }

    private var activeAccent: Color {
        guard currentIndex >= 0 && currentIndex < slides.count else {
            return ObsidianTheme.champagne
        }
        return accentColor(for: slides[currentIndex].accentTag)
    }

    private var deckMaxWidth: CGFloat {
        horizontalSizeClass == .regular ? 620 : .infinity
    }

    public var body: some View {
        ZStack {
            ObsidianTheme.bgDeep.ignoresSafeArea()

            // Quiet overhead ambient illumination tinted by the active slide
            RadialGradient(
                colors: [
                    activeAccent.opacity(isLight ? 0.10 : 0.14),
                    Color.clear
                ],
                center: .top,
                startRadius: 10,
                endRadius: 420
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.35), value: currentIndex)

            VStack(spacing: 0) {
                topStoryChrome
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                    .padding(.bottom, 10)
                    .frame(maxWidth: deckMaxWidth)
                    .frame(maxWidth: .infinity)

                if slides.isEmpty {
                    emptyDeckCard
                        .padding(.horizontal, 20)
                        .frame(maxWidth: deckMaxWidth)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    TabView(selection: $currentIndex) {
                        ForEach(Array(slides.enumerated()), id: \.element.id) { idx, slide in
                            slidePageView(slide: slide, index: idx)
                                .tag(idx)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                bottomNavigationBar
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 22)
                    .frame(maxWidth: deckMaxWidth)
                    .frame(maxWidth: .infinity)
            }
        }
        .presentationBackground(ObsidianTheme.bgDeep)
        .onChange(of: currentIndex) { _, _ in
            HapticsManager.shared.playSelection()
        }
    }

    // MARK: - Top Story Progress Chrome

    private var topStoryChrome: some View {
        VStack(spacing: 12) {
            HStack(spacing: 5) {
                ForEach(0..<segmentCount, id: \.self) { idx in
                    let isFilled = idx <= currentIndex
                    let isCurrent = idx == currentIndex
                    Button {
                        guard idx < slides.count else { return }
                        withAnimation(ObsidianMotion.horologySnap) {
                            currentIndex = idx
                        }
                    } label: {
                        Capsule(style: .continuous)
                            .fill(
                                isCurrent
                                    ? activeAccent
                                    : (isFilled ? ObsidianTheme.champagne.opacity(0.65) : ObsidianTheme.hairlineStrong)
                            )
                            .frame(height: 2.5)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(t("Slide \(idx + 1) of \(segmentCount)", "第 \(idx + 1) / \(segmentCount) 页"))
                }
            }

            HStack(spacing: 10) {
                Text(t("MORNING RITUAL", "晨间仪式"))
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(1.1)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)

                Text(String(format: "%02d / %02d", min(currentIndex + 1, segmentCount), segmentCount))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .contentTransition(.numericText())

                Spacer(minLength: 4)

                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(displayedStreak > 0 ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
                    Text(t("\(displayedStreak)d", "\(displayedStreak)天"))
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .contentTransition(.numericText())
                }
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 8.5)
                .padding(.vertical, 4.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.anodizedSlate)
                )

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .frame(width: 28, height: 28)
                        .background(
                            Circle()
                                .fill(ObsidianTheme.anodizedSlate)
                        )
                        .overlay(
                            Circle()
                                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.6)
                        )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityLabel(t("Close", "关闭"))
                .accessibilityIdentifier("ritual_sheet_close")
            }
        }
    }

    // MARK: - Story Slide Page

    private func slidePageView(slide: RitualSlide, index: Int) -> some View {
        let accent = accentColor(for: slide.accentTag)
        let isFinalSlide = index == lastSlideIndex
        let eyebrow = t(slide.eyebrowEN, slide.eyebrowZH)
        let headline = t(slide.headlineEN, slide.headlineZH)
        let metricCaption = t(slide.metricCaptionEN, slide.metricCaptionZH)
        let bodyCopy = t(slide.bodyEN, slide.bodyZH)
        let heroSize: CGFloat = horizontalSizeClass == .regular ? 60 : 48
        let titleSize: CGFloat = horizontalSizeClass == .regular ? 30 : 25

        return GeometryReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(eyebrow)
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .tracking(1.1)
                            .foregroundStyle(accent)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)

                        Spacer(minLength: 6)

                        if index == 0 {
                            KZGMonographSeal(compact: true, isChinese: isChinese)
                        } else {
                            Text(String(format: "FOLIO %02d", index + 1))
                                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                .tracking(0.9)
                                .foregroundStyle(ObsidianTheme.textMuted)
                        }
                    }

                    Text(headline)
                        .font(.system(size: titleSize, weight: .semibold, design: .serif))
                        .tracking(-0.4)
                        .lineSpacing(3)
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(slide.metricValue)
                            .font(.system(size: heroSize, weight: .light, design: .default))
                            .tracking(-1.3)
                            .monospacedDigit()
                            .foregroundStyle(
                                slide.accentTag == "champagne" ? ObsidianTheme.textPrimary : accent
                            )
                            .contentTransition(.numericText())
                            .animation(ObsidianMotion.numericRoll, value: slide.metricValue)
                            .lineLimit(1)
                            .minimumScaleFactor(0.46)

                        HStack(spacing: 8) {
                            Capsule(style: .continuous)
                                .fill(accent)
                                .frame(width: 24, height: 2)

                            Text(metricCaption)
                                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                .tracking(0.6)
                                .foregroundStyle(ObsidianTheme.textSecondary)
                                .lineLimit(2)
                                .minimumScaleFactor(0.82)
                        }
                    }
                    .padding(.vertical, 6)

                    HairlineDivider()

                    Text(bodyCopy)
                        .font(.system(size: 15, weight: .regular, design: .default))
                        .lineSpacing(5)
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if !slide.highlights.isEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(slide.highlights.enumerated()), id: \.offset) { hIdx, item in
                                HStack(alignment: .top, spacing: 10) {
                                    Circle()
                                        .fill(accent)
                                        .frame(width: 5, height: 5)
                                        .padding(.top, 6)

                                    Text(item)
                                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                                        .monospacedDigit()
                                        .foregroundStyle(ObsidianTheme.textPrimary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(.vertical, 9)

                                if hIdx < slide.highlights.count - 1 {
                                    HairlineDivider()
                                }
                            }
                        }
                        .padding(.top, 2)
                    }

                    Spacer(minLength: 10)

                    if isFinalSlide {
                        finalSlideCheckInSeal(accent: accent)
                    } else {
                        HStack(spacing: 6) {
                            Text(t("Swipe or tap Next to continue", "左滑或点击下一页继续"))
                                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.textMuted)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(ObsidianTheme.textMuted)
                        }
                    }
                }
                .obsidianCard(
                    padding: horizontalSizeClass == .regular ? 28 : 22,
                    cornerRadius: 24,
                    accentBorder: isFinalSlide ? ObsidianTheme.champagne : accent.opacity(0.45)
                )
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .frame(maxWidth: deckMaxWidth)
                .frame(maxWidth: .infinity)
                .frame(minHeight: proxy.size.height, alignment: .center)
            }
        }
    }

    private func finalSlideCheckInSeal(accent: Color) -> some View {
        HStack(spacing: 12) {
            ZStack {
                HorologicalPulseHalo(
                    color: isCheckedIn ? ObsidianTheme.emerald : ObsidianTheme.champagne,
                    size: 38,
                    isActive: !isCheckedIn
                )
                Image(systemName: isCheckedIn ? "checkmark.seal.fill" : "sun.horizon.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(isCheckedIn ? ObsidianTheme.emerald : ObsidianTheme.champagne)
            }
            .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 2.5) {
                Text(
                    isCheckedIn
                        ? t("CHECK-IN VERIFIED · +25 XP", "今日已签到 · +25 XP")
                        : t("READY TO SEAL TODAY'S BRIEF", "完成今日 60 秒晨读")
                )
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(0.6)
                .foregroundStyle(isCheckedIn ? ObsidianTheme.emerald : accent)

                Text(
                    isCheckedIn
                        ? t("Active streak: \(displayedStreak) day(s). See you tomorrow.", "当前连续签到 \(displayedStreak) 天，明日继续保持。")
                        : t("Log today's morning ritual to earn +25 XP and preserve your streak.", "点击下方香槟金按钮完成签到，获得 +25 XP 并延续连续记录。")
                )
                .font(.system(size: 11.5, weight: .regular, design: .default))
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, 4)
        .animation(ObsidianMotion.celebrationSpring, value: isCheckedIn)
    }

    private var emptyDeckCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "sun.horizon")
                .font(.system(size: 26, weight: .light))
                .foregroundStyle(ObsidianTheme.champagne)
            Text(t("Morning Briefing Unavailable", "晨间简报暂不可用"))
                .font(ObsidianTypography.editorialSubhead)
                .foregroundStyle(ObsidianTheme.textPrimary)
            Text(t("Close and refresh market telemetry to assemble today's 5-card deck.", "请返回并刷新行情数据以生成今日 5 页晨读卡片。"))
                .font(.system(size: 13, weight: .regular, design: .default))
                .foregroundStyle(ObsidianTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .obsidianCard(padding: 28, cornerRadius: 24)
    }

    // MARK: - Bottom Navigation Bar

    private var bottomNavigationBar: some View {
        let isFirst = currentIndex <= 0
        let isLast = slides.isEmpty || currentIndex >= lastSlideIndex

        return VStack(spacing: 8) {
            HStack(spacing: 12) {
                Button {
                    guard !isFirst else { return }
                    withAnimation(ObsidianMotion.horologySnap) {
                        currentIndex = max(0, currentIndex - 1)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11, weight: .semibold))
                        Text(t("Prev", "上一页"))
                            .font(.system(size: 13, weight: .semibold, design: .default))
                    }
                    .foregroundStyle(isFirst ? ObsidianTheme.textSecondary.opacity(0.68) : ObsidianTheme.textPrimary)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 13)
                    .background(
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate.opacity(isFirst ? 0.72 : 1.0))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.6)
                    )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .disabled(isFirst)
                .accessibilityIdentifier("ritual_prev_button")

                if isLast {
                    Button {
                        if isCheckedIn {
                            HapticsManager.shared.playSelection()
                            dismiss()
                        } else {
                            HapticsManager.shared.playCelebrationChime()
                            withAnimation(ObsidianMotion.celebrationSpring) {
                                didCheckInLocally = true
                            }
                            onCompleteCheckIn()
                        }
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: isCheckedIn ? "checkmark.seal.fill" : "sparkles")
                                .font(.system(size: 13, weight: .semibold))
                            Text(
                                isCheckedIn
                                    ? t("Checked In · Done", "已完成签到 · 返回")
                                    : t("Complete Morning Check-In", "完成晨间签到")
                            )
                            .font(.system(size: 13.5, weight: .semibold, design: .default))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        }
                        .foregroundStyle(
                            isCheckedIn ? ObsidianTheme.emerald : ObsidianTheme.champagneInk
                        )
                        .padding(.horizontal, 18)
                        .padding(.vertical, 13)
                        .frame(maxWidth: .infinity)
                        .background(
                            Capsule(style: .continuous)
                                .fill(
                                    isCheckedIn
                                        ? ObsidianTheme.emerald.opacity(isLight ? 0.14 : 0.18)
                                        : ObsidianTheme.champagne
                                )
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(
                                    isCheckedIn ? ObsidianTheme.emerald.opacity(0.55) : Color.clear,
                                    lineWidth: 0.8
                                )
                        )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityIdentifier("ritual_checkin_button")
                } else {
                    Button {
                        withAnimation(ObsidianMotion.horologySnap) {
                            currentIndex = min(lastSlideIndex, currentIndex + 1)
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(t("Next", "下一页"))
                                .font(.system(size: 13.5, weight: .semibold, design: .default))
                            Image(systemName: "arrow.right")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(ObsidianTheme.champagneInk)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 13)
                        .frame(maxWidth: .infinity)
                        .background(
                            Capsule(style: .continuous)
                                .fill(ObsidianTheme.champagne)
                        )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityIdentifier("ritual_next_button")
                }
            }

            Text(t("Educational macro digest · Not investment advice", "仅供宏观学习参考 · 非投资建议"))
                .font(.system(size: 9, weight: .regular, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
        }
    }

    // MARK: - Accent Mapping

    private func accentColor(for tag: String) -> Color {
        switch tag.lowercased() {
        case "emerald": return ObsidianTheme.emerald
        case "crimson": return ObsidianTheme.crimson
        case "cyan": return ObsidianTheme.cyan
        default: return ObsidianTheme.champagne
        }
    }
}
