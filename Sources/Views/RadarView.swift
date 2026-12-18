import Charts
import SwiftUI

@MainActor
public struct RadarView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var quickInspectorAsset: MacroAssetID = .us10y

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
    }

    private var l10n: L10n { viewModel.l10n }
    private var assessment: RegimeAssessment { viewModel.assessment }
    private var regimeColor: Color { ObsidianTheme.regimeColor(assessment.regime) }

    private func t(_ en: String, _ zh: String) -> String {
        l10n.isChinese ? zh : en
    }

    private var inspectedStop: RegimeTrajectoryPoint? {
        viewModel.inspectedTrajectoryPoint
    }

    private var isInspectingHistorical: Bool {
        if let stop = inspectedStop {
            return stop.daysAgo > 0
        }
        return false
    }

    private var displayedRegime: MacroRegime {
        inspectedStop?.regime ?? assessment.regime
    }

    private var displayedCoordinate: QuadrantCoordinate {
        inspectedStop?.coordinate ?? assessment.coordinate
    }

    private var displayedRegimeColor: Color {
        ObsidianTheme.regimeColor(displayedRegime)
    }

    private var activeTrajectoryIndex: Int {
        if let idx = viewModel.selectedTrajectoryIndex,
           idx >= 0,
           idx < assessment.trajectory.count {
            return idx
        }
        return max(assessment.trajectory.count - 1, 0)
    }

    private var themeToggleIconName: String {
        switch viewModel.themeMode {
        case .light: return "sun.max"
        case .dark: return "moon.stars"
        case .system: return "circle.lefthalf.filled"
        }
    }

    private var gridColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12), count: 2)
    }

    private var heatmapColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 10), count: 2)
    }

    public var body: some View {
        let alerts = viewModel.triggeredAlerts
        let sessions = viewModel.marketSessions
        let curve = viewModel.yieldCurve
        let assets = viewModel.filteredOrderedAssets
        NavigationStack {
            ScrollView {
                VStack(spacing: horizontalSizeClass == .regular ? 18 : 16) {
                    terminalHeader(triggeredCount: alerts.count, curve: curve)
                    if let topTriggered = alerts.first {
                        activeMacroWatchStrip(
                            top: topTriggered,
                            totalCount: alerts.count
                        )
                    }
                    if !sessions.isEmpty {
                        marketSessionsStrip(sessions: sessions)
                    }
                    if horizontalSizeClass == .regular {
                        HStack(alignment: .top, spacing: 20) {
                            VStack(spacing: 18) {
                                regimeCompassCard
                                triadMetricsRow
                                if !assessment.breadthMetrics.isEmpty {
                                    macroBreadthSection
                                }
                                divergencesSection
                            }
                            .frame(maxWidth: .infinity)

                            VStack(spacing: 18) {
                                iPadQuickInspectorCard
                                iPadMiniYieldCurveCard(curve: curve)
                                topMoversRibbon
                                assetPulseGridSection(visibleAssets: assets)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        regimeCompassCard
                        triadMetricsRow
                        topMoversRibbon
                        if !assessment.breadthMetrics.isEmpty {
                            macroBreadthSection
                        }
                        divergencesSection
                        assetPulseGridSection(visibleAssets: assets)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 44)
                .frame(maxWidth: horizontalSizeClass == .regular ? 1240 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .refreshable {
                await viewModel.refreshLiveMarketData(userInitiated: true)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $viewModel.showAlertsSheet) {
                MacroAlertsSheet(viewModel: viewModel)
                    .environment(\.locale, viewModel.locale)
                    .preferredColorScheme(viewModel.preferredColorScheme)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(ObsidianTheme.bgDeep)
            }
            .sheet(item: $viewModel.selectedEncyclopediaRegime) { regime in
                QuadrantEncyclopediaSheet(initialRegime: regime, viewModel: viewModel)
                    .environment(\.locale, viewModel.locale)
                    .preferredColorScheme(viewModel.preferredColorScheme)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(ObsidianTheme.bgDeep)
            }
            .sheet(isPresented: $viewModel.showRegimeLedgerSheet) {
                RegimeHistoryLedgerSheet(viewModel: viewModel)
                    .environment(\.locale, viewModel.locale)
                    .preferredColorScheme(viewModel.preferredColorScheme)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(ObsidianTheme.bgDeep)
            }
        }
    }

    // MARK: - Active Macro Watch Strip (Ultra-Compact <= 44pt Hairline Bar)

    private func activeMacroWatchStrip(top: MacroAlertEvaluation, totalCount: Int) -> some View {
        Button {
            HapticsManager.shared.playSelection()
            viewModel.showAlertsSheet = true
        } label: {
            HStack(spacing: 8) {
                Circle()
                    .fill(ObsidianTheme.crimson)
                    .frame(width: 6, height: 6)

                Text(top.rule.metric.shortCode)
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.crimson)
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 2)
                    .background(ObsidianTheme.crimson.opacity(0.12), in: Capsule(style: .continuous))
                    .fixedSize(horizontal: true, vertical: false)

                Text("\(top.formattedCurrent) \(top.rule.direction.symbol) \(top.formattedThreshold)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)

                Spacer(minLength: 4)

                if totalCount > 1 {
                    Text(l10n.isChinese ? "+\(totalCount - 1) 项" : "+\(totalCount - 1) more")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.crimson)
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 2)
                        .background(ObsidianTheme.crimson.opacity(0.12), in: Capsule(style: .continuous))
                        .fixedSize(horizontal: true, vertical: false)
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.textMuted)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8.5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(ObsidianTheme.milledGraphite)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(ObsidianTheme.crimson.opacity(0.32), lineWidth: 0.6)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(l10n.alertsActiveBannerPrefix): \(top.rule.metric.shortCode) \(top.formattedCurrent) \(top.rule.direction.symbol) \(top.formattedThreshold)")
        .accessibilityIdentifier("radar_triggered_alerts_banner")
    }

    // MARK: - Minimal Institutional Masthead

    private func terminalHeader(triggeredCount: Int, curve: YieldCurveSnapshot) -> some View {
        let buttonSize: CGFloat = horizontalSizeClass == .regular ? 34 : 32

        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(l10n.appBrandName)
                        .font(ObsidianTypography.mastheadTitle)
                        .tracking(-0.35)
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                    Text(l10n.appBrandSubtitle)
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .tracking(0.45)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
                .layoutPriority(0)

                Spacer(minLength: 4)

                HStack(spacing: 5.5) {
                    freshnessPill

                    Button {
                        HapticsManager.shared.playSelection()
                        viewModel.showAlertsSheet = true
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: triggeredCount > 0 ? "bell.badge" : "bell")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(triggeredCount > 0 ? ObsidianTheme.crimson : ObsidianTheme.champagne)
                                .frame(width: buttonSize, height: buttonSize)
                                .background(
                                    Circle()
                                        .fill(ObsidianTheme.milledGraphite)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(
                                                    triggeredCount > 0 ? ObsidianTheme.crimson.opacity(0.42) : ObsidianTheme.hairline,
                                                    lineWidth: 0.55
                                                )
                                        )
                                )

                            if triggeredCount > 0 {
                                Text("\(min(triggeredCount, 99))")
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundStyle(Color.white)
                                    .padding(.horizontal, 4.5)
                                    .padding(.vertical, 1.5)
                                    .background(ObsidianTheme.crimson, in: Capsule(style: .continuous))
                                    .offset(x: 4, y: -4)
                            }
                        }
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityLabel(l10n.a11yAlertsButtonLabel)
                    .accessibilityValue(triggeredCount > 0 ? "\(triggeredCount) \(l10n.alertsTriggeredBadge)" : l10n.alertsArmedBadge)
                    .accessibilityIdentifier("radar_alerts_button")

                    Button {
                        viewModel.cycleThemeMode()
                    } label: {
                        Image(systemName: themeToggleIconName)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(ObsidianTheme.champagne)
                            .frame(width: buttonSize, height: buttonSize)
                            .background(
                                Circle()
                                    .fill(ObsidianTheme.milledGraphite)
                                    .overlay(Circle().strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5))
                            )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityLabel(l10n.themeCycleAccessibility)
                    .accessibilityValue(viewModel.themeMode.label(isChinese: l10n.isChinese))
                    .accessibilityIdentifier("radar_theme_toggle")

                    Button {
                        Task {
                            await viewModel.refreshLiveMarketData(userInitiated: true)
                        }
                    } label: {
                        Group {
                            if viewModel.isRefreshing {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(ObsidianTheme.champagne)
                            } else {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(ObsidianTheme.champagne)
                            }
                        }
                        .frame(width: buttonSize, height: buttonSize)
                        .background(
                            Circle()
                                .fill(ObsidianTheme.milledGraphite)
                                .overlay(Circle().strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5))
                        )
                    }
                    .disabled(viewModel.isRefreshing)
                    .accessibilityLabel(l10n.refreshAccessibility)
                    .accessibilityIdentifier("radar_refresh_button")
                }
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
            }

            if viewModel.kzgSignatureEnabled {
                KZGMonographSeal(compact: true, isChinese: l10n.isChinese)
                    .accessibilityIdentifier("radar_masthead_kzg_seal")
            }

            quickActionStrip(curve: curve)
                .padding(.top, 3)
        }
    }

    private var freshnessPill: some View {
        let freshness = viewModel.snapshot.freshness
        let dotColor: Color = {
            switch freshness {
            case .live: return ObsidianTheme.emerald
            case .partialLive: return ObsidianTheme.champagne
            case .cached, .baseline: return ObsidianTheme.textSecondary
            }
        }()

        return HStack(spacing: 6) {
            Circle()
                .fill(dotColor)
                .frame(width: 5.5, height: 5.5)
            VStack(alignment: .trailing, spacing: 1) {
                Text(l10n.freshnessLabel(freshness))
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(0.4)
                    .foregroundStyle(freshness.isLiveAny ? dotColor : ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                Text(MacroFormatting.relativeAge(from: viewModel.snapshot.updatedAt, isChinese: l10n.isChinese))
                    .font(.system(size: 9, weight: .regular, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule(style: .continuous)
                .fill(ObsidianTheme.milledGraphite)
                .overlay(Capsule(style: .continuous).strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5))
        )
        .fixedSize(horizontal: true, vertical: false)
        .transaction { $0.animation = nil }
        .accessibilityIdentifier("radar_freshness_pill")
    }

    // MARK: - v1.06 Compact Quick-Action Utility Strip

    private func quickActionStrip(curve: YieldCurveSnapshot) -> some View {
        let isRegular = horizontalSizeClass == .regular
        let pillHeight: CGFloat = isRegular ? 34 : 32
        let streak = viewModel.arcadeState.currentStreak
        let needsRitual = !viewModel.hasCheckedInToday

        return HStack(spacing: isRegular ? 8 : 6) {
            searchQuickActionButton(isRegular: isRegular, height: pillHeight)
                .layoutPriority(isRegular ? 0 : 1)

            ritualQuickActionButton(
                isRegular: isRegular,
                height: pillHeight,
                needsCheckIn: needsRitual
            )
            .layoutPriority(isRegular ? 1 : 0)

            arenaQuickActionButton(
                isRegular: isRegular,
                height: pillHeight,
                streak: streak
            )
            .layoutPriority(isRegular ? 1 : 0)

            yieldCurveQuickActionButton(
                isRegular: isRegular,
                height: pillHeight,
                curve: curve
            )
            .layoutPriority(1)
        }
    }

    private func searchQuickActionButton(isRegular: Bool, height: CGFloat) -> some View {
        Button {
            viewModel.openSearch()
        } label: {
            Group {
                if isRegular {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(ObsidianTheme.champagne)
                        Text(t("Search 36 benchmarks, ratios & tools", "搜索 36 项标的、比值与工具"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
                        Spacer(minLength: 4)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: height)
                    .frame(maxWidth: .infinity)
                    .background(
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.milledGraphite)
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.55)
                    )
                } else {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                        .frame(width: height, height: height)
                        .background(
                            Circle()
                                .fill(ObsidianTheme.milledGraphite)
                        )
                        .overlay(
                            Circle()
                                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.55)
                        )
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityLabel(t("Search markets and tools", "搜索市场与工具"))
        .accessibilityIdentifier("radar_search_button")
    }

    private func ritualQuickActionButton(
        isRegular: Bool,
        height: CGFloat,
        needsCheckIn: Bool
    ) -> some View {
        Button {
            viewModel.openRitual()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "sun.horizon")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)

                Text(t("60s Ritual", "晨间仪式"))
                    .font(.system(size: isRegular ? 10.5 : 10, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.74)

                if needsCheckIn {
                    ZStack {
                        Circle()
                            .fill(ObsidianTheme.champagne.opacity(0.26))
                            .frame(width: 9, height: 9)
                        Circle()
                            .fill(ObsidianTheme.champagne)
                            .frame(width: 4.5, height: 4.5)
                            .shadow(color: ObsidianTheme.champagne.opacity(0.65), radius: 2.5)
                    }
                    .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, isRegular ? 11 : 7)
            .frame(height: height)
            .frame(maxWidth: isRegular ? nil : .infinity)
            .background(
                Capsule(style: .continuous)
                    .fill(needsCheckIn ? ObsidianTheme.champagne.opacity(0.09) : ObsidianTheme.milledGraphite)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(
                        needsCheckIn ? ObsidianTheme.champagne.opacity(0.42) : ObsidianTheme.hairline,
                        lineWidth: needsCheckIn ? 0.65 : 0.55
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityLabel(t("60-Second Morning Ritual", "60 秒晨间仪式"))
        .accessibilityValue(needsCheckIn ? t("Check-in available", "今日待打卡") : t("Checked in today", "今日已完成"))
        .accessibilityIdentifier("radar_ritual_button")
    }

    private func arenaQuickActionButton(
        isRegular: Bool,
        height: CGFloat,
        streak: Int
    ) -> some View {
        Button {
            viewModel.openArcade()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "trophy")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)

                Text(isRegular ? t("Macro Arena", "宏观竞技场") : t("Arena", "竞技场"))
                    .font(.system(size: isRegular ? 10.5 : 10, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.74)

                if streak > 0 {
                    HStack(spacing: 1.5) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 7.5, weight: .bold))
                        Text("\(streak)")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .lineLimit(1)
                    }
                    .foregroundStyle(ObsidianTheme.champagne)
                    .padding(.horizontal, 4.5)
                    .padding(.vertical, 1.5)
                    .background(ObsidianTheme.champagne.opacity(0.15), in: Capsule(style: .continuous))
                    .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, isRegular ? 11 : 7)
            .frame(height: height)
            .frame(maxWidth: isRegular ? nil : .infinity)
            .background(
                Capsule(style: .continuous)
                    .fill(ObsidianTheme.milledGraphite)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(
                        streak > 0 ? ObsidianTheme.champagneHairline : ObsidianTheme.hairline,
                        lineWidth: 0.55
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityLabel(t("Macro Arena", "宏观竞技场"))
        .accessibilityValue(streak > 0 ? t("\(streak)-day streak", "连续 \(streak) 天") : "")
        .accessibilityIdentifier("radar_arcade_button")
    }

    private func yieldCurveQuickActionButton(
        isRegular: Bool,
        height: CGFloat,
        curve: YieldCurveSnapshot
    ) -> some View {
        let slopeText = compactWholeBp(curve.spread10Y3MBps)
        let slopeColor = spread10Y3MColor(curve.spread10Y3MBps)

        return Button {
            viewModel.openYieldCurve()
        } label: {
            HStack(spacing: isRegular ? 5 : 3.5) {
                Image(systemName: "chart.xyaxis.line")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)

                if isRegular {
                    Text(t("Curve", "曲线"))
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                }

                Text("10Y-3M")
                    .font(.system(size: isRegular ? 9.5 : 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(isRegular ? ObsidianTheme.textSecondary : ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text(slopeText)
                    .font(.system(size: isRegular ? 9.5 : 9, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(slopeColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .contentTransition(.numericText())
            }
            .padding(.horizontal, isRegular ? 11 : 8)
            .frame(height: height)
            .background(
                Capsule(style: .continuous)
                    .fill(ObsidianTheme.milledGraphite)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(slopeColor.opacity(0.32), lineWidth: 0.55)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityLabel(t("US Treasury Yield Curve", "美债收益率曲线"))
        .accessibilityValue("10Y-3M \(slopeText), \(curve.shape.label(isChinese: l10n.isChinese))")
        .accessibilityIdentifier("radar_yield_curve_button")
    }

    // MARK: - v1.06 Live Global Trading Floor Strip

    private func marketSessionsStrip(sessions: [MarketSessionSnapshot]) -> some View {
        let isRegular = horizontalSizeClass == .regular

        return HStack(spacing: 0) {
            ForEach(Array(sessions.enumerated()), id: \.element.id) { index, session in
                if index > 0 {
                    HairlineDivider(axis: .vertical)
                        .padding(.vertical, 6)
                }
                marketSessionCell(session, isRegular: isRegular)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(ObsidianTheme.milledGraphite)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.55)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("radar_sessions_strip")
    }

    private func marketSessionCell(
        _ session: MarketSessionSnapshot,
        isRegular: Bool
    ) -> some View {
        let dotColor = sessionStatusColor(session.status)
        let isLive = session.status.isLive
        let statusLabel = session.status.label(isChinese: l10n.isChinese)

        return Group {
            if isRegular {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        sessionStatusDot(color: dotColor, isLive: isLive)
                        Text(session.venue.shortCode)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(isLive ? ObsidianTheme.textPrimary : ObsidianTheme.textSecondary)
                            .lineLimit(1)
                        Text(session.venue.name(isChinese: l10n.isChinese))
                            .font(.system(size: 9.5, weight: .regular))
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer(minLength: 2)
                        Text(statusLabel)
                            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(dotColor)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(session.localClockHHMM)
                            .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(isLive ? ObsidianTheme.textPrimary : ObsidianTheme.textSecondary)
                            .lineLimit(1)
                        Spacer(minLength: 2)
                        Text(session.countdown(isChinese: l10n.isChinese))
                            .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.70)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
            } else {
                VStack(spacing: 2) {
                    HStack(spacing: 3.5) {
                        sessionStatusDot(color: dotColor, isLive: isLive)
                        Text(session.venue.shortCode)
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(isLive ? ObsidianTheme.textPrimary : ObsidianTheme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
                    }
                    Text(session.localClockHHMM)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(isLive ? ObsidianTheme.textPrimary : ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)
                    Text(statusLabel)
                        .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(dotColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
                .padding(.horizontal, 3)
                .padding(.vertical, 6.5)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(session.venue.name(isChinese: l10n.isChinese)), \(session.localClockHHMM), \(statusLabel), \(session.countdown(isChinese: l10n.isChinese))")
    }

    private func sessionStatusDot(color: Color, isLive: Bool) -> some View {
        ZStack {
            if isLive {
                Circle()
                    .fill(color.opacity(0.28))
                    .frame(width: 8, height: 8)
            }
            Circle()
                .fill(color)
                .frame(width: 4.5, height: 4.5)
        }
        .frame(width: 8, height: 8)
        .accessibilityHidden(true)
    }

    private func sessionStatusColor(_ status: MarketSessionStatus) -> Color {
        switch status {
        case .open:
            return ObsidianTheme.emerald
        case .preMarket, .lunchBreak:
            return ObsidianTheme.champagne
        case .closed:
            return ObsidianTheme.textMuted.opacity(0.65)
        }
    }

    // MARK: - v1.06 Live Top Movers & Stretched Ticker Ribbon

    private var topMoversRibbon: some View {
        let mode = viewModel.moverSortMode
        let summary = viewModel.topMovers
        let hasBreadthCounts = (summary.advancingCount + summary.decliningCount) > 0
        let hasEntries = mode == .zScore
            ? !summary.stretched.isEmpty
            : (!summary.gainers.isEmpty || !summary.losers.isEmpty)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 6) {
                Text(mode == .zScore ? t("STRETCHED MOVERS", "极端偏离榜") : t("TOP MOVERS", "异动排行"))
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)

                if hasBreadthCounts {
                    HStack(spacing: 4) {
                        Text("\(summary.advancingCount)↑")
                            .foregroundStyle(ObsidianTheme.emerald)
                        Text("\(summary.decliningCount)↓")
                            .foregroundStyle(ObsidianTheme.crimson)
                    }
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                }

                Spacer(minLength: 4)

                HStack(spacing: 2) {
                    ForEach(MoverSortMode.allCases) { candidate in
                        let isSelected = mode == candidate
                        Button {
                            HapticsManager.shared.playSelection()
                            withAnimation(ObsidianMotion.horologySnap) {
                                viewModel.moverSortMode = candidate
                            }
                        } label: {
                            Text(compactMoverModeLabel(candidate))
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                                .lineLimit(1)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(isSelected ? ObsidianTheme.champagne : Color.clear)
                                )
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                        .accessibilityLabel(candidate.label(isChinese: l10n.isChinese))
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier("radar_movers_mode_\(candidate.rawValue)")
                    }
                }
                .padding(2.5)
                .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                )
                .fixedSize(horizontal: true, vertical: false)
            }

            if hasEntries {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        if mode == .zScore {
                            ForEach(summary.stretched) { mover in
                                moverTickerPill(mover, mode: mode)
                            }
                        } else {
                            ForEach(summary.gainers) { mover in
                                moverTickerPill(mover, mode: mode)
                            }
                            if !summary.gainers.isEmpty && !summary.losers.isEmpty {
                                HairlineDivider(axis: .vertical)
                                    .frame(height: 18)
                                    .padding(.horizontal, 2)
                            }
                            ForEach(summary.losers) { mover in
                                moverTickerPill(mover, mode: mode)
                            }
                        }
                    }
                    .padding(.vertical, 1)
                }
                .contentMargins(.trailing, horizontalSizeClass == .regular ? 14 : 0, for: .scrollContent)
                .scrollClipDisabled(horizontalSizeClass != .regular)
                .overlay(alignment: .trailing) {
                    if horizontalSizeClass == .regular {
                        LinearGradient(
                            colors: [ObsidianTheme.bgDeep.opacity(0), ObsidianTheme.bgDeep],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: 14)
                        .allowsHitTesting(false)
                    }
                }
            } else {
                Text(t("All 36 benchmarks holding near flat.", "36 项基准当前整体持平。"))
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(ObsidianTheme.milledGraphite, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                    )
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("radar_movers_ribbon")
    }

    private func moverTickerPill(_ mover: RankedMover, mode: MoverSortMode) -> some View {
        let directionColor = ObsidianTheme.deltaColor(mover.metricValue)
        let metricColor: Color = mode == .zScore
            ? (abs(mover.zScore) >= 1.5 ? ObsidianTheme.champagne : ObsidianTheme.textSecondary)
            : directionColor

        return Button {
            quickInspectorAsset = mover.asset
            viewModel.selectAsset(mover.asset)
        } label: {
            HStack(spacing: 5) {
                Circle()
                    .fill(directionColor)
                    .frame(width: 4.5, height: 4.5)
                Text(mover.asset.shortTicker)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                Text(mover.formattedMetric)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(metricColor)
                    .lineLimit(1)
                    .contentTransition(.numericText())
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 10)
            .padding(.vertical, 6.5)
            .background(
                Capsule(style: .continuous)
                    .fill(ObsidianTheme.milledGraphite)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(metricColor.opacity(0.30), lineWidth: 0.55)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(l10n.assetName(mover.asset)), \(mover.formattedMetric)")
        .accessibilityHint(l10n.tapForDetailHint)
        .accessibilityIdentifier("radar_mover_pill_\(mover.asset.shortTicker)")
    }

    private func compactMoverModeLabel(_ mode: MoverSortMode) -> String {
        switch mode {
        case .oneDay:
            return t("1D", "1日")
        case .thirtyDay:
            return t("30D", "30日")
        case .zScore:
            return t("Z-Score", "Z值")
        }
    }

    private func compactWholeBp(_ bps: Double) -> String {
        guard bps.isFinite else { return "--" }
        let normalized = abs(bps) < 0.5 ? 0.0 : bps
        let sign = normalized > 0.0 ? "+" : ""
        return "\(sign)\(String(format: "%.0f", normalized))bp"
    }

    private func spread10Y3MColor(_ bps: Double) -> Color {
        guard bps.isFinite else { return ObsidianTheme.textSecondary }
        if bps < -10.0 {
            return ObsidianTheme.crimson
        }
        if bps < 20.0 {
            return ObsidianTheme.champagne
        }
        return ObsidianTheme.emerald
    }

    private func yieldCurveShapeColor(_ shape: YieldCurveShape) -> Color {
        switch shape {
        case .normalSteep:
            return ObsidianTheme.emerald
        case .bullSteepener:
            return ObsidianTheme.cyan
        case .bearSteepener, .flat:
            return ObsidianTheme.champagne
        case .inverted:
            return ObsidianTheme.crimson
        }
    }

    // MARK: - Unified Hero Regime Compass (Zero Box-in-Box Soup)

    private var trajectorySummaryTag: String {
        guard let start = assessment.trajectory.first, let end = assessment.trajectory.last else {
            return l10n.trajectoryTrailBadge
        }
        let startCode = String(start.regime.code.prefix(2))
        let endCode = String(end.regime.code.prefix(2))
        let prefix = l10n.isChinese ? "30日" : "30D"
        if startCode != endCode {
            return "\(prefix) · \(startCode)→\(endCode)"
        }
        return l10n.trajectoryTrailBadge
    }

    private var regimeCodePill: some View {
        HStack(spacing: 4.5) {
            Circle()
                .fill(displayedRegimeColor)
                .frame(width: 5, height: 5)
            Text(displayedRegime.code)
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .tracking(0.45)
                .foregroundStyle(displayedRegimeColor)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 8)
        .padding(.vertical, 3.5)
        .background(displayedRegimeColor.opacity(0.10), in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(displayedRegimeColor.opacity(0.24), lineWidth: 0.5)
        )
    }

    private var trajectoryTrailPill: some View {
        HStack(spacing: 3.5) {
            Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                .font(.system(size: 8.5, weight: .semibold))
                .foregroundStyle(ObsidianTheme.champagne)
            Text(trajectorySummaryTag)
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .tracking(0.3)
                .foregroundStyle(ObsidianTheme.champagne)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 7.5)
        .padding(.vertical, 3.5)
        .background(ObsidianTheme.champagne.opacity(0.08), in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(ObsidianTheme.champagne.opacity(0.22), lineWidth: 0.5)
        )
    }

    private var regimeLedgerButton: some View {
        let count = viewModel.regimeLedger.count
        let delta = viewModel.sessionDelta
        let isShift = delta?.regimeChanged == true
        let pillAccent = isShift ? ObsidianTheme.regimeColor(assessment.regime) : ObsidianTheme.champagne
        let badgeText: String = {
            if let delta {
                if delta.regimeChanged {
                    return l10n.isChinese ? "切换" : "SHIFT"
                }
                if delta.liquidityDelta != 0 {
                    return String(format: "L%+d", delta.liquidityDelta)
                }
                if delta.growthDelta != 0 {
                    return String(format: "G%+d", delta.growthDelta)
                }
                if delta.stressDelta != 0 {
                    return String(format: "S%+d", delta.stressDelta)
                }
            }
            return "\(count)"
        }()

        return Button {
            HapticsManager.shared.playSelection()
            viewModel.showRegimeLedgerSheet = true
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(pillAccent)
                Text(l10n.regimeLedgerButtonLabel)
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .tracking(0.3)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                Text(badgeText)
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(isShift ? ObsidianTheme.champagneInk : pillAccent)
                    .padding(.horizontal, 4.5)
                    .padding(.vertical, 1.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isShift ? pillAccent : pillAccent.opacity(0.14))
                    )
                    .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 7.5)
            .padding(.vertical, 3.5)
            .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(pillAccent.opacity(0.35), lineWidth: 0.55)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityLabel("\(l10n.regimeLedgerSheetTitle), \(count) \(l10n.regimeLedgerEntriesCountSuffix)")
        .accessibilityHint(l10n.a11yRegimeLedgerHint)
        .accessibilityIdentifier("radar_ledger_button")
    }

    private var compassAccessibilityValue: String {
        let liq = MacroFormatting.safeInt(inspectedStop?.liquidityScore ?? assessment.liquidityScore, min: 0, max: 100)
        let grw = MacroFormatting.safeInt(inspectedStop?.growthScore ?? assessment.growthScore, min: -100, max: 100)
        let str = MacroFormatting.safeInt(inspectedStop?.stressScore ?? assessment.stressScore, min: 0, max: 100)
        let conf = MacroFormatting.safeInt(assessment.confidence, min: 0, max: 100)
        if l10n.isChinese {
            return "\(l10n.regimeTitle(displayedRegime))，置信度 \(conf)%，流动性 \(liq)，增长 \(grw)，压力 \(str)，\(trajectorySummaryTag)"
        }
        return "\(l10n.regimeTitle(displayedRegime)), confidence \(conf)%, liquidity \(liq), growth \(grw), stress \(str), \(trajectorySummaryTag)"
    }

    private var regimeCompassCard: some View {
        let safeConfidence = assessment.confidence.isFinite ? assessment.confidence : 0.0
        let confidenceFrac = min(max(safeConfidence / 100.0, 0.1), 1.0)
        let lensCopy = assessment.kzgLens(isChinese: l10n.isChinese)

        return VStack(alignment: .leading, spacing: 15) {
            // Hero Header Row
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(l10n.regimeCompassTitle)
                            .font(ObsidianTypography.monographEyebrow)
                            .tracking(1.1)
                            .foregroundStyle(ObsidianTheme.textMuted)

                        Text(l10n.regimeTitle(displayedRegime))
                            .font(ObsidianTypography.mastheadTitle)
                            .tracking(-0.3)
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.76)
                    }

                    Spacer(minLength: 6)

                    VStack(alignment: .trailing, spacing: 4) {
                        Text(l10n.confidenceLabel)
                            .font(.system(size: 9, weight: .medium, design: .monospaced))
                            .tracking(0.9)
                            .foregroundStyle(ObsidianTheme.textMuted)
                        Text("\(MacroFormatting.safeInt(assessment.confidence, min: 0, max: 100))%")
                            .font(.system(size: 30, weight: .light, design: .default))
                            .tracking(-0.8)
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.champagne)
                            .contentTransition(.numericText())
                        ZStack(alignment: .leading) {
                            Capsule(style: .continuous)
                                .fill(ObsidianTheme.anodizedSlate)
                                .frame(width: 48, height: 2)
                            Capsule(style: .continuous)
                                .fill(ObsidianTheme.champagne)
                                .frame(width: 48 * confidenceFrac, height: 2)
                        }
                    }
                }

                HStack(alignment: .center, spacing: 6) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 6) {
                            regimeCodePill
                            trajectoryTrailPill
                        }
                        VStack(alignment: .leading, spacing: 5) {
                            regimeCodePill
                            trajectoryTrailPill
                        }
                    }

                    Spacer(minLength: 4)

                    regimeLedgerButton
                }
            }

            // Borderless Engraved Sapphire Compass Plot
            RegimeCompassCanvas(
                coordinate: displayedCoordinate,
                liveCoordinate: assessment.coordinate,
                regime: displayedRegime,
                trajectory: assessment.trajectory,
                selectedIndex: isInspectingHistorical ? viewModel.selectedTrajectoryIndex : nil,
                l10n: l10n
            )
            .frame(height: horizontalSizeClass == .regular ? 264 : 232)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(l10n.regimeCompassTitle)
            .accessibilityValue(compassAccessibilityValue)
            .accessibilityHint(l10n.a11yCompassHint)
            .accessibilityIdentifier("radar_regime_compass")

            // v1.04 Tappable 4-Quadrant Encyclopedia Bar (Q1 / Q2 / Q3 / Q4)
            quadrantEncyclopediaBar

            // Interactive 30-Day Regime Replay Scrubber
            if !assessment.trajectory.isEmpty {
                trajectoryScrubberSection
            }

            HairlineDivider()

            // Borderless Editorial Thesis (Zero Nested Box)
            Text(l10n.regimeDescription(displayedRegime))
                .font(ObsidianTypography.editorialBody)
                .lineSpacing(3.5)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)

            // KZG Macro Desk Editorial Lens
            if viewModel.kzgSignatureEnabled && !lensCopy.isEmpty {
                HairlineDivider()

                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .center, spacing: 7) {
                        RoundedRectangle(cornerRadius: 1, style: .continuous)
                            .fill(ObsidianTheme.champagne)
                            .frame(width: 2.5, height: 11)
                        Text(l10n.kzgLensHeader)
                            .font(ObsidianTypography.monographEyebrow)
                            .tracking(1.0)
                            .foregroundStyle(ObsidianTheme.champagne)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)
                        Spacer(minLength: 6)
                    }

                    Text(lensCopy)
                        .font(ObsidianTypography.editorialBody)
                        .lineSpacing(3.8)
                        .foregroundStyle(ObsidianTheme.textPrimary.opacity(0.92))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityIdentifier("radar_kzg_lens")
            }
        }
        .obsidianCard(
            padding: 18,
            cornerRadius: 24,
            accentBorder: displayedRegimeColor.opacity(0.32),
            background: ObsidianTheme.milledGraphite
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    RadialGradient(
                        colors: [displayedRegimeColor.opacity(0.08), Color.clear],
                        center: .topLeading,
                        startRadius: 8,
                        endRadius: 240
                    )
                )
                .allowsHitTesting(false)
        )
    }

    private var orderedCompassQuadrants: [MacroRegime] {
        [.expansion, .stagflation, .panicFlush, .reflation]
    }

    private func quadrantShortCode(_ regime: MacroRegime) -> String {
        switch regime {
        case .expansion: return "Q1"
        case .stagflation: return "Q2"
        case .panicFlush: return "Q3"
        case .reflation: return "Q4"
        }
    }

    private func quadrantPillCaption(_ regime: MacroRegime) -> String {
        switch regime {
        case .expansion: return l10n.isChinese ? "扩张" : "Expansion"
        case .stagflation: return l10n.isChinese ? "滞胀" : "Stagflation"
        case .panicFlush: return l10n.isChinese ? "出清" : "Deleveraging"
        case .reflation: return l10n.isChinese ? "再通胀" : "Reflation"
        }
    }

    private var quadrantEncyclopediaBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Text(l10n.quadrantEncyclopediaTitle)
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Image(systemName: "book.pages")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
            }

            HStack(spacing: 6) {
                ForEach(orderedCompassQuadrants) { regime in
                    let isActive = regime == displayedRegime
                    let color = ObsidianTheme.regimeColor(regime)
                    Button {
                        HapticsManager.shared.playSelection()
                        viewModel.selectedEncyclopediaRegime = regime
                    } label: {
                        VStack(spacing: 3) {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(color)
                                    .frame(width: 5, height: 5)
                                Text(quadrantShortCode(regime))
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(isActive ? color : ObsidianTheme.textPrimary)
                                    .lineLimit(1)
                            }
                            Text(quadrantPillCaption(regime))
                                .font(.system(size: 9.5, weight: isActive ? .semibold : .medium))
                                .foregroundStyle(isActive ? ObsidianTheme.textPrimary : ObsidianTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.70)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .padding(.horizontal, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(isActive ? color.opacity(0.12) : ObsidianTheme.anodizedSlate)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(isActive ? color.opacity(0.45) : ObsidianTheme.hairline, lineWidth: isActive ? 0.75 : 0.5)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityAddTraits(isActive ? .isSelected : [])
                    .accessibilityLabel("\(quadrantShortCode(regime)) \(l10n.regimeTitle(regime))")
                    .accessibilityIdentifier("compass_quadrant_\(regime.rawValue)")
                }
            }
        }
    }

    private var trajectoryScrubberSection: some View {
        let activeLiquidity = inspectedStop?.liquidityScore ?? assessment.liquidityScore
        let activeGrowth = inspectedStop?.growthScore ?? assessment.growthScore
        let activeStress = inspectedStop?.stressScore ?? assessment.stressScore

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 6) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(isInspectingHistorical ? ObsidianTheme.champagne : ObsidianTheme.emerald)
                        .frame(width: 5.5, height: 5.5)
                    if let stop = inspectedStop, isInspectingHistorical {
                        Text("\(l10n.inspectingDateLabel) · \(stop.label(isChinese: l10n.isChinese))")
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .tracking(0.55)
                            .foregroundStyle(ObsidianTheme.champagne)
                            .lineLimit(1)
                    } else {
                        Text(l10n.currentLabel)
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .tracking(0.55)
                            .foregroundStyle(ObsidianTheme.emerald)
                            .lineLimit(1)
                    }
                }
                .fixedSize(horizontal: true, vertical: false)

                Spacer(minLength: 6)

                if isInspectingHistorical {
                    Button {
                        viewModel.selectTrajectoryCheckpoint(nil)
                    } label: {
                        HStack(spacing: 3.5) {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 8.5, weight: .semibold))
                            Text(l10n.trajectoryResetToday)
                                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                .lineLimit(1)
                        }
                        .foregroundStyle(ObsidianTheme.champagne)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(ObsidianTheme.champagne.opacity(0.10), in: Capsule(style: .continuous))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                        )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityIdentifier("compass_reset_today")
                } else {
                    Text(l10n.trajectoryScrubberHint)
                        .font(.system(size: 9, weight: .regular, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                }
            }

            if isInspectingHistorical {
                HStack(spacing: 0) {
                    scrubberScoreCell(
                        label: l10n.liquidityLabel,
                        value: "\(MacroFormatting.safeInt(activeLiquidity, min: 0, max: 100))",
                        color: activeLiquidity >= 50 ? ObsidianTheme.emerald : ObsidianTheme.champagne
                    )
                    HairlineDivider(axis: .vertical)
                        .padding(.vertical, 2)
                    scrubberScoreCell(
                        label: l10n.growthLabel,
                        value: String(format: "%+.0f", activeGrowth.isFinite ? activeGrowth : 0.0),
                        color: activeGrowth >= 0 ? ObsidianTheme.emerald : ObsidianTheme.crimson
                    )
                    HairlineDivider(axis: .vertical)
                        .padding(.vertical, 2)
                    scrubberScoreCell(
                        label: l10n.stressLabel,
                        value: "\(MacroFormatting.safeInt(activeStress, min: 0, max: 100))",
                        color: activeStress >= 58 ? ObsidianTheme.crimson : (activeStress >= 36 ? ObsidianTheme.champagne : ObsidianTheme.emerald)
                    )
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 6)
                .background(ObsidianTheme.anodizedSlate.opacity(0.72), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                )
                .transition(.opacity)
                .accessibilityIdentifier("compass_historical_scores")
            }

            HStack(spacing: 3) {
                ForEach(Array(assessment.trajectory.enumerated()), id: \.element.id) { idx, point in
                    let isSelected = idx == activeTrajectoryIndex
                    let stopColor = ObsidianTheme.regimeColor(point.regime)
                    Button {
                        viewModel.selectTrajectoryCheckpoint(idx)
                    } label: {
                        VStack(spacing: 3) {
                            Circle()
                                .fill(isSelected ? ObsidianTheme.champagneInk : stopColor)
                                .frame(width: 4.5, height: 4.5)
                            Text(point.label(isChinese: l10n.isChinese))
                                .font(.system(size: 8.5, weight: isSelected ? .bold : .medium, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.70)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .padding(.horizontal, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isSelected ? ObsidianTheme.champagne : Color.clear)
                        )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityLabel("\(point.label(isChinese: l10n.isChinese)), \(l10n.regimeTitle(point.regime))")
                    .accessibilityValue("\(l10n.liquidityLabel) \(MacroFormatting.safeInt(point.liquidityScore, min: 0, max: 100)), \(l10n.growthLabel) \(String(format: "%+.0f", point.growthScore.isFinite ? point.growthScore : 0.0)), \(l10n.stressLabel) \(MacroFormatting.safeInt(point.stressScore, min: 0, max: 100))")
                    .accessibilityIdentifier("compass_step_\(idx)")
                }
            }
            .padding(3)
            .background(ObsidianTheme.anodizedSlate, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
            )
        }
    }

    private func scrubberScoreCell(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .center, spacing: 2) {
            Text(label)
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .tracking(0.55)
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(value)
                .font(ObsidianTypography.chartCallout)
                .monospacedDigit()
                .foregroundStyle(color)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 6)
    }

    // MARK: - Unified 3-Column Hairline-Divided KPI Ledger & v1.01 Factor Attribution Drawer

    private var triadMetricsRow: some View {
        let isExpanded = viewModel.isAttributionExpanded
        let activeDim = viewModel.selectedAttributionDimension

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 0) {
                Button {
                    viewModel.selectAttributionDimension(.liquidity)
                } label: {
                    MetricLedgerColumn(
                        title: l10n.liquidityLabel,
                        displayValue: "\(MacroFormatting.safeInt(assessment.liquidityScore, min: 0, max: 100))",
                        rangeTag: "0–100",
                        normalizedProgress: assessment.liquidityScore / 100.0,
                        accent: assessment.liquidityScore >= 50 ? ObsidianTheme.emerald : ObsidianTheme.champagne,
                        isSelected: isExpanded && activeDim == .liquidity
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint(l10n.a11yAttributionToggleHint)

                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 4)

                Button {
                    viewModel.selectAttributionDimension(.growth)
                } label: {
                    MetricLedgerColumn(
                        title: l10n.growthLabel,
                        displayValue: String(format: "%+.0f", assessment.growthScore.isFinite ? assessment.growthScore : 0.0),
                        rangeTag: "-100..+100",
                        normalizedProgress: (assessment.growthScore + 100.0) / 200.0,
                        accent: assessment.growthScore >= 0 ? ObsidianTheme.emerald : ObsidianTheme.crimson,
                        isSelected: isExpanded && activeDim == .growth
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint(l10n.a11yAttributionToggleHint)

                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 4)

                Button {
                    viewModel.selectAttributionDimension(.stress)
                } label: {
                    MetricLedgerColumn(
                        title: l10n.stressLabel,
                        displayValue: "\(MacroFormatting.safeInt(assessment.stressScore, min: 0, max: 100))",
                        rangeTag: "0–100",
                        normalizedProgress: assessment.stressScore / 100.0,
                        accent: assessment.stressScore >= 58 ? ObsidianTheme.crimson : (assessment.stressScore >= 36 ? ObsidianTheme.champagne : ObsidianTheme.emerald),
                        isSelected: isExpanded && activeDim == .stress
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint(l10n.a11yAttributionToggleHint)
            }
            .fixedSize(horizontal: false, vertical: true)

            HairlineDivider()

            Button {
                viewModel.toggleAttributionDrawer()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                    Text(isExpanded ? l10n.factorBreakdownCollapse : l10n.factorBreakdownExpand)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .tracking(0.35)
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    Spacer(minLength: 6)
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .contentShape(Rectangle())
            }
            .buttonStyle(NoDimPillButtonStyle())
            .accessibilityHint(l10n.a11yAttributionToggleHint)
            .accessibilityIdentifier("radar_attribution_toggle")

            if isExpanded {
                regimeAttributionDrawer
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .obsidianCard(padding: 14, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private func attributionDimensionIdentifier(_ dim: RegimeScoreDimension) -> String {
        switch dim {
        case .liquidity: return "attribution_dim_liquidity"
        case .growth: return "attribution_dim_growth"
        case .stress: return "attribution_dim_stress"
        }
    }

    private var regimeAttributionDrawer: some View {
        let report = viewModel.regimeAttribution
        let activeDim = viewModel.selectedAttributionDimension
        let factors = report.factors(for: activeDim)
        let finiteDeltas = factors.map { abs($0.pointsDelta) }.filter(\.isFinite)
        let maxAbsDelta = max(finiteDeltas.max() ?? 1.0, 5.0)
        let triggers = Array(report.flipTriggers.prefix(2))

        return VStack(alignment: .leading, spacing: 12) {
            HairlineDivider()

            // Header + Liquidity Baseline Reference
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(l10n.attributionHeaderTitle)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)
                Spacer(minLength: 4)
                if activeDim == .liquidity {
                    Text("\(l10n.baselineScoreTag) \(MacroFormatting.safeInt(report.liquidityBaseline, min: 0, max: 100)) \(l10n.pointsUnit)")
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textMuted)
                }
            }

            // Segmented Dimension Pill Selector
            HStack(spacing: 4) {
                ForEach(RegimeScoreDimension.allCases) { dim in
                    let isSelected = activeDim == dim
                    Button {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.selectedAttributionDimension = dim
                        }
                    } label: {
                        Text(l10n.dimensionLabel(dim))
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isSelected ? ObsidianTheme.champagne : Color.clear)
                            )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier(attributionDimensionIdentifier(dim))
                }
            }
            .padding(3)
            .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
            )

            // Ranked Factor Contribution Rows
            VStack(spacing: 10) {
                ForEach(factors) { factor in
                    attributionFactorRow(
                        factor: factor,
                        dimension: activeDim,
                        maxAbsDelta: maxAbsDelta
                    )
                }
            }

            Text(l10n.attributionTapHint)
                .font(.system(size: 9.5, weight: .regular))
                .foregroundStyle(ObsidianTheme.textMuted)

            if !triggers.isEmpty {
                HairlineDivider()

                VStack(alignment: .leading, spacing: 10) {
                    Text(l10n.flipTriggersTitle)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(0.9)
                        .foregroundStyle(ObsidianTheme.champagne)

                    ForEach(Array(triggers.enumerated()), id: \.element.id) { index, trigger in
                        if index > 0 {
                            HairlineDivider()
                        }
                        flipTriggerRow(trigger: trigger, index: index)
                    }
                }
            }
        }
        .padding(.horizontal, 2)
    }

    private func attributionFactorRow(
        factor: RegimeFactorContribution,
        dimension: RegimeScoreDimension,
        maxAbsDelta: Double
    ) -> some View {
        let delta = factor.pointsDelta.isFinite ? factor.pointsDelta : 0.0
        let safeMaxAbs = (maxAbsDelta.isFinite && maxAbsDelta > 1e-6) ? maxAbsDelta : 5.0
        let rawFrac = abs(delta) / safeMaxAbs
        let frac = rawFrac.isFinite ? min(max(rawFrac, 0.04), 1.0) : 0.04
        let barColor: Color = {
            if dimension == .stress {
                return delta >= 0 ? ObsidianTheme.crimson : ObsidianTheme.emerald
            }
            if abs(delta) < 0.05 { return ObsidianTheme.textMuted }
            return delta > 0 ? ObsidianTheme.emerald : ObsidianTheme.crimson
        }()

        return Button {
            viewModel.selectAsset(factor.asset)
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(factor.asset.shortTicker)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .frame(minWidth: 40, alignment: .leading)

                    Text(factor.label(isChinese: l10n.isChinese))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)

                    Spacer(minLength: 4)

                    Text(factor.observedTag)
                        .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)

                    Text(String(format: "%+.1f", delta))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(barColor)
                        .frame(minWidth: 42, alignment: .trailing)
                }

                GeometryReader { geo in
                    let rawW = geo.size.width.isFinite ? geo.size.width : 20
                    let totalW = max(rawW, 20)
                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)

                        if dimension == .stress {
                            let fillW = max(totalW * CGFloat(frac), 4)
                            Capsule(style: .continuous)
                                .fill(barColor)
                                .frame(width: fillW.isFinite ? fillW : 4)
                        } else {
                            let halfW = totalW * 0.5
                            let rawBarW = max(halfW * CGFloat(frac), 3)
                            let barW = rawBarW.isFinite ? rawBarW : 3
                            let rawOffsetX = delta >= 0 ? halfW : (halfW - barW)
                            let offsetX = rawOffsetX.isFinite ? rawOffsetX : halfW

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
                }
                .frame(height: 3.5)
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(factor.asset.shortTicker) \(factor.label(isChinese: l10n.isChinese)), \(factor.observedTag)")
        .accessibilityValue("\(String(format: "%+.1f", delta)) \(l10n.pointsUnit)")
    }

    private func flipTriggerRow(trigger: RegimeFlipTrigger, index: Int) -> some View {
        let targetColor = ObsidianTheme.regimeColor(trigger.targetRegime)

        return HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(targetColor)
                        .frame(width: 5.5, height: 5.5)
                    Text(trigger.headline(isChinese: l10n.isChinese))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(trigger.condition(isChinese: l10n.isChinese))
                    .font(.system(size: 11, weight: .regular))
                    .lineSpacing(2)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                viewModel.applyFlipTriggerShock(trigger)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 9.5, weight: .semibold))
                    Text(l10n.simulateFlipButton)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                }
                .foregroundStyle(ObsidianTheme.champagneInk)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 10.5)
                .padding(.vertical, 6.5)
                .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
            }
            .buttonStyle(NoDimPillButtonStyle())
            .accessibilityIdentifier(index == 0 ? "radar_simulate_flip_button" : "radar_simulate_flip_button_\(index)")
        }
    }

    // MARK: - Macro Breadth & Cross-Market Depth Ribbon (8 Live Institutional Gauges)

    private var macroBreadthSection: some View {
        let metrics = assessment.breadthMetrics
        let columnStarts = Array(stride(from: 0, to: metrics.count, by: 2))

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 6) {
                Text(l10n.macroBreadthTitle)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
                Spacer(minLength: 4)
                Button {
                    viewModel.openYieldCurve()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chart.xyaxis.line")
                            .font(.system(size: 8.5, weight: .semibold))
                        Text(t("Yield Curve", "收益率曲线"))
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .lineLimit(1)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 7.5, weight: .bold))
                    }
                    .foregroundStyle(ObsidianTheme.champagne)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3.5)
                    .background(ObsidianTheme.champagne.opacity(0.10), in: Capsule(style: .continuous))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.5)
                    )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityLabel(t("Open US Treasury Yield Curve", "打开美债收益率曲线"))
                .accessibilityIdentifier("radar_breadth_curve_button")

                Text("\(metrics.count)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.champagne)
                    .contentTransition(.numericText())
                    .fixedSize(horizontal: true, vertical: false)
            }

            if horizontalSizeClass == .regular {
                // iPad Regular-Width: Adaptive 2×4 Unified Swiss Hairline Ledger
                VStack(spacing: 0) {
                    ForEach(Array(columnStarts.enumerated()), id: \.offset) { rowIdx, start in
                        if rowIdx > 0 {
                            HairlineDivider()
                        }
                        HStack(spacing: 0) {
                            breadthMetricCell(metrics[start])
                            if start + 1 < metrics.count {
                                HairlineDivider(axis: .vertical)
                                    .padding(.vertical, 6)
                                breadthMetricCell(metrics[start + 1])
                            } else {
                                Color.clear
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .obsidianCard(padding: 0, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
            } else {
                // iPhone Compact-Width: Sleek 2-Row Horizontal Scroll Deck (4×2 gauges, zero truncation & compact vertical profile)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(columnStarts.enumerated()), id: \.offset) { _, start in
                            VStack(spacing: 0) {
                                breadthMetricCell(metrics[start])
                                if start + 1 < metrics.count {
                                    HairlineDivider()
                                    breadthMetricCell(metrics[start + 1])
                                }
                            }
                            .frame(width: 174)
                            .obsidianCard(padding: 0, cornerRadius: 18, background: ObsidianTheme.milledGraphite)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .scrollClipDisabled()
            }
        }
        .accessibilityIdentifier("radar_breadth_ribbon")
    }

    private func breadthMetricCell(_ metric: MacroBreadthMetric) -> some View {
        let statusColor: Color = {
            if metric.isElevatedStress {
                return ObsidianTheme.crimson
            }
            if metric.isConstructive {
                return ObsidianTheme.emerald
            }
            return ObsidianTheme.champagne
        }()

        return Button {
            quickInspectorAsset = metric.linkedAsset
            viewModel.openSpreadRatio(breadthID: metric.id)
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .center, spacing: 5) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 5, height: 5)
                    Text(metric.code)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(0.55)
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textMuted.opacity(0.75))
                }

                Text(metric.valueText)
                    .font(.system(size: 18, weight: .semibold, design: .default))
                    .tracking(-0.35)
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
                    .contentTransition(.numericText())

                Text(metric.title(isChinese: l10n.isChinese))
                    .font(.system(size: 10.5, weight: .regular))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(metric.status(isChinese: l10n.isChinese))
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(statusColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(metric.title(isChinese: l10n.isChinese)), \(metric.valueText), \(metric.status(isChinese: l10n.isChinese))")
        .accessibilityHint(t("Opens 30-day spread and ratio chart", "打开30日利差与比值图表"))
        .accessibilityIdentifier("breadth_metric_\(metric.id)")
    }

    // MARK: - Divergence Alerts

    private var divergencesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(l10n.divergenceSectionTitle)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .tracking(1.1)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                Spacer()
                Text("\(assessment.divergences.count)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.champagne)
            }

            VStack(spacing: 10) {
                ForEach(assessment.divergences.prefix(3)) { signal in
                    DivergenceSignalCard(signal: signal, l10n: l10n) {
                        quickInspectorAsset = signal.primaryAsset
                        viewModel.selectAsset(signal.primaryAsset)
                    }
                }
            }
        }
    }

    // MARK: - v1.04 iPad Dual-Pane Inline Quick Inspector Card

    private var quickInspectorCandidates: [MacroAssetID] {
        let seeds: [MacroAssetID] = viewModel.pinnedAssets + [.us10y, .gold, .ndx, .btc, .usdjpy, .vix, .silver, .nikkei]
        var seen = Set<MacroAssetID>()
        var result: [MacroAssetID] = []
        for asset in seeds where seen.insert(asset).inserted {
            result.append(asset)
            if result.count >= 8 { break }
        }
        return result
    }

    private var iPadQuickInspectorCard: some View {
        let quote = viewModel.quote(for: quickInspectorAsset)
        let rawRSI = TechnicalIndicators.relativeStrengthIndex(points: quote.history, period: 14)
        let rawZScore = TechnicalIndicators.zScore30D(points: quote.history, spotPrice: quote.price)
        let rsi = rawRSI.isFinite ? rawRSI : 50.0
        let finiteZ = rawZScore.isFinite ? rawZScore : 0.0
        let zScore = abs(finiteZ) < 0.005 ? 0.0 : finiteZ
        let delta1DColor = ObsidianTheme.deltaColor(quote.change1D)
        let delta30DColor = ObsidianTheme.deltaColor(quote.change30DPercent)
        let rsiColor: Color = rsi >= 70.0 ? ObsidianTheme.crimson : (rsi <= 30.0 ? ObsidianTheme.emerald : ObsidianTheme.champagne)
        let zColor: Color = abs(zScore) >= 1.5
            ? (zScore > 0 ? ObsidianTheme.emerald : ObsidianTheme.crimson)
            : ObsidianTheme.textPrimary

        let points = quote.history.filter(\.close.isFinite)
        let closes = points.map(\.close)
        let safePrice = quote.price.isFinite ? quote.price : (closes.last ?? 0.0)
        let rawMin = closes.min() ?? safePrice
        let rawMax = closes.max() ?? safePrice
        let span = max(rawMax - rawMin, max(abs(safePrice) * 0.005, 0.01))
        let yLow = rawMin - span * 0.14
        let yHigh = rawMax + span * 0.14

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.ipadQuickInspectorTitle)
                        .font(ObsidianTypography.monographEyebrow)
                        .tracking(1.0)
                        .foregroundStyle(ObsidianTheme.champagne)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)
                    Text("\(quickInspectorAsset.shortTicker) · \(l10n.assetName(quickInspectorAsset))")
                        .font(ObsidianTypography.editorialSubhead)
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }

                Spacer(minLength: 6)

                Button {
                    viewModel.selectAsset(quickInspectorAsset)
                } label: {
                    HStack(spacing: 4.5) {
                        Text(l10n.ipadOpenFullDetail)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .lineLimit(1)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 9.5, weight: .bold))
                    }
                    .foregroundStyle(ObsidianTheme.champagneInk)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6.5)
                    .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
                }
                .buttonStyle(NoDimPillButtonStyle())
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
                .accessibilityIdentifier("ipad_quick_inspector_open_detail")
            }

            // Quick Benchmark Switcher Strip
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5.5) {
                    ForEach(quickInspectorCandidates) { candidate in
                        let isSelected = candidate == quickInspectorAsset
                        Button {
                            HapticsManager.shared.playSelection()
                            withAnimation(ObsidianMotion.horologySnap) {
                                quickInspectorAsset = candidate
                            }
                        } label: {
                            Text(candidate.shortTicker)
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                                .lineLimit(1)
                                .fixedSize()
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4.5)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(isSelected ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                                )
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(isSelected ? Color.clear : ObsidianTheme.hairline, lineWidth: 0.5)
                                )
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier("ipad_inspector_chip_\(candidate.shortTicker)")
                    }
                }
                .padding(.vertical, 1)
            }
            .contentMargins(.horizontal, 15, for: .scrollContent)
            .clipped()
            .mask {
                HStack(spacing: 0) {
                    LinearGradient(
                        colors: [Color.white.opacity(0), Color.white],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 10)
                    Color.white
                    LinearGradient(
                        colors: [Color.white, Color.white.opacity(0)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 10)
                }
            }
            .padding(.horizontal, -15)

            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(MacroFormatting.price(quote.price, asset: quickInspectorAsset, compact: false))
                            .font(.system(size: 28, weight: .light, design: .default))
                            .tracking(-0.6)
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.76)
                            .contentTransition(.numericText())

                        if CurrencyConversionEngine.supports(quickInspectorAsset),
                           viewModel.preferredCurrency != .usd,
                           let conversion = viewModel.convertedValuation(for: quickInspectorAsset) {
                            let gramCaption = conversion.gramCaption(isChinese: l10n.isChinese)
                            VStack(alignment: .leading, spacing: 1.5) {
                                Text(conversion.formattedPrice)
                                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundStyle(ObsidianTheme.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.78)
                                    .contentTransition(.numericText())

                                if let gramCaption, !gramCaption.isEmpty {
                                    Text(gramCaption)
                                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                                        .monospacedDigit()
                                        .foregroundStyle(ObsidianTheme.champagne)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.78)
                                        .contentTransition(.numericText())
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(ObsidianTheme.champagne.opacity(0.11))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.6)
                            )
                            .accessibilityIdentifier("ipad_inspector_currency_chip")
                        }
                    }

                    Text(l10n.categoryTitle(quickInspectorAsset.category))
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .tracking(0.6)
                        .foregroundStyle(ObsidianTheme.categoryAccent(quickInspectorAsset.category))
                }

                Spacer(minLength: 8)

                if points.count >= 2 && yLow.isFinite && yHigh.isFinite && yLow < yHigh {
                    Chart(points) { point in
                        AreaMark(
                            x: .value("T", point.date),
                            yStart: .value("Low", yLow),
                            yEnd: .value("Close", point.close)
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [delta30DColor.opacity(0.22), delta30DColor.opacity(0.0)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                        LineMark(
                            x: .value("T", point.date),
                            y: .value("Close", point.close)
                        )
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 1.7, lineCap: .round))
                        .foregroundStyle(delta30DColor)
                    }
                    .chartXAxis(.hidden)
                    .chartYAxis(.hidden)
                    .chartYScale(domain: yLow...yHigh)
                    .id(quickInspectorAsset)
                    .transaction { $0.animation = nil }
                    .frame(width: 148, height: 42)
                }
            }

            HairlineDivider()

            HStack(spacing: 0) {
                quickInspectorStatCell(
                    label: l10n.detailRsiLabel,
                    value: String(format: "%.1f", rsi),
                    color: rsiColor
                )
                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 2)
                quickInspectorStatCell(
                    label: l10n.detailZScoreLabel,
                    value: String(format: "%+.2fσ", zScore),
                    color: zColor
                )
                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 2)
                quickInspectorStatCell(
                    label: l10n.oneDayLabel,
                    value: MacroFormatting.primaryDelta(for: quote),
                    color: delta1DColor
                )
                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 2)
                quickInspectorStatCell(
                    label: l10n.thirtyDayLabel,
                    value: MacroFormatting.signedPercent(quote.change30DPercent, decimals: 1),
                    color: delta30DColor
                )
            }
            .fixedSize(horizontal: false, vertical: true)

            HairlineDivider()

            iPadInspectorQuickActionsRow
        }
        .obsidianCard(
            padding: 16,
            cornerRadius: 20,
            accentBorder: ObsidianTheme.champagneHairline,
            background: ObsidianTheme.milledGraphite
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("radar_ipad_quick_inspector")
    }

    private var iPadInspectorQuickActionsRow: some View {
        let opponent = defaultDuelOpponent(for: quickInspectorAsset)
        let needsRitual = !viewModel.hasCheckedInToday

        return HStack(spacing: 8) {
            Button {
                viewModel.openDuel(assetA: quickInspectorAsset, assetB: opponent)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                    Text(t(
                        "PK Duel · \(quickInspectorAsset.shortTicker) vs \(opponent.shortTicker)",
                        "资产 PK · \(quickInspectorAsset.shortTicker) vs \(opponent.shortTicker)"
                    ))
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.74)
                }
                .padding(.horizontal, 10)
                .frame(height: 32)
                .frame(maxWidth: .infinity)
                .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.6)
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(NoDimPillButtonStyle())
            .accessibilityLabel(t(
                "Compare \(quickInspectorAsset.shortTicker) versus \(opponent.shortTicker)",
                "对比 \(quickInspectorAsset.shortTicker) 与 \(opponent.shortTicker)"
            ))
            .accessibilityIdentifier("ipad_inspector_duel_button")

            Button {
                viewModel.openRitual()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "sun.horizon")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                    Text(needsRitual ? t("60s Ritual", "60 秒晨间仪式") : t("60s Ritual · Done", "晨间仪式 · 已打卡"))
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.74)
                    if needsRitual {
                        Circle()
                            .fill(ObsidianTheme.champagne)
                            .frame(width: 5, height: 5)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.horizontal, 10)
                .frame(height: 32)
                .frame(maxWidth: .infinity)
                .background(
                    Capsule(style: .continuous)
                        .fill(needsRitual ? ObsidianTheme.champagne.opacity(0.11) : ObsidianTheme.anodizedSlate)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(
                            needsRitual ? ObsidianTheme.champagne.opacity(0.42) : ObsidianTheme.hairline,
                            lineWidth: 0.6
                        )
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(NoDimPillButtonStyle())
            .accessibilityLabel(t("Open 60-Second Morning Ritual", "打开 60 秒晨间仪式"))
            .accessibilityIdentifier("ipad_inspector_ritual_button")
        }
    }

    private func defaultDuelOpponent(for asset: MacroAssetID) -> MacroAssetID {
        if let peer = asset.correlatedPeers.first(where: { $0 != asset }) {
            return peer
        }
        return asset == .gold ? .btc : .gold
    }

    private func iPadMiniYieldCurveCard(curve: YieldCurveSnapshot) -> some View {
        let shapeColor = yieldCurveShapeColor(curve.shape)
        let slopeColor = spread10Y3MColor(curve.spread10Y3MBps)
        let slopeText = compactWholeBp(curve.spread10Y3MBps)
        let shapeLabel = curve.shape.label(isChinese: l10n.isChinese)

        return Button {
            viewModel.openYieldCurve()
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t("US TREASURY CURVE", "美债收益率曲线"))
                            .font(ObsidianTypography.monographEyebrow)
                            .tracking(0.95)
                            .foregroundStyle(ObsidianTheme.champagne)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
                        HStack(spacing: 5) {
                            Text("10Y–3M")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(ObsidianTheme.textSecondary)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                            Text(slopeText)
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(slopeColor)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .contentTransition(.numericText())
                        }
                    }

                    Spacer(minLength: 6)

                    HStack(spacing: 4.5) {
                        Circle()
                            .fill(shapeColor)
                            .frame(width: 5, height: 5)
                        Text(shapeLabel)
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(shapeColor)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                    }
                    .padding(.horizontal, 8.5)
                    .padding(.vertical, 4)
                    .background(shapeColor.opacity(0.12), in: Capsule(style: .continuous))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(shapeColor.opacity(0.30), lineWidth: 0.5)
                    )
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.textMuted)
                }

                miniYieldCurveSparkline(points: curve.points)
                    .frame(height: 36)

                HStack(spacing: 0) {
                    ForEach(Array(curve.points.enumerated()), id: \.element.id) { index, point in
                        if index > 0 {
                            HairlineDivider(axis: .vertical)
                                .padding(.vertical, 2)
                        }
                        VStack(spacing: 2) {
                            Text(point.label)
                                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                .tracking(0.4)
                                .foregroundStyle(ObsidianTheme.textMuted)
                                .lineLimit(1)
                            Text(String(format: "%.2f%%", point.currentYield.isFinite ? point.currentYield : 0.0))
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(ObsidianTheme.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                                .contentTransition(.numericText())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 4)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .obsidianCard(
                padding: 14,
                cornerRadius: 18,
                accentBorder: ObsidianTheme.hairline,
                background: ObsidianTheme.milledGraphite
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(t("US Treasury Yield Curve", "美债收益率曲线")), 10Y-3M \(slopeText), \(shapeLabel)")
        .accessibilityHint(t("Opens interactive 4-tenor yield curve", "打开四期限交互式美债曲线"))
        .accessibilityIdentifier("radar_ipad_mini_yield_curve")
    }

    private func miniYieldCurveSparkline(points: [YieldCurveTenorPoint]) -> some View {
        Canvas { context, size in
            let padX: CGFloat = 10
            let padY: CGFloat = 6
            guard points.count >= 2, size.width > padX * 2 + 2, size.height > padY * 2 + 2 else { return }
            let currentValues = points.map { $0.currentYield.isFinite ? $0.currentYield : 0.0 }
            let priorValues = points.map { $0.prior30DYield.isFinite ? $0.prior30DYield : 0.0 }
            let allValues = currentValues + priorValues
            let rawMin = allValues.min() ?? 0.0
            let rawMax = allValues.max() ?? 0.0
            let rawSpan = rawMax - rawMin
            let span = max(rawSpan, 0.25)
            let minBound = rawMin - (span - rawSpan) * 0.5

            let plotW = size.width - padX * 2
            let plotH = size.height - padY * 2
            let denom = CGFloat(max(points.count - 1, 1))

            let midY = padY + plotH * 0.5
            var midLine = Path()
            midLine.move(to: CGPoint(x: padX, y: midY))
            midLine.addLine(to: CGPoint(x: padX + plotW, y: midY))
            context.stroke(
                midLine,
                with: .color(ObsidianTheme.hairline),
                style: StrokeStyle(lineWidth: 0.6, dash: [2, 3])
            )

            var priorPts: [CGPoint] = []
            var currentPts: [CGPoint] = []
            priorPts.reserveCapacity(points.count)
            currentPts.reserveCapacity(points.count)
            for idx in 0..<points.count {
                let x = padX + plotW * (CGFloat(idx) / denom)
                let priorNorm = min(max((priorValues[idx] - minBound) / span, 0.0), 1.0)
                let currNorm = min(max((currentValues[idx] - minBound) / span, 0.0), 1.0)
                priorPts.append(CGPoint(x: x, y: padY + plotH * CGFloat(1.0 - priorNorm)))
                currentPts.append(CGPoint(x: x, y: padY + plotH * CGFloat(1.0 - currNorm)))
            }

            if let firstPrior = priorPts.first {
                var priorPath = Path()
                priorPath.move(to: firstPrior)
                for pt in priorPts.dropFirst() {
                    priorPath.addLine(to: pt)
                }
                context.stroke(
                    priorPath,
                    with: .color(ObsidianTheme.textSecondary.opacity(0.52)),
                    style: StrokeStyle(lineWidth: 1.0, lineCap: .round, lineJoin: .round, dash: [3, 2.5])
                )
            }

            if let firstCurr = currentPts.first, let lastCurr = currentPts.last {
                var areaPath = Path()
                areaPath.move(to: CGPoint(x: firstCurr.x, y: padY + plotH))
                for pt in currentPts {
                    areaPath.addLine(to: pt)
                }
                areaPath.addLine(to: CGPoint(x: lastCurr.x, y: padY + plotH))
                areaPath.closeSubpath()
                context.fill(
                    areaPath,
                    with: .linearGradient(
                        Gradient(colors: [ObsidianTheme.champagne.opacity(0.18), Color.clear]),
                        startPoint: CGPoint(x: 0, y: padY),
                        endPoint: CGPoint(x: 0, y: padY + plotH)
                    )
                )

                var linePath = Path()
                linePath.move(to: firstCurr)
                for pt in currentPts.dropFirst() {
                    linePath.addLine(to: pt)
                }
                context.stroke(
                    linePath,
                    with: .color(ObsidianTheme.champagne),
                    style: StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round)
                )

                for pt in currentPts {
                    let outer = CGRect(x: pt.x - 2.8, y: pt.y - 2.8, width: 5.6, height: 5.6)
                    context.fill(Path(ellipseIn: outer), with: .color(ObsidianTheme.champagne))
                    let inner = CGRect(x: pt.x - 1.0, y: pt.y - 1.0, width: 2.0, height: 2.0)
                    context.fill(Path(ellipseIn: inner), with: .color(ObsidianTheme.champagneInk))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func quickInspectorStatCell(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .tracking(0.5)
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
            Text(value)
                .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
    }

    // MARK: - 36-Asset Global Pulse Grid / Translucent Heatmap

    private func assetPulseGridSection(visibleAssets: [MacroAssetID]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                Text(l10n.livePulseGridTitle)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .tracking(1.1)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                Spacer()
                if !viewModel.pinnedAssets.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 8.5))
                            .foregroundStyle(ObsidianTheme.champagne)
                        Text("\(viewModel.pinnedAssets.count)")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.champagne)
                    }
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 2)
                    .background(ObsidianTheme.champagne.opacity(0.10), in: Capsule(style: .continuous))
                }
                if viewModel.snapshot.liveCount > 0 {
                    Text("\(viewModel.snapshot.liveCount)/\(viewModel.snapshot.totalCount) \(l10n.liveFeedsCountSuffix)")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.emerald)
                } else {
                    Text(l10n.pullToRefreshHint)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                }
            }

            // Display Mode (Grid / Heatmap) + Instant Metric Period (1D / 30D) Switcher
            HStack(spacing: 8) {
                HStack(spacing: 3) {
                    modeSegmentButton(
                        title: l10n.radarModeGrid,
                        icon: "square.grid.2x2",
                        selected: viewModel.radarDisplayMode == .grid,
                        id: "radar_mode_grid"
                    ) {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.radarDisplayMode = .grid
                        }
                    }

                    modeSegmentButton(
                        title: l10n.radarModeHeatmap,
                        icon: "square.grid.3x3.fill",
                        selected: viewModel.radarDisplayMode == .heatmap,
                        id: "radar_mode_heatmap"
                    ) {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.radarDisplayMode = .heatmap
                        }
                    }
                }
                .padding(3)
                .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                )

                Spacer(minLength: 6)

                HStack(spacing: 3) {
                    metricTogglePill(
                        title: l10n.oneDayLabel,
                        selected: viewModel.radarMetricPeriod == .oneDay,
                        id: "radar_metric_1d"
                    ) {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.radarMetricPeriod = .oneDay
                        }
                    }

                    metricTogglePill(
                        title: l10n.thirtyDayLabel,
                        selected: viewModel.radarMetricPeriod == .thirtyDay,
                        id: "radar_metric_30d"
                    ) {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.radarMetricPeriod = .thirtyDay
                        }
                    }
                }
                .padding(3)
                .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                )
            }

            // v1.06 Institutional Watchlist Desk Switcher (8 Curated Macro Desks + Custom Desks)
            watchlistDeskSwitcher(visibleCount: visibleAssets.count)

            // 36-Benchmark 8-Class Asset Category Filter Strip
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    categoryFilterPill(
                        title: l10n.assetCategoryAll,
                        selected: viewModel.radarCategoryFilter == nil,
                        id: "radar_cat_all"
                    ) {
                        HapticsManager.shared.playSelection()
                        withAnimation(ObsidianTheme.horologySpring) {
                            viewModel.radarCategoryFilter = nil
                        }
                    }

                    ForEach(AssetCategory.allCases) { category in
                        categoryFilterPill(
                            title: l10n.categoryTitle(category),
                            selected: viewModel.radarCategoryFilter == category,
                            id: "radar_cat_\(category.rawValue)"
                        ) {
                            HapticsManager.shared.playSelection()
                            withAnimation(ObsidianTheme.horologySpring) {
                                viewModel.radarCategoryFilter = (viewModel.radarCategoryFilter == category) ? nil : category
                            }
                        }
                    }
                }
                .padding(.vertical, 1)
            }
            .contentMargins(.trailing, horizontalSizeClass == .regular ? 14 : 0, for: .scrollContent)
            .scrollClipDisabled(horizontalSizeClass != .regular)
            .overlay(alignment: .trailing) {
                if horizontalSizeClass == .regular {
                    LinearGradient(
                        colors: [ObsidianTheme.bgDeep.opacity(0), ObsidianTheme.bgDeep],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 14)
                    .allowsHitTesting(false)
                }
            }

            if visibleAssets.isEmpty {
                let isPinnedEmpty = viewModel.activeCustomDeskID == nil
                    && viewModel.activeWatchlistDesk == .pinned
                    && viewModel.pinnedAssets.isEmpty
                HStack(spacing: 8) {
                    Image(systemName: isPinnedEmpty ? "star" : "line.3.horizontal.decrease.circle")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ObsidianTheme.champagne)
                    Text(
                        isPinnedEmpty
                            ? l10n.watchlistPinnedEmptyHint
                            : (l10n.isChinese ? "当前投研桌面与分类暂无匹配标的。" : "No benchmarks match this desk and sector filter.")
                    )
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ObsidianTheme.milledGraphite, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.55)
                )
                .accessibilityIdentifier("radar_watchlist_empty_hint")
            } else if viewModel.radarDisplayMode == .grid {
                LazyVGrid(columns: gridColumns, spacing: 12) {
                    ForEach(visibleAssets) { assetID in
                        let quote = viewModel.quote(for: assetID)
                        AssetPulseTile(
                            quote: quote,
                            metricPeriod: viewModel.radarMetricPeriod,
                            isPinned: viewModel.isPinned(assetID),
                            hasNote: viewModel.hasNote(for: assetID),
                            l10n: l10n,
                            onTap: {
                                quickInspectorAsset = assetID
                                viewModel.selectAsset(assetID)
                            },
                            onTogglePin: { viewModel.togglePin(assetID) }
                        )
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text(l10n.heatmapHint)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    LazyVGrid(columns: heatmapColumns, spacing: 10) {
                        ForEach(visibleAssets) { assetID in
                            let quote = viewModel.quote(for: assetID)
                            AssetHeatmapTile(
                                quote: quote,
                                metricPeriod: viewModel.radarMetricPeriod,
                                isPinned: viewModel.isPinned(assetID),
                                hasNote: viewModel.hasNote(for: assetID),
                                l10n: l10n,
                                onTap: {
                                    quickInspectorAsset = assetID
                                    viewModel.selectAsset(assetID)
                                },
                                onTogglePin: { viewModel.togglePin(assetID) }
                            )
                        }
                    }
                }
                .transition(.opacity)
            }
        }
    }

    private func watchlistDeskSwitcher(visibleCount: Int) -> some View {
        let activeDesk = viewModel.activeWatchlistDesk
        let activeCustomDeskID = viewModel.activeCustomDeskID
        let activeCustomDesk = viewModel.activeCustomDesk

        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(l10n.watchlistDeskHeader)
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .tracking(0.85)
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Text("\(visibleCount)/\(MacroAssetID.allCases.count)")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.champagne)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(MacroWatchlistDesk.allCases) { desk in
                        let isSelected = activeCustomDeskID == nil && activeDesk == desk
                        let deskCount = desk == .all24
                            ? MacroAssetID.allCases.count
                            : desk.assets(pinned: viewModel.pinnedAssets).count

                        Button {
                            viewModel.selectWatchlistDesk(desk)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: desk.iconName)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(isSelected ? ObsidianTheme.champagne : ObsidianTheme.textMuted)

                                Text(desk.title(isChinese: l10n.isChinese))
                                    .font(.system(size: 10.5, weight: isSelected ? .semibold : .medium))
                                    .foregroundStyle(isSelected ? ObsidianTheme.textPrimary : ObsidianTheme.textSecondary)
                                    .lineLimit(1)

                                if desk != .all24 {
                                    Text("\(deskCount)")
                                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                        .monospacedDigit()
                                        .foregroundStyle(isSelected ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
                                        .lineLimit(1)
                                }
                            }
                            .padding(.horizontal, 10.5)
                            .padding(.vertical, 6)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isSelected ? ObsidianTheme.champagne.opacity(0.13) : ObsidianTheme.milledGraphite)
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(
                                        isSelected ? ObsidianTheme.champagne.opacity(0.65) : ObsidianTheme.hairline,
                                        lineWidth: isSelected ? 0.85 : 0.55
                                    )
                            )
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                        .accessibilityLabel("\(desk.title(isChinese: l10n.isChinese)), \(deskCount)")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier("radar_desk_\(desk.rawValue)")
                    }

                    ForEach(viewModel.customDesks) { customDesk in
                        let isSelected = activeCustomDeskID == customDesk.id

                        Button {
                            viewModel.selectCustomDesk(customDesk.id)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: customDesk.iconName)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(isSelected ? ObsidianTheme.champagne : ObsidianTheme.textMuted)

                                Text(customDesk.name)
                                    .font(.system(size: 10.5, weight: isSelected ? .semibold : .medium))
                                    .foregroundStyle(isSelected ? ObsidianTheme.textPrimary : ObsidianTheme.textSecondary)
                                    .lineLimit(1)

                                Text("\(customDesk.assets.count)")
                                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundStyle(isSelected ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 10.5)
                            .padding(.vertical, 6)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isSelected ? ObsidianTheme.champagne.opacity(0.13) : ObsidianTheme.milledGraphite)
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(
                                        isSelected ? ObsidianTheme.champagne.opacity(0.65) : ObsidianTheme.hairline,
                                        lineWidth: isSelected ? 0.85 : 0.55
                                    )
                            )
                        }
                        .buttonStyle(NoDimPillButtonStyle())
                        .accessibilityLabel("\(customDesk.name), \(customDesk.assets.count)")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier("radar_custom_desk_\(customDesk.id)")
                    }

                    Button {
                        viewModel.openCustomDeskComposer()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                                .font(.system(size: 9.5, weight: .bold))
                            Text(t("New", "新建"))
                                .font(.system(size: 10.5, weight: .semibold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(ObsidianTheme.champagne)
                        .padding(.horizontal, 10.5)
                        .padding(.vertical, 6)
                        .background(
                            Capsule(style: .continuous)
                                .fill(ObsidianTheme.champagne.opacity(0.08))
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(ObsidianTheme.champagneHairline, style: StrokeStyle(lineWidth: 0.75, dash: [3, 2]))
                        )
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityLabel(t("New custom watchlist desk", "新建自定义投研桌面"))
                    .accessibilityIdentifier("radar_new_desk_button")
                }
                .padding(.vertical, 1)
            }
            .contentMargins(.trailing, horizontalSizeClass == .regular ? 14 : 0, for: .scrollContent)
            .scrollClipDisabled(horizontalSizeClass != .regular)
            .overlay(alignment: .trailing) {
                if horizontalSizeClass == .regular {
                    LinearGradient(
                        colors: [ObsidianTheme.bgDeep.opacity(0), ObsidianTheme.bgDeep],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 14)
                    .allowsHitTesting(false)
                }
            }

            if let activeCustomDesk {
                Text(t(
                    "Custom desk · \(activeCustomDesk.assets.count) curated benchmarks",
                    "自定义桌面 · 已收录 \(activeCustomDesk.assets.count) 项标的"
                ))
                .font(.system(size: 10.5, weight: .regular))
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .transition(.opacity)
            } else if activeDesk != .all24 {
                Text(activeDesk.subtitle(isChinese: l10n.isChinese))
                    .font(.system(size: 10.5, weight: .regular))
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            }
        }
    }

    private func categoryFilterPill(
        title: String,
        selected: Bool,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .tracking(0.35)
                .foregroundStyle(selected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                .lineLimit(1)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(
                    Capsule(style: .continuous)
                        .fill(selected ? ObsidianTheme.champagne : ObsidianTheme.anodizedSlate)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(selected ? Color.clear : ObsidianTheme.hairline, lineWidth: 0.5)
                )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private func modeSegmentButton(
        title: String,
        icon: String,
        selected: Bool,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                Text(title)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .lineLimit(1)
            }
            .foregroundStyle(selected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5.5)
            .background(
                Capsule(style: .continuous)
                    .fill(selected ? ObsidianTheme.champagne : Color.clear)
            )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private func metricTogglePill(
        title: String,
        selected: Bool,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(selected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(selected ? ObsidianTheme.champagne : Color.clear)
                )
        }
        .buttonStyle(NoDimPillButtonStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }
}

// MARK: - Borderless Engraved Sapphire 4-Quadrant Compass with 30D Trajectory Trail

private struct RegimeCompassCanvas: View {
    let coordinate: QuadrantCoordinate
    let liveCoordinate: QuadrantCoordinate
    let regime: MacroRegime
    let trajectory: [RegimeTrajectoryPoint]
    let selectedIndex: Int?
    let l10n: L10n

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let isLight = colorScheme == .light
        let dialInk: Color = ObsidianTheme.textPrimary

        GeometryReader { proxy in
            let size = proxy.size
            let padX: CGFloat = 14
            let padY: CGFloat = 20
            let plotRect = CGRect(
                x: padX,
                y: padY,
                width: max(size.width - padX * 2, 20),
                height: max(size.height - padY * 2, 20)
            )
            let center = CGPoint(x: plotRect.midX, y: plotRect.midY)
            let beaconPoint = mappedPoint(for: coordinate, in: plotRect)
            let livePoint = mappedPoint(for: liveCoordinate, in: plotRect)
            let mappedTrail: [CGPoint] = trajectory.map { mappedPoint(for: $0.coordinate, in: plotRect) }
            let accent = ObsidianTheme.regimeColor(regime)

            ZStack {
                Canvas { context, _ in
                    let halfW = plotRect.width / 2
                    let halfH = plotRect.height / 2
                    let maxRadius = min(halfW, halfH) * 0.94

                    // Soft ambient radial glow behind active beacon (borderless, adapts cleanly to Light Ivory & Dark Obsidian)
                    let glowRadius = max(plotRect.width, plotRect.height) * 0.42
                    context.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .radialGradient(
                            Gradient(colors: [
                                accent.opacity(isLight ? 0.13 : 0.15),
                                accent.opacity(isLight ? 0.025 : 0.03),
                                Color.clear
                            ]),
                            center: beaconPoint,
                            startRadius: 2,
                            endRadius: glowRadius
                        )
                    )

                    // Concentric engraved sapphire watch-dial rings
                    for factor in [0.34, 0.67, 1.0] {
                        let r = maxRadius * factor
                        let ringRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                        let ringAlpha = isLight
                            ? (factor == 1.0 ? 0.15 : 0.085)
                            : (factor == 1.0 ? 0.095 : 0.055)
                        context.stroke(
                            Path(ellipseIn: ringRect),
                            with: .color(dialInk.opacity(ringAlpha)),
                            style: StrokeStyle(lineWidth: 0.65, dash: factor < 1.0 ? [2, 4] : [])
                        )
                    }

                    // Engraved radial horology dial graduation ticks around outer sapphire ring
                    drawRadialDialTicks(
                        in: context,
                        center: center,
                        radius: maxRadius,
                        dialInk: dialInk,
                        isLight: isLight
                    )

                    // Fine fading orthogonal crosshairs
                    let axisAlpha = isLight ? 0.18 : 0.13
                    var hAxis = Path()
                    hAxis.move(to: CGPoint(x: plotRect.minX, y: center.y))
                    hAxis.addLine(to: CGPoint(x: plotRect.maxX, y: center.y))
                    context.stroke(
                        hAxis,
                        with: .linearGradient(
                            Gradient(colors: [Color.clear, dialInk.opacity(axisAlpha), dialInk.opacity(axisAlpha), Color.clear]),
                            startPoint: CGPoint(x: plotRect.minX, y: center.y),
                            endPoint: CGPoint(x: plotRect.maxX, y: center.y)
                        ),
                        lineWidth: 0.65
                    )

                    var vAxis = Path()
                    vAxis.move(to: CGPoint(x: center.x, y: plotRect.minY))
                    vAxis.addLine(to: CGPoint(x: center.x, y: plotRect.maxY))
                    context.stroke(
                        vAxis,
                        with: .linearGradient(
                            Gradient(colors: [Color.clear, dialInk.opacity(axisAlpha), dialInk.opacity(axisAlpha), Color.clear]),
                            startPoint: CGPoint(x: center.x, y: plotRect.minY),
                            endPoint: CGPoint(x: center.x, y: plotRect.maxY)
                        ),
                        lineWidth: 0.65
                    )

                    // Origin precision crosshair jewel
                    let originRect = CGRect(x: center.x - 2.2, y: center.y - 2.2, width: 4.4, height: 4.4)
                    context.fill(Path(ellipseIn: originRect), with: .color(dialInk.opacity(isLight ? 0.34 : 0.28)))

                    // Delicate dashed vector ray from origin to active coordinate
                    var vectorRay = Path()
                    vectorRay.move(to: center)
                    vectorRay.addLine(to: beaconPoint)
                    context.stroke(
                        vectorRay,
                        with: .color(accent.opacity(isLight ? 0.36 : 0.26)),
                        style: StrokeStyle(lineWidth: 0.85, dash: [2.5, 3.5])
                    )

                    // 30-Day Regime Trajectory Trail (curved Satin Champagne Gold spline + checkpoint nodes + arrowhead)
                    if mappedTrail.count >= 2 {
                        let trailPath = smoothTrajectoryPath(through: mappedTrail)
                        let startPt = mappedTrail[0]
                        let endPt = mappedTrail[mappedTrail.count - 1]

                        // Subtle outer satin aura
                        context.stroke(
                            trailPath,
                            with: .linearGradient(
                                Gradient(colors: [
                                    ObsidianTheme.champagne.opacity(isLight ? 0.12 : 0.06),
                                    accent.opacity(isLight ? 0.26 : 0.22)
                                ]),
                                startPoint: startPt,
                                endPoint: endPt
                            ),
                            style: StrokeStyle(lineWidth: 4.2, lineCap: .round, lineJoin: .round)
                        )

                        // Crisp Satin Champagne Gold core filament
                        context.stroke(
                            trailPath,
                            with: .linearGradient(
                                Gradient(colors: [
                                    ObsidianTheme.champagne.opacity(isLight ? 0.55 : 0.36),
                                    ObsidianTheme.champagne.opacity(isLight ? 0.90 : 0.82),
                                    accent.opacity(0.95)
                                ]),
                                startPoint: startPt,
                                endPoint: endPt
                            ),
                            style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round)
                        )

                        let histCount = max(mappedTrail.count - 1, 1)
                        for idx in 0..<(mappedTrail.count - 1) {
                            let pt = mappedTrail[idx]
                            let progress = Double(idx) / Double(histCount)
                            let isScrubbed = selectedIndex == idx
                            let radius = CGFloat(isScrubbed ? 3.2 : (1.9 + progress * 1.0))
                            let dotAlpha = isScrubbed ? 0.98 : (0.38 + progress * 0.52)
                            let dotColor = (idx == 0 || isScrubbed) ? ObsidianTheme.champagne : accent
                            let dotRect = CGRect(x: pt.x - radius, y: pt.y - radius, width: radius * 2, height: radius * 2)
                            context.fill(Path(ellipseIn: dotRect), with: .color(dotColor.opacity(dotAlpha)))
                            if idx == 0 || isScrubbed {
                                let haloR: CGFloat = isScrubbed ? 6.0 : 4.5
                                let haloRect = CGRect(x: pt.x - haloR, y: pt.y - haloR, width: haloR * 2, height: haloR * 2)
                                context.stroke(
                                    Path(ellipseIn: haloRect),
                                    with: .color(ObsidianTheme.champagne.opacity(isScrubbed ? 0.80 : 0.55)),
                                    lineWidth: isScrubbed ? 1.0 : 0.75
                                )
                            }
                        }

                        // Quiet reference ring at live Today position when scrubbing a historical stop
                        if selectedIndex != nil {
                            let liveHalo = CGRect(x: livePoint.x - 5.0, y: livePoint.y - 5.0, width: 10.0, height: 10.0)
                            context.stroke(
                                Path(ellipseIn: liveHalo),
                                with: .color(dialInk.opacity(isLight ? 0.35 : 0.28)),
                                style: StrokeStyle(lineWidth: 0.9, dash: [2, 2])
                            )
                            let liveDot = CGRect(x: livePoint.x - 2.2, y: livePoint.y - 2.2, width: 4.4, height: 4.4)
                            context.fill(Path(ellipseIn: liveDot), with: .color(dialInk.opacity(isLight ? 0.52 : 0.45)))
                        }

                        drawTrajectoryArrowhead(in: context, points: mappedTrail, color: accent)
                    }
                }

                // Subtle Quadrant Corner Micro-Labels
                VStack {
                    HStack {
                        quadrantLabel(l10n.quadrantStagflationTag, active: regime == .stagflation, color: ObsidianTheme.cyan)
                        Spacer()
                        quadrantLabel(l10n.quadrantExpansionTag, active: regime == .expansion, color: ObsidianTheme.emerald)
                    }
                    Spacer()
                    HStack {
                        quadrantLabel(l10n.quadrantPanicTag, active: regime == .panicFlush, color: ObsidianTheme.crimson)
                        Spacer()
                        quadrantLabel(l10n.quadrantReflationTag, active: regime == .reflation, color: ObsidianTheme.champagne)
                    }
                }
                .padding(.horizontal, padX + 2)
                .padding(.vertical, padY + 4)

                // Quiet Axis Edge Captions (Zero Box Clutter)
                VStack {
                    Text(l10n.axisLiquidityTop)
                        .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Spacer()
                    Text(l10n.axisLiquidityBottom)
                        .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(ObsidianTheme.textMuted)
                }
                .padding(.vertical, 2)

                HStack {
                    Text(l10n.axisGrowthLeft)
                        .font(.system(size: 7.5, weight: .medium, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(ObsidianTheme.textMuted.opacity(0.85))
                    Spacer()
                    Text(l10n.axisGrowthRight)
                        .font(.system(size: 7.5, weight: .medium, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(ObsidianTheme.textMuted.opacity(0.85))
                }
                .padding(.horizontal, padX + 2)
                .offset(y: -10)

                // Starting anchor micro-caption ("T-28d" / "28日前") with clean clearance & dashed Champagne Gold leader line
                if let startPt = mappedTrail.first,
                   let firstStop = trajectory.first,
                   hypot(beaconPoint.x - startPt.x, beaconPoint.y - startPt.y) > 26 {
                    let nextPt = mappedTrail.count > 1 ? mappedTrail[1] : beaconPoint
                    let labelPos = RegimeCompassGeometry.startLabelPosition(
                        start: startPt,
                        next: nextPt,
                        center: center,
                        plotRect: plotRect
                    )

                    Path { leader in
                        leader.move(to: startPt)
                        leader.addLine(to: labelPos)
                    }
                    .stroke(ObsidianTheme.champagne.opacity(isLight ? 0.58 : 0.45), style: StrokeStyle(lineWidth: 0.6, dash: [2, 2]))
                    .allowsHitTesting(false)

                    Text(firstStop.label(isChinese: l10n.isChinese))
                        .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ObsidianTheme.champagne)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(ObsidianTheme.milledGraphite.opacity(0.95), in: Capsule(style: .continuous))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(ObsidianTheme.champagne.opacity(0.36), lineWidth: 0.5)
                        )
                        .position(x: labelPos.x, y: labelPos.y)
                }

                // Isolated pulsing coordinate beacon (never triggers parent RadarView body animation)
                CompassBeaconPulseView(accent: accent)
                    .position(x: beaconPoint.x, y: beaconPoint.y)
            }
        }
    }

    private func mappedPoint(for coord: QuadrantCoordinate, in plotRect: CGRect) -> CGPoint {
        RegimeCompassGeometry.plotPoint(for: coord, in: plotRect)
    }

    private func drawRadialDialTicks(
        in context: GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        dialInk: Color,
        isLight: Bool
    ) {
        let totalTicks = 48
        for idx in 0..<totalTicks {
            let angle = (Double(idx) / Double(totalTicks)) * (2.0 * Double.pi)
            let isCardinal = idx % 12 == 0
            let isMajor = idx % 4 == 0
            let innerR = radius - (isCardinal ? 6.0 : (isMajor ? 4.0 : 2.2))
            let cosA = CGFloat(cos(angle))
            let sinA = CGFloat(sin(angle))

            var tick = Path()
            tick.move(to: CGPoint(x: center.x + cosA * innerR, y: center.y + sinA * innerR))
            tick.addLine(to: CGPoint(x: center.x + cosA * radius, y: center.y + sinA * radius))

            let color = isCardinal
                ? ObsidianTheme.champagne.opacity(isLight ? 0.68 : 0.45)
                : (isMajor ? dialInk.opacity(isLight ? 0.25 : 0.18) : dialInk.opacity(isLight ? 0.11 : 0.08))
            context.stroke(tick, with: .color(color), lineWidth: isCardinal ? 0.9 : 0.55)
        }
    }

    private func smoothTrajectoryPath(through points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        if points.count == 2 {
            path.addLine(to: points[1])
            return path
        }
        for idx in 1..<(points.count - 1) {
            let mid = CGPoint(
                x: (points[idx].x + points[idx + 1].x) * 0.5,
                y: (points[idx].y + points[idx + 1].y) * 0.5
            )
            path.addQuadCurve(to: mid, control: points[idx])
        }
        if let last = points.last {
            path.addLine(to: last)
        }
        return path
    }

    private func drawTrajectoryArrowhead(
        in context: GraphicsContext,
        points: [CGPoint],
        color: Color
    ) {
        guard points.count >= 2 else { return }
        let end = points[points.count - 1]
        var prev = points[points.count - 2]
        for idx in stride(from: points.count - 2, through: 0, by: -1) {
            let candidate = points[idx]
            if hypot(end.x - candidate.x, end.y - candidate.y) >= 8.0 {
                prev = candidate
                break
            }
        }
        let dx = end.x - prev.x
        let dy = end.y - prev.y
        let length = hypot(dx, dy)
        guard length >= 8.0 else { return }

        let ux = dx / length
        let uy = dy / length
        let tip = CGPoint(x: end.x - ux * 9.5, y: end.y - uy * 9.5)
        let arrowLen: CGFloat = 5.8
        let halfWing: CGFloat = 3.1
        let baseX = tip.x - ux * arrowLen
        let baseY = tip.y - uy * arrowLen
        let leftWing = CGPoint(x: baseX - uy * halfWing, y: baseY + ux * halfWing)
        let rightWing = CGPoint(x: baseX + uy * halfWing, y: baseY - ux * halfWing)

        var arrow = Path()
        arrow.move(to: tip)
        arrow.addLine(to: leftWing)
        arrow.addLine(to: rightWing)
        arrow.closeSubpath()
        context.fill(arrow, with: .color(color.opacity(0.95)))
    }

    private func quadrantLabel(_ text: String, active: Bool, color: Color) -> some View {
        Text(text)
            .font(.system(size: 8.5, weight: active ? .semibold : .medium, design: .monospaced))
            .tracking(0.4)
            .foregroundStyle(active ? color : ObsidianTheme.textMuted.opacity(0.76))
    }
}

