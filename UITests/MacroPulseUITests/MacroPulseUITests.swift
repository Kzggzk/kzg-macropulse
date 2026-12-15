import UIKit
import XCTest

final class MacroPulseUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFullFlowAndCaptureAppStoreScreenshots() throws {
        try runFullScreenshotFlow(
            launchArguments: ["-UITestMode", "-UITestEnglish", "-UITestDark"],
            screenshotPrefix: "",
            stressTabLabel: "Stress Lab",
            calendarTabLabel: "Calendar",
            briefTabLabel: "Brief",
            captureExtendedWaveScreens: true
        )
    }

    @MainActor
    func testCaptureChineseAppStoreScreenshots() throws {
        try runFullScreenshotFlow(
            launchArguments: ["-UITestMode", "-appLanguage", "zh-Hans", "-UITestDark"],
            screenshotPrefix: "zh_",
            stressTabLabel: "压力测试",
            calendarTabLabel: "日历",
            briefTabLabel: "简报",
            captureExtendedWaveScreens: false
        )
    }

    @MainActor
    func testInstantBilingualLanguageSwitch() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestMode", "-UITestEnglish"]
        app.launch()

        let briefTab = app.tabBars.buttons["Brief"]
        XCTAssertTrue(briefTab.waitForExistence(timeout: 6.0))
        briefTab.tap()

        let zhButton = app.buttons["lang_option_zh-Hans"]
        scrollUntilVisible(element: zhButton, in: app, maxSwipes: 14)
        XCTAssertTrue(zhButton.waitForExistence(timeout: 5.0))
        zhButton.tap()

        XCTAssertTrue(app.tabBars.buttons["雷达"].waitForExistence(timeout: 4.0))
        XCTAssertTrue(app.tabBars.buttons["压力测试"].exists)
        XCTAssertTrue(app.tabBars.buttons["日历"].exists)
        XCTAssertTrue(app.tabBars.buttons["简报"].exists)
    }

    @MainActor
    func testCaptureLightIvoryModeAndV102Features() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestMode", "-UITestChinese", "-UITestLight"]
        app.launch()

        // 14 (v1.02/v1.04): Light Ivory Radar + KZG Lens + 30D Scrubber + 8-Gauge Breadth
        let compass = app.descendants(matching: .any)["radar_regime_compass"].firstMatch
        XCTAssertTrue(compass.waitForExistence(timeout: 8.0), "Light Ivory Radar regime compass should render immediately.")
        let themeToggle = app.buttons["radar_theme_toggle"]
        XCTAssertTrue(themeToggle.waitForExistence(timeout: 5.0), "Masthead quick theme toggle should exist on Radar.")
        Thread.sleep(forTimeInterval: 0.30)
        attachScreenshot(app: app, named: "14_light_radar")

        // Verify 30D trajectory scrubber checkpoint & reset
        let step1 = app.buttons["compass_step_1"]
        scrollUntilVisible(element: step1, in: app, maxSwipes: 6)
        if step1.waitForExistence(timeout: 4.0) && step1.isHittable {
            step1.tap()
            Thread.sleep(forTimeInterval: 0.20)
            let resetToday = app.buttons["compass_reset_today"]
            if resetToday.waitForExistence(timeout: 3.0) && resetToday.isHittable {
                resetToday.tap()
                Thread.sleep(forTimeInterval: 0.20)
            }
        }

        // 15 (v1.02/v1.04): Light Ivory Asset Detail + ±1σ Volatility Band + 4-Quadrant Playbook
        let us10yTile = app.buttons["asset_tile_US10Y"]
        scrollUntilVisible(element: us10yTile, in: app, maxSwipes: 18)
        XCTAssertTrue(us10yTile.waitForExistence(timeout: 5.0), "US10Y tile should appear in 36-benchmark pulse grid.")
        us10yTile.tap()

        let closeDetail = app.buttons["asset_detail_close"]
        XCTAssertTrue(closeDetail.waitForExistence(timeout: 5.0), "Light Ivory AssetDetailSheet should present cleanly.")
        let volBandToggle = app.buttons["asset_chart_band_toggle"]
        XCTAssertTrue(volBandToggle.waitForExistence(timeout: 4.0), "±1σ Volatility Band toggle should exist on AssetDetailSheet.")
        Thread.sleep(forTimeInterval: 0.30)
        attachScreenshot(app: app, named: "15_light_detail")

        let playbook = app.descendants(matching: .any)["asset_regime_playbook"].firstMatch
        scrollUntilVisible(element: playbook, in: app, maxSwipes: 14)
        XCTAssertTrue(playbook.waitForExistence(timeout: 4.0), "4-Quadrant Regime Playbook should render inside AssetDetailSheet.")
        closeDetail.tap()

        // 16 (v1.02): Light Ivory Brief + 6-Size Widget Gallery + Theme & KZG Settings
        let briefTab = app.tabBars.buttons["简报"]
        XCTAssertTrue(briefTab.waitForExistence(timeout: 6.0))
        briefTab.tap()

        let largeWidgetBtn = app.buttons["widget_preview_large"]
        scrollUntilVisible(element: largeWidgetBtn, in: app, maxSwipes: 9)
        XCTAssertTrue(largeWidgetBtn.waitForExistence(timeout: 5.0), "6-size widget gallery should expose Large widget preview.")
        largeWidgetBtn.tap()
        Thread.sleep(forTimeInterval: 0.35)
        attachScreenshot(app: app, named: "16_light_brief_widgets")

        let lightThemeOption = app.buttons["theme_option_light"]
        scrollUntilVisible(element: lightThemeOption, in: app, maxSwipes: 9)
        XCTAssertTrue(lightThemeOption.waitForExistence(timeout: 5.0), "Appearance Theme Card should expose Light Ivory option in Settings.")

        let kzgToggle = app.descendants(matching: .any)["settings_kzg_toggle"].firstMatch
        scrollUntilVisible(element: kzgToggle, in: app, maxSwipes: 5)
        XCTAssertTrue(kzgToggle.waitForExistence(timeout: 5.0), "KZG Editorial Desk Signature toggle should exist in Settings.")

        // 17 (v1.03): Light Ivory Macro Threshold Watch & Live Alerts Sheet
        let radarTab = app.tabBars.buttons["雷达"]
        XCTAssertTrue(radarTab.waitForExistence(timeout: 5.0))
        radarTab.tap()

        let alertsButton = app.buttons["radar_alerts_button"]
        scrollDownUntilVisible(element: alertsButton, in: app, maxSwipes: 12)
        XCTAssertTrue(alertsButton.waitForExistence(timeout: 5.0), "Masthead Macro Alerts button should exist on Radar.")
        alertsButton.tap()

        let closeAlerts = app.buttons["alerts_sheet_close"]
        XCTAssertTrue(closeAlerts.waitForExistence(timeout: 5.0), "MacroAlertsSheet should present cleanly in Light Ivory mode.")
        Thread.sleep(forTimeInterval: 0.30)
        attachScreenshot(app: app, named: "17_v103_alerts_light")
        closeAlerts.tap()
    }

    @MainActor
    func testCaptureV103CompareAndScorecardDark() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestMode", "-UITestChinese", "-UITestDark"]
        app.launch()

        // 18 (v1.03): Stress Lab Side-by-Side Scenario Comparison (A vs B)
        let stressTab = app.tabBars.buttons["压力测试"]
        XCTAssertTrue(stressTab.waitForExistence(timeout: 8.0))
        stressTab.tap()

        let compareModeButton = app.buttons["stress_mode_compare"]
        XCTAssertTrue(compareModeButton.waitForExistence(timeout: 5.0), "Stress Lab Compare A vs B mode toggle should exist.")
        compareModeButton.tap()

        let comparisonDeck = app.descendants(matching: .any)["stress_comparison_deck"].firstMatch
        XCTAssertTrue(comparisonDeck.waitForExistence(timeout: 5.0), "Scenario Comparison Deck should render immediately in Compare mode.")
        Thread.sleep(forTimeInterval: 0.35)
        attachScreenshot(app: app, named: "18_v103_stress_compare_dark")

        // 19 (v1.03): Dual-Page Morning Brief Studio (Page 2 · Attribution & Risk Scorecard)
        let briefTab = app.tabBars.buttons["简报"]
        XCTAssertTrue(briefTab.waitForExistence(timeout: 5.0))
        briefTab.tap()

        let scorecardPageBtn = app.buttons["brief_page_scorecard"]
        scrollUntilVisible(element: scorecardPageBtn, in: app, maxSwipes: 4)
        XCTAssertTrue(scorecardPageBtn.waitForExistence(timeout: 5.0), "Brief Studio should expose Page 2 Attribution & Risk Scorecard toggle.")
        scorecardPageBtn.tap()
        Thread.sleep(forTimeInterval: 0.35)

        let previewButton = app.buttons["brief_preview_button"]
        scrollUntilVisible(element: previewButton, in: app, maxSwipes: 5)
        XCTAssertTrue(previewButton.waitForExistence(timeout: 5.0))
        previewButton.tap()

        let closePoster = app.buttons["brief_preview_close"]
        XCTAssertTrue(closePoster.waitForExistence(timeout: 5.0), "Full Poster Preview sheet should render Page 2 Scorecard cleanly.")
        Thread.sleep(forTimeInterval: 0.35)
        attachScreenshot(app: app, named: "19_v103_brief_scorecard_dark")
        closePoster.tap()
    }

    @MainActor
    func testCaptureV104BlackHoleDepth() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestMode", "-UITestChinese", "-UITestDark"]
        app.launch()

        // 20 (v1.04): Quadrant Encyclopedia Sheet launched from Compass Quadrant Pill
        let compass = app.descendants(matching: .any)["radar_regime_compass"].firstMatch
        XCTAssertTrue(compass.waitForExistence(timeout: 8.0), "Radar regime compass should render immediately.")

        let quadrantPill = app.buttons["compass_quadrant_panicFlush"]
        scrollUntilVisible(element: quadrantPill, in: app, maxSwipes: 6)
        XCTAssertTrue(quadrantPill.waitForExistence(timeout: 5.0), "Quadrant Encyclopedia pill should appear inside Radar Compass card.")
        quadrantPill.tap()

        let closeEncyclopedia = app.buttons["quadrant_encyclopedia_close"]
        XCTAssertTrue(closeEncyclopedia.waitForExistence(timeout: 5.0), "Quadrant Encyclopedia sheet should present cleanly.")
        Thread.sleep(forTimeInterval: 0.35)
        attachScreenshot(app: app, named: "20_v104_quadrant_encyclopedia")
        closeEncyclopedia.tap()

        // 21 (v1.04): Asset Detail Recursive Rabbit-Hole (RSI/Z-Score + Sensitivity + Peer Web + Live Morph + Back Pill)
        let us10yTile = app.buttons["asset_tile_US10Y"]
        scrollUntilVisible(element: us10yTile, in: app, maxSwipes: 18)
        XCTAssertTrue(us10yTile.waitForExistence(timeout: 5.0), "US10Y tile should appear in 36-benchmark pulse grid.")
        us10yTile.tap()

        let closeDetail = app.buttons["asset_detail_close"]
        XCTAssertTrue(closeDetail.waitForExistence(timeout: 5.0), "US10Y AssetDetailSheet should present cleanly.")

        let statExtremes = app.descendants(matching: .any)["asset_stat_extremes"].firstMatch
        XCTAssertTrue(statExtremes.waitForExistence(timeout: 4.0), "Statistical Extremes Ribbon (RSI/Z-Score/Vol) should render.")

        let sensitivityCard = app.descendants(matching: .any)["asset_macro_sensitivity"].firstMatch
        XCTAssertTrue(sensitivityCard.waitForExistence(timeout: 4.0), "Interactive Macro Sensitivity card should render.")

        let peerWeb = app.descendants(matching: .any)["asset_peer_web"].firstMatch
        XCTAssertTrue(peerWeb.waitForExistence(timeout: 4.0), "Interactive Peer Correlation Web should render.")

        let tltPeerChip = app.buttons["asset_peer_chip_TLT"]
        scrollUntilVisible(element: tltPeerChip, in: app, maxSwipes: 12)
        XCTAssertTrue(tltPeerChip.waitForExistence(timeout: 5.0), "TLT peer chip should appear inside US10Y Peer Correlation Web.")
        tltPeerChip.tap()

        let backPeerPill = app.buttons["asset_detail_back_peer"]
        XCTAssertTrue(backPeerPill.waitForExistence(timeout: 5.0), "Tapping peer chip should morph sheet live and reveal breadcrumb back pill.")
        Thread.sleep(forTimeInterval: 0.40)
        attachScreenshot(app: app, named: "21_v104_detail_rabbit_hole")

        // Verify breadcrumb back-navigation returns smoothly to US10Y
        if backPeerPill.isHittable {
            backPeerPill.tap()
            Thread.sleep(forTimeInterval: 0.25)
        }
        closeDetail.tap()

        // 22 (v1.04): Stress Lab -> 2022 Crisis -> Historical Analog Radar + 3-Hop Causal Chain + Portfolio Tilt Solutions
        let stressTab = app.tabBars.buttons["压力测试"]
        XCTAssertTrue(stressTab.waitForExistence(timeout: 6.0))
        stressTab.tap()

        let crisis2022 = app.buttons["crisis_2022_rates"]
        scrollUntilVisible(element: crisis2022, in: app, maxSwipes: 5)
        XCTAssertTrue(crisis2022.waitForExistence(timeout: 5.0), "2022 Inflation Tightening historical crisis button should exist.")
        crisis2022.tap()

        let analogCard = app.descendants(matching: .any)["stress_analog_transmission_card"].firstMatch
        XCTAssertTrue(analogCard.waitForExistence(timeout: 5.0), "Historical Analog & Causal Transmission Explorer card should render.")

        let stage1Node = app.buttons["transmission_node_1"]
        scrollUntilVisible(element: stage1Node, in: app, maxSwipes: 8)
        if stage1Node.waitForExistence(timeout: 4.0) && stage1Node.isHittable {
            stage1Node.tap()
            Thread.sleep(forTimeInterval: 0.25)
        }

        let tiltDefensive = app.buttons["tilt_apply_defensive_shield"]
        scrollUntilVisible(element: tiltDefensive, in: app, maxSwipes: 5)
        XCTAssertTrue(tiltDefensive.waitForExistence(timeout: 5.0), "Portfolio Tilt Solutions should expose Defensive Shield apply CTA.")
        Thread.sleep(forTimeInterval: 0.35)
        attachScreenshot(app: app, named: "22_v104_analog_transmission")
    }

    @MainActor
    func testCaptureV105DesksCurrencyLedgerAndRiskBudget() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestMode", "-UITestChinese", "-UITestDark"]
        app.launch()

        // 24 (v1.05): Realized Regime History Ledger Sheet
        let compass = app.descendants(matching: .any)["radar_regime_compass"].firstMatch
        XCTAssertTrue(compass.waitForExistence(timeout: 8.0), "Radar regime compass should render immediately.")

        let ledgerButton = app.buttons["radar_ledger_button"]
        scrollUntilVisible(element: ledgerButton, in: app, maxSwipes: 6)
        XCTAssertTrue(ledgerButton.waitForExistence(timeout: 5.0), "Radar should expose Regime History Ledger button.")
        ledgerButton.tap()

        let closeLedger = app.buttons["regime_ledger_close"]
        XCTAssertTrue(closeLedger.waitForExistence(timeout: 5.0), "Regime History Ledger sheet should present cleanly.")
        Thread.sleep(forTimeInterval: 0.35)
        attachScreenshot(app: app, named: "24_v105_regime_ledger")
        closeLedger.tap()

        // 23 (v1.05): Institutional Watchlist Desk Switch -> Inflation & Real -> Gold Detail -> CNY ¥/克 Overlay
        let all24Desk = app.buttons["radar_desk_all24"]
        scrollUntilVisible(element: all24Desk, in: app, maxSwipes: 18)
        XCTAssertTrue(all24Desk.waitForExistence(timeout: 5.0), "Watchlist Desk switcher should appear on Radar.")

        let inflationDesk = app.buttons["radar_desk_inflationCommodities"]
        scrollHorizontalStripUntilVisible(
            element: inflationDesk,
            anchor: all24Desk,
            swipeLeft: true,
            in: app,
            maxSwipes: 5
        )
        XCTAssertTrue(inflationDesk.waitForExistence(timeout: 5.0), "Inflation & Real desk pill should be reachable.")
        inflationDesk.tap()
        Thread.sleep(forTimeInterval: 0.25)

        let goldTile = app.buttons["asset_tile_GOLD"]
        scrollUntilVisible(element: goldTile, in: app, maxSwipes: 6)
        XCTAssertTrue(goldTile.waitForExistence(timeout: 5.0), "GOLD tile should appear inside Inflation & Real desk.")
        goldTile.tap()

        let closeDetail = app.buttons["asset_detail_close"]
        XCTAssertTrue(closeDetail.waitForExistence(timeout: 5.0), "GOLD AssetDetailSheet should present cleanly.")

        let cnyButton = app.buttons["detail_currency_cny"]
        scrollUntilVisible(element: cnyButton, in: app, maxSwipes: 4)
        XCTAssertTrue(cnyButton.waitForExistence(timeout: 5.0), "CNY valuation currency pill should appear on GOLD detail sheet.")
        cnyButton.tap()
        Thread.sleep(forTimeInterval: 1.0)
        attachScreenshot(app: app, named: "23_v105_currency_gold_cny")

        let usdButton = app.buttons["detail_currency_usd"]
        if usdButton.waitForExistence(timeout: 3.0) && usdButton.isHittable {
            usdButton.tap()
            Thread.sleep(forTimeInterval: 0.20)
        }
        closeDetail.tap()

        // Reset Watchlist Desk back to All 36 so persisted state never leaks across tests
        scrollUntilVisible(element: inflationDesk, in: app, maxSwipes: 5)
        if inflationDesk.exists {
            scrollHorizontalStripUntilVisible(
                element: all24Desk,
                anchor: inflationDesk,
                swipeLeft: false,
                in: app,
                maxSwipes: 5
            )
            if all24Desk.exists && all24Desk.isHittable {
                all24Desk.tap()
                Thread.sleep(forTimeInterval: 0.20)
            }
        }

        // 25 (v1.05): Stress Lab -> 2022 Crisis -> -5% Risk Budget Breach & Auto-Fit CTA
        let stressTab = app.tabBars.buttons["压力测试"]
        XCTAssertTrue(stressTab.waitForExistence(timeout: 6.0))
        stressTab.tap()

        let crisis2022 = app.buttons["crisis_2022_rates"]
        scrollUntilVisible(element: crisis2022, in: app, maxSwipes: 5)
        XCTAssertTrue(crisis2022.waitForExistence(timeout: 5.0), "2022 Inflation Tightening crisis button should exist.")
        crisis2022.tap()
        Thread.sleep(forTimeInterval: 0.25)

        let budgetCard = app.descendants(matching: .any)["stress_risk_budget_card"].firstMatch
        XCTAssertTrue(budgetCard.waitForExistence(timeout: 5.0), "Drawdown Risk Budget card should exist in Stress Lab.")

        let chip5 = app.buttons["risk_budget_chip_5"]
        scrollUntilVisible(element: chip5, in: app, maxSwipes: 34)
        XCTAssertTrue(chip5.waitForExistence(timeout: 5.0), "-5% risk budget chip should be scrollable and tappable.")
        chip5.tap()
        Thread.sleep(forTimeInterval: 0.30)

        let autoFitButton = app.buttons["stress_risk_budget_autofit"]
        scrollUntilVisible(element: autoFitButton, in: app, maxSwipes: 6)
        XCTAssertTrue(autoFitButton.waitForExistence(timeout: 5.0), "Auto-Fit Mix CTA should appear when 2022 crisis breaches -5% budget.")
        Thread.sleep(forTimeInterval: 0.35)
        attachScreenshot(app: app, named: "25_v105_risk_budget_autofit")

        // Reset risk budget back to default 8% cleanly
        let chip8 = app.buttons["risk_budget_chip_8"]
        scrollDownUntilVisible(element: chip8, in: app, maxSwipes: 3)
        if chip8.exists && chip8.isHittable {
            chip8.tap()
            Thread.sleep(forTimeInterval: 0.15)
        }
    }

    @MainActor
    func testCaptureV106MegaUniverse() throws {
        if UIDevice.current.userInterfaceIdiom == .pad {
            throw XCTSkip("v1.06 Mega-Universe iPhone capture suite runs on iPhone Simulator.")
        }

        let app = XCUIApplication()
        app.launchArguments = ["-UITestMode", "-UITestChinese", "-UITestDark"]
        app.launch()

        let compass = app.descendants(matching: .any)["radar_regime_compass"].firstMatch
        XCTAssertTrue(compass.waitForExistence(timeout: 8.0), "Radar regime compass should render immediately on launch.")

        // 26 (v1.06): Live 4-Tenor US Treasury Yield Curve Sheet
        let yieldCurveButton = app.buttons["radar_yield_curve_button"]
        XCTAssertTrue(yieldCurveButton.waitForExistence(timeout: 6.0), "Radar Yield Curve button should exist in quick-action strip.")
        yieldCurveButton.tap()

        let closeYieldCurve = app.buttons["yield_curve_sheet_close"]
        XCTAssertTrue(closeYieldCurve.waitForExistence(timeout: 6.0), "YieldCurveSheet should present cleanly.")
        Thread.sleep(forTimeInterval: 0.65)
        attachScreenshot(app: app, named: "26_v106_yield_curve")
        closeYieldCurve.tap()
        Thread.sleep(forTimeInterval: 0.55)

        // 28 (v1.06): Universal Market Search Sheet + NVDA chip filter
        let searchButton = app.buttons["radar_search_button"]
        XCTAssertTrue(searchButton.waitForExistence(timeout: 6.0), "Radar Search button should exist in quick-action strip.")
        searchButton.tap()

        let searchField = app.textFields["market_search_field"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 6.0), "MarketSearchSheet search field should present cleanly.")
        let nvdaChip = app.buttons["market_search_chip_NVDA"]
        XCTAssertTrue(nvdaChip.waitForExistence(timeout: 6.0), "NVDA suggestion chip should render inside MarketSearchSheet.")
        nvdaChip.tap()
        let nvdaRow = app.buttons["market_search_row_asset_nvda"]
        _ = nvdaRow.waitForExistence(timeout: 6.0)
        Thread.sleep(forTimeInterval: 0.65)
        attachScreenshot(app: app, named: "28_v106_search")
        let closeSearch = app.buttons["market_search_close"]
        XCTAssertTrue(closeSearch.waitForExistence(timeout: 6.0))
        closeSearch.tap()
        Thread.sleep(forTimeInterval: 0.55)

        // 29 (v1.06): 60-Second Morning Ritual 5-Card Deck + Check-In
        let ritualButton = app.buttons["radar_ritual_button"]
        XCTAssertTrue(ritualButton.waitForExistence(timeout: 6.0), "Radar Morning Ritual button should exist in quick-action strip.")
        ritualButton.tap()

        let closeRitual = app.buttons["ritual_sheet_close"]
        XCTAssertTrue(closeRitual.waitForExistence(timeout: 6.0), "MorningRitualSheet should present cleanly.")
        Thread.sleep(forTimeInterval: 0.65)
        attachScreenshot(app: app, named: "29_v106_morning_ritual")

        let nextRitual = app.buttons["ritual_next_button"]
        for _ in 0..<4 {
            XCTAssertTrue(nextRitual.waitForExistence(timeout: 6.0), "MorningRitualSheet Next button should advance slides 1..4.")
            nextRitual.tap()
            Thread.sleep(forTimeInterval: 0.30)
        }
        let checkInButton = app.buttons["ritual_checkin_button"]
        XCTAssertTrue(checkInButton.waitForExistence(timeout: 6.0), "Slide 5 should reveal Morning Check-In button.")
        checkInButton.tap()
        Thread.sleep(forTimeInterval: 0.50)
        if closeRitual.exists && closeRitual.isHittable {
            closeRitual.tap()
            Thread.sleep(forTimeInterval: 0.55)
        }

        // 30 (v1.06): Macro Arcade -> Time Machine Quiz -> Reveal Answer
        let arcadeButton = app.buttons["radar_arcade_button"]
        XCTAssertTrue(arcadeButton.waitForExistence(timeout: 6.0), "Radar Macro Arcade button should exist in quick-action strip.")
        arcadeButton.tap()

        let closeArcade = app.buttons["arcade_sheet_close"]
        XCTAssertTrue(closeArcade.waitForExistence(timeout: 6.0), "MacroArcadeSheet should present cleanly.")
        let quizTab = app.buttons["arcade_tab_quiz"]
        scrollUntilVisible(element: quizTab, in: app, maxSwipes: 4)
        XCTAssertTrue(quizTab.waitForExistence(timeout: 6.0), "MacroArcadeSheet Quiz tab should exist.")
        quizTab.tap()
        Thread.sleep(forTimeInterval: 0.45)

        let quizOpt0 = app.buttons["arcade_quiz_opt_0"]
        scrollUntilVisible(element: quizOpt0, in: app, maxSwipes: 6)
        XCTAssertTrue(quizOpt0.waitForExistence(timeout: 6.0), "First quiz answer button should be visible.")
        quizOpt0.tap()
        Thread.sleep(forTimeInterval: 0.65)
        attachScreenshot(app: app, named: "30_v106_arcade_quiz")
        closeArcade.tap()
        Thread.sleep(forTimeInterval: 0.55)

        // 27 (v1.06): Tappable Breadth Gauge -> 8-Ratio Spread Explorer Sheet
        let breadthGoldSilver = app.buttons["breadth_metric_breadth_gold_silver"]
        scrollUntilVisible(element: breadthGoldSilver, in: app, maxSwipes: 16)
        XCTAssertTrue(breadthGoldSilver.waitForExistence(timeout: 6.0), "Gold/Silver breadth gauge button should appear on Radar.")
        breadthGoldSilver.tap()

        let closeRatio = app.buttons["spread_ratio_sheet_close"]
        XCTAssertTrue(closeRatio.waitForExistence(timeout: 6.0), "SpreadRatioSheet should present cleanly.")
        Thread.sleep(forTimeInterval: 0.65)
        attachScreenshot(app: app, named: "27_v106_spread_ratio")
        closeRatio.tap()
        Thread.sleep(forTimeInterval: 0.55)

        // 32 (v1.06): Custom Watchlist Desk Composer Sheet (+ New Desk + 2 asset chips)
        let allDesk = app.buttons["radar_desk_all24"]
        scrollUntilVisible(element: allDesk, in: app, maxSwipes: 16)
        XCTAssertTrue(allDesk.waitForExistence(timeout: 6.0), "Watchlist Desk switcher should appear on Radar.")

        let newDeskButton = app.buttons["radar_new_desk_button"]
        scrollHorizontalStripUntilVisible(
            element: newDeskButton,
            anchor: allDesk,
            swipeLeft: true,
            in: app,
            maxSwipes: 10
        )
        XCTAssertTrue(newDeskButton.waitForExistence(timeout: 6.0), "+ New Desk button should be reachable in desk strip.")
        newDeskButton.tap()

        let closeCustomDesk = app.buttons["custom_desk_close"]
        let saveCustomDesk = app.buttons["custom_desk_save_button"]
        XCTAssertTrue(closeCustomDesk.waitForExistence(timeout: 6.0), "CustomDeskComposerSheet should present cleanly.")
        XCTAssertTrue(saveCustomDesk.waitForExistence(timeout: 6.0), "Custom desk Save button should exist.")

        let chipUS10Y = app.buttons["custom_desk_asset_US10Y"]
        scrollUntilVisible(element: chipUS10Y, in: app, maxSwipes: 6)
        if chipUS10Y.waitForExistence(timeout: 6.0) && chipUS10Y.isHittable {
            chipUS10Y.tap()
            Thread.sleep(forTimeInterval: 0.20)
        }
        let chipTLT = app.buttons["custom_desk_asset_TLT"]
        scrollUntilVisible(element: chipTLT, in: app, maxSwipes: 4)
        if chipTLT.waitForExistence(timeout: 6.0) && chipTLT.isHittable {
            chipTLT.tap()
            Thread.sleep(forTimeInterval: 0.20)
        }
        Thread.sleep(forTimeInterval: 0.65)
        attachScreenshot(app: app, named: "32_v106_custom_desk")
        closeCustomDesk.tap()
        Thread.sleep(forTimeInterval: 0.55)

        // 31 (v1.06): Asset Detail -> 1-Tap PK Duel -> AssetDuelSheet
        let goldTile = app.buttons["asset_tile_GOLD"]
        scrollUntilVisible(element: goldTile, in: app, maxSwipes: 12)
        XCTAssertTrue(goldTile.waitForExistence(timeout: 6.0), "GOLD tile should appear in 36-benchmark pulse grid.")
        goldTile.tap()

        let closeDetail = app.buttons["asset_detail_close"]
        XCTAssertTrue(closeDetail.waitForExistence(timeout: 6.0), "GOLD AssetDetailSheet should present cleanly.")
        let duelButton = app.buttons["detail_duel_button"]
        scrollUntilVisible(element: duelButton, in: app, maxSwipes: 10)
        XCTAssertTrue(duelButton.waitForExistence(timeout: 6.0), "PK Duel button should appear inside AssetDetailSheet.")
        duelButton.tap()

        let closeDuel = app.buttons["duel_sheet_close"]
        XCTAssertTrue(closeDuel.waitForExistence(timeout: 6.0), "AssetDuelSheet should present after 340ms sheet handoff.")
        Thread.sleep(forTimeInterval: 0.65)
        attachScreenshot(app: app, named: "31_v106_asset_duel")
        closeDuel.tap()
        Thread.sleep(forTimeInterval: 0.55)

        // 33 (v1.06): Brief Studio Full Poster Preview -> Page 3 (Yield Curve & Movers)
        let briefTab = app.tabBars.buttons["简报"]
        XCTAssertTrue(briefTab.waitForExistence(timeout: 6.0), "Brief tab should be accessible after closing AssetDuelSheet.")
        briefTab.tap()

        let previewButton = app.buttons["brief_preview_button"]
        scrollUntilVisible(element: previewButton, in: app, maxSwipes: 6)
        XCTAssertTrue(previewButton.waitForExistence(timeout: 6.0), "Full Poster Preview button should appear on Brief tab.")
        previewButton.tap()

        let closePoster = app.buttons["brief_preview_close"]
        XCTAssertTrue(closePoster.waitForExistence(timeout: 6.0), "FullPosterPreviewSheet should present cleanly.")

        let page3Button = app.buttons["sheet_brief_page_yieldAndMovers"]
        XCTAssertTrue(page3Button.waitForExistence(timeout: 6.0), "Page 3 Yield & Movers switcher button should appear in poster preview sheet.")
        page3Button.tap()
        Thread.sleep(forTimeInterval: 0.75)
        attachScreenshot(app: app, named: "33_v106_brief_page3_curve")
        closePoster.tap()
    }

    @MainActor
    func testCaptureIPadDualPaneCommandDeck() throws {
        if UIDevice.current.userInterfaceIdiom != .pad {
            throw XCTSkip("iPad Pro Dual-Pane Command Deck capture runs on iPad Simulator.")
        }

        // iPad Capture 01: Carbon Obsidian Dark Dual-Pane Radar + Inline Quick Inspector (ZH)
        let darkApp = XCUIApplication()
        darkApp.launchArguments = ["-UITestMode", "-UITestChinese", "-UITestDark"]
        darkApp.launch()

        let darkCompass = darkApp.descendants(matching: .any)["radar_regime_compass"].firstMatch
        XCTAssertTrue(darkCompass.waitForExistence(timeout: 10.0), "iPad Dark Radar Compass should render in left pane.")
        let darkInspector = darkApp.descendants(matching: .any)["radar_ipad_quick_inspector"].firstMatch
        XCTAssertTrue(darkInspector.waitForExistence(timeout: 8.0), "iPad Dark Dual-Pane inline Quick Inspector should render in right pane.")
        Thread.sleep(forTimeInterval: 0.40)
        attachScreenshot(app: darkApp, named: "ipad_01_radar_duo_dark")

        let goldChip = darkApp.buttons["ipad_inspector_chip_GOLD"]
        if goldChip.waitForExistence(timeout: 3.0) && goldChip.isHittable {
            goldChip.tap()
            Thread.sleep(forTimeInterval: 0.25)
        }
        darkApp.terminate()

        // iPad Capture 02: Swiss Museum Ivory Light Dual-Pane Radar + Inline Quick Inspector (EN)
        let lightApp = XCUIApplication()
        lightApp.launchArguments = ["-UITestMode", "-UITestEnglish", "-UITestLight"]
        lightApp.launch()

        let lightCompass = lightApp.descendants(matching: .any)["radar_regime_compass"].firstMatch
        XCTAssertTrue(lightCompass.waitForExistence(timeout: 10.0), "iPad Light Radar Compass should render in left pane.")
        let lightInspector = lightApp.descendants(matching: .any)["radar_ipad_quick_inspector"].firstMatch
        XCTAssertTrue(lightInspector.waitForExistence(timeout: 8.0), "iPad Light Dual-Pane inline Quick Inspector should render in right pane.")
        Thread.sleep(forTimeInterval: 0.40)
        attachScreenshot(app: lightApp, named: "ipad_02_radar_duo_light")
    }

    @MainActor
    private func runFullScreenshotFlow(
        launchArguments: [String],
        screenshotPrefix: String,
        stressTabLabel: String,
        calendarTabLabel: String,
        briefTabLabel: String,
        captureExtendedWaveScreens: Bool
    ) throws {
        let app = XCUIApplication()
        app.launchArguments = launchArguments
        app.launch()

        // 01: Radar Terminal (Compass v2 + 30D Trajectory Trail)
        let compass = app.descendants(matching: .any)["radar_regime_compass"].firstMatch
        XCTAssertTrue(compass.waitForExistence(timeout: 8.0), "Radar regime compass should render immediately on launch.")
        attachScreenshot(app: app, named: "\(screenshotPrefix)01_radar")

        // 11 (v1.01): Radar Factor Attribution Drawer & Regime-Flip Triggers (EN + ZH)
        let attributionToggle = app.buttons["radar_attribution_toggle"]
        scrollUntilVisible(element: attributionToggle, in: app, maxSwipes: 9)
        XCTAssertTrue(attributionToggle.waitForExistence(timeout: 5.0), "Radar attribution toggle should appear inside the KPI ledger card.")
        attributionToggle.tap()

        let simulateFlipButton = app.buttons["radar_simulate_flip_button"]
        scrollUntilVisible(element: simulateFlipButton, in: app, maxSwipes: 5)
        XCTAssertTrue(simulateFlipButton.waitForExistence(timeout: 5.0), "Regime-flip trigger simulate button should appear when attribution drawer is expanded.")
        Thread.sleep(forTimeInterval: 0.30)
        attachScreenshot(app: app, named: "\(screenshotPrefix)11_radar_attribution")

        scrollDownUntilVisible(element: attributionToggle, in: app, maxSwipes: 5)
        if attributionToggle.exists && attributionToggle.isHittable {
            attributionToggle.tap()
            Thread.sleep(forTimeInterval: 0.25)
        }

        // 02: Asset Detail Sheet (scroll to US10Y tile and open)
        let us10yTile = app.buttons["asset_tile_US10Y"]
        scrollUntilVisible(element: us10yTile, in: app, maxSwipes: 18)
        XCTAssertTrue(us10yTile.waitForExistence(timeout: 5.0), "US10Y tile should appear in 36-benchmark pulse grid.")
        us10yTile.tap()

        let closeDetail = app.buttons["asset_detail_close"]
        XCTAssertTrue(closeDetail.waitForExistence(timeout: 5.0), "AssetDetailSheet should present cleanly.")
        attachScreenshot(app: app, named: "\(screenshotPrefix)02_asset_detail")
        closeDetail.tap()

        // 06 (Wave 2A/2B): Radar Bloomberg Heatmap Mode + 30D Metric Toggle
        if captureExtendedWaveScreens {
            let heatmapButton = app.buttons["radar_mode_heatmap"]
            scrollUntilVisible(element: heatmapButton, in: app, maxSwipes: 9)
            XCTAssertTrue(heatmapButton.waitForExistence(timeout: 5.0), "Radar Heatmap mode toggle should exist.")
            heatmapButton.tap()

            let metric30D = app.buttons["radar_metric_30d"]
            if metric30D.waitForExistence(timeout: 3.0) {
                metric30D.tap()
            }

            let heatmapTile = app.buttons["heatmap_tile_US10Y"]
            XCTAssertTrue(heatmapTile.waitForExistence(timeout: 5.0), "Heatmap tiles should render cleanly.")
            Thread.sleep(forTimeInterval: 0.25)
            attachScreenshot(app: app, named: "\(screenshotPrefix)06_radar_heatmap")

            let gridButton = app.buttons["radar_mode_grid"]
            if gridButton.exists {
                gridButton.tap()
            }
        }

        // 03: Stress Lab Tab + Trigger Hawkish Preset + Above-the-Fold Shift Feedback
        let stressTab = app.tabBars.buttons[stressTabLabel]
        XCTAssertTrue(stressTab.waitForExistence(timeout: 6.0))
        stressTab.tap()

        let hawkishPreset = app.buttons["preset_hawkish_repricing"]
        XCTAssertTrue(hawkishPreset.waitForExistence(timeout: 5.0))
        hawkishPreset.tap()

        let resetButton = app.buttons["stress_reset_button"]
        XCTAssertTrue(resetButton.waitForExistence(timeout: 4.0))
        XCTAssertTrue(resetButton.isEnabled, "Reset button should enable once a stress preset is active.")
        Thread.sleep(forTimeInterval: 0.25)
        attachScreenshot(app: app, named: "\(screenshotPrefix)03_stress_lab")

        // 09 (Wave 2B/3): Stress Lab Impulse Chart + Mix Sensitivity + 8x8 Crosshair Correlation Matrix
        if captureExtendedWaveScreens {
            let matrixCard = app.descendants(matching: .any)["stress_correlation_matrix"].firstMatch
            scrollUntilVisible(element: matrixCard, in: app, maxSwipes: 34)
            XCTAssertTrue(
                matrixCard.waitForExistence(timeout: 4.0) && matrixCard.isHittable,
                "Stress Lab ScrollView should scroll smoothly past PrecisionFaderControls to reveal 8x8 Correlation Matrix."
            )
            Thread.sleep(forTimeInterval: 0.30)
            attachScreenshot(app: app, named: "\(screenshotPrefix)09_stress_matrix")
        } else {
            resetButton.tap()
        }

        // 04: Calendar Tab + Tier-1 Filter (with 0.35s settle for crisp WCAG-AAA gold pill capture)
        let calendarTab = app.tabBars.buttons[calendarTabLabel]
        XCTAssertTrue(calendarTab.waitForExistence(timeout: 5.0))
        calendarTab.tap()

        let nextCatalyst = app.descendants(matching: .any)["calendar_next_catalyst"].firstMatch
        XCTAssertTrue(nextCatalyst.waitForExistence(timeout: 6.0), "Next major catalyst card should render on Calendar tab.")
        let tier1Filter = app.buttons["calendar_filter_tier1"]
        XCTAssertTrue(tier1Filter.waitForExistence(timeout: 5.0))
        tier1Filter.tap()
        Thread.sleep(forTimeInterval: 0.35)
        attachScreenshot(app: app, named: "\(screenshotPrefix)04_calendar")

        // 08 (Wave 2B/2C): Expanded "What to Watch" 3-Bullet Institutional Prep Checklist
        if captureExtendedWaveScreens {
            let firstChecklistToggle = app.buttons.matching(
                NSPredicate(format: "identifier BEGINSWITH 'event_brief_toggle_'")
            ).firstMatch
            scrollUntilVisible(element: firstChecklistToggle, in: app, maxSwipes: 7)
            if firstChecklistToggle.waitForExistence(timeout: 4.0) {
                firstChecklistToggle.tap()
                Thread.sleep(forTimeInterval: 0.35)
                attachScreenshot(app: app, named: "\(screenshotPrefix)08_calendar_checklist")
            }
        }

        // 12 (v1.01): 1-Tap Catalyst Hero -> Stress Lab Simulation Banner (EN + ZH)
        let heroSimulate = app.buttons["calendar_hero_simulate_button"]
        scrollDownUntilVisible(element: heroSimulate, in: app, maxSwipes: 5)
        XCTAssertTrue(heroSimulate.waitForExistence(timeout: 5.0), "Next catalyst hero card should expose 1-tap Stress-Test Catalyst button.")
        heroSimulate.tap()

        let catalystBanner = app.descendants(matching: .any)["stress_catalyst_banner"].firstMatch
        scrollDownUntilVisible(element: catalystBanner, in: app, maxSwipes: 5)
        XCTAssertTrue(catalystBanner.waitForExistence(timeout: 6.0), "Tapping Stress-Test Catalyst should activate Stress Lab with active catalyst banner.")
        Thread.sleep(forTimeInterval: 0.30)
        attachScreenshot(app: app, named: "\(screenshotPrefix)12_catalyst_to_stress")

        // 05: Brief & Settings Tab + Full Poster Preview (Obsidian Gold)
        let briefTab = app.tabBars.buttons[briefTabLabel]
        XCTAssertTrue(briefTab.waitForExistence(timeout: 5.0))
        briefTab.tap()

        let previewButton = app.buttons["brief_preview_button"]
        scrollUntilVisible(element: previewButton, in: app, maxSwipes: 4)
        XCTAssertTrue(previewButton.waitForExistence(timeout: 5.0))
        previewButton.tap()

        let closePoster = app.buttons["brief_preview_close"]
        XCTAssertTrue(closePoster.waitForExistence(timeout: 5.0))
        Thread.sleep(forTimeInterval: 0.25)
        attachScreenshot(app: app, named: "\(screenshotPrefix)05_brief_poster")

        // 07 & 10 (Wave 3): Editorial Ivory & Midnight Emerald Museum Poster Editions
        if captureExtendedWaveScreens {
            let ivoryButton = app.buttons["sheet_poster_theme_editorialIvory"]
            if ivoryButton.waitForExistence(timeout: 4.0) {
                ivoryButton.tap()
                Thread.sleep(forTimeInterval: 0.65)
                attachScreenshot(app: app, named: "\(screenshotPrefix)07_poster_ivory")
            }
            let emeraldButton = app.buttons["sheet_poster_theme_midnightEmerald"]
            if emeraldButton.waitForExistence(timeout: 4.0) {
                emeraldButton.tap()
                Thread.sleep(forTimeInterval: 0.65)
                attachScreenshot(app: app, named: "\(screenshotPrefix)10_poster_emerald")
            }
            let goldButton = app.buttons["sheet_poster_theme_obsidianGold"]
            if goldButton.exists {
                goldButton.tap()
            }
        }

        closePoster.tap()

        // 13 (v1.01): Evolution Log / Changelog Sheet in Settings (EN + ZH)
        let changelogButton = app.buttons["settings_changelog_button"]
        scrollUntilVisible(element: changelogButton, in: app, maxSwipes: 24)
        XCTAssertTrue(changelogButton.waitForExistence(timeout: 5.0), "Settings Evolution Log button should render at bottom of Brief tab.")
        changelogButton.tap()

        let closeChangelog = app.buttons["changelog_sheet_close"]
        XCTAssertTrue(closeChangelog.waitForExistence(timeout: 5.0), "MacroPulseChangelogSheet should present cleanly.")
        Thread.sleep(forTimeInterval: 0.30)
        attachScreenshot(app: app, named: "\(screenshotPrefix)13_changelog_sheet")
        closeChangelog.tap()
    }

    @MainActor
    private func attachScreenshot(app: XCUIApplication, named name: String) {
        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func scrollUntilVisible(element: XCUIElement, in app: XCUIApplication, maxSwipes: Int) {
        var attempts = 0
        let safeBottomY = app.frame.height - 150
        var lastMidY: CGFloat = -1
        while attempts < maxSwipes {
            if element.exists && element.isHittable {
                let midY = element.frame.midY
                if midY > 90 && element.frame.maxY < safeBottomY {
                    break
                }
                if lastMidY >= 0 && abs(midY - lastMidY) < 4 {
                    break
                }
                lastMidY = midY
            }
            if element.exists && element.frame.height > 0 && element.frame.maxY < 90 {
                app.swipeDown()
            } else {
                app.swipeUp()
            }
            attempts += 1
        }
    }

    @MainActor
    private func scrollDownUntilVisible(element: XCUIElement, in app: XCUIApplication, maxSwipes: Int) {
        var attempts = 0
        while (!element.exists || !element.isHittable) && attempts < maxSwipes {
            app.swipeDown()
            attempts += 1
        }
    }

    @MainActor
    private func scrollHorizontalStripUntilVisible(
        element: XCUIElement,
        anchor: XCUIElement,
        swipeLeft: Bool,
        in app: XCUIApplication,
        maxSwipes: Int
    ) {
        let stripY = min(max(anchor.frame.midY, 110.0), max(110.0, app.frame.height - 170.0))
        let startX = swipeLeft ? app.frame.width * 0.84 : app.frame.width * 0.16
        let endX = swipeLeft ? app.frame.width * 0.16 : app.frame.width * 0.84
        var attempts = 0
        while attempts < maxSwipes {
            if element.exists && element.isHittable {
                let frame = element.frame
                if frame.minX >= 8.0 && frame.maxX <= app.frame.width - 8.0 {
                    break
                }
            }
            let origin = app.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: startX, dy: stripY))
            let end = origin.withOffset(CGVector(dx: endX, dy: stripY))
            start.press(forDuration: 0.05, thenDragTo: end)
            attempts += 1
        }
    }
}
