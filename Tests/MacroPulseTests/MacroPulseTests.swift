import CoreGraphics
import SwiftUI
import UIKit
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

    // MARK: - Wave 2A (R49-R81) Tests: 30D Trajectory, 4-Factor DXY, Mix, EMA, Multi-TF, Themes

    func testRegimeEngine30DTrajectoryTrailDeterminismAndEndpointAlignment() {
        let now = Date(timeIntervalSince1970: 1_796_909_400)
        let baseline = SnapshotStore.baselineSnapshot(now: now)
        let firstEval = RegimeEngine.evaluate(snapshot: baseline, now: now)
        let secondEval = RegimeEngine.evaluate(snapshot: baseline, now: now)

        XCTAssertEqual(firstEval.trajectory, secondEval.trajectory)
        XCTAssertEqual(firstEval.trajectory.count, 6)
        XCTAssertEqual(firstEval.trajectory.map(\.daysAgo), [28, 21, 14, 7, 3, 0])

        for stop in firstEval.trajectory {
            XCTAssertFalse(stop.label(isChinese: false).isEmpty)
            XCTAssertFalse(stop.label(isChinese: true).isEmpty)
            XCTAssertTrue((-1.0...1.0).contains(stop.coordinate.x))
            XCTAssertTrue((-1.0...1.0).contains(stop.coordinate.y))
            XCTAssertTrue((0.0...100.0).contains(stop.liquidityScore))
            XCTAssertTrue((-100.0...100.0).contains(stop.growthScore))
            XCTAssertTrue((0.0...100.0).contains(stop.stressScore))
        }

        XCTAssertEqual(firstEval.trajectory.last?.coordinate, firstEval.coordinate)
        XCTAssertEqual(firstEval.trajectory.last?.regime, firstEval.regime)
    }

    func testRegimeEngineTrajectoryHandlesShortHistoryGracefully() {
        let shortSnap = makeSyntheticSnapshot(
            us10y: (4.10, -0.04, -3.0),
            dxy: (100.5, -0.3, -2.0),
            vix: (14.5, -0.5, -8.0),
            gold: (3800.0, 15.0, 4.0),
            wti: (76.0, 0.4, 1.5),
            ndx: (28800.0, 210.0, 6.0),
            sox: (10800.0, 140.0, 9.0),
            btc: (76000.0, 1500.0, 12.0),
            spx: (7750.0, 42.0, 5.0),
            hstech: (4.10, 0.05, 6.0)
        )
        let assessment = RegimeEngine.evaluate(snapshot: shortSnap)
        XCTAssertEqual(assessment.trajectory.count, 6)
        XCTAssertEqual(assessment.trajectory.last?.coordinate, assessment.coordinate)
        XCTAssertEqual(assessment.trajectory.last?.regime, .expansion)
    }

    func testStressEngineFourthFactorDXYShockDirectionality() {
        let snapshot = SnapshotStore.baselineSnapshot()
        let dollarSurge = ShockParameters(
            rateShockBps: 0,
            oilShockPercent: 0,
            vixShockPoints: 0,
            dxyShockPercent: 5.0
        )
        let result = StressEngine.simulate(snapshot: snapshot, shocks: dollarSurge)
        let byAsset = Dictionary(uniqueKeysWithValues: result.impulses.map { ($0.asset, $0) })

        XCTAssertGreaterThan(byAsset[.dxy]?.projectedReturnPercent ?? 0, 4.0)
        XCTAssertLessThan(byAsset[.gold]?.projectedReturnPercent ?? 0, -4.0)
        XCTAssertLessThan(byAsset[.btc]?.projectedReturnPercent ?? 0, -5.5)
        XCTAssertLessThan(byAsset[.hstech]?.projectedReturnPercent ?? 0, -5.0)
        XCTAssertGreaterThan(byAsset[.vix]?.projectedAbsoluteChange ?? 0, 0.8)
        XCTAssertLessThan(byAsset[.gold]?.dxyContribution ?? 0, -5.0)
    }

    func testStressEngine4FactorExtremeCombinedShocksStayFiniteAndPositive() {
        let snapshot = SnapshotStore.baselineSnapshot()
        let extremeTight = ShockParameters(rateShockBps: 150, oilShockPercent: 60, vixShockPoints: 35, dxyShockPercent: 10)
        let extremeEase = ShockParameters(rateShockBps: -150, oilShockPercent: -40, vixShockPoints: -10, dxyShockPercent: -10)

        for shock in [extremeTight, extremeEase] {
            let result = StressEngine.simulate(snapshot: snapshot, shocks: shock)
            for impulse in result.impulses {
                XCTAssertTrue(impulse.projectedPrice.isFinite)
                XCTAssertGreaterThan(impulse.projectedPrice, 0.0)
                XCTAssertTrue(impulse.projectedReturnPercent.isFinite)
                XCTAssertTrue(impulse.dxyContribution.isFinite)
                if impulse.asset == .us10y {
                    XCTAssertTrue((0.50...12.0).contains(impulse.projectedPrice))
                }
                if impulse.asset == .vix {
                    XCTAssertTrue((9.0...85.0).contains(impulse.projectedPrice))
                }
            }
        }
    }

    func testEducationalAssetMixNormalizationAndBucketRebalancing() {
        XCTAssertEqual(EducationalAssetMix.balancedDefault.totalWeight, 100.0, accuracy: 1e-6)

        let zeroMix = EducationalAssetMix(equitiesTech: 0, goldCommodities: 0, treasuriesCash: 0, digitalAssets: 0).normalized()
        XCTAssertEqual(zeroMix.totalWeight, 100.0, accuracy: 1e-6)
        XCTAssertEqual(zeroMix.equitiesTech, 25.0, accuracy: 1e-6)

        var mix = EducationalAssetMix.balancedDefault
        mix = mix.updating(.equitiesTech, to: 65.0)
        XCTAssertEqual(mix.totalWeight, 100.0, accuracy: 1e-6)
        XCTAssertEqual(mix.equitiesTech, 65.0, accuracy: 1e-6)

        mix = mix.updating(.treasuriesCash, to: 100.0)
        XCTAssertEqual(mix.totalWeight, 100.0, accuracy: 1e-6)
        XCTAssertEqual(mix.treasuriesCash, 100.0, accuracy: 1e-6)
        XCTAssertEqual(mix.equitiesTech, 0.0, accuracy: 1e-6)

        // Updating away from a 100% single-bucket state must distribute remainder cleanly across the other 3 buckets
        mix = mix.updating(.treasuriesCash, to: 40.0)
        XCTAssertEqual(mix.totalWeight, 100.0, accuracy: 1e-6)
        XCTAssertEqual(mix.equitiesTech, 20.0, accuracy: 1e-6)
    }

    func testEducationalMixSensitivityReflectsShockDirectionAndDefensiveBuffer() {
        let snapshot = SnapshotStore.baselineSnapshot()
        let hawkishSim = StressEngine.simulate(snapshot: snapshot, shocks: StressEngine.presets[0].shocks)
        let aggressive = EducationalAssetMix(equitiesTech: 70, goldCommodities: 0, treasuriesCash: 0, digitalAssets: 30)
        let defensive = EducationalAssetMix(equitiesTech: 15, goldCommodities: 25, treasuriesCash: 60, digitalAssets: 0)

        let aggRes = StressEngine.simulateEducationalMix(mix: aggressive, simulation: hawkishSim)
        let defRes = StressEngine.simulateEducationalMix(mix: defensive, simulation: hawkishSim)

        XCTAssertLessThan(aggRes.totalImpactPercent, defRes.totalImpactPercent)
        let sumComponents = aggRes.equitiesContribution
            + aggRes.commoditiesContribution
            + aggRes.treasuriesContribution
            + aggRes.digitalContribution
        XCTAssertEqual(aggRes.totalImpactPercent, sumComponents, accuracy: 1e-6)

        let pivotSim = StressEngine.simulate(snapshot: snapshot, shocks: StressEngine.presets[3].shocks)
        let pivotRes = StressEngine.simulateEducationalMix(mix: .balancedDefault, simulation: pivotSim)
        XCTAssertGreaterThan(pivotRes.totalImpactPercent, 0.0)
    }

    func testCustomScenarioPersistenceCapacityAndDeletion() throws {
        let suiteName = "com.kzg.macropulse.tests.scenarios.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        var list: [SavedStressScenario] = []
        for idx in 1...7 {
            let shock = ShockParameters(
                rateShockBps: Double(idx * 10),
                oilShockPercent: Double(idx * 2),
                vixShockPoints: Double(idx),
                dxyShockPercent: Double(idx) * 0.5
            )
            list = CustomScenarioStore.upsert(
                name: "Scenario \(idx)",
                shocks: shock,
                existing: list,
                defaults: defaults
            )
        }

        XCTAssertEqual(list.count, CustomScenarioStore.maxSavedCount)
        let reloaded = CustomScenarioStore.load(defaults: defaults)
        XCTAssertEqual(reloaded.count, 5)
        XCTAssertEqual(reloaded.first?.name, "Scenario 7")
        XCTAssertEqual(reloaded.first?.shocks.dxyShockPercent ?? 0, 3.5, accuracy: 1e-6)

        let idToDelete = try XCTUnwrap(reloaded.first?.id)
        let afterDelete = CustomScenarioStore.delete(id: idToDelete, existing: reloaded, defaults: defaults)
        XCTAssertEqual(afterDelete.count, 4)
        XCTAssertEqual(CustomScenarioStore.load(defaults: defaults).count, 4)
    }

    func testMultiTimeframeYahooURLBuilderCoversAllFourTimeframes() {
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "^TNX", timeframe: .oneWeek)?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/%5ETNX?range=5d&interval=1h"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "^TNX", timeframe: .oneMonth)?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/%5ETNX?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "GC=F", timeframe: .threeMonths)?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/GC%3DF?range=3mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "BTC-USD", timeframe: .oneYear)?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/BTC-USD?range=1y&interval=1wk"
        )
    }

    func testMultiTimeframeSynthesizedFallbackAnchorsToLivePrice() {
        let now = Date(timeIntervalSince1970: 1_796_909_400)
        for asset in [MacroAssetID.us10y, .gold, .btc] {
            let quote = SnapshotStore.baselineQuote(for: asset, now: now)
            for tf in ChartTimeframe.allCases {
                let firstRun = MacroDataService.synthesizedFallbackHistory(for: asset, timeframe: tf, anchorQuote: quote, now: now)
                let secondRun = MacroDataService.synthesizedFallbackHistory(for: asset, timeframe: tf, anchorQuote: quote, now: now)
                XCTAssertEqual(firstRun, secondRun)
                XCTAssertGreaterThanOrEqual(firstRun.count, 10)
                XCTAssertEqual(firstRun.last?.close ?? 0, quote.price, accuracy: 1e-6)
                for idx in 1..<firstRun.count {
                    XCTAssertGreaterThan(firstRun[idx].timestamp, firstRun[idx - 1].timestamp)
                    XCTAssertGreaterThan(firstRun[idx].close, 0.0)
                    XCTAssertTrue(firstRun[idx].close.isFinite)
                }
            }
        }
    }

    func testExponentialMovingAverage20DMathematicalProperties() {
        let constantPts = (0..<25).map { PricePoint(timestamp: Double($0) * 86_400, close: 100.0) }
        let constantEMA = TechnicalIndicators.exponentialMovingAverage(points: constantPts, period: 20)
        XCTAssertEqual(constantEMA.count, constantPts.count)
        for pt in constantEMA {
            XCTAssertEqual(pt.close, 100.0, accuracy: 1e-6)
        }

        let risingPts = (0..<30).map { PricePoint(timestamp: Double($0) * 86_400, close: 100.0 + Double($0) * 2.0) }
        let risingEMA = TechnicalIndicators.exponentialMovingAverage(points: risingPts, period: 20)
        XCTAssertLessThan(risingEMA.last?.close ?? 999, risingPts.last?.close ?? 0)
        XCTAssertGreaterThan(risingEMA.last?.close ?? 0, risingPts.first?.close ?? 999)

        let fallingPts = (0..<30).map { PricePoint(timestamp: Double($0) * 86_400, close: 200.0 - Double($0) * 2.0) }
        let fallingEMA = TechnicalIndicators.exponentialMovingAverage(points: fallingPts, period: 20)
        XCTAssertGreaterThan(fallingEMA.last?.close ?? 0, fallingPts.last?.close ?? 999)

        XCTAssertTrue(TechnicalIndicators.exponentialMovingAverage(points: [PricePoint(timestamp: 1, close: 50)], period: 20).isEmpty)
        XCTAssertEqual(TechnicalIndicators.returnFromStartPercent(points: risingPts), 58.0, accuracy: 1e-6)
    }

    func testMacroEventVolatilityMetersAndInstitutionalPrepBullets() {
        for event in MacroEventSchedule.allEvents {
            XCTAssertTrue((0.1...1.0).contains(event.volatilityIntensity))
            XCTAssertGreaterThanOrEqual(event.assetVolBenchmarks.count, 2)
            XCTAssertEqual(event.prepBulletsEN.count, 3)
            XCTAssertEqual(event.prepBulletsZH.count, 3)
            for bullet in event.prepBulletsEN + event.prepBulletsZH {
                XCTAssertFalse(bullet.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            for bar in event.assetVolBenchmarks {
                XCTAssertTrue((0.08...1.0).contains(bar.intensity))
                XCTAssertFalse(bar.moveLabel.isEmpty)
            }
        }
    }

    @MainActor
    func testPosterThemePalettesAndExact3xRenderMetrics() throws {
        XCTAssertEqual(PosterTheme.allCases.count, 3)
        XCTAssertTrue(PosterTheme.editorialIvory.isLightPaper)
        XCTAssertFalse(PosterTheme.obsidianGold.isLightPaper)
        XCTAssertFalse(PosterTheme.midnightEmerald.isLightPaper)

        let snapshot = SnapshotStore.baselineSnapshot()
        let assessment = RegimeEngine.evaluate(snapshot: snapshot)
        let nextEvent = MacroEventSchedule.allEvents.first

        for theme in PosterTheme.allCases {
            XCTAssertFalse(theme.title(isChinese: false).isEmpty)
            XCTAssertFalse(theme.title(isChinese: true).isEmpty)

            let rendered = BriefPosterView.renderPoster(
                snapshot: snapshot,
                assessment: assessment,
                nextEvent: nextEvent,
                l10n: L10n(isChinese: false),
                theme: theme
            )
            let image = try XCTUnwrap(rendered.image)
            let pngData = try XCTUnwrap(rendered.pngData)
            XCTAssertFalse(pngData.isEmpty)
            XCTAssertEqual(Int((image.size.width * image.scale).rounded()), 1080)
            XCTAssertEqual(Int((image.size.height * image.scale).rounded()), 1350)
        }
    }

    @MainActor
    func testWatchlistPinPersistenceAndOrdering() throws {
        let suiteName = "com.kzg.macropulse.tests.pins.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        SnapshotStore.savePinnedAssets([.gold, .btc, .gold], defaults: defaults)
        let loaded = SnapshotStore.loadPinnedAssets(defaults: defaults)
        XCTAssertEqual(loaded, [.gold, .btc])

        let previousStandard = SnapshotStore.loadPinnedAssets()
        defer { SnapshotStore.savePinnedAssets(previousStandard) }
        SnapshotStore.savePinnedAssets([])

        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        XCTAssertFalse(vm.isPinned(.sox))
        vm.togglePin(.sox)
        XCTAssertTrue(vm.isPinned(.sox))
        XCTAssertEqual(vm.orderedAssets.first, .sox)
        vm.togglePin(.sox)
        XCTAssertFalse(vm.isPinned(.sox))
    }

    // MARK: - Wave 2B/2C (R83-R147) Regression & Precision Tests

    func testLocalizedDateTimeStrict24HourGMTFormatting() throws {
        let cpiEvent = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "us_cpi_2026_12" })
        let fomcEvent = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "fomc_2026_12" })

        let cpiEN = MacroFormatting.localizedDateTime(cpiEvent.date, isChinese: false)
        let cpiZH = MacroFormatting.localizedDateTime(cpiEvent.date, isChinese: true)
        XCTAssertEqual(cpiEN, "Dec 10 · 13:30 GMT")
        XCTAssertEqual(cpiZH, "12月10日 · 13:30 GMT")
        XCTAssertFalse(cpiEN.contains("01:30"))

        let fomcEN = MacroFormatting.localizedDateTime(fomcEvent.date, isChinese: false)
        let fomcZH = MacroFormatting.localizedDateTime(fomcEvent.date, isChinese: true)
        XCTAssertEqual(fomcEN, "Dec 16 · 19:00 GMT")
        XCTAssertEqual(fomcZH, "12月16日 · 19:00 GMT")
        XCTAssertFalse(fomcEN.contains("07:00"))
    }

    func testThousandsCommaGroupingAcrossAllHighValueAssets() {
        XCTAssertEqual(MacroFormatting.price(3779.0, asset: .gold, compact: true), "$3,779")
        XCTAssertEqual(MacroFormatting.price(3779.4, asset: .gold, compact: false), "$3,779.4")
        XCTAssertEqual(MacroFormatting.price(27071.0, asset: .ndx, compact: true), "27,071")
        XCTAssertEqual(MacroFormatting.price(27071.25, asset: .ndx, compact: false), "27,071.25")
        XCTAssertEqual(MacroFormatting.price(9463.0, asset: .sox, compact: true), "9,463")
        XCTAssertEqual(MacroFormatting.price(50588.0, asset: .btc, compact: true), "$50,588")
        XCTAssertEqual(MacroFormatting.price(50588.14, asset: .btc, compact: false), "$50,588.14")
        XCTAssertEqual(MacroFormatting.price(7405.98, asset: .spx, compact: true), "7,406")
        XCTAssertEqual(MacroAssetID.gold.formattedPrice(3779.0, compact: true), "$3,779")
        XCTAssertEqual(MacroAssetID.us10y.formattedPrice(5.08), "5.08%")
        XCTAssertEqual(MacroAssetID.hstech.formattedPrice(3.38), "HK$3.38")
    }

    func testCompassStartLabelGeometryClearsCrosshairOriginAndBounds() {
        let plotRect = CGRect(x: 24, y: 22, width: 312, height: 186)
        let center = CGPoint(x: plotRect.midX, y: plotRect.midY)

        // Dec-2026 baseline near-origin T-28d -> T-21d southwest departure
        let start = RegimeCompassGeometry.plotPoint(for: QuadrantCoordinate(x: 0.025, y: -0.135), in: plotRect)
        let next = RegimeCompassGeometry.plotPoint(for: QuadrantCoordinate(x: -0.253, y: -0.523), in: plotRect)
        let labelPos = RegimeCompassGeometry.startLabelPosition(start: start, next: next, center: center, plotRect: plotRect)

        // Must clear both the central crosshair jewel and both horizontal/vertical axes cleanly
        XCTAssertGreaterThanOrEqual(abs(labelPos.y - center.y), 16.5)
        XCTAssertGreaterThanOrEqual(abs(labelPos.x - center.x), 23.5)
        XCTAssertGreaterThanOrEqual(hypot(labelPos.x - center.x, labelPos.y - center.y), 25.0)
        XCTAssertTrue(plotRect.insetBy(dx: 38, dy: 24).contains(labelPos))

        // Stress-test all 4 quadrant extreme start coordinates
        let extremes: [QuadrantCoordinate] = [
            QuadrantCoordinate(x: 0.9, y: 0.9),
            QuadrantCoordinate(x: -0.9, y: 0.9),
            QuadrantCoordinate(x: -0.9, y: -0.9),
            QuadrantCoordinate(x: 0.9, y: -0.9)
        ]
        for coord in extremes {
            let p0 = RegimeCompassGeometry.plotPoint(for: coord, in: plotRect)
            let pos = RegimeCompassGeometry.startLabelPosition(start: p0, next: center, center: center, plotRect: plotRect)
            XCTAssertTrue(plotRect.contains(pos))
            XCTAssertTrue(pos.x.isFinite && pos.y.isFinite)
        }
    }

    func testShockParametersBackwardsCompatibleDecodingAndClamping() throws {
        // Legacy 3-field payload without dxyShockPercent must decode cleanly with dxyShockPercent == 0
        let legacyJSON = Data("{\"rateShockBps\":50,\"oilShockPercent\":15,\"vixShockPoints\":8}".utf8)
        let decoded = try JSONDecoder().decode(ShockParameters.self, from: legacyJSON)
        XCTAssertEqual(decoded.rateShockBps, 50.0, accuracy: 1e-6)
        XCTAssertEqual(decoded.oilShockPercent, 15.0, accuracy: 1e-6)
        XCTAssertEqual(decoded.vixShockPoints, 8.0, accuracy: 1e-6)
        XCTAssertEqual(decoded.dxyShockPercent, 0.0, accuracy: 1e-6)

        // Out-of-bounds clamping across all 4 factors
        let over = ShockParameters(rateShockBps: 999, oilShockPercent: 999, vixShockPoints: 999, dxyShockPercent: 999)
        XCTAssertEqual(over.rateShockBps, 150.0, accuracy: 1e-6)
        XCTAssertEqual(over.oilShockPercent, 60.0, accuracy: 1e-6)
        XCTAssertEqual(over.vixShockPoints, 35.0, accuracy: 1e-6)
        XCTAssertEqual(over.dxyShockPercent, 10.0, accuracy: 1e-6)

        let under = ShockParameters(rateShockBps: -999, oilShockPercent: -999, vixShockPoints: -999, dxyShockPercent: -999)
        XCTAssertEqual(under.rateShockBps, -150.0, accuracy: 1e-6)
        XCTAssertEqual(under.oilShockPercent, -40.0, accuracy: 1e-6)
        XCTAssertEqual(under.vixShockPoints, -10.0, accuracy: 1e-6)
        XCTAssertEqual(under.dxyShockPercent, -10.0, accuracy: 1e-6)
    }

    func testSavedStressScenarioCodableRoundTripAndSummaryTag() throws {
        let shock = ShockParameters(rateShockBps: 75, oilShockPercent: 0, vixShockPoints: 6, dxyShockPercent: 4.5)
        let original = SavedStressScenario(
            id: "test-scenario-1",
            name: "Tariff Dollar Squeeze",
            shocks: shock,
            createdAt: Date(timeIntervalSince1970: 1_796_909_400)
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(original)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let restored = try decoder.decode(SavedStressScenario.self, from: data)

        XCTAssertEqual(restored, original)
        XCTAssertTrue(restored.summaryTag.contains("+75bp"))
        XCTAssertFalse(restored.summaryTag.isEmpty)
    }

    func testRegimeTrajectoryPointQuadrantMigrationMetadata() {
        let now = Date(timeIntervalSince1970: 1_796_909_400)
        let assessment = RegimeEngine.evaluate(snapshot: SnapshotStore.baselineSnapshot(now: now), now: now)
        guard let first = assessment.trajectory.first, let last = assessment.trajectory.last else {
            XCTFail("Expected non-empty 30D trajectory")
            return
        }
        XCTAssertEqual(first.regime, .reflation)
        XCTAssertEqual(last.regime, .panicFlush)
        let displacement = hypot(last.coordinate.x - first.coordinate.x, last.coordinate.y - first.coordinate.y)
        XCTAssertGreaterThan(displacement, 0.40)
    }

    func testPosterThemeContrastAndColorDistinctness() {
        let themes = PosterTheme.allCases
        XCTAssertEqual(themes, [.obsidianGold, .editorialIvory, .midnightEmerald])
        let enTitles = Set(themes.map { $0.title(isChinese: false) })
        let zhTitles = Set(themes.map { $0.title(isChinese: true) })
        XCTAssertEqual(enTitles.count, 3)
        XCTAssertEqual(zhTitles.count, 3)

        for theme in themes {
            for regime in MacroRegime.allCases {
                _ = theme.regimeColor(regime)
            }
            for severity in [DivergenceSeverity.constructive, .watch, .elevated] {
                _ = theme.severityColor(severity)
            }
        }
    }

    @MainActor
    func testWatchlistPinDeduplicationAndUnpinRestoresCanonicalOrder() {
        let previous = SnapshotStore.loadPinnedAssets()
        defer { SnapshotStore.savePinnedAssets(previous) }
        SnapshotStore.savePinnedAssets([])

        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.togglePin(.btc)
        vm.togglePin(.gold)
        XCTAssertEqual(Array(vm.orderedAssets.prefix(2)), [.gold, .btc])
        XCTAssertEqual(vm.orderedAssets.count, MacroAssetID.allCases.count)

        vm.togglePin(.gold)
        vm.togglePin(.btc)
        XCTAssertEqual(vm.orderedAssets, MacroAssetID.allCases)
    }

    func testYahooTimeframeSeriesParsingHandlesUnsortedDuplicatesAndNils() throws {
        let fixture = """
        {
          "chart": {
            "result": [
              {
                "meta": {
                  "symbol": "^TNX",
                  "regularMarketPrice": 5.05,
                  "regularMarketTime": 1796346000
                },
                "timestamp": [1796335200, 1796328000, 1796335200, 1796338800],
                "indicators": {
                  "quote": [
                    {
                      "close": [5.02, 4.98, 5.03, null]
                    }
                  ]
                }
              }
            ]
          }
        }
        """
        let points = try MacroDataService.parseYahooTimeframeSeries(data: Data(fixture.utf8))
        XCTAssertEqual(points.count, 3)
        XCTAssertLessThan(points[0].timestamp, points[1].timestamp)
        XCTAssertLessThan(points[1].timestamp, points[2].timestamp)
        XCTAssertEqual(points[0].close, 4.98, accuracy: 1e-6)
        XCTAssertEqual(points.last?.close ?? 0, 5.05, accuracy: 1e-6)
    }

    func testCalendarUpcomingEventsFilterConsistencyAndTierParity() {
        let reference = Date(timeIntervalSince1970: 1_796_000_000) // Early Dec 2026
        let all = MacroEventSchedule.upcomingEvents(from: reference, tierFilter: nil)
        let tier1 = MacroEventSchedule.upcomingEvents(from: reference, tierFilter: .tier1)
        let tier2 = MacroEventSchedule.upcomingEvents(from: reference, tierFilter: .tier2)

        XCTAssertFalse(all.isEmpty)
        XCTAssertFalse(tier1.isEmpty)
        XCTAssertFalse(tier2.isEmpty)
        XCTAssertEqual(tier1.count + tier2.count, all.count)
        XCTAssertTrue(tier1.allSatisfy { $0.tier == .tier1 })
        XCTAssertTrue(tier2.allSatisfy { $0.tier == .tier2 })
    }

    // MARK: - Wave 3 Luxury Overhaul (R148-R197) Fader Math & Theme Token Tests

    func testPrecisionFaderMathSnappingClampingAndNegativeZero() {
        // US10Y Rate Shock (-150...150, step 5)
        XCTAssertEqual(PrecisionFaderMath.snap(73.2, in: -150...150, step: 5), 75.0, accuracy: 1e-9)
        XCTAssertEqual(PrecisionFaderMath.snap(-1.4, in: -150...150, step: 5), 0.0, accuracy: 1e-9)
        XCTAssertEqual(PrecisionFaderMath.snap(999.0, in: -150...150, step: 5), 150.0, accuracy: 1e-9)
        XCTAssertEqual(PrecisionFaderMath.snap(-999.0, in: -150...150, step: 5), -150.0, accuracy: 1e-9)

        // Ensure -0.0 is normalized strictly to +0.0
        let snappedZero = PrecisionFaderMath.snap(-0.00001, in: -10...10, step: 0.5)
        XCTAssertEqual(snappedZero, 0.0, accuracy: 1e-12)
        XCTAssertEqual(snappedZero.sign, .plus)

        // WTI Oil (-40...60, step 2) & DXY (-10...10, step 0.5) & Mix (0...100, step 1)
        XCTAssertEqual(PrecisionFaderMath.snap(7.4, in: -40...60, step: 2), 8.0, accuracy: 1e-9)
        XCTAssertEqual(PrecisionFaderMath.snap(2.76, in: -10...10, step: 0.5), 3.0, accuracy: 1e-9)
        XCTAssertEqual(PrecisionFaderMath.snap(41.6, in: 0...100, step: 1), 42.0, accuracy: 1e-9)
    }

    func testPrecisionFaderMathAsymmetricZeroBaselineAndActiveFillBounds() {
        // Symmetric range (-150...150) -> baseline at 0.5
        XCTAssertEqual(PrecisionFaderMath.baselineFraction(in: -150...150), 0.5, accuracy: 1e-9)
        let posRateFill = PrecisionFaderMath.activeFillBounds(for: 75.0, in: -150...150)
        XCTAssertEqual(posRateFill.start, 0.5, accuracy: 1e-9)
        XCTAssertEqual(posRateFill.end, 0.75, accuracy: 1e-9)

        let negRateFill = PrecisionFaderMath.activeFillBounds(for: -75.0, in: -150...150)
        XCTAssertEqual(negRateFill.start, 0.25, accuracy: 1e-9)
        XCTAssertEqual(negRateFill.end, 0.5, accuracy: 1e-9)

        // Asymmetric WTI range (-40...60) -> mathematical 0 at 40/100 = 0.40
        XCTAssertEqual(PrecisionFaderMath.baselineFraction(in: -40...60), 0.40, accuracy: 1e-9)
        let oilFill = PrecisionFaderMath.activeFillBounds(for: 10.0, in: -40...60)
        XCTAssertEqual(oilFill.start, 0.40, accuracy: 1e-9)
        XCTAssertEqual(oilFill.end, 0.50, accuracy: 1e-9)

        // Asymmetric VIX range (-10...35) -> mathematical 0 at 10/45
        XCTAssertEqual(PrecisionFaderMath.baselineFraction(in: -10...35), 10.0 / 45.0, accuracy: 1e-9)

        // Non-negative range (0...100) -> baseline anchored at left edge 0.0
        XCTAssertEqual(PrecisionFaderMath.baselineFraction(in: 0...100), 0.0, accuracy: 1e-9)
        let mixFill = PrecisionFaderMath.activeFillBounds(for: 40.0, in: 0...100)
        XCTAssertEqual(mixFill.start, 0.0, accuracy: 1e-9)
        XCTAssertEqual(mixFill.end, 0.40, accuracy: 1e-9)
    }

    func testPrecisionFaderMathZeroCrossingAndVoiceOverAdjustment() {
        let range = -150.0...150.0
        XCTAssertTrue(PrecisionFaderMath.didCrossZero(from: -5.0, to: 0.0, in: range))
        XCTAssertTrue(PrecisionFaderMath.didCrossZero(from: 5.0, to: 0.0, in: range))
        XCTAssertTrue(PrecisionFaderMath.didCrossZero(from: -10.0, to: 10.0, in: range))
        XCTAssertTrue(PrecisionFaderMath.didCrossZero(from: 10.0, to: -10.0, in: range))
        XCTAssertFalse(PrecisionFaderMath.didCrossZero(from: 0.0, to: 5.0, in: range))
        XCTAssertFalse(PrecisionFaderMath.didCrossZero(from: 5.0, to: 10.0, in: range))
        XCTAssertFalse(PrecisionFaderMath.didCrossZero(from: 0.0, to: 1.0, in: 0.0...100.0))

        // VoiceOver increment / decrement step clamping
        XCTAssertEqual(PrecisionFaderMath.adjusted(145.0, direction: 1, in: range, step: 5.0), 150.0, accuracy: 1e-9)
        XCTAssertEqual(PrecisionFaderMath.adjusted(150.0, direction: 1, in: range, step: 5.0), 150.0, accuracy: 1e-9)
        XCTAssertEqual(PrecisionFaderMath.adjusted(-150.0, direction: -1, in: range, step: 5.0), -150.0, accuracy: 1e-9)
        XCTAssertEqual(PrecisionFaderMath.adjusted(0.0, direction: -1, in: -10.0...10.0, step: 0.5), -0.5, accuracy: 1e-9)
    }

    func testPrecisionFaderMathDragLocationMapping() {
        let range = -10.0...35.0
        // Left & right over-drag clamping
        XCTAssertEqual(PrecisionFaderMath.valueForLocation(x: -50.0, trackWidth: 200.0, range: range, step: 1.0), -10.0, accuracy: 1e-9)
        XCTAssertEqual(PrecisionFaderMath.valueForLocation(x: 0.0, trackWidth: 200.0, range: range, step: 1.0), -10.0, accuracy: 1e-9)
        XCTAssertEqual(PrecisionFaderMath.valueForLocation(x: 200.0, trackWidth: 200.0, range: range, step: 1.0), 35.0, accuracy: 1e-9)
        XCTAssertEqual(PrecisionFaderMath.valueForLocation(x: 350.0, trackWidth: 200.0, range: range, step: 1.0), 35.0, accuracy: 1e-9)
        // Exact mathematical zero coordinate on -10...35 across 450pt track is x = 100pt
        XCTAssertEqual(PrecisionFaderMath.valueForLocation(x: 100.0, trackWidth: 450.0, range: range, step: 1.0), 0.0, accuracy: 1e-9)
        // Degenerate zero track width safety
        XCTAssertEqual(PrecisionFaderMath.valueForLocation(x: 20.0, trackWidth: 0.0, range: range, step: 1.0), -10.0, accuracy: 1e-9)
    }

    func testWave3LuxuryThemeTokenInvariants() {
        // Verify Carbon Obsidian #09090B and Satin Champagne Gold #DFB66A sRGB calibration
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0

        XCTAssertTrue(UIColor(ObsidianTheme.bgDeep).getRed(&r, green: &g, blue: &b, alpha: &a))
        XCTAssertEqual(r, CGFloat(0x09) / 255.0, accuracy: 0.01)
        XCTAssertEqual(g, CGFloat(0x09) / 255.0, accuracy: 0.01)
        XCTAssertEqual(b, CGFloat(0x0B) / 255.0, accuracy: 0.01)
        // Strictly never pure #000000 black
        XCTAssertGreaterThan(r + g + b, 0.05)

        XCTAssertTrue(UIColor(ObsidianTheme.champagne).getRed(&r, green: &g, blue: &b, alpha: &a))
        XCTAssertEqual(r, CGFloat(0xDF) / 255.0, accuracy: 0.01)
        XCTAssertEqual(g, CGFloat(0xB6) / 255.0, accuracy: 0.01)
        XCTAssertEqual(b, CGFloat(0x6A) / 255.0, accuracy: 0.01)

        // Verify backward-compatible alias equality & single calibrated primary accent
        XCTAssertEqual(ObsidianTheme.bgDeep, ObsidianTheme.carbonObsidian)
        XCTAssertEqual(ObsidianTheme.bg0, ObsidianTheme.carbonObsidian)
        XCTAssertEqual(ObsidianTheme.bgElevated, ObsidianTheme.milledGraphite)
        XCTAssertEqual(ObsidianTheme.cardSurface, ObsidianTheme.milledGraphite)
        XCTAssertEqual(ObsidianTheme.bgPanel, ObsidianTheme.anodizedSlate)
        XCTAssertEqual(ObsidianTheme.gold, ObsidianTheme.champagne)
        XCTAssertEqual(ObsidianTheme.amber, ObsidianTheme.champagne)

        // Verify refined translucent heatmap alpha stays strictly restrained (<= 0.28, never opaque neon)
        XCTAssertTrue(UIColor(ObsidianTheme.heatmapTileFill(changePercent: 25.0)).getRed(&r, green: &g, blue: &b, alpha: &a))
        XCTAssertGreaterThanOrEqual(a, 0.13)
        XCTAssertLessThanOrEqual(a, 0.28)
    }

    // MARK: - Wave 3 Luxury Pass 2 (R198-R247) Real-Pixel Remediation Tests

    func testPrecisionFaderMathHorizontalVsVerticalDragIntent() {
        // Pure vertical scroll swipes & slightly diagonal thumb scrolls MUST yield to ScrollView
        XCTAssertFalse(PrecisionFaderMath.isHorizontalDragIntent(dx: 0.0, dy: -120.0))
        XCTAssertFalse(PrecisionFaderMath.isHorizontalDragIntent(dx: 0.0, dy: 90.0))
        XCTAssertFalse(PrecisionFaderMath.isHorizontalDragIntent(dx: 20.0, dy: -95.0))
        XCTAssertFalse(PrecisionFaderMath.isHorizontalDragIntent(dx: 30.0, dy: 30.0))
        XCTAssertFalse(PrecisionFaderMath.isHorizontalDragIntent(dx: 0.0, dy: 0.0))
        XCTAssertFalse(PrecisionFaderMath.isHorizontalDragIntent(dx: .nan, dy: 10.0))

        // Intentional horizontal fader drags MUST engage immediately
        XCTAssertTrue(PrecisionFaderMath.isHorizontalDragIntent(dx: 40.0, dy: 0.0))
        XCTAssertTrue(PrecisionFaderMath.isHorizontalDragIntent(dx: -55.0, dy: 12.0))
        XCTAssertTrue(PrecisionFaderMath.isHorizontalDragIntent(dx: 25.0, dy: -18.0))
    }

    func testMacroEventEyebrowTagDeduplicatesCountryPrefix() throws {
        let cpi = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "us_cpi_2026_12" })
        let fomc = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "fomc_2026_12" })
        let boj = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "boj_2026_12" })

        XCTAssertEqual(cpi.eyebrowTag, "US CPI")
        XCTAssertFalse(cpi.eyebrowTag.contains("US US"))
        XCTAssertEqual(fomc.eyebrowTag, "US FOMC")
        XCTAssertEqual(boj.eyebrowTag, "JP BOJ")

        // Verify zero duplicate country prefixes across the entire 26-event calendar
        for event in MacroEventSchedule.allEvents {
            let tag = event.eyebrowTag
            let prefix = event.countryCode.uppercased()
            XCTAssertFalse(tag.isEmpty)
            XCTAssertFalse(tag.uppercased().contains("\(prefix) \(prefix)"), "Duplicate country prefix in \(tag)")
        }
    }

    func testMacroAssetCompactDisplayNamesFitHeatmapBounds() {
        let en = L10n(isChinese: false)
        let zh = L10n(isChinese: true)
        for asset in MacroAssetID.allCases {
            let enCompact = en.assetCompactName(asset)
            let zhCompact = zh.assetCompactName(asset)
            XCTAssertFalse(enCompact.isEmpty)
            XCTAssertFalse(zhCompact.isEmpty)
            XCTAssertLessThanOrEqual(enCompact.count, 14, "\(asset.shortTicker) EN compact name too long: \(enCompact)")
            XCTAssertLessThanOrEqual(zhCompact.count, 6, "\(asset.shortTicker) ZH compact name too long: \(zhCompact)")
        }
    }

    func testPosterThemeSwatchContrastAcrossAllThreeEditions() {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0

        for theme in PosterTheme.allCases {
            XCTAssertTrue(UIColor(theme.swatchPrimary).getRed(&r, green: &g, blue: &b, alpha: &a))
            XCTAssertGreaterThan(r + g + b, 0.05, "\(theme.rawValue) swatchPrimary must never be pure #000000")
            XCTAssertEqual(a, 1.0, accuracy: 0.01)

            XCTAssertTrue(UIColor(theme.swatchAccent).getRed(&r, green: &g, blue: &b, alpha: &a))
            XCTAssertGreaterThan(r + g + b, 0.5, "\(theme.rawValue) swatchAccent must be crisp and visible")
        }
    }

    // MARK: - v1.01 RPI Cycle 1 Tests: Attribution, Changelog, Mix Persistence, Risk/Hedge, Catalyst Shocks

    func testRegimeAttributionBaselineExactFactorSumIdentity() {
        let now = Date(timeIntervalSince1970: 1_796_909_400)
        let baseline = SnapshotStore.baselineSnapshot(now: now)
        let assessment = RegimeEngine.evaluate(snapshot: baseline, now: now)
        let report = RegimeAttributionEngine.analyze(snapshot: baseline, assessment: assessment)

        XCTAssertEqual(report.regime, assessment.regime)
        XCTAssertEqual(report.liquidityBaseline, 52.0, accuracy: 1e-9)

        let rawLiquidity = report.liquidityBaseline + report.liquidityFactors.reduce(0.0) { $0 + $1.pointsDelta }
        let rawGrowth = report.growthFactors.reduce(0.0) { $0 + $1.pointsDelta }
        let rawStress = report.stressFactors.reduce(0.0) { $0 + $1.pointsDelta }

        // Dec-2026 baseline sits strictly interior to clamping bounds on all 3 scores
        XCTAssertEqual(rawLiquidity, assessment.liquidityScore, accuracy: 1e-9)
        XCTAssertEqual(rawGrowth, assessment.growthScore, accuracy: 1e-9)
        XCTAssertEqual(rawStress, assessment.stressScore, accuracy: 1e-9)
    }

    func testRegimeAttributionAllFourQuadrantsExactSumIdentity() {
        for (expectedRegime, snapshot) in makeQuadrantSnapshots() {
            let assessment = RegimeEngine.evaluate(snapshot: snapshot)
            XCTAssertEqual(assessment.regime, expectedRegime)

            let report = RegimeAttributionEngine.analyze(snapshot: snapshot, assessment: assessment)
            XCTAssertEqual(report.regime, expectedRegime)
            XCTAssertEqual(report.liquidityBaseline, 52.0, accuracy: 1e-9)

            let rawLiquidity = report.liquidityBaseline + report.liquidityFactors.reduce(0.0) { $0 + $1.pointsDelta }
            let clampedLiquidity = min(max(rawLiquidity, 0.0), 100.0)
            XCTAssertEqual(clampedLiquidity, assessment.liquidityScore, accuracy: 1e-9)

            let rawGrowth = report.growthFactors.reduce(0.0) { $0 + $1.pointsDelta }
            let clampedGrowth = min(max(rawGrowth, -100.0), 100.0)
            XCTAssertEqual(clampedGrowth, assessment.growthScore, accuracy: 1e-9)

            let rawStress = report.stressFactors.reduce(0.0) { $0 + $1.pointsDelta }
            let clampedStress = min(max(rawStress, 0.0), 100.0)
            XCTAssertEqual(clampedStress, assessment.stressScore, accuracy: 1e-9)
        }
    }

    func testRegimeAttributionFactorsSortedDescendingByMagnitude() {
        let snapshots = [SnapshotStore.baselineSnapshot()] + makeQuadrantSnapshots().map(\.1)
        for snapshot in snapshots {
            let assessment = RegimeEngine.evaluate(snapshot: snapshot)
            let report = RegimeAttributionEngine.analyze(snapshot: snapshot, assessment: assessment)

            for dimension in RegimeScoreDimension.allCases {
                let factors = report.factors(for: dimension)
                for idx in 1..<factors.count {
                    XCTAssertGreaterThanOrEqual(
                        abs(factors[idx - 1].pointsDelta) + 1e-12,
                        abs(factors[idx].pointsDelta),
                        "Factors for \(dimension.rawValue) must be sorted descending by |pointsDelta|"
                    )
                }
            }
        }
    }

    func testRegimeAttributionFactorCountsMetadataAndObservedTags() {
        let baseline = SnapshotStore.baselineSnapshot()
        let assessment = RegimeEngine.evaluate(snapshot: baseline)
        let report = RegimeAttributionEngine.analyze(snapshot: baseline, assessment: assessment)

        XCTAssertEqual(report.liquidityFactors.count, 5)
        XCTAssertEqual(report.growthFactors.count, 6)
        XCTAssertEqual(report.stressFactors.count, 4)

        let allFactors = report.liquidityFactors + report.growthFactors + report.stressFactors
        XCTAssertEqual(Set(allFactors.map(\.id)).count, allFactors.count)

        for factor in allFactors {
            XCTAssertFalse(factor.labelEN.isEmpty)
            XCTAssertFalse(factor.labelZH.isEmpty)
            XCTAssertNotEqual(factor.label(isChinese: false), factor.label(isChinese: true))
            XCTAssertFalse(factor.observedTag.isEmpty)
            XCTAssertTrue(factor.pointsDelta.isFinite)
        }

        let us10yLiq = report.liquidityFactors.first { $0.asset == .us10y }
        XCTAssertEqual(us10yLiq?.observedTag, "5.08%")
        let dxyLiq = report.liquidityFactors.first { $0.asset == .dxy }
        XCTAssertEqual(dxyLiq?.observedTag, "105.2")
        let vixLiq = report.liquidityFactors.first { $0.asset == .vix }
        XCTAssertEqual(vixLiq?.observedTag, "20.1")
    }

    func testRegimeAttributionEmptySnapshotUsesFallbackMetricsIdentically() {
        let now = Date(timeIntervalSince1970: 1_796_909_400)
        let emptySnapshot = MarketSnapshot(
            quotes: [],
            updatedAt: now,
            freshness: .baseline,
            liveCount: 0,
            totalCount: 0
        )
        let baselineSnapshot = SnapshotStore.baselineSnapshot(now: now)

        let emptyAssessment = RegimeEngine.evaluate(snapshot: emptySnapshot, now: now)
        let baselineAssessment = RegimeEngine.evaluate(snapshot: baselineSnapshot, now: now)
        let emptyReport = RegimeAttributionEngine.analyze(snapshot: emptySnapshot, assessment: emptyAssessment)
        let baselineReport = RegimeAttributionEngine.analyze(snapshot: baselineSnapshot, assessment: baselineAssessment)

        XCTAssertEqual(emptyReport.regime, baselineReport.regime)
        XCTAssertEqual(emptyReport.liquidityFactors.count, baselineReport.liquidityFactors.count)
        XCTAssertEqual(
            emptyReport.liquidityFactors.reduce(0.0) { $0 + $1.pointsDelta },
            baselineReport.liquidityFactors.reduce(0.0) { $0 + $1.pointsDelta },
            accuracy: 1e-9
        )
        XCTAssertEqual(
            emptyReport.growthFactors.reduce(0.0) { $0 + $1.pointsDelta },
            baselineReport.growthFactors.reduce(0.0) { $0 + $1.pointsDelta },
            accuracy: 1e-9
        )
        XCTAssertEqual(
            emptyReport.stressFactors.reduce(0.0) { $0 + $1.pointsDelta },
            baselineReport.stressFactors.reduce(0.0) { $0 + $1.pointsDelta },
            accuracy: 1e-9
        )
    }

    func testRegimeAttributionFlipTriggersExcludeCurrentAndSortClosestFirst() {
        let snapshots = [SnapshotStore.baselineSnapshot()] + makeQuadrantSnapshots().map(\.1)
        for snapshot in snapshots {
            let assessment = RegimeEngine.evaluate(snapshot: snapshot)
            let report = RegimeAttributionEngine.analyze(snapshot: snapshot, assessment: assessment)

            XCTAssertEqual(report.flipTriggers.count, 3)
            XCTAssertEqual(report.primaryFlipTrigger, report.flipTriggers.first)
            XCTAssertFalse(report.flipTriggers.contains { $0.targetRegime == assessment.regime })
            XCTAssertEqual(Set(report.flipTriggers.map(\.targetRegime)).count, 3)
            XCTAssertEqual(Set(report.flipTriggers.map(\.id)).count, 3)

            let distances = report.flipTriggers.map { hypot($0.liquidityGap / 50.0, $0.growthGap / 100.0) }
            for idx in 1..<distances.count {
                XCTAssertLessThanOrEqual(distances[idx - 1], distances[idx] + 1e-12)
            }
        }
    }

    func testRegimeAttributionFlipTriggerGapSignsAcrossAllQuadrants() {
        let snapshots = [SnapshotStore.baselineSnapshot()] + makeQuadrantSnapshots().map(\.1)
        for snapshot in snapshots {
            let assessment = RegimeEngine.evaluate(snapshot: snapshot)
            let report = RegimeAttributionEngine.analyze(snapshot: snapshot, assessment: assessment)

            for trigger in report.flipTriggers {
                let targetNeedsEasy = (trigger.targetRegime == .expansion || trigger.targetRegime == .stagflation)
                let targetNeedsGrowth = (trigger.targetRegime == .expansion || trigger.targetRegime == .reflation)

                if targetNeedsEasy {
                    XCTAssertGreaterThanOrEqual(trigger.liquidityGap, 0.0)
                } else {
                    XCTAssertLessThanOrEqual(trigger.liquidityGap, 0.0)
                }

                if targetNeedsGrowth {
                    XCTAssertGreaterThanOrEqual(trigger.growthGap, 0.0)
                } else {
                    XCTAssertLessThanOrEqual(trigger.growthGap, 0.0)
                }

                XCTAssertTrue(abs(trigger.liquidityGap) > 0.0 || abs(trigger.growthGap) > 0.0)
            }
        }
    }

    func testRegimeAttributionFlipTriggersBilingualLiveBenchmarkCopy() {
        let baseline = SnapshotStore.baselineSnapshot()
        let assessment = RegimeEngine.evaluate(snapshot: baseline)
        let report = RegimeAttributionEngine.analyze(snapshot: baseline, assessment: assessment)

        for trigger in report.flipTriggers {
            XCTAssertFalse(trigger.headlineEN.isEmpty)
            XCTAssertFalse(trigger.headlineZH.isEmpty)
            XCTAssertFalse(trigger.conditionEN.isEmpty)
            XCTAssertFalse(trigger.conditionZH.isEmpty)
            XCTAssertNotEqual(trigger.headline(isChinese: false), trigger.headline(isChinese: true))
            XCTAssertNotEqual(trigger.condition(isChinese: false), trigger.condition(isChinese: true))
            XCTAssertTrue((-150.0...150.0).contains(trigger.suggestedRateBps))
            XCTAssertTrue((-40.0...60.0).contains(trigger.suggestedOilPct))
            XCTAssertTrue((-10.0...35.0).contains(trigger.suggestedVixPts))
            XCTAssertTrue((-10.0...10.0).contains(trigger.suggestedDxyPct))
        }
    }

    func testRegimeAttributionPrimaryFlipTriggerMovesStressEngineTowardTarget() throws {
        let snapshots = [SnapshotStore.baselineSnapshot()] + makeQuadrantSnapshots().map(\.1)
        for snapshot in snapshots {
            let assessment = RegimeEngine.evaluate(snapshot: snapshot)
            let report = RegimeAttributionEngine.analyze(snapshot: snapshot, assessment: assessment)
            let primary = try XCTUnwrap(report.primaryFlipTrigger)

            let shocks = ShockParameters(
                rateShockBps: primary.suggestedRateBps,
                oilShockPercent: primary.suggestedOilPct,
                vixShockPoints: primary.suggestedVixPts,
                dxyShockPercent: primary.suggestedDxyPct
            )
            XCTAssertFalse(shocks.isNeutral)

            let sim = StressEngine.simulate(snapshot: snapshot, shocks: shocks)
            if primary.liquidityGap > 0.0 {
                XCTAssertGreaterThan(sim.projectedRegime.liquidityScore, assessment.liquidityScore)
            } else if primary.liquidityGap < 0.0 {
                XCTAssertLessThan(sim.projectedRegime.liquidityScore, assessment.liquidityScore)
            }
            if primary.growthGap > 0.0 {
                XCTAssertGreaterThan(sim.projectedRegime.growthScore, assessment.growthScore)
            } else if primary.growthGap < 0.0 {
                XCTAssertLessThan(sim.projectedRegime.growthScore, assessment.growthScore)
            }
            XCTAssertEqual(sim.projectedRegime.regime, primary.targetRegime)
        }
    }

    func testRegimeAttributionAllFlipTriggersReachTargetQuadrantsInStressEngine() {
        let snapshots = [SnapshotStore.baselineSnapshot()] + makeQuadrantSnapshots().map(\.1)
        for snapshot in snapshots {
            let assessment = RegimeEngine.evaluate(snapshot: snapshot)
            let report = RegimeAttributionEngine.analyze(snapshot: snapshot, assessment: assessment)

            for trigger in report.flipTriggers {
                let shocks = ShockParameters(
                    rateShockBps: trigger.suggestedRateBps,
                    oilShockPercent: trigger.suggestedOilPct,
                    vixShockPoints: trigger.suggestedVixPts,
                    dxyShockPercent: trigger.suggestedDxyPct
                )
                let sim = StressEngine.simulate(snapshot: snapshot, shocks: shocks)
                XCTAssertEqual(
                    sim.projectedRegime.regime,
                    trigger.targetRegime,
                    "Expected \(assessment.regime.rawValue) -> \(trigger.targetRegime.rawValue) flip trigger to reach target quadrant"
                )
            }
        }
    }

    func testRegimeAttributionReportCodableRoundTrip() throws {
        let baseline = SnapshotStore.baselineSnapshot()
        let assessment = RegimeEngine.evaluate(snapshot: baseline)
        let original = RegimeAttributionEngine.analyze(snapshot: baseline, assessment: assessment)

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(RegimeAttributionReport.self, from: data)
        XCTAssertEqual(decoded, original)
    }

    func testRegimeScoreDimensionCaseIterableAndFactorsAccessor() {
        XCTAssertEqual(RegimeScoreDimension.allCases, [.liquidity, .growth, .stress])
        XCTAssertEqual(RegimeScoreDimension.liquidity.id, "liquidity")
        XCTAssertEqual(RegimeScoreDimension.growth.id, "growth")
        XCTAssertEqual(RegimeScoreDimension.stress.id, "stress")

        let baseline = SnapshotStore.baselineSnapshot()
        let assessment = RegimeEngine.evaluate(snapshot: baseline)
        let report = RegimeAttributionEngine.analyze(snapshot: baseline, assessment: assessment)

        XCTAssertEqual(report.factors(for: .liquidity), report.liquidityFactors)
        XCTAssertEqual(report.factors(for: .growth), report.growthFactors)
        XCTAssertEqual(report.factors(for: .stress), report.stressFactors)
    }

    func testMacroPulseChangelogCurrentVersionAndReleaseOrder() throws {
        XCTAssertEqual(MacroPulseChangelog.currentVersion, "1.01")
        XCTAssertGreaterThanOrEqual(MacroPulseChangelog.releases.count, 2)

        let latest = try XCTUnwrap(MacroPulseChangelog.releases.first)
        XCTAssertEqual(latest.version, "1.01")
        XCTAssertEqual(latest.releaseDate, "2026-12-11")
        XCTAssertEqual(latest.highlights.count, 4)

        let launch = try XCTUnwrap(MacroPulseChangelog.releases.first { $0.version == "1.00" })
        XCTAssertEqual(launch.releaseDate, "2026-12-09")
        XCTAssertFalse(launch.highlights.isEmpty)
    }

    func testMacroPulseChangelogBilingualNonEmptyAndUniqueIDs() {
        let releaseIDs = MacroPulseChangelog.releases.map(\.id)
        XCTAssertEqual(Set(releaseIDs).count, releaseIDs.count)

        var allBulletIDs: [String] = []
        for release in MacroPulseChangelog.releases {
            XCTAssertFalse(release.version.isEmpty)
            XCTAssertFalse(release.releaseDate.isEmpty)
            XCTAssertFalse(release.summaryEN.isEmpty)
            XCTAssertFalse(release.summaryZH.isEmpty)
            XCTAssertNotEqual(release.summary(isChinese: false), release.summary(isChinese: true))
            XCTAssertFalse(release.highlights.isEmpty)

            for bullet in release.highlights {
                allBulletIDs.append(bullet.id)
                XCTAssertFalse(bullet.tagEN.isEmpty)
                XCTAssertFalse(bullet.tagZH.isEmpty)
                XCTAssertFalse(bullet.titleEN.isEmpty)
                XCTAssertFalse(bullet.titleZH.isEmpty)
                XCTAssertFalse(bullet.detailEN.isEmpty)
                XCTAssertFalse(bullet.detailZH.isEmpty)
                XCTAssertNotEqual(bullet.tag(isChinese: false), bullet.tag(isChinese: true))
                XCTAssertNotEqual(bullet.title(isChinese: false), bullet.title(isChinese: true))
                XCTAssertNotEqual(bullet.detail(isChinese: false), bullet.detail(isChinese: true))
            }
        }
        XCTAssertEqual(Set(allBulletIDs).count, allBulletIDs.count)
    }

    func testMacroPulseChangelogCodableRoundTrip() throws {
        let data = try JSONEncoder().encode(MacroPulseChangelog.releases)
        let decoded = try JSONDecoder().decode([ChangelogRelease].self, from: data)
        XCTAssertEqual(decoded, MacroPulseChangelog.releases)
    }

    func testSnapshotStoreEducationalMixPersistenceRoundTrip() throws {
        let suiteName = "com.kzg.macropulse.tests.mixstore.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertNil(SnapshotStore.loadEducationalMixWeights(defaults: defaults))

        let weights = [55.0, 15.0, 20.0, 10.0]
        SnapshotStore.saveEducationalMixWeights(weights, defaults: defaults)

        let loaded = try XCTUnwrap(SnapshotStore.loadEducationalMixWeights(defaults: defaults))
        XCTAssertEqual(loaded.count, 4)
        for idx in 0..<4 {
            XCTAssertEqual(loaded[idx], weights[idx], accuracy: 1e-9)
        }
    }

    func testSnapshotStoreEducationalMixRejectsInvalidAndCorruptedPayloads() throws {
        let suiteName = "com.kzg.macropulse.tests.mixcorrupt.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let storageKey = "com.kzg.macropulse.educationalMix.v1"

        // Save guard rejects wrong length, negative, zero-sum, NaN, infinity
        SnapshotStore.saveEducationalMixWeights([50.0, 50.0], defaults: defaults)
        XCTAssertNil(SnapshotStore.loadEducationalMixWeights(defaults: defaults))

        SnapshotStore.saveEducationalMixWeights([-10.0, 50.0, 30.0, 30.0], defaults: defaults)
        XCTAssertNil(SnapshotStore.loadEducationalMixWeights(defaults: defaults))

        SnapshotStore.saveEducationalMixWeights([0.0, 0.0, 0.0, 0.0], defaults: defaults)
        XCTAssertNil(SnapshotStore.loadEducationalMixWeights(defaults: defaults))

        SnapshotStore.saveEducationalMixWeights([Double.nan, 25.0, 25.0, 25.0], defaults: defaults)
        XCTAssertNil(SnapshotStore.loadEducationalMixWeights(defaults: defaults))

        SnapshotStore.saveEducationalMixWeights([Double.infinity, 25.0, 25.0, 25.0], defaults: defaults)
        XCTAssertNil(SnapshotStore.loadEducationalMixWeights(defaults: defaults))

        // Direct UserDefaults corruption rejects malformed types, wrong lengths, negatives, zero sum
        defaults.set("corrupted_string", forKey: storageKey)
        XCTAssertNil(SnapshotStore.loadEducationalMixWeights(defaults: defaults))

        defaults.set([50.0, 50.0, 0.0], forKey: storageKey)
        XCTAssertNil(SnapshotStore.loadEducationalMixWeights(defaults: defaults))

        defaults.set([20.0, 20.0, 20.0, 20.0, 20.0], forKey: storageKey)
        XCTAssertNil(SnapshotStore.loadEducationalMixWeights(defaults: defaults))

        defaults.set([-5.0, 45.0, 30.0, 30.0], forKey: storageKey)
        XCTAssertNil(SnapshotStore.loadEducationalMixWeights(defaults: defaults))

        defaults.set([0.0, 0.0, 0.0, 0.0], forKey: storageKey)
        XCTAssertNil(SnapshotStore.loadEducationalMixWeights(defaults: defaults))
    }

    func testEducationalAssetMixPersistAndLoadPersistedRoundTrip() throws {
        let suiteName = "com.kzg.macropulse.tests.mixmodel.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let customMix = EducationalAssetMix(
            equitiesTech: 25.0,
            goldCommodities: 35.0,
            treasuriesCash: 30.0,
            digitalAssets: 10.0
        )
        customMix.persist(defaults: defaults)

        let restored = EducationalAssetMix.loadPersisted(defaults: defaults)
        XCTAssertEqual(restored.equitiesTech, 25.0, accuracy: 1e-9)
        XCTAssertEqual(restored.goldCommodities, 35.0, accuracy: 1e-9)
        XCTAssertEqual(restored.treasuriesCash, 30.0, accuracy: 1e-9)
        XCTAssertEqual(restored.digitalAssets, 10.0, accuracy: 1e-9)
        XCTAssertEqual(restored.totalWeight, 100.0, accuracy: 1e-9)
    }

    func testEducationalAssetMixLoadPersistedFallsBackToBalancedDefault() throws {
        let suiteName = "com.kzg.macropulse.tests.mixfallback.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertEqual(EducationalAssetMix.loadPersisted(defaults: defaults), .balancedDefault)

        defaults.set([-25.0, 50.0, 50.0, 25.0], forKey: "com.kzg.macropulse.educationalMix.v1")
        XCTAssertEqual(EducationalAssetMix.loadPersisted(defaults: defaults), .balancedDefault)
    }

    func testEducationalAssetMixLoadPersistedNormalizesUnnormalizedWeights() throws {
        let suiteName = "com.kzg.macropulse.tests.mixnorm.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        SnapshotStore.saveEducationalMixWeights([2.0, 1.0, 1.0, 0.0], defaults: defaults)
        let restored = EducationalAssetMix.loadPersisted(defaults: defaults)
        XCTAssertEqual(restored.totalWeight, 100.0, accuracy: 1e-9)
        XCTAssertEqual(restored.equitiesTech, 50.0, accuracy: 1e-9)
        XCTAssertEqual(restored.goldCommodities, 25.0, accuracy: 1e-9)
        XCTAssertEqual(restored.treasuriesCash, 25.0, accuracy: 1e-9)
        XCTAssertEqual(restored.digitalAssets, 0.0, accuracy: 1e-9)
    }

    func testEducationalMixSensitivityPrimaryRiskAndBestHedgeBuckets() {
        let result = EducationalMixSensitivityResult(
            normalizedMix: .balancedDefault,
            totalImpactPercent: -3.2,
            equitiesContribution: -4.1,
            commoditiesContribution: 0.4,
            treasuriesContribution: 1.8,
            digitalContribution: -1.3
        )
        XCTAssertEqual(result.primaryRiskBucket, .equitiesTech)
        XCTAssertEqual(result.bestHedgeBucket, .treasuriesCash)
        XCTAssertEqual(result.drawdownSeverity, .elevated)
    }

    func testEducationalMixSensitivityNeutralAndBoundaryThresholds() {
        let neutral = EducationalMixSensitivityResult(
            normalizedMix: .balancedDefault,
            totalImpactPercent: 0.0,
            equitiesContribution: 0.0,
            commoditiesContribution: 0.0,
            treasuriesContribution: 0.0,
            digitalContribution: 0.0
        )
        XCTAssertNil(neutral.primaryRiskBucket)
        XCTAssertNil(neutral.bestHedgeBucket)
        XCTAssertEqual(neutral.drawdownSeverity, .benign)
        XCTAssertNil(neutral.riskSummaryLine(isChinese: false))
        XCTAssertNil(neutral.riskSummaryLine(isChinese: true))

        // Exact ±0.05 boundary must remain nil (strict inequality < -0.05 / > 0.05)
        let boundary = EducationalMixSensitivityResult(
            normalizedMix: .balancedDefault,
            totalImpactPercent: 0.0,
            equitiesContribution: -0.05,
            commoditiesContribution: 0.05,
            treasuriesContribution: 0.0,
            digitalContribution: 0.0
        )
        XCTAssertNil(boundary.primaryRiskBucket)
        XCTAssertNil(boundary.bestHedgeBucket)

        // Just beyond ±0.05 triggers both buckets
        let beyond = EducationalMixSensitivityResult(
            normalizedMix: .balancedDefault,
            totalImpactPercent: 0.0,
            equitiesContribution: -0.06,
            commoditiesContribution: 0.06,
            treasuriesContribution: 0.0,
            digitalContribution: 0.0
        )
        XCTAssertEqual(beyond.primaryRiskBucket, .equitiesTech)
        XCTAssertEqual(beyond.bestHedgeBucket, .goldCommodities)
    }

    func testEducationalDrawdownSeverityExactThresholdClassification() {
        let samples: [(Double, EducationalDrawdownSeverity)] = [
            (-8.5, .severe),
            (-4.0, .severe),
            (-3.99, .elevated),
            (-2.0, .elevated),
            (-1.99, .moderate),
            (-0.5, .moderate),
            (-0.49, .benign),
            (0.0, .benign),
            (3.2, .benign)
        ]

        for (impact, expected) in samples {
            let res = EducationalMixSensitivityResult(
                normalizedMix: .balancedDefault,
                totalImpactPercent: impact,
                equitiesContribution: impact,
                commoditiesContribution: 0.0,
                treasuriesContribution: 0.0,
                digitalContribution: 0.0
            )
            XCTAssertEqual(res.drawdownSeverity, expected, "Impact \(impact) expected \(expected.rawValue)")
            XCTAssertFalse(expected.label(isChinese: false).isEmpty)
            XCTAssertFalse(expected.label(isChinese: true).isEmpty)
            XCTAssertNotEqual(expected.label(isChinese: false), expected.label(isChinese: true))
        }
    }

    func testEducationalMixRiskSummaryLineBilingualVariants() throws {
        // Both drag and cushion
        let mixed = EducationalMixSensitivityResult(
            normalizedMix: .balancedDefault,
            totalImpactPercent: -2.4,
            equitiesContribution: -3.5,
            commoditiesContribution: -0.2,
            treasuriesContribution: 1.3,
            digitalContribution: 0.0
        )
        let mixedEN = try XCTUnwrap(mixed.riskSummaryLine(isChinese: false))
        let mixedZH = try XCTUnwrap(mixed.riskSummaryLine(isChinese: true))
        XCTAssertTrue(mixedEN.contains("Primary Drag"))
        XCTAssertTrue(mixedEN.contains("Best Cushion"))
        XCTAssertTrue(mixedZH.contains("主拖累"))
        XCTAssertTrue(mixedZH.contains("最佳缓冲"))

        // Drag only (no positive hedge)
        let dragOnly = EducationalMixSensitivityResult(
            normalizedMix: .balancedDefault,
            totalImpactPercent: -5.0,
            equitiesContribution: -3.0,
            commoditiesContribution: -1.0,
            treasuriesContribution: -0.5,
            digitalContribution: -0.5
        )
        let dragEN = try XCTUnwrap(dragOnly.riskSummaryLine(isChinese: false))
        let dragZH = try XCTUnwrap(dragOnly.riskSummaryLine(isChinese: true))
        XCTAssertTrue(dragEN.contains("Primary Drag"))
        XCTAssertFalse(dragEN.contains("Best Cushion"))
        XCTAssertTrue(dragZH.contains("主拖累"))
        XCTAssertFalse(dragZH.contains("最佳缓冲"))

        // Cushion only (all positive)
        let cushionOnly = EducationalMixSensitivityResult(
            normalizedMix: .balancedDefault,
            totalImpactPercent: 4.5,
            equitiesContribution: 2.5,
            commoditiesContribution: 0.8,
            treasuriesContribution: 0.6,
            digitalContribution: 0.6
        )
        let cushionEN = try XCTUnwrap(cushionOnly.riskSummaryLine(isChinese: false))
        let cushionZH = try XCTUnwrap(cushionOnly.riskSummaryLine(isChinese: true))
        XCTAssertFalse(cushionEN.contains("Primary Drag"))
        XCTAssertTrue(cushionEN.contains("Best Cushion"))
        XCTAssertFalse(cushionZH.contains("主拖累"))
        XCTAssertTrue(cushionZH.contains("最佳缓冲"))
    }

    func testEducationalMixIntegrationWithInstitutionalStressPresets() {
        let snapshot = SnapshotStore.baselineSnapshot()

        // Liquidity Flush (preset[2]): Equities drag hardest, Treasuries cushion
        let flushSim = StressEngine.simulate(snapshot: snapshot, shocks: StressEngine.presets[2].shocks)
        let flushMix = StressEngine.simulateEducationalMix(mix: .balancedDefault, simulation: flushSim)
        XCTAssertEqual(flushMix.drawdownSeverity, .severe)
        XCTAssertEqual(flushMix.primaryRiskBucket, .equitiesTech)
        XCTAssertEqual(flushMix.bestHedgeBucket, .treasuriesCash)
        XCTAssertNotNil(flushMix.riskSummaryLine(isChinese: false))
        XCTAssertNotNil(flushMix.riskSummaryLine(isChinese: true))

        // Oil Supply Shock (preset[1]): Equities drag, Gold/Commodities cushion
        let oilSim = StressEngine.simulate(snapshot: snapshot, shocks: StressEngine.presets[1].shocks)
        let oilMix = StressEngine.simulateEducationalMix(mix: .balancedDefault, simulation: oilSim)
        XCTAssertEqual(oilMix.drawdownSeverity, .severe)
        XCTAssertEqual(oilMix.primaryRiskBucket, .equitiesTech)
        XCTAssertEqual(oilMix.bestHedgeBucket, .goldCommodities)

        // Soft-Landing Pivot (preset[3]): Benign rally, no primary drag
        let pivotSim = StressEngine.simulate(snapshot: snapshot, shocks: StressEngine.presets[3].shocks)
        let pivotMix = StressEngine.simulateEducationalMix(mix: .balancedDefault, simulation: pivotSim)
        XCTAssertEqual(pivotMix.drawdownSeverity, .benign)
        XCTAssertNil(pivotMix.primaryRiskBucket)
        XCTAssertEqual(pivotMix.bestHedgeBucket, .equitiesTech)
    }

    func testMacroEventShockProfilesNonNeutralBilingualAndBounds() {
        for event in MacroEventSchedule.allEvents {
            let profile = event.shockProfile
            XCTAssertFalse(profile.shocks.isNeutral, "\(event.id) shockProfile must not be neutral")
            XCTAssertFalse(profile.scenarioTitleEN.isEmpty)
            XCTAssertFalse(profile.scenarioTitleZH.isEmpty)
            XCTAssertFalse(profile.rationaleEN.isEmpty)
            XCTAssertFalse(profile.rationaleZH.isEmpty)
            XCTAssertNotEqual(profile.scenarioTitle(isChinese: false), profile.scenarioTitle(isChinese: true))
            XCTAssertNotEqual(profile.rationale(isChinese: false), profile.rationale(isChinese: true))
            XCTAssertTrue((-150.0...150.0).contains(profile.shocks.rateShockBps))
            XCTAssertTrue((-40.0...60.0).contains(profile.shocks.oilShockPercent))
            XCTAssertTrue((-10.0...35.0).contains(profile.shocks.vixShockPoints))
            XCTAssertTrue((-10.0...10.0).contains(profile.shocks.dxyShockPercent))
        }
    }

    func testMacroEventShockProfilesEmpiricallyDifferentiatedByEventCode() throws {
        let fomcDotPlot = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "fomc_2026_12" })
        let fomcPlain = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "fomc_2027_01" })
        let cpi = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "us_cpi_2026_12" })
        let nfp = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "us_nfp_2027_01" })
        let boj = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "boj_2026_12" })
        let ecb = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "ecb_2026_12" })
        let nvda = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "nvda_q4_fy27" })
        let tsm = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "tsmc_q4_2026" })

        // FOMC SEP/Dot Plot carries larger rate & vol impulse than interim statement meetings
        XCTAssertGreaterThan(fomcDotPlot.shockProfile.shocks.rateShockBps, fomcPlain.shockProfile.shocks.rateShockBps)
        XCTAssertGreaterThan(fomcDotPlot.shockProfile.shocks.vixShockPoints, fomcPlain.shockProfile.shocks.vixShockPoints)

        // CPI & NFP hot surprises lift yields and DXY
        XCTAssertGreaterThan(cpi.shockProfile.shocks.rateShockBps, 0.0)
        XCTAssertGreaterThan(cpi.shockProfile.shocks.dxyShockPercent, 0.0)
        XCTAssertGreaterThan(nfp.shockProfile.shocks.rateShockBps, 0.0)

        // BOJ hawkish carry unwind drives negative DXY (yen surge) & elevated VIX
        XCTAssertLessThan(boj.shockProfile.shocks.dxyShockPercent, 0.0)
        XCTAssertGreaterThan(boj.shockProfile.shocks.vixShockPoints, 0.0)

        // ECB dovish divergence widens transatlantic rate spread (+DXY, -global yields)
        XCTAssertLessThan(ecb.shockProfile.shocks.rateShockBps, 0.0)
        XCTAssertGreaterThan(ecb.shockProfile.shocks.dxyShockPercent, 0.0)

        // NVDA & TSMC are volatility-driven earnings shocks with flight-to-safety rate easing
        XCTAssertGreaterThan(nvda.shockProfile.shocks.vixShockPoints, tsm.shockProfile.shocks.vixShockPoints)
        XCTAssertLessThan(nvda.shockProfile.shocks.rateShockBps, 0.0)
        XCTAssertLessThan(tsm.shockProfile.shocks.rateShockBps, 0.0)
    }

    func testMacroEventShockProfilesSimulateCleanlyAndCodableRoundTrip() throws {
        let snapshot = SnapshotStore.baselineSnapshot()
        for event in MacroEventSchedule.allEvents {
            let sim = StressEngine.simulate(snapshot: snapshot, shocks: event.shockProfile.shocks)
            XCTAssertNotNil(sim.hardestHit)
            XCTAssertNotNil(sim.topBeneficiary)
            for impulse in sim.impulses {
                XCTAssertTrue(impulse.projectedPrice.isFinite)
                XCTAssertGreaterThan(impulse.projectedPrice, 0.0)
            }
        }

        let sample = try XCTUnwrap(MacroEventSchedule.allEvents.first)
        let data = try JSONEncoder().encode(sample.shockProfile)
        let decoded = try JSONDecoder().decode(CatalystShockProfile.self, from: data)
        XCTAssertEqual(decoded, sample.shockProfile)
    }

    func testMacroEventScheduleCategoryAndCombinedTierFiltering() {
        let reference = Date(timeIntervalSince1970: 1_796_000_000) // Early Dec 2026
        let all = MacroEventSchedule.upcomingEvents(from: reference, tierFilter: nil, categoryFilter: nil)

        var categorySum = 0
        for category in EventCategory.allCases {
            let filtered = MacroEventSchedule.upcomingEvents(from: reference, tierFilter: nil, categoryFilter: category)
            XCTAssertFalse(filtered.isEmpty, "Category \(category.rawValue) should have upcoming events")
            XCTAssertTrue(filtered.allSatisfy { $0.category == category })
            categorySum += filtered.count
        }
        XCTAssertEqual(categorySum, all.count)

        let tier1CentralBank = MacroEventSchedule.upcomingEvents(
            from: reference,
            tierFilter: .tier1,
            categoryFilter: .centralBank
        )
        XCTAssertFalse(tier1CentralBank.isEmpty)
        XCTAssertTrue(tier1CentralBank.allSatisfy { $0.tier == .tier1 && $0.category == .centralBank })

        let tier2Earnings = MacroEventSchedule.upcomingEvents(
            from: reference,
            tierFilter: .tier2,
            categoryFilter: .earnings
        )
        XCTAssertFalse(tier2Earnings.isEmpty)
        XCTAssertTrue(tier2Earnings.allSatisfy { $0.tier == .tier2 && $0.category == .earnings })
    }

    func testMacroEventSchedulePost2027FallbackPreservesCategoryAndTierFilters() {
        let future2029 = Date(timeIntervalSince1970: 1_861_920_000) // Jan 1, 2029 (past 2027)

        let fallbackAll = MacroEventSchedule.upcomingEvents(from: future2029, tierFilter: nil, categoryFilter: nil)
        XCTAssertEqual(fallbackAll.count, MacroEventSchedule.allEvents.count)

        let fallbackInflation = MacroEventSchedule.upcomingEvents(
            from: future2029,
            tierFilter: nil,
            categoryFilter: .inflation
        )
        XCTAssertFalse(fallbackInflation.isEmpty)
        XCTAssertTrue(fallbackInflation.allSatisfy { $0.category == .inflation })

        let fallbackTier1Earnings = MacroEventSchedule.upcomingEvents(
            from: future2029,
            tierFilter: .tier1,
            categoryFilter: .earnings
        )
        XCTAssertFalse(fallbackTier1Earnings.isEmpty)
        XCTAssertTrue(fallbackTier1Earnings.allSatisfy { $0.tier == .tier1 && $0.category == .earnings })

        // Tier 2 + Labor has 0 events in schedule; must stay empty cleanly without leaking other events
        let emptyCombo = MacroEventSchedule.upcomingEvents(
            from: future2029,
            tierFilter: .tier2,
            categoryFilter: .labor
        )
        XCTAssertTrue(emptyCombo.isEmpty)
    }

    // MARK: - Synthetic Fixture Helper

    private func makeQuadrantSnapshots() -> [(MacroRegime, MarketSnapshot)] {
        let expansion = makeSyntheticSnapshot(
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
        let reflation = makeSyntheticSnapshot(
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
        let stagflation = makeSyntheticSnapshot(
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
        let panicFlush = makeSyntheticSnapshot(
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
        return [
            (.expansion, expansion),
            (.reflation, reflation),
            (.stagflation, stagflation),
            (.panicFlush, panicFlush)
        ]
    }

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