private struct CompassBeaconPulseView: View {
    let accent: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            HorologicalPulseHalo(
                color: accent,
                size: 38,
                isActive: !reduceMotion
            )
            Circle()
                .strokeBorder(accent.opacity(0.75), lineWidth: 1.0)
                .frame(width: 15, height: 15)
            Circle()
                .fill(accent)
                .frame(width: 8, height: 8)
                .shadow(color: accent.opacity(0.55), radius: 4)
            Circle()
                .fill(Color(hex: 0xFCFBF8))
                .frame(width: 3, height: 3)
        }
    }
}

// MARK: - Subcomponents

private struct MetricLedgerColumn: View {
    let title: String
    let displayValue: String
    let rangeTag: String
    let normalizedProgress: Double
    let accent: Color
    let isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 9.5, weight: isSelected ? .semibold : .medium, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(isSelected ? ObsidianTheme.champagne : ObsidianTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if isSelected {
                    Circle()
                        .fill(ObsidianTheme.champagne)
                        .frame(width: 4, height: 4)
                }
            }

            Text(displayValue)
                .font(.system(size: 28, weight: .light, design: .default))
                .tracking(-0.7)
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .contentTransition(.numericText())

            GeometryReader { geo in
                let rawProgress = normalizedProgress.isFinite ? normalizedProgress : 0.04
                let clamped = CGFloat(min(max(rawProgress, 0.04), 1.0))
                let rawWidth = geo.size.width.isFinite ? max(geo.size.width, 0) : 0
                let barWidth = max(rawWidth * clamped, 3)
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(ObsidianTheme.anodizedSlate)
                    Capsule(style: .continuous)
                        .fill(accent)
                        .frame(width: barWidth.isFinite ? barWidth : 3)
                }
            }
            .frame(height: 2)
            .padding(.top, 2)

            Text(rangeTag)
                .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isSelected ? ObsidianTheme.anodizedSlate.opacity(0.72) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isSelected ? ObsidianTheme.champagneHairline : Color.clear, lineWidth: 0.5)
        )
        .contentShape(Rectangle())
    }
}

