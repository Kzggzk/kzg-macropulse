import XCTest
@testable import MacroPulse

final class MacroPulseTests: XCTestCase {

    // MARK: - RegimeEngine Tests

    func testRegimeEngineEvaluatesAllFourQuadrants() {
        // Q1: Expansion (Low yields, weak DXY, low VIX, strong equity & BTC momentum)
        let expansionSnapshot = makeSyntheticSnapshot(
            us10y: (3.60, -0.05, -6.0),
            dxy: (98.5, -0.4, -3.5),
            vix: (13.2, -0.8, -12.0),
            gold: (3850.0, 22.0, 6.0),
            wti: (74.0, 0.3, 1.0),
            ndx: (29200.0, 320.0, 8.5),
            sox: (11200.0, 180.0, 12.0),
            btc: (82000.0, 2100.0, 18.0),
            spx: (7850.0, 58.0, 6.5),
            hstech: (4.35, 0.08, 9.0)
        )
        let exp = RegimeEngine.evaluate(snapshot: expansionSnapshot)
        XCTAssertEqual(exp.regime, .expansion)
        XCTAssertGreaterThanOrEqual(exp.liquidityScore, 50.0)
        XCTAssertGreaterThanOrEqual(exp.growthScore, 0.0)
        XCTAssertGreaterThanOrEqual(exp.coordinate.x, 0.0)
        XCTAssertGreaterThanOrEqual(exp.coordinate.y, 0.0)

        // Q4: Reflation (High yields & strong DXY -> tight liquidity, but resilient equity growth)
        let reflationSnapshot = makeSyntheticSnapshot(
            us10y: (5.25, 0.09, 7.0),
            dxy: (106.8, 0.5, 4.0),
            vix: (17.0, 0.2, 2.0),
            gold: (3550.0, -18.0, -3.5),
            wti: (86.0, 1.2, 7.0),
            ndx: (28600.0, 140.0, 4.8),
            sox: (10950.0, 110.0, 7.2),
            btc: (61000.0, -400.0, -4.0),
            spx: (7690.0, 35.0, 4.2),
            hstech: (3.55, 0.02, 2.0)
        )
        let ref = RegimeEngine.evaluate(snapshot: reflationSnapshot)
        XCTAssertEqual(ref.regime, .reflation)
        XCTAssertLessThan(ref.liquidityScore, 50.0)
        XCTAssertGreaterThanOrEqual(ref.growthScore, 0.0)

        // Q2: Stagflation (Easy liquidity / low yields, weak equities + oil spike)
        let stagflationSnapshot = makeSyntheticSnapshot(
            us10y: (3.45, -0.04, -5.0),
            dxy: (98.2, -0.3, -2.5),
            vix: (22.5, 0.9, 15.0),
            gold: (4150.0, 45.0, 9.5),
            wti: (106.0, 4.5, 22.0),
            ndx: (25100.0, -290.0, -7.5),
            sox: (8600.0, -170.0, -10.5),
            btc: (69000.0, 300.0, 4.0),
            spx: (6920.0, -68.0, -6.2),
            hstech: (3.15, -0.09, -8.0)
        )
        let stag = RegimeEngine.evaluate(snapshot: stagflationSnapshot)
        XCTAssertEqual(stag.regime, .stagflation)
        XCTAssertGreaterThanOrEqual(stag.liquidityScore, 50.0)
        XCTAssertLessThan(stag.growthScore, 0.0)

        // Q3: Panic Flush (High yields, strong DXY, elevated VIX, negative equity & BTC momentum)
        let panicSnapshot = makeSyntheticSnapshot(
            us10y: (5.35, 0.14, 9.0),
            dxy: (107.4, 0.8, 5.2),
            vix: (31.5, 4.2, 48.0),
            gold: (3480.0, -45.0, -6.0),
            wti: (79.0, -2.1, -7.0),
            ndx: (24200.0, -520.0, -11.5),
            sox: (8100.0, -290.0, -15.0),
            btc: (44000.0, -3200.0, -28.0),
            spx: (6750.0, -130.0, -8.8),
            hstech: (2.95, -0.14, -14.0)
        )
        let panic = RegimeEngine.evaluate(snapshot: panicSnapshot)
        XCTAssertEqual(panic.regime, .panicFlush)
        XCTAssertLessThan(panic.liquidityScore, 50.0)
        XCTAssertLessThan(panic.growthScore, 0.0)
        XCTAssertGreaterThan(panic.stressScore, 70.0)
        XCTAssertFalse(panic.divergences.isEmpty)
    }

