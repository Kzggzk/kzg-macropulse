import XCTest

final class MacroPulseUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFullFlowAndCaptureAppStoreScreenshots() throws {
        try runFullScreenshotFlow(
            launchArguments: ["-UITestMode", "-UITestEnglish"],
            screenshotPrefix: "",
            stressTabLabel: "Stress Lab",
            calendarTabLabel: "Calendar",
            briefTabLabel: "Brief",
            captureExtendedWave2AScreens: true
        )
    }

    @MainActor
    func testCaptureChineseAppStoreScreenshots() throws {
        try runFullScreenshotFlow(
            launchArguments: ["-UITestMode", "-appLanguage", "zh-Hans"],
            screenshotPrefix: "zh_",
            stressTabLabel: "压力测试",
            calendarTabLabel: "日历",
            briefTabLabel: "简报",
            captureExtendedWave2AScreens: false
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
        scrollUntilVisible(element: zhButton, in: app, maxSwipes: 8)
        XCTAssertTrue(zhButton.waitForExistence(timeout: 5.0))
        zhButton.tap()

        XCTAssertTrue(app.tabBars.buttons["雷达"].waitForExistence(timeout: 4.0))
        XCTAssertTrue(app.tabBars.buttons["压力测试"].exists)
        XCTAssertTrue(app.tabBars.buttons["日历"].exists)
        XCTAssertTrue(app.tabBars.buttons["简报"].exists)
    }

    @MainActor
    private func runFullScreenshotFlow(
        launchArguments: [String],
        screenshotPrefix: String,
        stressTabLabel: String,
        calendarTabLabel: String,
        briefTabLabel: String,
        captureExtendedWave2AScreens: Bool
    ) throws {
        let app = XCUIApplication()
        app.launchArguments = launchArguments
        app.launch()

        // 01: Radar Terminal (Compass v2 + 30D Trajectory Trail)
        let compass = app.descendants(matching: .any)["radar_regime_compass"].firstMatch
        XCTAssertTrue(compass.waitForExistence(timeout: 8.0), "Radar regime compass should render immediately on launch.")
        attachScreenshot(app: app, named: "\(screenshotPrefix)01_radar")

        // 02: Asset Detail Sheet (scroll to US10Y tile and open)
        let us10yTile = app.buttons["asset_tile_US10Y"]
        scrollUntilVisible(element: us10yTile, in: app, maxSwipes: 6)
        XCTAssertTrue(us10yTile.waitForExistence(timeout: 5.0), "US10Y tile should appear in 10-asset pulse grid.")
        us10yTile.tap()

        let closeDetail = app.buttons["asset_detail_close"]
        XCTAssertTrue(closeDetail.waitForExistence(timeout: 5.0), "AssetDetailSheet should present cleanly.")
        attachScreenshot(app: app, named: "\(screenshotPrefix)02_asset_detail")
        closeDetail.tap()

        // 06 (Wave 2A): Radar Bloomberg Heatmap Mode + 30D Metric Toggle
        if captureExtendedWave2AScreens {
            let heatmapButton = app.buttons["radar_mode_heatmap"]
            scrollUntilVisible(element: heatmapButton, in: app, maxSwipes: 3)
            XCTAssertTrue(heatmapButton.waitForExistence(timeout: 5.0), "Radar Heatmap mode toggle should exist.")
            heatmapButton.tap()

            let metric30D = app.buttons["radar_metric_30d"]
            if metric30D.waitForExistence(timeout: 3.0) {
                metric30D.tap()
            }

            let heatmapTile = app.buttons["heatmap_tile_US10Y"]
            XCTAssertTrue(heatmapTile.waitForExistence(timeout: 5.0), "Heatmap tiles should render cleanly.")
            attachScreenshot(app: app, named: "\(screenshotPrefix)06_radar_heatmap")

            let gridButton = app.buttons["radar_mode_grid"]
            if gridButton.exists {
                gridButton.tap()
            }
        }

        // 03: Stress Lab Tab + Trigger Hawkish Preset
        let stressTab = app.tabBars.buttons[stressTabLabel]
        XCTAssertTrue(stressTab.waitForExistence(timeout: 6.0))
        stressTab.tap()

        let hawkishPreset = app.buttons["preset_hawkish_repricing"]
        XCTAssertTrue(hawkishPreset.waitForExistence(timeout: 5.0))
        hawkishPreset.tap()

        let resetButton = app.buttons["stress_reset_button"]
        XCTAssertTrue(resetButton.waitForExistence(timeout: 4.0))
        XCTAssertTrue(resetButton.isEnabled, "Reset button should enable once a stress preset is active.")
        attachScreenshot(app: app, named: "\(screenshotPrefix)03_stress_lab")
        resetButton.tap()

        // 04: Calendar Tab + Tier-1 Filter
        let calendarTab = app.tabBars.buttons[calendarTabLabel]
        XCTAssertTrue(calendarTab.waitForExistence(timeout: 5.0))
        calendarTab.tap()

        let nextCatalyst = app.descendants(matching: .any)["calendar_next_catalyst"].firstMatch
        XCTAssertTrue(nextCatalyst.waitForExistence(timeout: 6.0), "Next major catalyst card should render on Calendar tab.")
        let tier1Filter = app.buttons["calendar_filter_tier1"]
        XCTAssertTrue(tier1Filter.waitForExistence(timeout: 5.0))
        tier1Filter.tap()
        attachScreenshot(app: app, named: "\(screenshotPrefix)04_calendar")

        // 05: Brief & Settings Tab + Full Poster Preview (Obsidian Gold)
        let briefTab = app.tabBars.buttons[briefTabLabel]
        XCTAssertTrue(briefTab.waitForExistence(timeout: 5.0))
        briefTab.tap()

        let previewButton = app.buttons["brief_preview_button"]
        scrollUntilVisible(element: previewButton, in: app, maxSwipes: 3)
        XCTAssertTrue(previewButton.waitForExistence(timeout: 5.0))
        previewButton.tap()

        let closePoster = app.buttons["brief_preview_close"]
        XCTAssertTrue(closePoster.waitForExistence(timeout: 5.0))
        attachScreenshot(app: app, named: "\(screenshotPrefix)05_brief_poster")

        // 07 (Wave 2A): Editorial Ivory Swiss Paper Poster Edition inside Full Preview Sheet
        if captureExtendedWave2AScreens {
            let ivoryButton = app.buttons["sheet_poster_theme_editorialIvory"]
            if ivoryButton.waitForExistence(timeout: 4.0) {
                ivoryButton.tap()
                attachScreenshot(app: app, named: "\(screenshotPrefix)07_poster_ivory")
            }
            let goldButton = app.buttons["sheet_poster_theme_obsidianGold"]
            if goldButton.exists {
                goldButton.tap()
            }
        }

        closePoster.tap()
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
        while (!element.exists || !element.isHittable) && attempts < maxSwipes {
            app.swipeUp()
            attempts += 1
        }
    }
}