private struct DivergenceSignalCard: View {
    let signal: DivergenceSignal
    let l10n: L10n
    let onTap: () -> Void

    var body: some View {
        let color = ObsidianTheme.severityColor(signal.severity)
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .center, spacing: 6) {
                    Circle()
                        .fill(color)
                        .frame(width: 5, height: 5)
                    Text(signal.code)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .tracking(0.6)
                        .foregroundStyle(color)
                    Spacer()
                    Text(signal.metricTag)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                }

                Text(l10n.divergenceTitle(signal))
                    .font(.system(size: 15, weight: .semibold, design: .default))
                    .tracking(-0.2)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .multilineTextAlignment(.leading)

                Text(l10n.divergenceDetail(signal))
                    .font(.system(size: 12.5, weight: .regular))
                    .lineSpacing(2.5)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .obsidianCard(padding: 15, cornerRadius: 18, background: ObsidianTheme.milledGraphite)
        }
        .buttonStyle(.plain)
    }
}

private struct AssetPulseTile: View {
    let quote: AssetQuote
    let metricPeriod: RadarMetricPeriod
    let isPinned: Bool
    let hasNote: Bool
    let l10n: L10n
    let onTap: () -> Void
    let onTogglePin: () -> Void

    var body: some View {
        let primaryDeltaValue = metricPeriod == .oneDay ? quote.change1D : quote.change30DPercent
        let deltaColor = ObsidianTheme.deltaColor(primaryDeltaValue)
        let points = quote.history.filter { $0.close.isFinite }
        let closes = points.map(\.close)
        let safePrice = quote.price.isFinite ? quote.price : (closes.last ?? 0.0)
        let rawMin = closes.min() ?? safePrice
        let rawMax = closes.max() ?? safePrice
        let span = max(rawMax - rawMin, max(abs(safePrice) * 0.005, 0.01))
        let yLow = rawMin - span * 0.12
        let yHigh = rawMax + span * 0.12
        let hasValidSparkline = closes.count >= 2 && yLow.isFinite && yHigh.isFinite && yLow < yHigh

        let primaryBadgeText: String = metricPeriod == .oneDay
            ? MacroFormatting.primaryDelta(for: quote)
            : MacroFormatting.signedPercent(quote.change30DPercent, decimals: 1)

        let secondaryBadgeText: String = metricPeriod == .oneDay
            ? "\(l10n.thirtyDayLabel) \(MacroFormatting.signedPercent(quote.change30DPercent, decimals: 1))"
            : "\(l10n.oneDayLabel) \(MacroFormatting.primaryDelta(for: quote))"

        let noteSuffix = hasNote ? (l10n.isChinese ? "，含研究笔记" : ", has thesis note") : ""

        ZStack(alignment: .topTrailing) {
            Button(action: onTap) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(quote.asset.shortTicker)
                            .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)
                        Text(l10n.categoryTitle(quote.asset.category))
                            .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                            .tracking(0.4)
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer(minLength: 22)
                    }