    func testRegimeEngineBaselineBoundsAndClamping() {
        let baseline = SnapshotStore.baselineSnapshot()
        let result = RegimeEngine.evaluate(snapshot: baseline)
        XCTAssertTrue((0.0...100.0).contains(result.liquidityScore))
        XCTAssertTrue((-100.0...100.0).contains(result.growthScore))
        XCTAssertTrue((0.0...100.0).contains(result.stressScore))
        XCTAssertTrue((-1.0...1.0).contains(result.coordinate.x))
        XCTAssertTrue((-1.0...1.0).contains(result.coordinate.y))
        XCTAssertTrue((52.0...96.0).contains(result.confidence))
        XCTAssertFalse(result.divergences.isEmpty)
    }

    // MARK: - StressEngine Tests

    func testStressEngineNeutralIdentity() {
        let snapshot = SnapshotStore.baselineSnapshot()
        let result = StressEngine.simulate(snapshot: snapshot, shocks: .neutral)

        XCTAssertEqual(result.impulses.count, MacroAssetID.allCases.count)
        for impulse in result.impulses {
            XCTAssertEqual(impulse.projectedReturnPercent, 0.0, accuracy: 1e-6)
            XCTAssertEqual(impulse.projectedPrice, impulse.baselinePrice, accuracy: 1e-6)
        }
        XCTAssertNil(result.hardestHit)
        XCTAssertNil(result.topBeneficiary)
    }

    func testStressEngineHawkishRateShockDirectionality() {
        let snapshot = SnapshotStore.baselineSnapshot()
        let hawkish = ShockParameters(rateShockBps: 100, oilShockPercent: 0, vixShockPoints: 0)
        let result = StressEngine.simulate(snapshot: snapshot, shocks: hawkish)
        let byAsset = Dictionary(uniqueKeysWithValues: result.impulses.map { ($0.asset, $0) })

        XCTAssertGreaterThan(byAsset[.us10y]?.projectedAbsoluteChange ?? 0, 0.95)
        XCTAssertGreaterThan(byAsset[.dxy]?.projectedReturnPercent ?? 0, 1.5)
        XCTAssertLessThan(byAsset[.gold]?.projectedReturnPercent ?? 0, -3.0)
        XCTAssertLessThan(byAsset[.ndx]?.projectedReturnPercent ?? 0, -5.0)
        XCTAssertLessThan(byAsset[.sox]?.projectedReturnPercent ?? 0, -6.0)
        XCTAssertLessThan(byAsset[.btc]?.projectedReturnPercent ?? 0, -8.0)
    }

    func testStressEngineExtremeShockNeverProducesNegativeOrNonFinitePrice() {
        let snapshot = SnapshotStore.baselineSnapshot()
        let extremeStress = ShockParameters(rateShockBps: 150, oilShockPercent: 60, vixShockPoints: 35)
        let extremeEase = ShockParameters(rateShockBps: -150, oilShockPercent: -40, vixShockPoints: -10)

        for shock in [extremeStress, extremeEase] {
            let result = StressEngine.simulate(snapshot: snapshot, shocks: shock)
            for impulse in result.impulses {
                XCTAssertTrue(impulse.projectedPrice.isFinite)
                XCTAssertGreaterThan(impulse.projectedPrice, 0.0)
                XCTAssertTrue(impulse.projectedReturnPercent.isFinite)
            }
        }
    }

    func testStressEnginePresetsAndCorrelationMatrixSymmetry() {
        XCTAssertEqual(StressEngine.presets.count, 5)
        let core = MacroAssetID.coreEight
        XCTAssertEqual(core.count, 8)

        for a in core {
            XCTAssertEqual(StressEngine.correlation(between: a, and: a), 1.0, accuracy: 1e-9)
            for b in core {
                let rab = StressEngine.correlation(between: a, and: b)
                let rba = StressEngine.correlation(between: b, and: a)
                XCTAssertEqual(rab, rba, accuracy: 1e-9)
                XCTAssertTrue((-1.0...1.0).contains(rab))

                let insight = StressEngine.correlationInsight(row: a, col: b)
                XCTAssertFalse(insight.explanationEN.isEmpty)
                XCTAssertFalse(insight.explanationZH.isEmpty)
            }
        }
    }

