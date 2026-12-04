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
            briefTabLabel: "Brief"
        )
    }

    @MainActor
    func testCaptureChineseAppStoreScreenshots() throws {
        try runFullScreenshotFlow(
            launchArguments: ["-UITestMode", "-appLanguage", "zh-Hans"],
            screenshotPrefix: "zh_",
            stressTabLabel: "压力测试",
            calendarTabLabel: "日历",
            briefTabLabel: "简报"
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
        scrollUntilVisible(element: zhButton, in: app, maxSwipes: 5)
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
        briefTabLabel: String
    ) throws {
        let app = XCUIApplication()
        app.launchArguments = launchArguments
        app.launch()

        // 01: Radar Terminal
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

        // 05: Brief & Settings Tab + Full Poster Preview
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