                    HStack(alignment: .center, spacing: 4) {
                        Text(l10n.assetName(quote.asset))
                            .font(.system(size: 11, weight: .regular))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .lineLimit(1)
                        if hasNote {
                            Image(systemName: "note.text")
                                .font(.system(size: 8.5, weight: .semibold))
                                .foregroundStyle(ObsidianTheme.champagne)
                                .accessibilityHidden(true)
                        }
                    }

                    Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                        .font(.system(size: 19, weight: .semibold, design: .default))
                        .tracking(-0.4)
                        .monospacedDigit()
                        .foregroundStyle(ObsidianTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)
                        .contentTransition(.numericText())

                    if hasValidSparkline {
                        Canvas { context, size in
                            guard size.width > 2 && size.height > 2 else { return }
                            guard closes.count >= 2, yLow.isFinite && yHigh.isFinite && yLow < yHigh else { return }
                            let yRange = yHigh - yLow
                            guard yRange.isFinite && yRange > 0 else { return }

                            let padLeading: CGFloat = 1.5
                            let padTrailing: CGFloat = 4.0
                            let padY: CGFloat = 3.0
                            let plotW = size.width - padLeading - padTrailing
                            let plotH = size.height - padY * 2
                            guard plotW > 1 && plotH > 1 else { return }

                            let denom = CGFloat(max(closes.count - 1, 1))
                            var pts: [CGPoint] = []
                            pts.reserveCapacity(closes.count)
                            for idx in 0..<closes.count {
                                let x = padLeading + plotW * (CGFloat(idx) / denom)
                                let norm = min(max((closes[idx] - yLow) / yRange, 0.0), 1.0)
                                let y = padY + plotH * CGFloat(1.0 - norm)
                                guard x.isFinite && y.isFinite else { continue }
                                pts.append(CGPoint(x: x, y: y))
                            }

                            guard pts.count >= 2, let firstPt = pts.first, let lastPt = pts.last else { return }

                            var linePath = Path()
                            linePath.move(to: firstPt)
                            if pts.count == 2 {
                                linePath.addLine(to: lastPt)
                            } else {
                                for idx in 1..<(pts.count - 1) {
                                    let mid = CGPoint(
                                        x: (pts[idx].x + pts[idx + 1].x) * 0.5,
                                        y: (pts[idx].y + pts[idx + 1].y) * 0.5
                                    )
                                    linePath.addQuadCurve(to: mid, control: pts[idx])
                                }
                                linePath.addLine(to: lastPt)
                            }

                            var areaPath = linePath
                            areaPath.addLine(to: CGPoint(x: lastPt.x, y: size.height))
                            areaPath.addLine(to: CGPoint(x: firstPt.x, y: size.height))
                            areaPath.closeSubpath()

                            context.fill(
                                areaPath,
                                with: .linearGradient(
                                    Gradient(colors: [deltaColor.opacity(0.18), deltaColor.opacity(0.0)]),
                                    startPoint: CGPoint(x: 0, y: padY),
                                    endPoint: CGPoint(x: 0, y: size.height)
                                )
                            )

                            context.stroke(
                                linePath,
                                with: .color(deltaColor),
                                style: StrokeStyle(lineWidth: 1.45, lineCap: .round, lineJoin: .round)
                            )

                            let haloRect = CGRect(x: lastPt.x - 3.4, y: lastPt.y - 3.4, width: 6.8, height: 6.8)
                            context.fill(Path(ellipseIn: haloRect), with: .color(deltaColor.opacity(0.24)))
                            let dotRect = CGRect(x: lastPt.x - 1.8, y: lastPt.y - 1.8, width: 3.6, height: 3.6)
                            context.fill(Path(ellipseIn: dotRect), with: .color(deltaColor))
                        }
                        .frame(height: 32)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .transaction { $0.animation = nil }
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(primaryBadgeText)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(deltaColor)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .contentTransition(.numericText())

                        Spacer(minLength: 2)

                        Text(secondaryBadgeText)
                            .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
                .obsidianCard(
                    padding: 14,
                    cornerRadius: 18,
                    accentBorder: isPinned ? ObsidianTheme.champagne.opacity(0.55) : nil,
                    background: ObsidianTheme.milledGraphite
                )
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(l10n.assetName(quote.asset)), \(MacroFormatting.price(quote.price, asset: quote.asset)), \(l10n.oneDayLabel) \(MacroFormatting.primaryDelta(for: quote)), \(l10n.thirtyDayLabel) \(MacroFormatting.signedPercent(quote.change30DPercent, decimals: 1))\(noteSuffix)")
            .accessibilityHint(l10n.tapForDetailHint)
            .accessibilityIdentifier("asset_tile_\(quote.asset.shortTicker)")

            // Sibling quick-pin button (zero Button nesting)
            Button(action: onTogglePin) {
                Image(systemName: isPinned ? "star.fill" : "star")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(isPinned ? ObsidianTheme.champagne : ObsidianTheme.textMuted.opacity(0.65))
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 7)
            .padding(.trailing, 7)
            .accessibilityLabel(isPinned ? l10n.unpinAssetAction : l10n.pinAssetAction)
            .accessibilityIdentifier("pin_tile_\(quote.asset.shortTicker)")
        }
    }
}