    // MARK: - Yahoo v8, Coinbase & Kraken Decoding Tests

    func testYahooChartDecodingWithNilClosesAndDistinct1Dvs30D() throws {
        // Trailing close == regularMarketPrice (5.08), second-to-last valid close == 4.95,
        // first valid close == 4.80, while chartPreviousClose == 4.72 (1-month prior — must NOT be used for 1D!)
        let fixture = """
        {
          "chart": {
            "result": [
              {
                "meta": {
                  "currency": "USD",
                  "symbol": "^TNX",
                  "regularMarketPrice": 5.08,
                  "chartPreviousClose": 4.72,
                  "regularMarketTime": 1796342400
                },
                "timestamp": [1793836800, 1793923200, 1794009600, 1796256000, 1796342400],
                "indicators": {
                  "quote": [
                    {
                      "close": [4.80, null, 4.90, 4.95, 5.08],
                      "high": [4.85, null, 4.96, 5.01, 5.12],
                      "low": [4.76, null, 4.84, 4.91, 4.94]
                    }
                  ]
                }
              }
            ],
            "error": null
          }
        }
        """
        let data = Data(fixture.utf8)
        let quote = try MacroDataService.parseYahooChart(data: data, asset: .us10y)

        XCTAssertEqual(quote.price, 5.08, accuracy: 1e-6)
        XCTAssertEqual(quote.previousClose, 4.95, accuracy: 1e-6)
        XCTAssertEqual(quote.change1D, 0.13, accuracy: 1e-6)
        XCTAssertEqual(quote.change1DBps, 13.0, accuracy: 1e-4)
        let expected30D = ((5.08 - 4.80) / 4.80) * 100.0
        XCTAssertEqual(quote.change30DPercent, expected30D, accuracy: 1e-4)
        XCTAssertEqual(quote.history.count, 4) // nil close filtered cleanly
        XCTAssertEqual(quote.high30D, 5.12, accuracy: 1e-6)
        XCTAssertEqual(quote.low30D, 4.76, accuracy: 1e-6)
        XCTAssertEqual(quote.source, .yahooFinance)
    }

    func testYahooChartDecodingLiveIntradayDivergenceAppendsTailPoint() throws {
        let fixture = """
        {
          "chart": {
            "result": [
              {
                "meta": {
                  "symbol": "^NDX",
                  "regularMarketPrice": 28000.0,
                  "chartPreviousClose": 26000.0,
                  "regularMarketTime": 1796350000
                },
                "timestamp": [1794000000, 1796250000],
                "indicators": {
                  "quote": [
                    {
                      "close": [27000.0, 27500.0],
                      "high": [27200.0, 27600.0],
                      "low": [26800.0, 27400.0]
                    }
                  ]
                }
              }
            ]
          }
        }
        """
        let quote = try MacroDataService.parseYahooChart(data: Data(fixture.utf8), asset: .ndx)
        XCTAssertEqual(quote.previousClose, 27500.0, accuracy: 1e-6)
        XCTAssertEqual(quote.change1D, 500.0, accuracy: 1e-6)
        XCTAssertEqual(quote.history.count, 3)
        XCTAssertEqual(quote.history.last?.close ?? 0, 28000.0, accuracy: 1e-6)
    }

    func testYahooChartEmptyPayloadThrows() {
        let empty = Data("{\"chart\":{\"result\":[],\"error\":null}}".utf8)
        XCTAssertThrowsError(try MacroDataService.parseYahooChart(data: empty, asset: .spx))
    }

    func testCoinbaseAndKrakenFallbackParsing() throws {
        let baselineBTC = SnapshotStore.baselineQuote(for: .btc)

        let coinbaseJSON = Data("{\"data\":{\"base\":\"BTC\",\"currency\":\"USD\",\"amount\":\"64250.50\"}}".utf8)
        let cbQuote = try MacroDataService.parseCoinbaseSpot(data: coinbaseJSON, fallback: baselineBTC)
        XCTAssertEqual(cbQuote.price, 64250.50, accuracy: 1e-6)
        XCTAssertEqual(cbQuote.source, .coinbase)

        let krakenJSON = Data("{\"error\":[],\"result\":{\"XXBTZUSD\":{\"c\":[\"63800.25\",\"0.1\"],\"o\":\"62000.00\"}}}".utf8)
        let krQuote = try MacroDataService.parseKrakenTicker(data: krakenJSON, fallback: baselineBTC)
        XCTAssertEqual(krQuote.price, 63800.25, accuracy: 1e-6)
        XCTAssertEqual(krQuote.previousClose, 62000.0, accuracy: 1e-6)
        XCTAssertEqual(krQuote.source, .kraken)
    }

    func testYahooURLPercentEncodingForSpecialTickers() {
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "^TNX")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/%5ETNX?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "GC=F")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/GC%3DF?range=1mo&interval=1d"
        )
    }

    // MARK: - Formatting & Calendar Tests

    func testFormattingPrecisionAndNegativeZeroNormalization() {
        XCTAssertEqual(MacroFormatting.price(5.08, asset: .us10y), "5.08%")
        XCTAssertEqual(MacroFormatting.price(3.38, asset: .hstech), "HK$3.38")
        XCTAssertEqual(MacroFormatting.signedPercent(-0.0001), "0.00%")
        XCTAssertEqual(MacroFormatting.signedPercent(1.25), "+1.25%")
        XCTAssertEqual(MacroFormatting.signedBps(-0.01), "0.0 bps")
        XCTAssertEqual(MacroFormatting.signedBps(13.0), "+13.0 bps")

        let us10yQuote = SnapshotStore.baselineQuote(for: .us10y)
        XCTAssertTrue(MacroFormatting.primaryDelta(for: us10yQuote).contains("bps"))
        let spxQuote = SnapshotStore.baselineQuote(for: .spx)
        XCTAssertTrue(MacroFormatting.primaryDelta(for: spxQuote).contains("%"))
    }

    func testMacroEventScheduleIntegrity() {
        let events = MacroEventSchedule.allEvents
        XCTAssertGreaterThanOrEqual(events.count, 20)
        for index in 1..<events.count {
            XCTAssertLessThanOrEqual(events[index - 1].date, events[index].date)
        }
        for event in events {
            XCTAssertFalse(event.titleEN.isEmpty)
            XCTAssertFalse(event.titleZH.isEmpty)
            XCTAssertFalse(event.impactAssets.isEmpty)
        }
    }

    func testYahooChartSameSessionIntradayDriftUsesYesterdayCloseAndDeduplicatesTimestamps() throws {
        // regularMarketTime is 600s after trailing bar (same session), price drifted 0.25% from bar close,
        // and input contains a duplicate timestamp plus a rogue high spike (99999) and zero low.
        let fixture = """
        {
          "chart": {
            "result": [
              {
                "meta": {
                  "symbol": "^GSPC",
                  "regularMarketPrice": 7420.0,
                  "chartPreviousClose": 7000.0,
                  "regularMarketTime": 1796343000
                },
                "timestamp": [1796256000, 1796256000, 1796342400],
                "indicators": {
                  "quote": [
                    {
                      "close": [7390.0, 7400.0, 7402.0],
                      "high": [7410.0, 99999.0, 7430.0],
                      "low": [0.01, 7380.0, 7395.0]
                    }
                  ]
                }
              }
            ]
          }
        }
        """
        let quote = try MacroDataService.parseYahooChart(data: Data(fixture.utf8), asset: .spx)
        XCTAssertEqual(quote.history.count, 2) // deduplicated and updated in-place without extra bar
        XCTAssertEqual(quote.previousClose, 7400.0, accuracy: 1e-6)
        XCTAssertEqual(quote.change1D, 20.0, accuracy: 1e-6)
        XCTAssertEqual(quote.high30D, 7430.0, accuracy: 1e-6) // rogue 99999 filtered
        XCTAssertEqual(quote.low30D, 7380.0, accuracy: 1e-6) // rogue 0.01 filtered
    }

    func testAcuteVixPanicDivergenceAndStressImpactHeadline() {
        let panicSnapshot = makeSyntheticSnapshot(
            us10y: (5.25, 0.12, 8.0),
            dxy: (107.0, 0.7, 5.0),
            vix: (29.5, 4.0, 42.0),
            gold: (3520.0, -30.0, -4.0),
            wti: (80.0, -1.5, -5.0),
            ndx: (24500.0, -480.0, -10.5),
            sox: (8300.0, -240.0, -14.0),
            btc: (46000.0, -2500.0, -24.0),
            spx: (6800.0, -120.0, -8.0),
            hstech: (3.00, -0.10, -12.0)
        )
        let assessment = RegimeEngine.evaluate(snapshot: panicSnapshot)
        XCTAssertTrue(assessment.divergences.contains(where: { $0.id == "vix_spike_spx_deleveraging" }))

        let sim = StressEngine.simulate(snapshot: panicSnapshot, shocks: StressEngine.presets[0].shocks)
        XCTAssertNotNil(sim.impactHeadline(isChinese: false))
        XCTAssertNotNil(sim.impactHeadline(isChinese: true))
    }

    @MainActor
    func testViewModelDeepLinksAndLocalizedDates() throws {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        if let assetURL = URL(string: "macropulse://asset/US10Y") {
            vm.handleDeepLink(assetURL)
            XCTAssertEqual(vm.selectedTab, .radar)
            XCTAssertEqual(vm.selectedAsset, .us10y)
        }
        if let stressURL = URL(string: "macropulse://stress") {
            vm.handleDeepLink(stressURL)
            XCTAssertEqual(vm.selectedTab, .stress)
        }

        let sampleDate = Date(timeIntervalSince1970: 1_796_909_400)
        let enDate = MacroFormatting.localizedShortDate(sampleDate, isChinese: false)
        let zhDate = MacroFormatting.localizedShortDate(sampleDate, isChinese: true)
        XCTAssertFalse(enDate.isEmpty)
        XCTAssertFalse(zhDate.isEmpty)
        XCTAssertNotEqual(enDate, zhDate)
    }

    @MainActor
    func testResolveInitialLanguageLaunchArguments() {
        XCTAssertEqual(
            MacroPulseViewModel.resolveInitialLanguage(arguments: ["-UITestMode", "-appLanguage", "zh-Hans"], storedRaw: "en"),
            .zhHans
        )
        XCTAssertEqual(
            MacroPulseViewModel.resolveInitialLanguage(arguments: ["-UITestMode", "-appLanguage", "en-US"], storedRaw: "zh-Hans"),
            .en
        )
        XCTAssertEqual(
            MacroPulseViewModel.resolveInitialLanguage(arguments: ["-UITestMode", "-UITestEnglish"], storedRaw: "zh-Hans"),
            .en
        )
        XCTAssertEqual(
            MacroPulseViewModel.resolveInitialLanguage(arguments: ["-UITestMode"], storedRaw: "zh-Hans"),
            .zhHans
        )
        XCTAssertEqual(
            MacroPulseViewModel.resolveInitialLanguage(arguments: [], storedRaw: nil),
            .system
        )
    }

    // MARK: - Synthetic Fixture Helper

    private func makeSyntheticSnapshot(
        us10y: (Double, Double, Double),
        dxy: (Double, Double, Double),
        vix: (Double, Double, Double),
        gold: (Double, Double, Double),
        wti: (Double, Double, Double),
        ndx: (Double, Double, Double),
        sox: (Double, Double, Double),
        btc: (Double, Double, Double),
        spx: (Double, Double, Double),
        hstech: (Double, Double, Double)
    ) -> MarketSnapshot {
        let pairs: [(MacroAssetID, (Double, Double, Double))] = [
            (.us10y, us10y), (.dxy, dxy), (.vix, vix), (.gold, gold), (.wti, wti),
            (.ndx, ndx), (.sox, sox), (.btc, btc), (.spx, spx), (.hstech, hstech)
        ]
        let now = Date()
        let quotes = pairs.map { asset, tuple in
            let (price, d1, pct30) = tuple
            let prev = max(price - d1, 0.01)
            let pct1 = (d1 / prev) * 100.0
            return AssetQuote(
                asset: asset,
                price: price,
                previousClose: prev,
                change1D: d1,
                change1DPercent: pct1,
                change30DPercent: pct30,
                high30D: price * 1.05,
                low30D: price * 0.95,
                history: [PricePoint(date: now.addingTimeInterval(-86_400), close: prev), PricePoint(date: now, close: price)],
                source: .yahooFinance,
                marketTimestamp: now
            )
        }
        return MarketSnapshot(quotes: quotes, updatedAt: now, freshness: .live, liveCount: quotes.count, totalCount: quotes.count)
    }
}