private struct AssetHeatmapTile: View {
    let quote: AssetQuote
    let metricPeriod: RadarMetricPeriod
    let isPinned: Bool
    let hasNote: Bool
    let l10n: L10n
    let onTap: () -> Void
    let onTogglePin: () -> Void

    var body: some View {
        let rawMetricPct = metricPeriod == .oneDay ? quote.change1DPercent : quote.change30DPercent
        let metricPct = rawMetricPct.isFinite ? rawMetricPct : 0.0
        let fill = ObsidianTheme.heatmapTileFill(changePercent: metricPct)
        let border = isPinned ? ObsidianTheme.champagne.opacity(0.72) : ObsidianTheme.heatmapTileBorder(changePercent: metricPct)
        let accentText = ObsidianTheme.deltaColor(metricPct)
        let intensity = min(abs(metricPct), 10.0) / 10.0

        let deltaDisplay: String = {
            if metricPeriod == .oneDay {
                return MacroFormatting.primaryDelta(for: quote)
            }
            return MacroFormatting.signedPercent(quote.change30DPercent, decimals: 1)
        }()

        let noteSuffix = hasNote ? (l10n.isChinese ? "，含研究笔记" : ", has thesis note") : ""

        ZStack(alignment: .topTrailing) {
            Button(action: onTap) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .center, spacing: 5) {
                        Text(quote.asset.shortTicker)
                            .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)
                        Text(metricPeriod == .oneDay ? l10n.oneDayLabel : l10n.thirtyDayLabel)
                            .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(ObsidianTheme.textMuted)
                        if hasNote {
                            Image(systemName: "note.text")
                                .font(.system(size: 8.5, weight: .semibold))
                                .foregroundStyle(ObsidianTheme.champagne)
                                .accessibilityHidden(true)
                        }
                        Spacer(minLength: 20)
                    }

                    Text(deltaDisplay)
                        .font(.system(size: 22, weight: .semibold, design: .default))
                        .tracking(-0.5)
                        .monospacedDigit()
                        .foregroundStyle(accentText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .contentTransition(.numericText())

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                            .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer(minLength: 4)
                        Text(l10n.assetCompactName(quote.asset))
                            .font(.system(size: 9.5, weight: .regular))
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.76)
                    }

                    GeometryReader { geo in
                        let rawWidth = geo.size.width.isFinite ? max(geo.size.width, 0) : 0
                        let safeRatio = intensity.isFinite ? CGFloat(min(max(intensity, 0.08), 1.0)) : 0.08
                        let barWidth = max(rawWidth * safeRatio, 5)
                        ZStack(alignment: .leading) {
                            Capsule(style: .continuous)
                                .fill(ObsidianTheme.anodizedSlate)
                            Capsule(style: .continuous)
                                .fill(accentText.opacity(0.85))
                                .frame(width: barWidth.isFinite ? barWidth : 5)
                        }
                    }
                    .frame(height: 2)
                }
                .padding(14)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(ObsidianTheme.milledGraphite)
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(fill)
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(border, lineWidth: isPinned ? 0.85 : 0.5)
                )
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(l10n.assetName(quote.asset))\(isPinned ? ", \(l10n.pinnedAssetAction)" : "")\(noteSuffix)")
            .accessibilityValue("\(MacroFormatting.price(quote.price, asset: quote.asset)), \(metricPeriod == .oneDay ? l10n.oneDayLabel : l10n.thirtyDayLabel) \(deltaDisplay)")
            .accessibilityHint(l10n.tapForDetailHint)
            .accessibilityIdentifier("heatmap_tile_\(quote.asset.shortTicker)")

            Button(action: onTogglePin) {
                Image(systemName: isPinned ? "star.fill" : "star")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(isPinned ? ObsidianTheme.champagne : ObsidianTheme.textSecondary.opacity(0.65))
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
            .padding(.trailing, 6)
            .accessibilityLabel(isPinned ? l10n.unpinAssetAction : l10n.pinAssetAction)
        }
    }
}

// MARK: - v1.04 Interactive 4-Quadrant Macro Encyclopedia Sheet

@MainActor
private struct QuadrantEncyclopediaSheet: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var activeRegime: MacroRegime

    init(initialRegime: MacroRegime, viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
        _activeRegime = State(initialValue: initialRegime)
    }

    private var l10n: L10n { viewModel.l10n }
    private var profile: QuadrantProfile { activeRegime.encyclopediaProfile }
    private var accent: Color { ObsidianTheme.regimeColor(activeRegime) }
    private var isLiveRegime: Bool { activeRegime == viewModel.assessment.regime }
    private var orderedQuadrants: [MacroRegime] { [.expansion, .stagflation, .panicFlush, .reflation] }

    private func shortCode(for regime: MacroRegime) -> String {
        switch regime {
        case .expansion: return "Q1"
        case .stagflation: return "Q2"
        case .panicFlush: return "Q3"
        case .reflation: return "Q4"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    quadrantSwitcherBar
                    heroOverviewCard
                    mechanismCard
                    favoredVulnerableSection
                    watchTriggersCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 42)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(l10n.quadrantEncyclopediaTitle)
                        .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(l10n.closeButton) {
                        dismiss()
                    }
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .accessibilityIdentifier("quadrant_encyclopedia_close")
                }
            }
            .toolbarBackground(ObsidianTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .preferredColorScheme(viewModel.preferredColorScheme)
        .presentationBackground(ObsidianTheme.bgDeep)
    }

    private var quadrantSwitcherBar: some View {
        HStack(spacing: 4) {
            ForEach(orderedQuadrants) { regime in
                let isSelected = regime == activeRegime
                let color = ObsidianTheme.regimeColor(regime)
                Button {
                    HapticsManager.shared.playSelection()
                    withAnimation(ObsidianMotion.horologySnap) {
                        activeRegime = regime
                    }
                } label: {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(isSelected ? ObsidianTheme.champagneInk : color)
                            .frame(width: 5, height: 5)
                        Text(shortCode(for: regime))
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(isSelected ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isSelected ? ObsidianTheme.champagne : Color.clear)
                    )
                }
                .buttonStyle(NoDimPillButtonStyle())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("encyclopedia_tab_\(regime.rawValue)")
            }
        }
        .padding(3)
        .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
        )
    }

    private var heroOverviewCard: some View {
        let shareFrac = min(max(Double(profile.historicalFrequencyPercent) / 100.0, 0.05), 1.0)
        let tagline = l10n.isChinese ? profile.taglineZH : profile.taglineEN

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(accent)
                        .frame(width: 6, height: 6)
                    Text(activeRegime.code)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(accent)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(accent.opacity(0.12), in: Capsule(style: .continuous))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(accent.opacity(0.32), lineWidth: 0.5)
                )

                if isLiveRegime {
                    Text(l10n.currentLabel)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(ObsidianTheme.champagneInk)
                        .padding(.horizontal, 7.5)
                        .padding(.vertical, 3.5)
                        .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
                }

                Spacer(minLength: 4)
            }

            Text(l10n.regimeTitle(activeRegime))
                .font(ObsidianTypography.mastheadTitle)
                .tracking(-0.3)
                .foregroundStyle(ObsidianTheme.textPrimary)

            Text(tagline)
                .font(.system(size: 13.5, weight: .medium))
                .lineSpacing(3)
                .foregroundStyle(ObsidianTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            HairlineDivider()

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(l10n.quadrantHistoricalShare)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(ObsidianTheme.textMuted)
                    Spacer()
                    Text("\(profile.historicalFrequencyPercent)%")
                        .font(.system(size: 18, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(accent)
                        .contentTransition(.numericText())
                }

                GeometryReader { geo in
                    let rawWidth = geo.size.width.isFinite ? max(geo.size.width, 0) : 0
                    let barWidth = max(rawWidth * CGFloat(shareFrac), 8)
                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(ObsidianTheme.anodizedSlate)
                        Capsule(style: .continuous)
                            .fill(accent)
                            .frame(width: barWidth.isFinite ? barWidth : 8)
                    }
                }
                .frame(height: 4)
            }
        }
        .obsidianCard(
            padding: 18,
            cornerRadius: 22,
            accentBorder: accent.opacity(0.35),
            background: ObsidianTheme.milledGraphite
        )
    }

    private var mechanismCard: some View {
        let mechanism = l10n.isChinese ? profile.macroMechanismZH : profile.macroMechanismEN
        return VStack(alignment: .leading, spacing: 9) {
            Text(l10n.quadrantMechanismTitle)
                .font(ObsidianTypography.monographEyebrow)
                .tracking(1.0)
                .foregroundStyle(ObsidianTheme.champagne)

            Text(mechanism)
                .font(ObsidianTypography.editorialBody)
                .lineSpacing(4.0)
                .foregroundStyle(ObsidianTheme.textPrimary.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private var favoredVulnerableSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(l10n.quadrantTapAssetHint)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)

            assetBucketCard(
                title: l10n.quadrantFavoredAssets,
                assets: profile.favoredAssets,
                tone: ObsidianTheme.emerald,
                icon: "arrow.up.right.circle.fill"
            )

            assetBucketCard(
                title: l10n.quadrantVulnerableAssets,
                assets: profile.vulnerableAssets,
                tone: ObsidianTheme.crimson,
                icon: "arrow.down.right.circle.fill"
            )
        }
    }

    private func assetBucketCard(
        title: String,
        assets: [MacroAssetID],
        tone: Color,
        icon: String
    ) -> some View {
        let columns = [
            GridItem(.flexible(), spacing: 8),
            GridItem(.flexible(), spacing: 8)
        ]

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(tone)
                Text(title)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .tracking(0.85)
                    .foregroundStyle(tone)
                    .lineLimit(1)
            }

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(assets) { asset in
                    let quote = viewModel.quote(for: asset)
                    let deltaColor = ObsidianTheme.deltaColor(quote.change1D)
                    Button {
                        jumpToAssetDetail(asset)
                    } label: {
                        HStack(alignment: .center, spacing: 6) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(asset.shortTicker)
                                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(ObsidianTheme.textPrimary)
                                    .lineLimit(1)
                                Text(l10n.assetCompactName(asset))
                                    .font(.system(size: 9.5, weight: .regular))
                                    .foregroundStyle(ObsidianTheme.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.80)
                            }
                            Spacer(minLength: 2)
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(MacroFormatting.primaryDelta(for: quote))
                                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundStyle(deltaColor)
                                    .lineLimit(1)
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 8.5, weight: .semibold))
                                    .foregroundStyle(ObsidianTheme.champagne)
                            }
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(ObsidianTheme.anodizedSlate, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(tone.opacity(0.26), lineWidth: 0.6)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(NoDimPillButtonStyle())
                    .accessibilityIdentifier("encyclopedia_asset_\(asset.shortTicker)")
                }
            }
        }
        .obsidianCard(padding: 15, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private var watchTriggersCard: some View {
        let triggers = l10n.isChinese ? profile.keyWatchTriggersZH : profile.keyWatchTriggersEN
        return VStack(alignment: .leading, spacing: 11) {
            Text(l10n.quadrantWatchTriggers)
                .font(ObsidianTypography.monographEyebrow)
                .tracking(1.0)
                .foregroundStyle(ObsidianTheme.champagne)

            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(triggers.enumerated()), id: \.offset) { idx, item in
                    HStack(alignment: .top, spacing: 10) {
                        Text(String(format: "%02d", idx + 1))
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(ObsidianTheme.champagne)
                            .padding(.top, 2)
                        Text(item)
                            .font(ObsidianTypography.editorialBody)
                            .lineSpacing(3.0)
                            .foregroundStyle(ObsidianTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if idx < triggers.count - 1 {
                        HairlineDivider()
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(padding: 16, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
    }

    private func jumpToAssetDetail(_ asset: MacroAssetID) {
        viewModel.openAssetFromSheet(asset)
    }
}

// MARK: - v1.05 Regime History Tape (Chronological Session Ledger Sheet)

@MainActor
private struct RegimeHistoryLedgerSheet: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.dismiss) private var dismiss

    private var l10n: L10n { viewModel.l10n }
    private var entries: [RegimeLedgerEntry] {
        viewModel.regimeLedger.sorted { lhs, rhs in
            if lhs.dayKey != rhs.dayKey {
                return lhs.dayKey > rhs.dayKey
            }
            return lhs.recordedAt > rhs.recordedAt
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    sheetHeader
                    sessionDeltaBanner
                    ledgerEntriesSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 42)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .background(ObsidianTheme.bgDeep.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(l10n.regimeLedgerSheetTitle)
                        .font(.system(size: 13.5, weight: .semibold, design: .default))
                        .foregroundStyle(ObsidianTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(l10n.closeButton) {
                        dismiss()
                    }
                    .font(.system(.subheadline, design: .default).weight(.semibold))
                    .foregroundStyle(ObsidianTheme.champagne)
                    .accessibilityIdentifier("regime_ledger_close")
                }
            }
            .toolbarBackground(ObsidianTheme.bgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .preferredColorScheme(viewModel.preferredColorScheme)
        .presentationBackground(ObsidianTheme.bgDeep)
    }

    private var sheetHeader: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(l10n.regimeLedgerSubtitle)
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(0.95)
                    .foregroundStyle(ObsidianTheme.champagne)
                    .lineLimit(1)
                    .minimumScaleFactor(0.74)

                Text(l10n.regimeLedgerSheetTitle)
                    .font(ObsidianTypography.mastheadTitle)
                    .tracking(-0.35)
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)
            }

            Spacer(minLength: 6)

            HStack(spacing: 4.5) {
                Circle()
                    .fill(ObsidianTheme.champagne)
                    .frame(width: 5, height: 5)
                Text("\(entries.count) \(l10n.regimeLedgerEntriesCountSuffix)")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 9.5)
            .padding(.vertical, 5.5)
            .background(ObsidianTheme.anodizedSlate, in: Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(ObsidianTheme.champagneHairline, lineWidth: 0.6)
            )
        }
    }

    private var sessionDeltaBanner: some View {
        let delta = viewModel.sessionDelta
        let isShift = delta?.regimeChanged == true
        let accent = isShift
            ? ObsidianTheme.regimeColor(viewModel.assessment.regime)
            : ObsidianTheme.champagne

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                Text(l10n.regimeLedgerSessionDeltaTitle)
                    .font(ObsidianTypography.monographEyebrow)
                    .tracking(0.95)
                    .foregroundStyle(accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)

                Spacer(minLength: 4)

                if let delta {
                    Text(delta.regimeChanged ? l10n.regimeLedgerShiftBadge : l10n.regimeLedgerSteadyBadge)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(0.55)
                        .foregroundStyle(delta.regimeChanged ? ObsidianTheme.champagneInk : ObsidianTheme.textSecondary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(delta.regimeChanged ? accent : ObsidianTheme.anodizedSlate)
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(delta.regimeChanged ? Color.clear : ObsidianTheme.hairline, lineWidth: 0.5)
                        )
                }
            }

            if let delta {
                if delta.regimeChanged {
                    HStack(spacing: 6) {
                        compactRegimeTag(delta.previousRegime)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(accent)
                        compactRegimeTag(delta.currentRegime)
                        Spacer(minLength: 0)
                    }
                }

                HStack(spacing: 0) {
                    deltaMetricCell(
                        symbol: "ΔL",
                        label: l10n.liquidityLabel,
                        value: delta.liquidityDelta,
                        invertRiskColor: false
                    )
                    HairlineDivider(axis: .vertical)
                        .padding(.vertical, 3)
                    deltaMetricCell(
                        symbol: "ΔG",
                        label: l10n.growthLabel,
                        value: delta.growthDelta,
                        invertRiskColor: false
                    )
                    HairlineDivider(axis: .vertical)
                        .padding(.vertical, 3)
                    deltaMetricCell(
                        symbol: "ΔS",
                        label: l10n.stressLabel,
                        value: delta.stressDelta,
                        invertRiskColor: true
                    )
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 8)
                .background(ObsidianTheme.anodizedSlate, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(ObsidianTheme.hairline, lineWidth: 0.5)
                )

                Text(
                    l10n.isChinese
                        ? "对比 \(delta.previousEntry.dayKey) · 间隔 \(delta.daysBetween) 天"
                        : "vs \(delta.previousEntry.dayKey) · \(delta.daysBetween)d interval"
                )
                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.textMuted)
            } else {
                Text(l10n.regimeLedgerInitialSessionHint)
                    .font(ObsidianTypography.editorialBody)
                    .lineSpacing(3.2)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(
            padding: 16,
            cornerRadius: 20,
            accentBorder: isShift ? accent.opacity(0.45) : ObsidianTheme.champagneHairline,
            background: ObsidianTheme.milledGraphite
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("regime_ledger_delta_banner")
    }

    private func deltaMetricCell(
        symbol: String,
        label: String,
        value: Int,
        invertRiskColor: Bool
    ) -> some View {
        let color: Color = {
            if value == 0 { return ObsidianTheme.textSecondary }
            if invertRiskColor {
                return value > 0 ? ObsidianTheme.crimson : ObsidianTheme.emerald
            }
            return value > 0 ? ObsidianTheme.emerald : ObsidianTheme.crimson
        }()
        let formatted = value == 0 ? "0" : String(format: "%+d", value)

        return VStack(alignment: .center, spacing: 3) {
            Text(symbol)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .tracking(0.6)
                .foregroundStyle(ObsidianTheme.textMuted)
            Text(formatted)
                .font(.system(size: 20, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(color)
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 6)
    }

    private var ledgerEntriesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(l10n.regimeLedgerEntriesTitle)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(ObsidianTheme.textSecondary)
                Spacer(minLength: 4)
                Text("\(entries.count)")
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.champagne)
            }

            VStack(spacing: 0) {
                ForEach(Array(entries.enumerated()), id: \.element.id) { idx, entry in
                    if idx > 0 {
                        HairlineDivider()
                    }
                    ledgerEntryRow(entry, isLatest: idx == 0)
                }
            }
            .obsidianCard(padding: 0, cornerRadius: 20, background: ObsidianTheme.milledGraphite)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("regime_ledger_entries")
    }

    private func ledgerEntryRow(_ entry: RegimeLedgerEntry, isLatest: Bool) -> some View {
        let liqText = entry.liquidityScore.isFinite ? "\(MacroFormatting.safeInt(entry.liquidityScore, min: 0, max: 100))" : "--"
        let grwText = entry.growthScore.isFinite ? String(format: "%+.0f", entry.growthScore) : "--"
        let strText = entry.stressScore.isFinite ? "\(MacroFormatting.safeInt(entry.stressScore, min: 0, max: 100))" : "--"
        let confText = entry.confidence.isFinite ? "\(MacroFormatting.safeInt(entry.confidence, min: 0, max: 100))%" : "--"

        let liqColor = entry.liquidityScore >= 50 ? ObsidianTheme.emerald : ObsidianTheme.champagne
        let grwColor = entry.growthScore >= 0 ? ObsidianTheme.emerald : ObsidianTheme.crimson
        let strColor = entry.stressScore >= 58 ? ObsidianTheme.crimson : (entry.stressScore >= 36 ? ObsidianTheme.champagne : ObsidianTheme.emerald)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 6) {
                Text(entry.dayKey)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textPrimary)
                    .lineLimit(1)

                if isLatest {
                    Text(l10n.changelogLatestBadge)
                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(ObsidianTheme.champagneInk)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(ObsidianTheme.champagne, in: Capsule(style: .continuous))
                        .fixedSize(horizontal: true, vertical: false)
                }

                Spacer(minLength: 4)

                compactRegimeTag(entry.regime)
            }

            HStack(alignment: .center, spacing: 10) {
                scoreInlineChip(code: "L", value: liqText, color: liqColor)
                scoreInlineChip(code: "G", value: grwText, color: grwColor)
                scoreInlineChip(code: "S", value: strText, color: strColor)

                Spacer(minLength: 4)

                Text("\(l10n.confidenceLabel) \(confText)")
                    .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(ObsidianTheme.textMuted)
                    .lineLimit(1)
            }

            HStack(spacing: 0) {
                benchmarkReadingCell(label: "US10Y", value: MacroFormatting.price(entry.us10y, asset: .us10y, compact: true))
                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 2)
                benchmarkReadingCell(label: "VIX", value: MacroFormatting.price(entry.vix, asset: .vix, compact: true))
                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 2)
                benchmarkReadingCell(label: "GOLD", value: MacroFormatting.price(entry.gold, asset: .gold, compact: true))
                HairlineDivider(axis: .vertical)
                    .padding(.vertical, 2)
                benchmarkReadingCell(label: "BTC", value: MacroFormatting.price(entry.btc, asset: .btc, compact: true))
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 6)
            .background(ObsidianTheme.anodizedSlate.opacity(0.68), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 13)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("regime_ledger_row_\(entry.dayKey)")
    }

    private func compactRegimeTag(_ regime: MacroRegime) -> some View {
        let color = ObsidianTheme.regimeColor(regime)
        return HStack(spacing: 4.5) {
            Circle()
                .fill(color)
                .frame(width: 5, height: 5)
            Text(l10n.regimeTitle(regime))
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.80)
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 8)
        .padding(.vertical, 3.5)
        .background(color.opacity(0.11), in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(color.opacity(0.28), lineWidth: 0.5)
        )
    }

    private func scoreInlineChip(code: String, value: String, color: Color) -> some View {
        HStack(spacing: 3.5) {
            Text(code)
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundStyle(ObsidianTheme.textMuted)
            Text(value)
                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(color)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(color.opacity(0.09), in: Capsule(style: .continuous))
    }

    private func benchmarkReadingCell(label: String, value: String) -> some View {
        VStack(alignment: .center, spacing: 2) {
            Text(label)
                .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                .tracking(0.45)
                .foregroundStyle(ObsidianTheme.textMuted)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ObsidianTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.74)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 4)
    }
}


