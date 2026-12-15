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
        let cpiEvent = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "cpi_nov_2026" })
        let fomcEvent = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "fomc_dec_2026" })

        let cpiEN = MacroFormatting.localizedDateTime(cpiEvent.date, isChinese: false)
        let cpiZH = MacroFormatting.localizedDateTime(cpiEvent.date, isChinese: true)
        XCTAssertEqual(cpiEN, "Dec 10 · 13:30 GMT")
        XCTAssertEqual(cpiZH, "12月10日 · 13:30 GMT")
        XCTAssertFalse(cpiEN.contains("01:30"))

        let fomcEN = MacroFormatting.localizedDateTime(fomcEvent.date, isChinese: false)
        let fomcZH = MacroFormatting.localizedDateTime(fomcEvent.date, isChinese: true)
        XCTAssertEqual(fomcEN, "Dec 9 · 19:00 GMT")
        XCTAssertEqual(fomcZH, "12月9日 · 19:00 GMT")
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
        // Verify Carbon Obsidian #09090B and Satin Champagne Gold #DFB66A sRGB calibration in Dark mode
        // AND Swiss Museum Ivory #F6F2EA + Burnished Bronze-Gold #9A7228 in Light mode
        let darkTraits = UITraitCollection(userInterfaceStyle: .dark)
        let lightTraits = UITraitCollection(userInterfaceStyle: .light)

        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0

        let darkBg = UIColor(ObsidianTheme.bgDeep).resolvedColor(with: darkTraits)
        XCTAssertTrue(darkBg.getRed(&r, green: &g, blue: &b, alpha: &a))
        XCTAssertEqual(r, CGFloat(0x09) / 255.0, accuracy: 0.01)
        XCTAssertEqual(g, CGFloat(0x09) / 255.0, accuracy: 0.01)
        XCTAssertEqual(b, CGFloat(0x0B) / 255.0, accuracy: 0.01)
        // Strictly never pure #000000 black
        XCTAssertGreaterThan(r + g + b, 0.05)

        let darkAccent = UIColor(ObsidianTheme.champagne).resolvedColor(with: darkTraits)
        XCTAssertTrue(darkAccent.getRed(&r, green: &g, blue: &b, alpha: &a))
        XCTAssertEqual(r, CGFloat(0xDF) / 255.0, accuracy: 0.01)
        XCTAssertEqual(g, CGFloat(0xB6) / 255.0, accuracy: 0.01)
        XCTAssertEqual(b, CGFloat(0x6A) / 255.0, accuracy: 0.01)

        let lightBg = UIColor(ObsidianTheme.bgDeep).resolvedColor(with: lightTraits)
        XCTAssertTrue(lightBg.getRed(&r, green: &g, blue: &b, alpha: &a))
        XCTAssertEqual(r, CGFloat(0xF6) / 255.0, accuracy: 0.01)
        XCTAssertEqual(g, CGFloat(0xF2) / 255.0, accuracy: 0.01)
        XCTAssertEqual(b, CGFloat(0xEA) / 255.0, accuracy: 0.01)

        let lightAccent = UIColor(ObsidianTheme.champagne).resolvedColor(with: lightTraits)
        XCTAssertTrue(lightAccent.getRed(&r, green: &g, blue: &b, alpha: &a))
        XCTAssertEqual(r, CGFloat(0x9A) / 255.0, accuracy: 0.01)
        XCTAssertEqual(g, CGFloat(0x72) / 255.0, accuracy: 0.01)
        XCTAssertEqual(b, CGFloat(0x28) / 255.0, accuracy: 0.01)

        // Verify backward-compatible alias equality & single calibrated primary accent
        XCTAssertEqual(ObsidianTheme.bgDeep, ObsidianTheme.carbonObsidian)
        XCTAssertEqual(ObsidianTheme.bg0, ObsidianTheme.carbonObsidian)
        XCTAssertEqual(ObsidianTheme.bgElevated, ObsidianTheme.milledGraphite)
        XCTAssertEqual(ObsidianTheme.cardSurface, ObsidianTheme.milledGraphite)
        XCTAssertEqual(ObsidianTheme.bgPanel, ObsidianTheme.anodizedSlate)
        XCTAssertEqual(ObsidianTheme.gold, ObsidianTheme.champagne)
        XCTAssertEqual(ObsidianTheme.amber, ObsidianTheme.champagne)

        // Verify refined translucent heatmap alpha stays strictly restrained (<= 0.28, never opaque neon)
        let darkHeat = UIColor(ObsidianTheme.heatmapTileFill(changePercent: 25.0)).resolvedColor(with: darkTraits)
        XCTAssertTrue(darkHeat.getRed(&r, green: &g, blue: &b, alpha: &a))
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
        let cpi = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "cpi_nov_2026" })
        let fomc = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "fomc_dec_2026" })
        let boj = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "boj_dec_2026" })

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

        XCTAssertEqual(report.liquidityFactors.count, 10)
        XCTAssertEqual(report.growthFactors.count, 10)
        XCTAssertEqual(report.stressFactors.count, 9)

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
        let usdjpyLiq = report.liquidityFactors.first { $0.asset == .usdjpy }
        XCTAssertEqual(usdjpyLiq?.observedTag, "¥161.2")
        let curveGro = report.growthFactors.first { $0.asset == .us3m }
        XCTAssertEqual(curveGro?.observedTag, "+85bp")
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
        XCTAssertEqual(MacroPulseChangelog.currentVersion, "1.05")
        XCTAssertGreaterThanOrEqual(MacroPulseChangelog.releases.count, 6)

        let latest = try XCTUnwrap(MacroPulseChangelog.releases.first)
        XCTAssertEqual(latest.version, "1.05")
        XCTAssertEqual(latest.releaseDate, "2026-12-15")
        XCTAssertEqual(latest.highlights.count, 5)

        let v104 = try XCTUnwrap(MacroPulseChangelog.releases.first { $0.version == "1.04" })
        XCTAssertEqual(v104.releaseDate, "2026-12-12")
        XCTAssertEqual(v104.highlights.count, 5)

        let v103 = try XCTUnwrap(MacroPulseChangelog.releases.first { $0.version == "1.03" })
        XCTAssertEqual(v103.releaseDate, "2026-12-12")
        XCTAssertEqual(v103.highlights.count, 5)

        let v102 = try XCTUnwrap(MacroPulseChangelog.releases.first { $0.version == "1.02" })
        XCTAssertEqual(v102.releaseDate, "2026-12-11")
        XCTAssertEqual(v102.highlights.count, 5)

        let previous = try XCTUnwrap(MacroPulseChangelog.releases.first { $0.version == "1.01" })
        XCTAssertEqual(previous.releaseDate, "2026-12-11")
        XCTAssertEqual(previous.highlights.count, 4)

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
        let fomcDotPlot = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "fomc_dec_2026" })
        let fomcPlain = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "fomc_jan_2027" })
        let cpi = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "cpi_nov_2026" })
        let nfp = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "nfp_dec_2026" })
        let boj = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "boj_dec_2026" })
        let ecb = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "ecb_dec_2026" })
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

    // MARK: - v1.02 9-Round RPI Tests (16 Benchmarks, Curve/Credit/Copper/Carry, Dual Theme, Crises, Playbooks)

    func testSixteenBenchmarkEnumCompletenessAndUniqueIdentifiers() {
        let all = MacroAssetID.allCases
        XCTAssertEqual(all.count, 24)
        XCTAssertEqual(Set(all.map(\.rawValue)).count, 24)
        XCTAssertEqual(Set(all.map(\.shortTicker)).count, 24)

        let expectedNew: [MacroAssetID] = [.us3m, .hyg, .copper, .usdjpy, .eth, .tlt]
        for asset in expectedNew {
            XCTAssertTrue(all.contains(asset))
            XCTAssertFalse(asset.englishName.isEmpty)
            XCTAssertFalse(asset.chineseName.isEmpty)
            XCTAssertNotEqual(asset.englishName, asset.chineseName)
            XCTAssertFalse(asset.driverSummaryEN.isEmpty)
            XCTAssertFalse(asset.driverSummaryZH.isEmpty)
        }

        XCTAssertEqual(MacroAssetID.us3m.rawValue, "^IRX")
        XCTAssertEqual(MacroAssetID.hyg.rawValue, "HYG")
        XCTAssertEqual(MacroAssetID.copper.rawValue, "HG=F")
        XCTAssertEqual(MacroAssetID.usdjpy.rawValue, "JPY=X")
        XCTAssertEqual(MacroAssetID.eth.rawValue, "ETH-USD")
        XCTAssertEqual(MacroAssetID.tlt.rawValue, "TLT")

        // coreEight must remain strictly preserved for 8x8 correlation matrix & Morning Brief
        XCTAssertEqual(MacroAssetID.coreEight, [.us10y, .dxy, .vix, .gold, .wti, .ndx, .sox, .btc])
    }

    func testSixteenBenchmarkFallback30DClosesAlignWithFallbackPrices() throws {
        for asset in MacroAssetID.allCases {
            let closes = asset.fallback30DCloses
            XCTAssertGreaterThanOrEqual(closes.count, 22, "\(asset.shortTicker) should provide 22 sessions")
            XCTAssertTrue(closes.allSatisfy { $0.isFinite && $0 > 0.0 })

            let lastClose = try XCTUnwrap(closes.last)
            XCTAssertEqual(lastClose, asset.fallbackPrice, accuracy: 1e-4, "\(asset.shortTicker) tail must equal fallbackPrice")
            let penultimate = closes[closes.count - 2]
            XCTAssertEqual(penultimate, asset.fallbackPreviousClose, accuracy: 1e-4, "\(asset.shortTicker) penultimate must match fallbackPreviousClose")
        }
    }

    func testSixteenBenchmarkCategoriesUnitsAndTighteningFlags() {
        XCTAssertEqual(MacroAssetID.us3m.category, .rates)
        XCTAssertEqual(MacroAssetID.hyg.category, .credit)
        XCTAssertEqual(MacroAssetID.tlt.category, .rates)
        XCTAssertEqual(MacroAssetID.copper.category, .commodities)
        XCTAssertEqual(MacroAssetID.usdjpy.category, .fx)
        XCTAssertEqual(MacroAssetID.eth.category, .crypto)

        XCTAssertEqual(MacroAssetID.us3m.unit, .percent)
        XCTAssertEqual(MacroAssetID.hyg.unit, .usd)
        XCTAssertEqual(MacroAssetID.copper.unit, .usd)
        XCTAssertEqual(MacroAssetID.usdjpy.unit, .jpy)
        XCTAssertEqual(MacroAssetID.eth.unit, .usd)
        XCTAssertEqual(MacroAssetID.tlt.unit, .usd)

        XCTAssertTrue(MacroAssetID.us3m.isTighteningIndicator)
        XCTAssertTrue(MacroAssetID.usdjpy.isTighteningIndicator)
        XCTAssertFalse(MacroAssetID.hyg.isTighteningIndicator)
        XCTAssertFalse(MacroAssetID.copper.isTighteningIndicator)
        XCTAssertFalse(MacroAssetID.eth.isTighteningIndicator)
        XCTAssertFalse(MacroAssetID.tlt.isTighteningIndicator)
    }

    func testSixteenBenchmarkFormattingPrecisionForNewAssets() {
        XCTAssertEqual(MacroFormatting.price(4.23, asset: .us3m), "4.23%")
        XCTAssertEqual(MacroFormatting.price(76.03, asset: .hyg), "$76.03")
        XCTAssertEqual(MacroFormatting.price(5.45, asset: .copper), "$5.45")
        XCTAssertEqual(MacroFormatting.price(161.21, asset: .usdjpy, compact: false), "¥161.21")
        XCTAssertEqual(MacroFormatting.price(161.21, asset: .usdjpy, compact: true), "¥161.2")
        XCTAssertEqual(MacroFormatting.price(1414.59, asset: .eth, compact: false), "$1,414.59")
        XCTAssertEqual(MacroFormatting.price(1414.59, asset: .eth, compact: true), "$1,415")
        XCTAssertEqual(MacroFormatting.price(81.94, asset: .tlt), "$81.94")

        let us3mQuote = SnapshotStore.baselineQuote(for: .us3m)
        XCTAssertTrue(MacroFormatting.primaryDelta(for: us3mQuote).contains("bps"))
        let tltQuote = SnapshotStore.baselineQuote(for: .tlt)
        XCTAssertTrue(MacroFormatting.primaryDelta(for: tltQuote).contains("%"))
    }

    func testMacroAssetRegimePlaybookCoversAllSixtyFourPairsBilingually() {
        var totalPairs = 0
        for asset in MacroAssetID.allCases {
            var enSet = Set<String>()
            var zhSet = Set<String>()
            for regime in MacroRegime.allCases {
                let en = asset.regimePlaybook(for: regime, isChinese: false)
                let zh = asset.regimePlaybook(for: regime, isChinese: true)
                XCTAssertFalse(en.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                XCTAssertFalse(zh.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                XCTAssertNotEqual(en, zh)
                enSet.insert(en)
                zhSet.insert(zh)
                totalPairs += 1
            }
            XCTAssertEqual(enSet.count, 4, "\(asset.shortTicker) EN playbooks should be distinct per quadrant")
            XCTAssertEqual(zhSet.count, 4, "\(asset.shortTicker) ZH playbooks should be distinct per quadrant")
        }
        XCTAssertEqual(totalPairs, 96)
    }

    func testMacroAssetCorrelatedPeersValidAndSelfExcluding() {
        for asset in MacroAssetID.allCases {
            let peers = asset.correlatedPeers
            XCTAssertEqual(peers.count, 3)
            XCTAssertEqual(Set(peers).count, 3)
            XCTAssertFalse(peers.contains(asset))
        }
    }

    func testYahooURLPercentEncodingForSixNewBenchmarks() {
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "^IRX")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/%5EIRX?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "HYG")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/HYG?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "HG=F")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/HG%3DF?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "JPY=X")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/JPY%3DX?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "ETH-USD")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/ETH-USD?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "TLT")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/TLT?range=1mo&interval=1d"
        )
    }

    func testCoinbaseAndKrakenETHFallbackURLsAndParsing() throws {
        XCTAssertEqual(
            MacroDataService.coinbaseSpotURL(for: .btc)?.absoluteString,
            "https://api.coinbase.com/v2/prices/BTC-USD/spot"
        )
        XCTAssertEqual(
            MacroDataService.coinbaseSpotURL(for: .eth)?.absoluteString,
            "https://api.coinbase.com/v2/prices/ETH-USD/spot"
        )
        XCTAssertNil(MacroDataService.coinbaseSpotURL(for: .us10y))

        XCTAssertEqual(
            MacroDataService.krakenTickerURL(for: .btc)?.absoluteString,
            "https://api.kraken.com/0/public/Ticker?pair=XBTUSD"
        )
        XCTAssertEqual(
            MacroDataService.krakenTickerURL(for: .eth)?.absoluteString,
            "https://api.kraken.com/0/public/Ticker?pair=XETHZUSD"
        )
        XCTAssertNil(MacroDataService.krakenTickerURL(for: .hyg))

        let baselineETH = SnapshotStore.baselineQuote(for: .eth)
        let cbETH = Data("{\"data\":{\"base\":\"ETH\",\"currency\":\"USD\",\"amount\":\"1520.40\"}}".utf8)
        let parsedCB = try MacroDataService.parseCoinbaseSpot(data: cbETH, fallback: baselineETH)
        XCTAssertEqual(parsedCB.asset, .eth)
        XCTAssertEqual(parsedCB.price, 1520.40, accuracy: 1e-6)
        XCTAssertEqual(parsedCB.source, .coinbase)

        let krETH = Data("{\"error\":[],\"result\":{\"XETHZUSD\":{\"c\":[\"1518.75\",\"0.5\"],\"o\":\"1480.00\"}}}".utf8)
        let parsedKR = try MacroDataService.parseKrakenTicker(data: krETH, fallback: baselineETH)
        XCTAssertEqual(parsedKR.asset, .eth)
        XCTAssertEqual(parsedKR.price, 1518.75, accuracy: 1e-6)
        XCTAssertEqual(parsedKR.previousClose, 1480.00, accuracy: 1e-6)
        XCTAssertEqual(parsedKR.source, .kraken)
    }

    func testSynthesizedFallbackHistoryCoversAllSixNewBenchmarksAndTimeframes() {
        let now = Date(timeIntervalSince1970: 1_796_909_400)
        let newAssets: [MacroAssetID] = [.us3m, .hyg, .copper, .usdjpy, .eth, .tlt]
        for asset in newAssets {
            let quote = SnapshotStore.baselineQuote(for: asset, now: now)
            for tf in ChartTimeframe.allCases {
                let series = MacroDataService.synthesizedFallbackHistory(for: asset, timeframe: tf, anchorQuote: quote, now: now)
                XCTAssertGreaterThanOrEqual(series.count, 20)
                XCTAssertEqual(series.last?.close ?? 0.0, quote.price, accuracy: 1e-6)
                for idx in 1..<series.count {
                    XCTAssertGreaterThan(series[idx].timestamp, series[idx - 1].timestamp)
                    XCTAssertGreaterThan(series[idx].close, 0.0)
                    XCTAssertTrue(series[idx].close.isFinite)
                }
            }
        }
    }

    func testSnapshotStoreBaselineContainsAllSixteenBenchmarks() {
        let baseline = SnapshotStore.baselineSnapshot()
        XCTAssertEqual(baseline.quotes.count, 24)
        XCTAssertEqual(baseline.totalCount, 24)
        XCTAssertEqual(baseline.freshness, .baseline)
        for asset in MacroAssetID.allCases {
            let quote = baseline.quote(for: asset)
            XCTAssertNotNil(quote)
            XCTAssertEqual(quote?.price ?? 0.0, asset.fallbackPrice, accuracy: 1e-6)
        }
    }

    func testAppThemeModeCasesLabelsAndCodableRoundTrip() throws {
        XCTAssertEqual(AppThemeMode.allCases, [.system, .dark, .light])
        XCTAssertEqual(AppThemeMode.system.label(isChinese: false), "System")
        XCTAssertEqual(AppThemeMode.system.label(isChinese: true), "跟随系统")
        XCTAssertEqual(AppThemeMode.dark.label(isChinese: false), "Dark")
        XCTAssertEqual(AppThemeMode.dark.label(isChinese: true), "深邃黑曜")
        XCTAssertEqual(AppThemeMode.light.label(isChinese: false), "Light")
        XCTAssertEqual(AppThemeMode.light.label(isChinese: true), "博物馆浅纸")

        for mode in AppThemeMode.allCases {
            XCTAssertEqual(mode.id, mode.rawValue)
            let data = try JSONEncoder().encode(mode)
            let decoded = try JSONDecoder().decode(AppThemeMode.self, from: data)
            XCTAssertEqual(decoded, mode)
        }
    }

    func testSnapshotStoreThemeModePersistenceRoundTrip() throws {
        let suiteName = "com.kzg.macropulse.tests.theme.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertNil(SnapshotStore.loadThemeModeRaw(defaults: defaults))

        for mode in AppThemeMode.allCases {
            SnapshotStore.saveThemeModeRaw(mode.rawValue, defaults: defaults)
            XCTAssertEqual(SnapshotStore.loadThemeModeRaw(defaults: defaults), mode.rawValue)
        }
    }

    func testSnapshotStoreKzgSignaturePersistenceDefaultsTrueAndToggles() throws {
        let suiteName = "com.kzg.macropulse.tests.kzgsig.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        // Defaults to true when unset
        XCTAssertTrue(SnapshotStore.loadKzgSignatureEnabled(defaults: defaults))

        SnapshotStore.saveKzgSignatureEnabled(false, defaults: defaults)
        XCTAssertFalse(SnapshotStore.loadKzgSignatureEnabled(defaults: defaults))

        SnapshotStore.saveKzgSignatureEnabled(true, defaults: defaults)
        XCTAssertTrue(SnapshotStore.loadKzgSignatureEnabled(defaults: defaults))
    }

    func testRegimeEngineBreadthMetricsFourGaugesAndLinkedAssets() throws {
        let baseline = SnapshotStore.baselineSnapshot()
        let assessment = RegimeEngine.evaluate(snapshot: baseline)

        XCTAssertEqual(assessment.breadthMetrics.count, 8)
        XCTAssertEqual(assessment.breadthMetrics.map(\.linkedAsset), [.us3m, .hyg, .copper, .usdjpy, .silver, .rut, .lqd, .tip])
        XCTAssertEqual(Set(assessment.breadthMetrics.map(\.id)).count, 8)

        for metric in assessment.breadthMetrics {
            XCTAssertFalse(metric.code.isEmpty)
            XCTAssertFalse(metric.valueText.isEmpty)
            XCTAssertFalse(metric.title(isChinese: false).isEmpty)
            XCTAssertFalse(metric.title(isChinese: true).isEmpty)
            XCTAssertNotEqual(metric.title(isChinese: false), metric.title(isChinese: true))
            XCTAssertFalse(metric.status(isChinese: false).isEmpty)
            XCTAssertFalse(metric.status(isChinese: true).isEmpty)
            XCTAssertNotEqual(metric.status(isChinese: false), metric.status(isChinese: true))
        }

        let curve = try XCTUnwrap(assessment.breadthMetrics.first { $0.linkedAsset == .us3m })
        XCTAssertEqual(curve.valueText, "+85 bps")
        XCTAssertEqual(curve.status(isChinese: false), "Steep")

        let hyg = try XCTUnwrap(assessment.breadthMetrics.first { $0.linkedAsset == .hyg })
        XCTAssertTrue(hyg.isElevatedStress)
        XCTAssertEqual(hyg.status(isChinese: false), "Widening")

        let cuAu = try XCTUnwrap(assessment.breadthMetrics.first { $0.linkedAsset == .copper })
        XCTAssertEqual(cuAu.valueText, "1.49")

        let jpy = try XCTUnwrap(assessment.breadthMetrics.first { $0.linkedAsset == .usdjpy })
        XCTAssertEqual(jpy.valueText, "¥161.2")
        XCTAssertTrue(jpy.isElevatedStress)
    }

    func testRegimeEngineYieldCurveInversionBreadthAndDivergence() throws {
        let invertedSnap = makeNeutralSixteenSnapshot(overrides: [
            .us10y: (3.80, -0.04, -3.0),
            .us3m: (4.60, 0.01, 1.0)
        ])
        let steepSnap = makeNeutralSixteenSnapshot(overrides: [
            .us10y: (3.80, -0.04, -3.0),
            .us3m: (3.00, -0.02, -2.0)
        ])

        let inverted = RegimeEngine.evaluate(snapshot: invertedSnap)
        let steep = RegimeEngine.evaluate(snapshot: steepSnap)

        XCTAssertLessThan(inverted.growthScore, steep.growthScore)
        let curveGauge = try XCTUnwrap(inverted.breadthMetrics.first { $0.linkedAsset == .us3m })
        XCTAssertEqual(curveGauge.valueText, "-80 bps")
        XCTAssertEqual(curveGauge.status(isChinese: false), "Inverted")
        XCTAssertEqual(curveGauge.status(isChinese: true), "曲线倒挂")
        XCTAssertTrue(curveGauge.isElevatedStress)
        XCTAssertFalse(curveGauge.isConstructive)
        XCTAssertTrue(inverted.divergences.contains { $0.id == "curve_10y_3m_inverted" })
    }

    func testRegimeEngineHighYieldCreditLiquidityAndStressSensitivity() throws {
        let creditStrong = makeNeutralSixteenSnapshot(overrides: [
            .hyg: (81.5, 0.40, 4.0),
            .spx: (7600.0, 20.0, 2.0)
        ])
        let creditWeak = makeNeutralSixteenSnapshot(overrides: [
            .hyg: (73.5, -0.90, -5.0),
            .spx: (7600.0, 20.0, 2.0)
        ])

        let strongEval = RegimeEngine.evaluate(snapshot: creditStrong)
        let weakEval = RegimeEngine.evaluate(snapshot: creditWeak)

        XCTAssertGreaterThan(strongEval.liquidityScore, weakEval.liquidityScore)
        XCTAssertGreaterThan(weakEval.stressScore, strongEval.stressScore)
        XCTAssertTrue(weakEval.divergences.contains { $0.id == "credit_equity_fracture" })

        let hygGauge = try XCTUnwrap(weakEval.breadthMetrics.first { $0.linkedAsset == .hyg })
        XCTAssertEqual(hygGauge.status(isChinese: false), "Widening")
        XCTAssertTrue(hygGauge.isElevatedStress)
    }

    func testRegimeEngineCopperGrowthTermAndCopperGoldDivergence() throws {
        let copperStrong = makeNeutralSixteenSnapshot(overrides: [
            .copper: (6.40, 0.14, 9.0),
            .gold: (3700.0, 5.0, 1.0)
        ])
        let copperWeak = makeNeutralSixteenSnapshot(overrides: [
            .copper: (5.10, -0.16, -9.0),
            .gold: (3700.0, 5.0, 1.0)
        ])

        let strongEval = RegimeEngine.evaluate(snapshot: copperStrong)
        let weakEval = RegimeEngine.evaluate(snapshot: copperWeak)

        XCTAssertGreaterThan(strongEval.growthScore, weakEval.growthScore)
        XCTAssertTrue(strongEval.divergences.contains { $0.id == "copper_leading_gold_reflation" })
        XCTAssertTrue(weakEval.divergences.contains { $0.id == "copper_lagging_gold_industrial" })

        let strongGauge = try XCTUnwrap(strongEval.breadthMetrics.first { $0.linkedAsset == .copper })
        XCTAssertEqual(strongGauge.status(isChinese: false), "Cyclical Lift")
        XCTAssertTrue(strongGauge.isConstructive)
    }

    func testRegimeEngineUsdJpyCarryUnwindLiquidityAndStressImpact() throws {
        let orderlyCarry = makeNeutralSixteenSnapshot(overrides: [
            .usdjpy: (148.0, 0.2, 0.5),
            .vix: (15.0, 0.0, 0.0)
        ])
        let carryUnwind = makeNeutralSixteenSnapshot(overrides: [
            .usdjpy: (146.0, -3.5, -7.0),
            .vix: (22.0, 2.5, 25.0)
        ])

        let orderlyEval = RegimeEngine.evaluate(snapshot: orderlyCarry)
        let unwindEval = RegimeEngine.evaluate(snapshot: carryUnwind)

        XCTAssertLessThan(unwindEval.liquidityScore, orderlyEval.liquidityScore)
        XCTAssertGreaterThan(unwindEval.stressScore, orderlyEval.stressScore)
        XCTAssertTrue(unwindEval.divergences.contains { $0.id == "yen_carry_unwind_stress" })

        let jpyGauge = try XCTUnwrap(unwindEval.breadthMetrics.first { $0.linkedAsset == .usdjpy })
        XCTAssertEqual(jpyGauge.status(isChinese: false), "Carry Unwind")
        XCTAssertEqual(jpyGauge.status(isChinese: true), "套息平仓")
        XCTAssertTrue(jpyGauge.isElevatedStress)
    }

    func testRegimeEngineEthLiquidityAndTltDurationStressSensitivity() {
        let ethHigh = makeNeutralSixteenSnapshot(overrides: [.eth: (2500.0, 90.0, 25.0)])
        let ethLow = makeNeutralSixteenSnapshot(overrides: [.eth: (1300.0, -90.0, -25.0)])
        XCTAssertGreaterThan(
            RegimeEngine.evaluate(snapshot: ethHigh).liquidityScore,
            RegimeEngine.evaluate(snapshot: ethLow).liquidityScore
        )

        let tltCalm = makeNeutralSixteenSnapshot(overrides: [.tlt: (90.0, 0.5, 4.0)])
        let tltSelloff = makeNeutralSixteenSnapshot(overrides: [.tlt: (78.0, -1.8, -7.5)])
        XCTAssertGreaterThan(
            RegimeEngine.evaluate(snapshot: tltSelloff).stressScore,
            RegimeEngine.evaluate(snapshot: tltCalm).stressScore
        )
    }

    func testRegimeEngineKzgLensBilingualDataGroundedAcrossAllQuadrants() {
        var seenEN = Set<String>()
        var seenZH = Set<String>()
        for (_, snap) in makeQuadrantSnapshots() {
            let assessment = RegimeEngine.evaluate(snapshot: snap)
            let en = assessment.kzgLens(isChinese: false)
            let zh = assessment.kzgLens(isChinese: true)

            XCTAssertFalse(en.isEmpty)
            XCTAssertFalse(zh.isEmpty)
            XCTAssertNotEqual(en, zh)
            XCTAssertTrue(en.contains("bps"))
            XCTAssertTrue(en.contains("VIX"))
            XCTAssertTrue(zh.contains("bps"))
            XCTAssertTrue(zh.contains("VIX"))
            seenEN.insert(en)
            seenZH.insert(zh)
        }
        XCTAssertEqual(seenEN.count, 4)
        XCTAssertEqual(seenZH.count, 4)
    }

    func testRegimeAssessmentBackwardsCompatibleDecodingWithoutV102Fields() throws {
        let legacyJSON = """
        {
          "regime": "expansion",
          "liquidityScore": 68.0,
          "growthScore": 35.0,
          "stressScore": 18.0,
          "coordinate": { "x": 0.35, "y": 0.36 },
          "confidence": 75.0,
          "divergences": [],
          "evaluatedAt": 1796909400
        }
        """
        let decoded = try JSONDecoder().decode(RegimeAssessment.self, from: Data(legacyJSON.utf8))
        XCTAssertEqual(decoded.regime, .expansion)
        XCTAssertTrue(decoded.trajectory.isEmpty)
        XCTAssertTrue(decoded.breadthMetrics.isEmpty)
        XCTAssertEqual(decoded.kzgLens(isChinese: false), "")
        XCTAssertEqual(decoded.kzgLens(isChinese: true), "")
    }

    func testRegimeAssessmentV102CodableRoundTripPreservesBreadthAndKzgLens() throws {
        let now = Date(timeIntervalSince1970: 1_796_909_400)
        let original = RegimeEngine.evaluate(snapshot: SnapshotStore.baselineSnapshot(now: now), now: now)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(original)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(RegimeAssessment.self, from: data)
        XCTAssertEqual(decoded, original)
        XCTAssertEqual(decoded.breadthMetrics.count, 8)
        XCTAssertFalse(decoded.kzgLensEN.isEmpty)
        XCTAssertFalse(decoded.kzgLensZH.isEmpty)
    }

    func testRegimeAttributionNewSixBenchmarkFactorsExactSumWithCustomOverrides() {
        let customSnap = makeNeutralSixteenSnapshot(overrides: [
            .us10y: (4.65, 0.06, 3.2),
            .us3m: (4.15, 0.02, 0.8),
            .hyg: (75.2, -0.55, -3.4),
            .copper: (5.85, 0.09, 4.8),
            .usdjpy: (158.8, 0.9, 3.6),
            .eth: (1920.0, -45.0, -12.5),
            .tlt: (82.4, -0.70, -4.1)
        ])
        let assessment = RegimeEngine.evaluate(snapshot: customSnap)
        let report = RegimeAttributionEngine.analyze(snapshot: customSnap, assessment: assessment)

        let rawLiq = report.liquidityBaseline + report.liquidityFactors.reduce(0.0) { $0 + $1.pointsDelta }
        let rawGro = report.growthFactors.reduce(0.0) { $0 + $1.pointsDelta }
        let rawStr = report.stressFactors.reduce(0.0) { $0 + $1.pointsDelta }

        XCTAssertEqual(min(max(rawLiq, 0.0), 100.0), assessment.liquidityScore, accuracy: 1e-9)
        XCTAssertEqual(min(max(rawGro, -100.0), 100.0), assessment.growthScore, accuracy: 1e-9)
        XCTAssertEqual(min(max(rawStr, 0.0), 100.0), assessment.stressScore, accuracy: 1e-9)
    }

    func testRegimeAttributionFactorAssetMappingCoversAllNewBenchmarks() {
        let baseline = SnapshotStore.baselineSnapshot()
        let assessment = RegimeEngine.evaluate(snapshot: baseline)
        let report = RegimeAttributionEngine.analyze(snapshot: baseline, assessment: assessment)

        let liqAssets = Set(report.liquidityFactors.map(\.asset))
        XCTAssertTrue(liqAssets.contains(.hyg))
        XCTAssertTrue(liqAssets.contains(.usdjpy))
        XCTAssertTrue(liqAssets.contains(.eth))

        let groAssets = Set(report.growthFactors.map(\.asset))
        XCTAssertTrue(groAssets.contains(.copper))
        XCTAssertTrue(groAssets.contains(.us3m))

        let strAssets = Set(report.stressFactors.map(\.asset))
        XCTAssertTrue(strAssets.contains(.hyg))
        XCTAssertTrue(strAssets.contains(.usdjpy))
        XCTAssertTrue(strAssets.contains(.tlt))
    }

    func testStressEngineSimulatesAllSixteenBenchmarksWithRealisticDirectionality() throws {
        let snapshot = SnapshotStore.baselineSnapshot()
        let hawkish = ShockParameters(rateShockBps: 100, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 0)
        let sim = StressEngine.simulate(snapshot: snapshot, shocks: hawkish)
        XCTAssertEqual(sim.impulses.count, 24)

        let byAsset = Dictionary(uniqueKeysWithValues: sim.impulses.map { ($0.asset, $0) })
        let us3m = try XCTUnwrap(byAsset[.us3m])
        let tlt = try XCTUnwrap(byAsset[.tlt])
        let hyg = try XCTUnwrap(byAsset[.hyg])
        let usdjpy = try XCTUnwrap(byAsset[.usdjpy])
        let eth = try XCTUnwrap(byAsset[.eth])
        let copper = try XCTUnwrap(byAsset[.copper])

        XCTAssertGreaterThan(us3m.projectedAbsoluteChange, 0.50)
        XCTAssertNotNil(us3m.projectedYieldBpsChange)
        XCTAssertNil(tlt.projectedYieldBpsChange)
        XCTAssertNil(hyg.projectedYieldBpsChange)
        XCTAssertLessThan(tlt.projectedReturnPercent, -12.0) // 20Y+ duration drops sharply on +100bp
        XCTAssertLessThan(hyg.projectedReturnPercent, -2.5)
        XCTAssertGreaterThan(usdjpy.projectedReturnPercent, 2.5) // Higher US yields lift USD/JPY
        XCTAssertLessThan(eth.projectedReturnPercent, -10.0)
        XCTAssertLessThan(copper.projectedReturnPercent, -1.5)
    }

    func testStressEngineHistoricalCrisesMetadataAndExactShockParameters() throws {
        let crises = StressEngine.historicalCrises
        XCTAssertEqual(crises.count, 3)
        XCTAssertEqual(crises.map(\.id), ["crisis_2020_covid", "crisis_2022_rates", "crisis_2024_yen_carry"])

        for crisis in crises {
            XCTAssertFalse(crisis.shocks.isNeutral)
            XCTAssertFalse(crisis.title(isChinese: false).isEmpty)
            XCTAssertFalse(crisis.title(isChinese: true).isEmpty)
            XCTAssertNotEqual(crisis.title(isChinese: false), crisis.title(isChinese: true))
            XCTAssertFalse(crisis.subtitle(isChinese: false).isEmpty)
            XCTAssertFalse(crisis.subtitle(isChinese: true).isEmpty)
            XCTAssertFalse(crisis.tag(isChinese: false).isEmpty)
            XCTAssertFalse(crisis.tag(isChinese: true).isEmpty)
        }

        let covid = try XCTUnwrap(crises.first { $0.id == "crisis_2020_covid" })
        XCTAssertEqual(covid.shocks.rateShockBps, -90.0, accuracy: 1e-6)
        XCTAssertEqual(covid.shocks.oilShockPercent, -38.0, accuracy: 1e-6)
        XCTAssertEqual(covid.shocks.vixShockPoints, 32.0, accuracy: 1e-6)
        XCTAssertEqual(covid.shocks.dxyShockPercent, 5.0, accuracy: 1e-6)

        let rates2022 = try XCTUnwrap(crises.first { $0.id == "crisis_2022_rates" })
        XCTAssertEqual(rates2022.shocks.rateShockBps, 135.0, accuracy: 1e-6)
        XCTAssertEqual(rates2022.shocks.oilShockPercent, 35.0, accuracy: 1e-6)
        XCTAssertEqual(rates2022.shocks.vixShockPoints, 12.0, accuracy: 1e-6)
        XCTAssertEqual(rates2022.shocks.dxyShockPercent, 8.0, accuracy: 1e-6)

        let yen2024 = try XCTUnwrap(crises.first { $0.id == "crisis_2024_yen_carry" })
        XCTAssertEqual(yen2024.shocks.rateShockBps, -25.0, accuracy: 1e-6)
        XCTAssertEqual(yen2024.shocks.oilShockPercent, -8.0, accuracy: 1e-6)
        XCTAssertEqual(yen2024.shocks.vixShockPoints, 22.0, accuracy: 1e-6)
        XCTAssertEqual(yen2024.shocks.dxyShockPercent, -4.5, accuracy: 1e-6)
    }

    func testStressEngineHistoricalCrisesSimulateDistinctRegimeImpacts() throws {
        let snapshot = SnapshotStore.baselineSnapshot()
        for crisis in StressEngine.historicalCrises {
            let sim = StressEngine.simulate(snapshot: snapshot, shocks: crisis.shocks)
            XCTAssertEqual(sim.impulses.count, 24)
            XCTAssertNotNil(sim.hardestHit)
            XCTAssertNotNil(sim.topBeneficiary)
            for impulse in sim.impulses {
                XCTAssertTrue(impulse.projectedPrice.isFinite)
                XCTAssertGreaterThan(impulse.projectedPrice, 0.0)
            }
        }

        let covidSim = StressEngine.simulate(snapshot: snapshot, shocks: StressEngine.historicalCrises[0].shocks)
        let covidMap = Dictionary(uniqueKeysWithValues: covidSim.impulses.map { ($0.asset, $0) })
        XCTAssertGreaterThan(try XCTUnwrap(covidMap[.tlt]).projectedReturnPercent, 10.0) // 2020 flight-to-safety bond rally

        let ratesSim = StressEngine.simulate(snapshot: snapshot, shocks: StressEngine.historicalCrises[1].shocks)
        let ratesMap = Dictionary(uniqueKeysWithValues: ratesSim.impulses.map { ($0.asset, $0) })
        XCTAssertLessThan(try XCTUnwrap(ratesMap[.tlt]).projectedReturnPercent, -15.0) // 2022 bond bear market

        let yenSim = StressEngine.simulate(snapshot: snapshot, shocks: StressEngine.historicalCrises[2].shocks)
        let yenMap = Dictionary(uniqueKeysWithValues: yenSim.impulses.map { ($0.asset, $0) })
        XCTAssertLessThan(try XCTUnwrap(yenMap[.usdjpy]).projectedReturnPercent, -8.0) // 2024 violent USD/JPY drop
    }

    func testStressEngineDriverShockForAllSixteenAssetsNonNeutralAndValid() {
        let snapshot = SnapshotStore.baselineSnapshot()
        for asset in MacroAssetID.allCases {
            let shock = StressEngine.driverShock(for: asset)
            XCTAssertFalse(shock.isNeutral, "\(asset.shortTicker) driverShock must be non-neutral")
            XCTAssertTrue((-150.0...150.0).contains(shock.rateShockBps))
            XCTAssertTrue((-40.0...60.0).contains(shock.oilShockPercent))
            XCTAssertTrue((-10.0...35.0).contains(shock.vixShockPoints))
            XCTAssertTrue((-10.0...10.0).contains(shock.dxyShockPercent))

            let sim = StressEngine.simulate(snapshot: snapshot, shocks: shock)
            XCTAssertEqual(sim.impulses.count, 24)
            XCTAssertTrue(sim.impulses.allSatisfy { $0.projectedPrice.isFinite && $0.projectedPrice > 0.0 })
        }
    }

    func testStressEngineDriverShockTailoredDirectionalityForKeyBenchmarks() {
        let tltShock = StressEngine.driverShock(for: .tlt)
        XCTAssertGreaterThanOrEqual(tltShock.rateShockBps, 75.0)

        let jpyShock = StressEngine.driverShock(for: .usdjpy)
        XCTAssertLessThan(jpyShock.dxyShockPercent, 0.0)
        XCTAssertGreaterThanOrEqual(jpyShock.vixShockPoints, 15.0)

        let wtiShock = StressEngine.driverShock(for: .wti)
        XCTAssertGreaterThanOrEqual(wtiShock.oilShockPercent, 30.0)

        let goldShock = StressEngine.driverShock(for: .gold)
        XCTAssertLessThan(goldShock.rateShockBps, 0.0)
        XCTAssertLessThan(goldShock.dxyShockPercent, 0.0)
    }

    func testMacroPulseChangelogV102HighlightsAndReleaseHistory() throws {
        XCTAssertEqual(MacroPulseChangelog.currentVersion, "1.05")
        let v102 = try XCTUnwrap(MacroPulseChangelog.releases.first { $0.id == "release_1_02" })
        XCTAssertEqual(v102.id, "release_1_02")
        XCTAssertEqual(v102.version, "1.02")
        XCTAssertEqual(v102.highlights.count, 5)
        XCTAssertTrue(v102.summaryEN.contains("16"))
        XCTAssertTrue(v102.summaryZH.contains("16"))
        XCTAssertEqual(MacroPulseChangelog.releases.map(\.version), ["1.05", "1.04", "1.03", "1.02", "1.01", "1.00"])
    }

    @MainActor
    func testViewModelThemeModeCyclingAndPreferredColorScheme() {
        let priorTheme = SnapshotStore.loadThemeModeRaw()
        defer {
            if let priorTheme {
                SnapshotStore.saveThemeModeRaw(priorTheme)
            } else {
                UserDefaults.standard.removeObject(forKey: "com.kzg.macropulse.themeMode.v1")
            }
        }

        XCTAssertEqual(
            MacroPulseViewModel.resolveInitialThemeMode(arguments: ["-UITestMode", "-UITestLight"], storedRaw: "dark"),
            .light
        )
        XCTAssertEqual(
            MacroPulseViewModel.resolveInitialThemeMode(arguments: ["-UITestMode", "-UITestDark"], storedRaw: "light"),
            .dark
        )
        XCTAssertEqual(
            MacroPulseViewModel.resolveInitialThemeMode(arguments: [], storedRaw: "system"),
            .system
        )
        XCTAssertEqual(
            MacroPulseViewModel.resolveInitialThemeMode(arguments: [], storedRaw: nil),
            .dark
        )

        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.themeMode = .dark
        XCTAssertEqual(vm.preferredColorScheme, .dark)

        vm.cycleThemeMode()
        XCTAssertEqual(vm.themeMode, .light)
        XCTAssertEqual(vm.preferredColorScheme, .light)

        vm.cycleThemeMode()
        XCTAssertEqual(vm.themeMode, .system)
        XCTAssertNil(vm.preferredColorScheme)

        vm.cycleThemeMode()
        XCTAssertEqual(vm.themeMode, .dark)
        XCTAssertEqual(vm.preferredColorScheme, .dark)
    }

    @MainActor
    func testViewModelRadarCategoryFilterAndOrderedAssets() {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.radarCategoryFilter = nil
        XCTAssertEqual(vm.filteredOrderedAssets.count, 24)

        var sumCounts = 0
        for cat in AssetCategory.allCases {
            vm.radarCategoryFilter = cat
            let filtered = vm.filteredOrderedAssets
            XCTAssertFalse(filtered.isEmpty, "Category \(cat.rawValue) should contain assets")
            XCTAssertTrue(filtered.allSatisfy { $0.category == cat })
            sumCounts += filtered.count
        }
        XCTAssertEqual(sumCounts, 24)
    }

    @MainActor
    func testViewModelTrajectoryScrubberSelectionAndReset() {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        XCTAssertNil(vm.selectedTrajectoryIndex)
        XCTAssertNil(vm.inspectedTrajectoryPoint)

        vm.selectTrajectoryCheckpoint(0)
        XCTAssertEqual(vm.selectedTrajectoryIndex, 0)
        XCTAssertEqual(vm.inspectedTrajectoryPoint?.daysAgo, 28)

        // Re-selecting same index toggles back to live (nil)
        vm.selectTrajectoryCheckpoint(0)
        XCTAssertNil(vm.selectedTrajectoryIndex)
        XCTAssertNil(vm.inspectedTrajectoryPoint)

        // Selecting Today (last index) also resets to live (nil)
        vm.selectTrajectoryCheckpoint(2)
        XCTAssertEqual(vm.selectedTrajectoryIndex, 2)
        vm.selectTrajectoryCheckpoint(vm.assessment.trajectory.count - 1)
        XCTAssertNil(vm.selectedTrajectoryIndex)
    }

    @MainActor
    func testViewModelApplyAssetDriverStressSwitchesToStressTab() {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.selectedAsset = .copper
        vm.selectedTab = .radar

        vm.applyAssetDriverStress(.copper)

        XCTAssertNil(vm.selectedAsset)
        XCTAssertEqual(vm.selectedTab, .stress)
        XCTAssertEqual(vm.shocks, StressEngine.driverShock(for: .copper))
        XCTAssertNotNil(vm.activeCatalystTitle)
        XCTAssertNotNil(vm.activeCatalystRationale)
    }

    func testMacroEventScheduleRecentEvents72HourWindow() throws {
        let cpiEvent = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == "cpi_nov_2026" })
        let reference = cpiEvent.date.addingTimeInterval(24.0 * 3_600.0) // 24h after Dec 10 US CPI

        let recent = MacroEventSchedule.recentEvents(withinHours: 72.0, from: reference)
        XCTAssertTrue(recent.contains { $0.id == "cpi_nov_2026" })

        let windowStart = reference.addingTimeInterval(-72.0 * 3_600.0)
        for event in recent {
            XCTAssertLessThanOrEqual(event.date, reference)
            XCTAssertGreaterThanOrEqual(event.date, windowStart)
        }
        for idx in 1..<recent.count {
            XCTAssertGreaterThanOrEqual(recent[idx - 1].date, recent[idx].date)
        }

        let inflationOnly = MacroEventSchedule.recentEvents(
            withinHours: 72.0,
            from: reference,
            categoryFilter: .inflation
        )
        XCTAssertTrue(inflationOnly.allSatisfy { $0.category == .inflation })
    }

    func testAdaptiveThemeDarkAndLightTokenCalibration() {
        let darkTraits = UITraitCollection(userInterfaceStyle: .dark)
        let lightTraits = UITraitCollection(userInterfaceStyle: .light)

        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0

        let lightPrimary = UIColor(ObsidianTheme.textPrimary).resolvedColor(with: lightTraits)
        XCTAssertTrue(lightPrimary.getRed(&r, green: &g, blue: &b, alpha: &a))
        XCTAssertLessThan(r + g + b, 0.35) // Crisp deep charcoal ink on ivory paper

        let darkPrimary = UIColor(ObsidianTheme.textPrimary).resolvedColor(with: darkTraits)
        XCTAssertTrue(darkPrimary.getRed(&r, green: &g, blue: &b, alpha: &a))
        XCTAssertGreaterThan(r + g + b, 2.70) // Crisp bright alabaster ink on obsidian

        let lightCard = UIColor(ObsidianTheme.milledGraphite).resolvedColor(with: lightTraits)
        XCTAssertTrue(lightCard.getRed(&r, green: &g, blue: &b, alpha: &a))
        XCTAssertEqual(r, 1.0, accuracy: 0.01)
        XCTAssertEqual(g, 1.0, accuracy: 0.01)
        XCTAssertEqual(b, 1.0, accuracy: 0.01)
    }

    func testAssetCategoryBilingualTitleAndSixteenAssetDistribution() {
        var total = 0
        for category in AssetCategory.allCases {
            XCTAssertFalse(category.title(isChinese: false).isEmpty)
            XCTAssertFalse(category.title(isChinese: true).isEmpty)
            XCTAssertNotEqual(category.title(isChinese: false), category.title(isChinese: true))
            let matching = MacroAssetID.allCases.filter { $0.category == category }
            XCTAssertFalse(matching.isEmpty)
            total += matching.count
        }
        XCTAssertEqual(AssetCategory.allCases.count, 7)
        XCTAssertEqual(total, 24)
    }

    // MARK: - v1.03 Institutional Command Tests (Macro Alerts, A vs B Comparison, Deep-Links, Dual-Page Brief)

    func testMacroAlertMetricAllEighteenCasesMetadataAndFormatting() throws {
        let all = MacroAlertMetric.allCases
        XCTAssertEqual(all.count, 27)
        XCTAssertEqual(Set(all.map(\.id)).count, 27)
        XCTAssertEqual(Set(all.map(\.rawValue)).count, 27)
        XCTAssertEqual(Set(all.map(\.shortCode)).count, 27)

        for metric in all {
            XCTAssertEqual(metric.id, metric.rawValue)
            XCTAssertFalse(metric.shortCode.isEmpty)
            let en = metric.displayName(isChinese: false)
            let zh = metric.displayName(isChinese: true)
            XCTAssertFalse(en.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            XCTAssertFalse(zh.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            XCTAssertNotEqual(en, zh)
            XCTAssertTrue(metric.defaultSuggestedThreshold.isFinite)
            XCTAssertTrue(metric.stepSize.isFinite)
            XCTAssertGreaterThan(metric.stepSize, 0.0)
            XCTAssertFalse(metric.formatValue(metric.defaultSuggestedThreshold).isEmpty)
            XCTAssertEqual(metric.formatValue(.nan), "--")
            XCTAssertEqual(metric.formatValue(.infinity), "--")
        }

        XCTAssertEqual(MacroAlertMetric.yieldCurve10Y3M.shortCode, "10Y-3M")
        XCTAssertEqual(MacroAlertMetric.yieldCurve10Y3M.linkedAsset, .us10y)
        XCTAssertEqual(MacroAlertMetric.yieldCurve10Y3M.formatValue(85.0), "+85 bps")
        XCTAssertEqual(MacroAlertMetric.yieldCurve10Y3M.formatValue(-25.0), "-25 bps")
        XCTAssertEqual(MacroAlertMetric.yieldCurve10Y3M.formatValue(-0.0), "+0 bps")

        XCTAssertEqual(MacroAlertMetric.goldSilverRatio.shortCode, "AU/AG")
        XCTAssertEqual(MacroAlertMetric.goldSilverRatio.linkedAsset, .silver)
        XCTAssertEqual(MacroAlertMetric.goldSilverRatio.formatValue(83.82), "83.8x")

        XCTAssertEqual(MacroAlertMetric.macroStressScore.shortCode, "STRESS")
        XCTAssertNil(MacroAlertMetric.macroStressScore.linkedAsset)
        XCTAssertEqual(MacroAlertMetric.macroStressScore.formatValue(75.0), "75 / 100")

        let assetMetrics = all.filter { $0 != .yieldCurve10Y3M && $0 != .goldSilverRatio && $0 != .macroStressScore }
        XCTAssertEqual(assetMetrics.count, 24)
        let linkedAssets = try assetMetrics.map { metric -> MacroAssetID in
            let asset = try XCTUnwrap(metric.linkedAsset)
            XCTAssertEqual(metric.shortCode, asset.shortTicker)
            XCTAssertEqual(metric.formatValue(asset.fallbackPrice), MacroFormatting.price(asset.fallbackPrice, asset: asset))
            return asset
        }
        XCTAssertEqual(Set(linkedAssets), Set(MacroAssetID.allCases))
    }

    func testMacroAlertDirectionSymbolsBilingualLabelsAndCodableRoundTrip() throws {
        XCTAssertEqual(MacroAlertDirection.allCases, [.aboveOrEqual, .belowOrEqual])
        XCTAssertEqual(MacroAlertDirection.aboveOrEqual.symbol, "≥")
        XCTAssertEqual(MacroAlertDirection.belowOrEqual.symbol, "≤")

        for direction in MacroAlertDirection.allCases {
            let en = direction.label(isChinese: false)
            let zh = direction.label(isChinese: true)
            XCTAssertFalse(en.isEmpty)
            XCTAssertFalse(zh.isEmpty)
            XCTAssertNotEqual(en, zh)

            let encoded = try JSONEncoder().encode(direction)
            let decoded = try JSONDecoder().decode(MacroAlertDirection.self, from: encoded)
            XCTAssertEqual(decoded, direction)
        }
    }

    func testMacroAlertEngineDefaultFiveRulesExactIDsAndBilingualTitles() throws {
        let rules = MacroAlertEngine.defaultRules
        XCTAssertEqual(rules.count, 5)
        XCTAssertEqual(
            rules.map(\.id),
            [
                "rule_vix_regime",
                "rule_us10y_stress",
                "rule_curve_inversion",
                "rule_usdjpy_intervention",
                "rule_macro_stress"
            ]
        )

        for rule in rules {
            XCTAssertTrue(rule.isEnabled)
            XCTAssertTrue(rule.threshold.isFinite)
            XCTAssertFalse(rule.title(isChinese: false).isEmpty)
            XCTAssertFalse(rule.title(isChinese: true).isEmpty)
            XCTAssertNotEqual(rule.title(isChinese: false), rule.title(isChinese: true))
        }

        let vix = try XCTUnwrap(rules.first { $0.id == "rule_vix_regime" })
        XCTAssertEqual(vix.metric, .vix)
        XCTAssertEqual(vix.direction, .aboveOrEqual)
        XCTAssertEqual(vix.threshold, 22.0, accuracy: 1e-9)

        let us10y = try XCTUnwrap(rules.first { $0.id == "rule_us10y_stress" })
        XCTAssertEqual(us10y.metric, .us10y)
        XCTAssertEqual(us10y.direction, .aboveOrEqual)
        XCTAssertEqual(us10y.threshold, 5.00, accuracy: 1e-9)

        let curve = try XCTUnwrap(rules.first { $0.id == "rule_curve_inversion" })
        XCTAssertEqual(curve.metric, .yieldCurve10Y3M)
        XCTAssertEqual(curve.direction, .belowOrEqual)
        XCTAssertEqual(curve.threshold, 0.0, accuracy: 1e-9)

        let jpy = try XCTUnwrap(rules.first { $0.id == "rule_usdjpy_intervention" })
        XCTAssertEqual(jpy.metric, .usdjpy)
        XCTAssertEqual(jpy.direction, .aboveOrEqual)
        XCTAssertEqual(jpy.threshold, 160.0, accuracy: 1e-9)

        let stress = try XCTUnwrap(rules.first { $0.id == "rule_macro_stress" })
        XCTAssertEqual(stress.metric, .macroStressScore)
        XCTAssertEqual(stress.direction, .aboveOrEqual)
        XCTAssertEqual(stress.threshold, 75.0, accuracy: 1e-9)
    }

    func testMacroAlertEngineBaselineEvaluationThreeTriggeredTwoArmed() throws {
        let now = Date(timeIntervalSince1970: 1_796_995_800)
        let baseline = SnapshotStore.baselineSnapshot(now: now)
        let assessment = RegimeEngine.evaluate(snapshot: baseline, now: now)

        let evaluations = MacroAlertEngine.evaluate(
            rules: MacroAlertEngine.defaultRules,
            snapshot: baseline,
            assessment: assessment
        )
        XCTAssertEqual(evaluations.count, 5)
        XCTAssertEqual(evaluations.map(\.id), MacroAlertEngine.defaultRules.map(\.id))

        let triggered = MacroAlertEngine.triggeredAlerts(
            rules: MacroAlertEngine.defaultRules,
            snapshot: baseline,
            assessment: assessment
        )
        XCTAssertEqual(
            triggered.map(\.id),
            ["rule_us10y_stress", "rule_usdjpy_intervention", "rule_macro_stress"]
        )

        let armedUntriggered = evaluations.filter { !$0.isTriggered }
        XCTAssertEqual(armedUntriggered.map(\.id), ["rule_vix_regime", "rule_curve_inversion"])

        let us10yEval = try XCTUnwrap(evaluations.first { $0.id == "rule_us10y_stress" })
        XCTAssertEqual(us10yEval.currentValue, 5.08, accuracy: 1e-6)
        XCTAssertEqual(us10yEval.deltaFromThreshold, 0.08, accuracy: 1e-6)
        XCTAssertEqual(us10yEval.formattedCurrent, "5.08%")
        XCTAssertEqual(us10yEval.formattedThreshold, "5.00%")
        XCTAssertEqual(us10yEval.linkedAsset, .us10y)

        let curveEval = try XCTUnwrap(evaluations.first { $0.id == "rule_curve_inversion" })
        XCTAssertEqual(curveEval.currentValue, 85.0, accuracy: 1e-6)
        XCTAssertEqual(curveEval.formattedCurrent, "+85 bps")
        XCTAssertEqual(curveEval.linkedAsset, .us10y)

        let stressEval = try XCTUnwrap(evaluations.first { $0.id == "rule_macro_stress" })
        XCTAssertEqual(stressEval.currentValue, assessment.stressScore, accuracy: 1e-9)
        XCTAssertNil(stressEval.linkedAsset)
    }

    func testMacroAlertEngineBoundaryEpsilonTriggersExactThresholdBothDirections() throws {
        let snap = makeNeutralSixteenSnapshot(overrides: [
            .us10y: (5.00, 0.0, 0.0),
            .vix: (22.00, 0.0, 0.0)
        ])
        let assessment = RegimeEngine.evaluate(snapshot: snap)

        let rules: [MacroAlertRule] = [
            MacroAlertRule(
                id: "exact_above",
                metric: .us10y,
                direction: .aboveOrEqual,
                threshold: 5.00,
                titleEN: "Exact Above",
                titleZH: "精确上沿"
            ),
            MacroAlertRule(
                id: "epsilon_above",
                metric: .us10y,
                direction: .aboveOrEqual,
                threshold: 5.00 + 5e-10,
                titleEN: "Epsilon Above",
                titleZH: "容差上沿"
            ),
            MacroAlertRule(
                id: "miss_above",
                metric: .us10y,
                direction: .aboveOrEqual,
                threshold: 5.01,
                titleEN: "Miss Above",
                titleZH: "未触上沿"
            ),
            MacroAlertRule(
                id: "exact_below",
                metric: .vix,
                direction: .belowOrEqual,
                threshold: 22.00,
                titleEN: "Exact Below",
                titleZH: "精确下沿"
            ),
            MacroAlertRule(
                id: "epsilon_below",
                metric: .vix,
                direction: .belowOrEqual,
                threshold: 22.00 - 5e-10,
                titleEN: "Epsilon Below",
                titleZH: "容差下沿"
            ),
            MacroAlertRule(
                id: "miss_below",
                metric: .vix,
                direction: .belowOrEqual,
                threshold: 21.99,
                titleEN: "Miss Below",
                titleZH: "未触下沿"
            )
        ]

        let results = MacroAlertEngine.evaluate(rules: rules, snapshot: snap, assessment: assessment)
        let byID = Dictionary(uniqueKeysWithValues: results.map { ($0.id, $0) })

        XCTAssertTrue(try XCTUnwrap(byID["exact_above"]).isTriggered)
        XCTAssertTrue(try XCTUnwrap(byID["epsilon_above"]).isTriggered)
        XCTAssertFalse(try XCTUnwrap(byID["miss_above"]).isTriggered)
        XCTAssertTrue(try XCTUnwrap(byID["exact_below"]).isTriggered)
        XCTAssertTrue(try XCTUnwrap(byID["epsilon_below"]).isTriggered)
        XCTAssertFalse(try XCTUnwrap(byID["miss_below"]).isTriggered)
    }

    func testMacroAlertEngineDisabledRuleNeverTriggersEvenWhenConditionMet() throws {
        let baseline = SnapshotStore.baselineSnapshot()
        let assessment = RegimeEngine.evaluate(snapshot: baseline)

        let disabledRules = MacroAlertEngine.defaultRules.map { rule -> MacroAlertRule in
            var copy = rule
            copy.isEnabled = false
            return copy
        }

        let evaluations = MacroAlertEngine.evaluate(
            rules: disabledRules,
            snapshot: baseline,
            assessment: assessment
        )
        XCTAssertEqual(evaluations.count, 5)
        XCTAssertTrue(evaluations.allSatisfy { !$0.isTriggered })
        XCTAssertTrue(
            MacroAlertEngine.triggeredAlerts(
                rules: disabledRules,
                snapshot: baseline,
                assessment: assessment
            ).isEmpty
        )

        // Underlying telemetry remains accurate even while paused
        let us10yEval = try XCTUnwrap(evaluations.first { $0.id == "rule_us10y_stress" })
        XCTAssertEqual(us10yEval.currentValue, 5.08, accuracy: 1e-6)
        XCTAssertGreaterThan(us10yEval.deltaFromThreshold, 0.0)
    }

    func testMacroAlertEngineYieldCurveInversionRuleTriggersWhenNegative() throws {
        let invertedSnap = makeNeutralSixteenSnapshot(overrides: [
            .us10y: (3.90, -0.05, -3.0),
            .us3m: (4.45, 0.01, 1.0)
        ])
        let invertedAssessment = RegimeEngine.evaluate(snapshot: invertedSnap)
        let curveRule = try XCTUnwrap(MacroAlertEngine.defaultRules.first { $0.id == "rule_curve_inversion" })

        let invertedValue = MacroAlertEngine.currentValue(
            for: .yieldCurve10Y3M,
            snapshot: invertedSnap,
            assessment: invertedAssessment
        )
        XCTAssertEqual(invertedValue, -55.0, accuracy: 1e-6)

        let invertedEval = try XCTUnwrap(
            MacroAlertEngine.evaluate(
                rules: [curveRule],
                snapshot: invertedSnap,
                assessment: invertedAssessment
            ).first
        )
        XCTAssertTrue(invertedEval.isTriggered)
        XCTAssertEqual(invertedEval.formattedCurrent, "-55 bps")
        XCTAssertEqual(invertedEval.linkedAsset, .us10y)

        let steepSnap = makeNeutralSixteenSnapshot(overrides: [
            .us10y: (4.60, 0.02, 1.0),
            .us3m: (4.10, 0.0, 0.0)
        ])
        let steepAssessment = RegimeEngine.evaluate(snapshot: steepSnap)
        let steepEval = try XCTUnwrap(
            MacroAlertEngine.evaluate(
                rules: [curveRule],
                snapshot: steepSnap,
                assessment: steepAssessment
            ).first
        )
        XCTAssertFalse(steepEval.isTriggered)
        XCTAssertEqual(steepEval.currentValue, 50.0, accuracy: 1e-6)
    }

    func testMacroAlertEngineMacroStressScoreRuleRespondsToRegimeStress() throws {
        let quadrantMap = Dictionary(uniqueKeysWithValues: makeQuadrantSnapshots())
        let calmSnap = try XCTUnwrap(quadrantMap[.expansion])
        let panicSnap = try XCTUnwrap(quadrantMap[.panicFlush])

        let calmAssessment = RegimeEngine.evaluate(snapshot: calmSnap)
        let panicAssessment = RegimeEngine.evaluate(snapshot: panicSnap)
        let rule = MacroAlertRule(
            id: "stress_60",
            metric: .macroStressScore,
            direction: .aboveOrEqual,
            threshold: 60.0,
            titleEN: "Stress 60",
            titleZH: "压力60"
        )

        let calmEval = try XCTUnwrap(
            MacroAlertEngine.evaluate(rules: [rule], snapshot: calmSnap, assessment: calmAssessment).first
        )
        let panicEval = try XCTUnwrap(
            MacroAlertEngine.evaluate(rules: [rule], snapshot: panicSnap, assessment: panicAssessment).first
        )

        XCTAssertFalse(calmEval.isTriggered)
        XCTAssertTrue(panicEval.isTriggered)
        XCTAssertEqual(panicEval.currentValue, panicAssessment.stressScore, accuracy: 1e-9)
        XCTAssertNil(panicEval.linkedAsset)
    }

    func testMacroAlertEngineNonFiniteThresholdSafelyDoesNotTrigger() throws {
        let baseline = SnapshotStore.baselineSnapshot()
        let assessment = RegimeEngine.evaluate(snapshot: baseline)
        let badRules: [MacroAlertRule] = [
            MacroAlertRule(
                id: "nan_rule",
                metric: .us10y,
                direction: .aboveOrEqual,
                threshold: .nan,
                titleEN: "NaN",
                titleZH: "非数字"
            ),
            MacroAlertRule(
                id: "inf_rule",
                metric: .vix,
                direction: .belowOrEqual,
                threshold: .infinity,
                titleEN: "Inf",
                titleZH: "无穷"
            )
        ]

        let results = MacroAlertEngine.evaluate(rules: badRules, snapshot: baseline, assessment: assessment)
        XCTAssertEqual(results.count, 2)
        for result in results {
            XCTAssertFalse(result.isTriggered)
            XCTAssertEqual(result.deltaFromThreshold, 0.0, accuracy: 1e-12)
            XCTAssertEqual(result.formattedThreshold, "--")
        }
    }

    func testMacroAlertRuleCodableRoundTripAndSnapshotStoreDataPersistence() throws {
        let suiteName = "com.kzg.macropulse.tests.alertdata.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertNil(SnapshotStore.loadAlertRulesData(defaults: defaults))

        let encoded = try JSONEncoder().encode(MacroAlertEngine.defaultRules)
        SnapshotStore.saveAlertRulesData(encoded, defaults: defaults)

        let loaded = try XCTUnwrap(SnapshotStore.loadAlertRulesData(defaults: defaults))
        XCTAssertEqual(loaded, encoded)

        let decoded = try JSONDecoder().decode([MacroAlertRule].self, from: loaded)
        XCTAssertEqual(decoded, MacroAlertEngine.defaultRules)
    }

    func testMacroAlertStoreLoadFallbackSaveUpsertToggleDeleteAndResetDefaults() throws {
        let suiteName = "com.kzg.macropulse.tests.alertstore.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        // Fresh suite falls back to defaultRules
        let initial = MacroAlertStore.load(defaults: defaults)
        XCTAssertEqual(initial, MacroAlertEngine.defaultRules)

        // Corrupted payload also safely falls back to defaultRules
        SnapshotStore.saveAlertRulesData(Data("not-valid-json".utf8), defaults: defaults)
        XCTAssertEqual(MacroAlertStore.load(defaults: defaults), MacroAlertEngine.defaultRules)

        // Upsert appends new custom rule and persists
        let custom = MacroAlertRule(
            id: "custom_btc_floor",
            metric: .btc,
            direction: .belowOrEqual,
            threshold: 55000.0,
            isEnabled: true,
            titleEN: "BTC Floor",
            titleZH: "比特币支撑"
        )
        let afterAdd = MacroAlertStore.upsert(custom, existing: initial, defaults: defaults)
        XCTAssertEqual(afterAdd.count, 6)
        XCTAssertEqual(afterAdd.last, custom)
        XCTAssertEqual(MacroAlertStore.load(defaults: defaults), afterAdd)

        // Upsert with same id updates in place without creating duplicates
        var edited = custom
        edited.threshold = 48000.0
        let afterEdit = MacroAlertStore.upsert(edited, existing: afterAdd, defaults: defaults)
        XCTAssertEqual(afterEdit.count, 6)
        XCTAssertEqual(afterEdit.filter { $0.id == "custom_btc_floor" }.count, 1)
        XCTAssertEqual(try XCTUnwrap(afterEdit.first { $0.id == "custom_btc_floor" }).threshold, 48000.0, accuracy: 1e-9)

        // Toggle flips isEnabled and persists
        let afterToggle = MacroAlertStore.toggle(id: "custom_btc_floor", existing: afterEdit, defaults: defaults)
        XCTAssertFalse(try XCTUnwrap(afterToggle.first { $0.id == "custom_btc_floor" }).isEnabled)
        XCTAssertEqual(MacroAlertStore.load(defaults: defaults), afterToggle)

        // Delete removes rule and persists
        let afterDelete = MacroAlertStore.delete(id: "custom_btc_floor", existing: afterToggle, defaults: defaults)
        XCTAssertEqual(afterDelete.count, 5)
        XCTAssertFalse(afterDelete.contains { $0.id == "custom_btc_floor" })
        XCTAssertEqual(MacroAlertStore.load(defaults: defaults), afterDelete)

        // Saving empty array persists cleanly (distinguished from fresh unset defaults)
        MacroAlertStore.save([], defaults: defaults)
        XCTAssertTrue(MacroAlertStore.load(defaults: defaults).isEmpty)

        // Reset restores all 5 institutional defaults and persists
        let reset = MacroAlertStore.resetDefaults(defaults: defaults)
        XCTAssertEqual(reset, MacroAlertEngine.defaultRules)
        XCTAssertEqual(MacroAlertStore.load(defaults: defaults), MacroAlertEngine.defaultRules)
    }

    func testMacroAlertEngineCurrentValueCoversAllEighteenMetrics() throws {
        let customSnap = makeNeutralSixteenSnapshot(overrides: [
            .us10y: (4.75, 0.03, 1.5),
            .us3m: (4.25, 0.01, 0.5),
            .gold: (3820.0, 15.0, 3.0),
            .silver: (47.75, 0.25, 1.5),
            .eth: (1840.0, 25.0, 4.0)
        ])
        let assessment = RegimeEngine.evaluate(snapshot: customSnap)

        for metric in MacroAlertMetric.allCases {
            let val = MacroAlertEngine.currentValue(for: metric, snapshot: customSnap, assessment: assessment)
            XCTAssertTrue(val.isFinite)
            switch metric {
            case .yieldCurve10Y3M:
                XCTAssertEqual(val, 50.0, accuracy: 1e-6)
            case .goldSilverRatio:
                XCTAssertEqual(val, 3820.0 / 47.75, accuracy: 1e-6)
            case .macroStressScore:
                XCTAssertEqual(val, assessment.stressScore, accuracy: 1e-9)
            default:
                let asset = try XCTUnwrap(metric.linkedAsset)
                let quotePrice = try XCTUnwrap(customSnap.quote(for: asset)).price
                XCTAssertEqual(val, quotePrice, accuracy: 1e-9)
            }
        }
    }

    func testScenarioComparisonDefaultPairIDsMatchHistoricalCrisesAndExistInOptions() {
        let pair = ScenarioComparisonEngine.defaultPairIDs()
        XCTAssertEqual(pair.0, "crisis_2022_rates")
        XCTAssertEqual(pair.1, "crisis_2024_yen_carry")

        let crisisIDs = Set(StressEngine.historicalCrises.map(\.id))
        XCTAssertTrue(crisisIDs.contains(pair.0))
        XCTAssertTrue(crisisIDs.contains(pair.1))

        let options = ScenarioComparisonEngine.allOptions(currentShocks: .neutral, savedScenarios: [])
        let optionIDs = Set(options.map(\.id))
        XCTAssertTrue(optionIDs.contains(pair.0))
        XCTAssertTrue(optionIDs.contains(pair.1))
    }

    func testScenarioComparisonAllOptionsIncludesLivePresetsCrisesAndCustomSaved() throws {
        let saved1 = SavedStressScenario(
            id: "saved_custom_1",
            name: "Tariff Shock",
            shocks: ShockParameters(rateShockBps: 50, oilShockPercent: 15, vixShockPoints: 10, dxyShockPercent: 4.0)
        )
        let saved2 = SavedStressScenario(
            id: "saved_custom_2",
            name: "Fed Cut Rally",
            shocks: ShockParameters(rateShockBps: -80, oilShockPercent: -10, vixShockPoints: -6, dxyShockPercent: -3.5)
        )
        let liveShocks = ShockParameters(rateShockBps: 25, oilShockPercent: 5, vixShockPoints: 3, dxyShockPercent: 1.0)

        let options = ScenarioComparisonEngine.allOptions(
            currentShocks: liveShocks,
            savedScenarios: [saved1, saved2]
        )

        let expectedCount = 1 + StressEngine.presets.count + StressEngine.historicalCrises.count + 2
        XCTAssertEqual(options.count, expectedCount)
        XCTAssertEqual(Set(options.map(\.id)).count, expectedCount)

        let first = try XCTUnwrap(options.first)
        XCTAssertEqual(first.id, ScenarioComparisonEngine.currentFadersOptionID)
        XCTAssertEqual(first.id, "live_faders")
        XCTAssertEqual(first.shortCode, "LIVE")
        XCTAssertTrue(first.isCustom)
        XCTAssertEqual(first.shocks, liveShocks)

        for preset in StressEngine.presets {
            let opt = try XCTUnwrap(options.first { $0.id == preset.id })
            XCTAssertFalse(opt.isCustom)
            XCTAssertEqual(opt.shocks, preset.shocks)
            XCTAssertFalse(opt.shortCode.isEmpty)
            XCTAssertNotEqual(opt.title(isChinese: false), opt.title(isChinese: true))
        }

        for crisis in StressEngine.historicalCrises {
            let opt = try XCTUnwrap(options.first { $0.id == crisis.id })
            XCTAssertFalse(opt.isCustom)
            XCTAssertEqual(opt.shocks, crisis.shocks)
        }

        let customOpt1 = try XCTUnwrap(options.first { $0.id == saved1.id })
        XCTAssertTrue(customOpt1.isCustom)
        XCTAssertEqual(customOpt1.shocks, saved1.shocks)
        XCTAssertEqual(customOpt1.title(isChinese: false), "Tariff Shock")
        XCTAssertTrue(options.contains { $0.id == saved2.id })
    }

    func testScenarioComparisonIdenticalScenariosYieldZeroDeltasAndCanonicalAssetOrder() throws {
        let snapshot = SnapshotStore.baselineSnapshot()
        let options = ScenarioComparisonEngine.allOptions(currentShocks: .neutral, savedScenarios: [])
        let crisis2022 = try XCTUnwrap(options.first { $0.id == "crisis_2022_rates" })

        let result = ScenarioComparisonEngine.compare(
            snapshot: snapshot,
            mix: .balancedDefault,
            optionA: crisis2022,
            optionB: crisis2022
        )

        XCTAssertEqual(result.portfolioDeltaBMinusA, 0.0, accuracy: 1e-9)
        XCTAssertEqual(result.stressDeltaBMinusA, 0)
        XCTAssertEqual(result.liquidityDeltaBMinusA, 0)
        XCTAssertEqual(result.growthDeltaBMinusA, 0)
        XCTAssertEqual(result.assetDeltas.count, 24)
        XCTAssertEqual(result.assetDeltas.map(\.asset), MacroAssetID.allCases)
        for delta in result.assetDeltas {
            XCTAssertEqual(delta.spreadBMinusA, 0.0, accuracy: 1e-9)
            XCTAssertEqual(delta.absDivergence, 0.0, accuracy: 1e-9)
        }
        XCTAssertFalse(result.summary(isChinese: false).isEmpty)
        XCTAssertFalse(result.summary(isChinese: true).isEmpty)
        XCTAssertNotEqual(result.summary(isChinese: false), result.summary(isChinese: true))
    }

    func testScenarioComparisonTwoNeutralScenariosYieldNilAsymmetricHedge() {
        let snapshot = SnapshotStore.baselineSnapshot()
        let neutralA = ComparisonScenarioOption(
            id: "neutral_a",
            titleEN: "Neutral A",
            titleZH: "中性情景 A",
            shortCode: "NEUTA",
            shocks: .neutral
        )
        let neutralB = ComparisonScenarioOption(
            id: "neutral_b",
            titleEN: "Neutral B",
            titleZH: "中性情景 B",
            shortCode: "NEUTB",
            shocks: .neutral
        )

        let result = ScenarioComparisonEngine.compare(
            snapshot: snapshot,
            mix: .balancedDefault,
            optionA: neutralA,
            optionB: neutralB
        )

        XCTAssertEqual(result.portfolioDeltaBMinusA, 0.0, accuracy: 1e-9)
        XCTAssertEqual(result.stressDeltaBMinusA, 0)
        XCTAssertNil(result.asymmetricHedgeAsset)
    }

    func testScenarioComparisonDefaultCrises2022Vs2024DivergenceSortingAndMetrics() throws {
        let snapshot = SnapshotStore.baselineSnapshot()
        let options = ScenarioComparisonEngine.allOptions(currentShocks: .neutral, savedScenarios: [])
        let (idA, idB) = ScenarioComparisonEngine.defaultPairIDs()
        let optionA = try XCTUnwrap(options.first { $0.id == idA })
        let optionB = try XCTUnwrap(options.first { $0.id == idB })

        let result = ScenarioComparisonEngine.compare(
            snapshot: snapshot,
            mix: .balancedDefault,
            optionA: optionA,
            optionB: optionB
        )

        XCTAssertEqual(result.scenarioA, optionA)
        XCTAssertEqual(result.scenarioB, optionB)
        XCTAssertEqual(result.assetDeltas.count, 24)
        XCTAssertEqual(Set(result.assetDeltas.map(\.asset)), Set(MacroAssetID.allCases))

        // Strictly descending absDivergence sort
        for idx in 1..<result.assetDeltas.count {
            XCTAssertGreaterThanOrEqual(
                result.assetDeltas[idx - 1].absDivergence,
                result.assetDeltas[idx].absDivergence
            )
        }

        let topDiv = try XCTUnwrap(result.largestDivergence)
        XCTAssertEqual(topDiv, result.assetDeltas.first)
        XCTAssertGreaterThan(topDiv.absDivergence, 20.0)

        let hedge = try XCTUnwrap(result.asymmetricHedgeAsset)
        let nonAllocatable: Set<MacroAssetID> = [.us10y, .us3m, .vix, .usdjpy, .eurusd, .usdcny]
        XCTAssertFalse(nonAllocatable.contains(hedge))

        XCTAssertEqual(
            result.portfolioDeltaBMinusA,
            result.mixB.totalImpactPercent - result.mixA.totalImpactPercent,
            accuracy: 1e-9
        )
        XCTAssertEqual(
            result.stressDeltaBMinusA,
            Int((result.simB.projectedRegime.stressScore - result.simA.projectedRegime.stressScore).rounded())
        )
        XCTAssertEqual(
            result.liquidityDeltaBMinusA,
            Int((result.simB.projectedRegime.liquidityScore - result.simA.projectedRegime.liquidityScore).rounded())
        )
        XCTAssertEqual(
            result.growthDeltaBMinusA,
            Int((result.simB.projectedRegime.growthScore - result.simA.projectedRegime.growthScore).rounded())
        )

        let en = result.summary(isChinese: false)
        let zh = result.summary(isChinese: true)
        XCTAssertFalse(en.isEmpty)
        XCTAssertFalse(zh.isEmpty)
        XCTAssertNotEqual(en, zh)
        XCTAssertTrue(en.contains(topDiv.asset.shortTicker))
        XCTAssertTrue(zh.contains(topDiv.asset.shortTicker))
    }

    func testScenarioComparisonAsymmetricHedgeExcludesNonAllocatableGaugesAcrossCrisisPairs() throws {
        let snapshot = SnapshotStore.baselineSnapshot()
        let options = ScenarioComparisonEngine.allOptions(currentShocks: .neutral, savedScenarios: [])
        let byID = Dictionary(uniqueKeysWithValues: options.map { ($0.id, $0) })
        let nonAllocatable: Set<MacroAssetID> = [.us10y, .us3m, .vix, .usdjpy, .eurusd, .usdcny]

        let crisisPairs: [(String, String)] = [
            ("crisis_2022_rates", "crisis_2024_yen_carry"),
            ("crisis_2020_covid", "crisis_2022_rates"),
            ("crisis_2020_covid", "crisis_2024_yen_carry"),
            ("hawkish_repricing", "liquidity_flush")
        ]

        for (idA, idB) in crisisPairs {
            let optA = try XCTUnwrap(byID[idA])
            let optB = try XCTUnwrap(byID[idB])
            let result = ScenarioComparisonEngine.compare(
                snapshot: snapshot,
                mix: .balancedDefault,
                optionA: optA,
                optionB: optB
            )
            let hedge = try XCTUnwrap(result.asymmetricHedgeAsset)
            XCTAssertFalse(
                nonAllocatable.contains(hedge),
                "Hedge for \(idA) vs \(idB) must be an allocatable asset, got \(hedge.shortTicker)"
            )
        }

        // In 2020 Liquidity Freeze vs 2024 Yen Carry Unwind, 20Y+ Treasury (TLT) rallies strongly in both
        let covidVsYen = ScenarioComparisonEngine.compare(
            snapshot: snapshot,
            mix: .balancedDefault,
            optionA: try XCTUnwrap(byID["crisis_2020_covid"]),
            optionB: try XCTUnwrap(byID["crisis_2024_yen_carry"])
        )
        XCTAssertEqual(covidVsYen.asymmetricHedgeAsset, .tlt)
    }

    func testScenarioComparisonSwapAntisymmetryAndDeterminism() throws {
        let snapshot = SnapshotStore.baselineSnapshot(now: Date(timeIntervalSince1970: 1_796_995_800))
        let options = ScenarioComparisonEngine.allOptions(currentShocks: .neutral, savedScenarios: [])
        let hawk = try XCTUnwrap(options.first { $0.id == "hawkish_repricing" })
        let pivot = try XCTUnwrap(options.first { $0.id == "soft_landing_pivot" })

        let ab = ScenarioComparisonEngine.compare(snapshot: snapshot, mix: .balancedDefault, optionA: hawk, optionB: pivot)
        let abRepeat = ScenarioComparisonEngine.compare(snapshot: snapshot, mix: .balancedDefault, optionA: hawk, optionB: pivot)
        let ba = ScenarioComparisonEngine.compare(snapshot: snapshot, mix: .balancedDefault, optionA: pivot, optionB: hawk)

        XCTAssertEqual(ab, abRepeat)
        XCTAssertEqual(ab.portfolioDeltaBMinusA, -ba.portfolioDeltaBMinusA, accuracy: 1e-9)
        XCTAssertEqual(ab.stressDeltaBMinusA, -ba.stressDeltaBMinusA)
        XCTAssertEqual(ab.liquidityDeltaBMinusA, -ba.liquidityDeltaBMinusA)
        XCTAssertEqual(ab.growthDeltaBMinusA, -ba.growthDeltaBMinusA)
        XCTAssertEqual(ab.largestDivergence?.asset, ba.largestDivergence?.asset)
        XCTAssertEqual(ab.asymmetricHedgeAsset, ba.asymmetricHedgeAsset)
    }

    func testScenarioComparisonAssetDeltasConsistentWithUnderlyingSimulations() throws {
        let snapshot = SnapshotStore.baselineSnapshot()
        let options = ScenarioComparisonEngine.allOptions(currentShocks: .neutral, savedScenarios: [])
        let oil = try XCTUnwrap(options.first { $0.id == "oil_supply_shock" })
        let flush = try XCTUnwrap(options.first { $0.id == "liquidity_flush" })

        let result = ScenarioComparisonEngine.compare(
            snapshot: snapshot,
            mix: .balancedDefault,
            optionA: oil,
            optionB: flush
        )

        let mapA = Dictionary(uniqueKeysWithValues: result.simA.impulses.map { ($0.asset, $0.projectedReturnPercent) })
        let mapB = Dictionary(uniqueKeysWithValues: result.simB.impulses.map { ($0.asset, $0.projectedReturnPercent) })

        for delta in result.assetDeltas {
            XCTAssertEqual(delta.id, delta.asset.rawValue)
            let expectedA = try XCTUnwrap(mapA[delta.asset])
            let expectedB = try XCTUnwrap(mapB[delta.asset])
            XCTAssertEqual(delta.impactA, expectedA, accuracy: 1e-9)
            XCTAssertEqual(delta.impactB, expectedB, accuracy: 1e-9)
            XCTAssertEqual(delta.spreadBMinusA, expectedB - expectedA, accuracy: 1e-9)
            XCTAssertEqual(delta.absDivergence, abs(expectedB - expectedA), accuracy: 1e-9)
        }
    }

    func testScenarioComparisonReflectsCustomEducationalAssetMixWeights() throws {
        let snapshot = SnapshotStore.baselineSnapshot()
        let options = ScenarioComparisonEngine.allOptions(currentShocks: .neutral, savedScenarios: [])
        let rates2022 = try XCTUnwrap(options.first { $0.id == "crisis_2022_rates" })
        let softLanding = try XCTUnwrap(options.first { $0.id == "soft_landing_pivot" })

        let equityHeavy = EducationalAssetMix(equitiesTech: 80, goldCommodities: 5, treasuriesCash: 10, digitalAssets: 5)
        let treasuryHeavy = EducationalAssetMix(equitiesTech: 10, goldCommodities: 10, treasuriesCash: 75, digitalAssets: 5)

        let eqResult = ScenarioComparisonEngine.compare(snapshot: snapshot, mix: equityHeavy, optionA: rates2022, optionB: softLanding)
        let trResult = ScenarioComparisonEngine.compare(snapshot: snapshot, mix: treasuryHeavy, optionA: rates2022, optionB: softLanding)

        XCTAssertNotEqual(eqResult.portfolioDeltaBMinusA, trResult.portfolioDeltaBMinusA)
        XCTAssertGreaterThan(eqResult.portfolioDeltaBMinusA, trResult.portfolioDeltaBMinusA)
    }

    func testScenarioComparisonLiveFadersReflectsCurrentShocks() throws {
        let snapshot = SnapshotStore.baselineSnapshot()
        let liveShocks = ShockParameters(rateShockBps: 90, oilShockPercent: 25, vixShockPoints: 15, dxyShockPercent: 4.0)
        let options = ScenarioComparisonEngine.allOptions(currentShocks: liveShocks, savedScenarios: [])

        let liveOpt = try XCTUnwrap(options.first { $0.id == ScenarioComparisonEngine.currentFadersOptionID })
        let goldilocks = try XCTUnwrap(options.first { $0.id == "goldilocks_disinflation" })

        let result = ScenarioComparisonEngine.compare(
            snapshot: snapshot,
            mix: .balancedDefault,
            optionA: liveOpt,
            optionB: goldilocks
        )

        XCTAssertEqual(result.simA.shocks, liveShocks)
        XCTAssertGreaterThan(result.portfolioDeltaBMinusA, 0.0)
        XCTAssertLessThan(result.stressDeltaBMinusA, 0)
    }

    func testMacroPulseChangelogV103CurrentVersionAndFiveHighlights() throws {
        XCTAssertEqual(MacroPulseChangelog.currentVersion, "1.05")
        let v103 = try XCTUnwrap(MacroPulseChangelog.releases.first { $0.id == "release_1_03" })
        XCTAssertEqual(v103.id, "release_1_03")
        XCTAssertEqual(v103.version, "1.03")
        XCTAssertEqual(v103.releaseDate, "2026-12-12")
        XCTAssertGreaterThanOrEqual(v103.highlights.count, 5)
        XCTAssertFalse(v103.summary(isChinese: false).isEmpty)
        XCTAssertFalse(v103.summary(isChinese: true).isEmpty)
        XCTAssertNotEqual(v103.summary(isChinese: false), v103.summary(isChinese: true))

        for bullet in v103.highlights {
            XCTAssertFalse(bullet.tag(isChinese: false).isEmpty)
            XCTAssertFalse(bullet.tag(isChinese: true).isEmpty)
            XCTAssertFalse(bullet.title(isChinese: false).isEmpty)
            XCTAssertFalse(bullet.title(isChinese: true).isEmpty)
            XCTAssertFalse(bullet.detail(isChinese: false).isEmpty)
            XCTAssertFalse(bullet.detail(isChinese: true).isEmpty)
            XCTAssertNotEqual(bullet.title(isChinese: false), bullet.title(isChinese: true))
        }
    }

    func testBriefPosterPageCasesAndBilingualTitles() {
        XCTAssertEqual(BriefPosterPage.allCases, [.executivePulse, .attributionScorecard])
        for page in BriefPosterPage.allCases {
            XCTAssertEqual(page.id, page.rawValue)
            let en = page.title(isChinese: false)
            let zh = page.title(isChinese: true)
            XCTAssertFalse(en.isEmpty)
            XCTAssertFalse(zh.isEmpty)
            XCTAssertNotEqual(en, zh)
        }
    }

    @MainActor
    func testViewModelDeepLinkAlertsOpensRadarAndAlertsSheet() throws {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.selectedTab = .stress
        vm.showAlertsSheet = false

        let url = try XCTUnwrap(URL(string: "macropulse://alerts"))
        vm.handleDeepLink(url)

        XCTAssertEqual(vm.selectedTab, .radar)
        XCTAssertTrue(vm.showAlertsSheet)
    }

    @MainActor
    func testViewModelDeepLinkStressCompareEnablesCompareMode() throws {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.selectedTab = .radar
        vm.isCompareModeEnabled = false

        let url = try XCTUnwrap(URL(string: "macropulse://stress/compare"))
        vm.handleDeepLink(url)

        XCTAssertEqual(vm.selectedTab, .stress)
        XCTAssertTrue(vm.isCompareModeEnabled)
    }

    @MainActor
    func testViewModelDeepLinkStressCrisisAppliesPresetAndExitsCompareMode() throws {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.selectedTab = .radar
        vm.isCompareModeEnabled = true
        vm.activePresetID = nil

        let url = try XCTUnwrap(URL(string: "macropulse://stress/crisis/crisis_2022_rates"))
        vm.handleDeepLink(url)

        let expectedCrisis = try XCTUnwrap(StressEngine.historicalCrises.first { $0.id == "crisis_2022_rates" })
        XCTAssertEqual(vm.selectedTab, .stress)
        XCTAssertFalse(vm.isCompareModeEnabled)
        XCTAssertEqual(vm.activePresetID, "crisis_2022_rates")
        XCTAssertEqual(vm.shocks, expectedCrisis.shocks)
    }

    @MainActor
    func testViewModelDeepLinkBriefScorecardAndPulseSwitchPosterPage() throws {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.selectedTab = .radar
        vm.briefPosterPage = .executivePulse

        let scorecardURL = try XCTUnwrap(URL(string: "macropulse://brief/scorecard"))
        vm.handleDeepLink(scorecardURL)
        XCTAssertEqual(vm.selectedTab, .brief)
        XCTAssertEqual(vm.briefPosterPage, .attributionScorecard)

        let pulseURL = try XCTUnwrap(URL(string: "macropulse://brief/pulse"))
        vm.handleDeepLink(pulseURL)
        XCTAssertEqual(vm.selectedTab, .brief)
        XCTAssertEqual(vm.briefPosterPage, .executivePulse)
    }

    @MainActor
    func testViewModelDeepLinkAssetETHSelectsAssetOnRadar() throws {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.selectedTab = .calendar
        vm.selectedAsset = nil

        let url = try XCTUnwrap(URL(string: "macropulse://asset/ETH"))
        vm.handleDeepLink(url)

        XCTAssertEqual(vm.selectedTab, .radar)
        XCTAssertEqual(vm.selectedAsset, .eth)
    }

    @MainActor
    func testViewModelDeepLinkMalformedOrWrongSchemeLeavesStateUntouched() throws {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.selectedTab = .calendar
        vm.showAlertsSheet = false
        vm.isCompareModeEnabled = false
        vm.selectedAsset = nil
        vm.briefPosterPage = .executivePulse

        let invalidURLs = [
            try XCTUnwrap(URL(string: "https://example.com")),
            try XCTUnwrap(URL(string: "https://example.com/alerts")),
            try XCTUnwrap(URL(string: "http://macropulse.app/stress/compare")),
            try XCTUnwrap(URL(string: "mailto:desk@example.com"))
        ]
        for url in invalidURLs {
            vm.handleDeepLink(url)
        }

        XCTAssertEqual(vm.selectedTab, .calendar)
        XCTAssertFalse(vm.showAlertsSheet)
        XCTAssertFalse(vm.isCompareModeEnabled)
        XCTAssertNil(vm.selectedAsset)
        XCTAssertEqual(vm.briefPosterPage, .executivePulse)
    }

    @MainActor
    func testViewModelPinCurrentShocksToCompareAAndScenarioSelection() {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        XCTAssertEqual(vm.compareScenarioAID, "crisis_2022_rates")
        XCTAssertEqual(vm.compareScenarioBID, "crisis_2024_yen_carry")

        // Even if Scenario B was pointing to Live Faders, pinning A switches B to a non-live fallback
        vm.selectCompareScenarioB(ScenarioComparisonEngine.currentFadersOptionID)
        vm.pinCurrentShocksToCompareA()
        XCTAssertEqual(vm.compareScenarioAID, ScenarioComparisonEngine.currentFadersOptionID)
        XCTAssertNotEqual(vm.compareScenarioBID, ScenarioComparisonEngine.currentFadersOptionID)

        vm.setCompareMode(true)
        XCTAssertTrue(vm.isCompareModeEnabled)
        vm.selectCompareScenarioA("hawkish_repricing")
        vm.selectCompareScenarioB("soft_landing_pivot")
        XCTAssertEqual(vm.scenarioComparison.scenarioA.id, "hawkish_repricing")
        XCTAssertEqual(vm.scenarioComparison.scenarioB.id, "soft_landing_pivot")
    }

    @MainActor
    func testViewModelAlertLifecycleAddToggleDeleteAndReset() throws {
        let priorData = SnapshotStore.loadAlertRulesData()
        defer {
            if let priorData {
                SnapshotStore.saveAlertRulesData(priorData)
            } else {
                UserDefaults.standard.removeObject(forKey: "com.kzg.macropulse.alertRules.v1")
            }
        }

        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.resetAlertRules()
        XCTAssertEqual(vm.alertRules.count, 5)
        XCTAssertEqual(vm.triggeredAlerts.count, 3)

        vm.addCustomAlertRule(
            metric: .gold,
            direction: .belowOrEqual,
            threshold: 4000.0,
            title: "Gold Watch"
        )
        XCTAssertEqual(vm.alertRules.count, 6)
        let added = try XCTUnwrap(vm.alertRules.last)
        XCTAssertEqual(added.metric, .gold)
        XCTAssertTrue(vm.triggeredAlerts.contains { $0.id == added.id })

        vm.toggleAlertRule(id: added.id)
        XCTAssertFalse(vm.triggeredAlerts.contains { $0.id == added.id })

        vm.deleteAlertRule(id: added.id)
        XCTAssertEqual(vm.alertRules.count, 5)
        XCTAssertFalse(vm.alertRules.contains { $0.id == added.id })
    }

    // MARK: - v1.04 Mega-Wave Tests (24 Benchmarks, Technical Indicators, 8 Gauges, Verified Calendar, 6-Factor Analogs/Causal/Tilts)

    func testTwentyFourBenchmarkEnumCompletenessAndSevenCategories() {
        let all = MacroAssetID.allCases
        XCTAssertEqual(all.count, 24)
        XCTAssertEqual(Set(all.map(\.rawValue)).count, 24)
        XCTAssertEqual(Set(all.map(\.shortTicker)).count, 24)

        XCTAssertEqual(AssetCategory.allCases, [.rates, .credit, .fx, .volatility, .commodities, .equities, .crypto])
        XCTAssertEqual(AssetCategory.credit.title(isChinese: false), "CREDIT")
        XCTAssertEqual(AssetCategory.credit.title(isChinese: true), "信用债")
        XCTAssertEqual(all.filter { $0.category == .credit }, [.hyg, .lqd])

        XCTAssertEqual(MacroAssetID.tip.rawValue, "TIP")
        XCTAssertEqual(MacroAssetID.lqd.rawValue, "LQD")
        XCTAssertEqual(MacroAssetID.eurusd.rawValue, "EURUSD=X")
        XCTAssertEqual(MacroAssetID.usdcny.rawValue, "CNY=X")
        XCTAssertEqual(MacroAssetID.silver.rawValue, "SI=F")
        XCTAssertEqual(MacroAssetID.natgas.rawValue, "NG=F")
        XCTAssertEqual(MacroAssetID.rut.rawValue, "^RUT")
        XCTAssertEqual(MacroAssetID.nikkei.rawValue, "^N225")

        XCTAssertEqual(MacroAssetID.coreEight, [.us10y, .dxy, .vix, .gold, .wti, .ndx, .sox, .btc])
    }

    func testTwentyFourBenchmarkNewEightFormattingAndUnits() {
        XCTAssertEqual(MacroFormatting.price(104.90, asset: .tip), "$104.90")
        XCTAssertEqual(MacroFormatting.price(103.79, asset: .lqd), "$103.79")
        XCTAssertEqual(MacroFormatting.price(1.0791, asset: .eurusd), "1.0791")
        XCTAssertEqual(MacroFormatting.price(6.6762, asset: .usdcny, compact: false), "¥6.676")
        XCTAssertEqual(MacroFormatting.price(6.6762, asset: .usdcny, compact: true), "¥6.68")
        XCTAssertEqual(MacroFormatting.price(43.68, asset: .silver), "$43.68")
        XCTAssertEqual(MacroFormatting.price(3.971, asset: .natgas), "$3.97")
        XCTAssertEqual(MacroFormatting.price(2646.16, asset: .rut, compact: false), "2,646.16")
        XCTAssertEqual(MacroFormatting.price(2646.16, asset: .rut, compact: true), "2,646")
        XCTAssertEqual(MacroFormatting.price(57564.61, asset: .nikkei, compact: false), "57,564.61")
        XCTAssertEqual(MacroFormatting.price(57564.61, asset: .nikkei, compact: true), "57,565")

        XCTAssertEqual(MacroAssetID.usdcny.unit, .cny)
        XCTAssertTrue(MacroAssetID.usdcny.isTighteningIndicator)
        XCTAssertFalse(MacroAssetID.eurusd.isTighteningIndicator)
        XCTAssertEqual(MacroAssetID.tip.category, .rates)
        XCTAssertEqual(MacroAssetID.lqd.category, .credit)
        XCTAssertEqual(MacroAssetID.eurusd.category, .fx)
        XCTAssertEqual(MacroAssetID.usdcny.category, .fx)
        XCTAssertEqual(MacroAssetID.silver.category, .commodities)
        XCTAssertEqual(MacroAssetID.natgas.category, .commodities)
        XCTAssertEqual(MacroAssetID.rut.category, .equities)
        XCTAssertEqual(MacroAssetID.nikkei.category, .equities)
    }

    func testTwentyFourBenchmarkYahooURLPercentEncodingForEightNewSymbols() {
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "TIP")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/TIP?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "LQD")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/LQD?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "EURUSD=X")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/EURUSD%3DX?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "CNY=X")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/CNY%3DX?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "SI=F")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/SI%3DF?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "NG=F")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/NG%3DF?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "^RUT")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/%5ERUT?range=1mo&interval=1d"
        )
        XCTAssertEqual(
            MacroDataService.yahooChartURL(symbol: "^N225")?.absoluteString,
            "https://query1.finance.yahoo.com/v8/finance/chart/%5EN225?range=1mo&interval=1d"
        )
    }

    func testTwentyFourBenchmarkPlaybookAliasMatchesRegimePlaybookAcross96Pairs() {
        var checked = 0
        for asset in MacroAssetID.allCases {
            for regime in MacroRegime.allCases {
                let en = asset.playbook(for: regime, isChinese: false)
                let zh = asset.playbook(for: regime, isChinese: true)
                XCTAssertEqual(en, asset.regimePlaybook(for: regime, isChinese: false))
                XCTAssertEqual(zh, asset.regimePlaybook(for: regime, isChinese: true))
                XCTAssertFalse(en.isEmpty)
                XCTAssertFalse(zh.isEmpty)
                XCTAssertNotEqual(en, zh)
                checked += 1
            }
        }
        XCTAssertEqual(checked, 96)
    }

    func testMacroAssetPeerRelationshipsReturnsFourDistinctSortedPeersForAll24Assets() {
        for asset in MacroAssetID.allCases {
            let rels = MacroAssetID.peerRelationships(for: asset)
            XCTAssertEqual(rels.count, 4, "\(asset.shortTicker) must expose exactly 4 peer relationships")
            let peers = rels.map(\.peer)
            XCTAssertEqual(Set(peers).count, 4, "\(asset.shortTicker) peers must be distinct")
            XCTAssertFalse(peers.contains(asset), "\(asset.shortTicker) must not list itself as a peer")

            for idx in 0..<rels.count {
                let rel = rels[idx]
                XCTAssertTrue((-1.0...1.0).contains(rel.correlation))
                XCTAssertGreaterThan(abs(rel.correlation), 0.10)
                XCTAssertFalse(rel.rationaleEN.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                XCTAssertFalse(rel.rationaleZH.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                XCTAssertNotEqual(rel.rationaleEN, rel.rationaleZH)
                if idx > 0 {
                    XCTAssertGreaterThanOrEqual(
                        abs(rels[idx - 1].correlation) + 1e-9,
                        abs(rel.correlation),
                        "\(asset.shortTicker) peers should be sorted descending by |r|"
                    )
                }
            }
        }
    }

    func testMacroAssetPeerRelationshipsCanonicalInstitutionalPairs() throws {
        let us10yTop = try XCTUnwrap(MacroAssetID.peerRelationships(for: .us10y).first)
        XCTAssertEqual(us10yTop.peer, .tlt)
        XCTAssertLessThan(us10yTop.correlation, -0.85)

        let dxyTop = try XCTUnwrap(MacroAssetID.peerRelationships(for: .dxy).first)
        XCTAssertEqual(dxyTop.peer, .eurusd)
        XCTAssertLessThan(dxyTop.correlation, -0.90)

        let goldTop = try XCTUnwrap(MacroAssetID.peerRelationships(for: .gold).first)
        XCTAssertEqual(goldTop.peer, .silver)
        XCTAssertGreaterThan(goldTop.correlation, 0.80)

        let btcTop = try XCTUnwrap(MacroAssetID.peerRelationships(for: .btc).first)
        XCTAssertEqual(btcTop.peer, .eth)
        XCTAssertGreaterThan(btcTop.correlation, 0.80)

        let jpyTop = try XCTUnwrap(MacroAssetID.peerRelationships(for: .usdjpy).first)
        XCTAssertEqual(jpyTop.peer, .nikkei)
        XCTAssertGreaterThan(jpyTop.correlation, 0.65)
    }

    func testTechnicalIndicatorsRSIMonotonicUptrendDowntrendAndEdgeCases() {
        // Fewer than 2 points and flat series return neutral 50.0
        XCTAssertEqual(TechnicalIndicators.relativeStrengthIndex(points: []), 50.0, accuracy: 1e-9)
        XCTAssertEqual(TechnicalIndicators.relativeStrengthIndex(points: [PricePoint(timestamp: 1, close: 100)]), 50.0, accuracy: 1e-9)
        let flat = (0..<20).map { PricePoint(timestamp: Double($0) * 86_400, close: 100.0) }
        XCTAssertEqual(TechnicalIndicators.relativeStrengthIndex(points: flat), 50.0, accuracy: 1e-9)

        // Monotonic uptrend -> RSI > 70 (exact 100.0)
        let uptrend = (0..<22).map { PricePoint(timestamp: Double($0) * 86_400, close: 100.0 + Double($0) * 1.5) }
        let upRSI = TechnicalIndicators.relativeStrengthIndex(points: uptrend)
        XCTAssertTrue((0.0...100.0).contains(upRSI))
        XCTAssertGreaterThan(upRSI, 70.0)

        // Monotonic downtrend -> RSI < 30 (exact 0.0)
        let downtrend = (0..<22).map { PricePoint(timestamp: Double($0) * 86_400, close: 200.0 - Double($0) * 1.5) }
        let downRSI = TechnicalIndicators.relativeStrengthIndex(points: downtrend)
        XCTAssertTrue((0.0...100.0).contains(downRSI))
        XCTAssertLessThan(downRSI, 30.0)

        // Balanced oscillating series stays strictly interior
        let oscillating = (0..<25).map { idx in
            PricePoint(timestamp: Double(idx) * 86_400, close: idx % 2 == 0 ? 100.0 : 102.0)
        }
        let oscRSI = TechnicalIndicators.relativeStrengthIndex(points: oscillating)
        XCTAssertTrue((35.0...65.0).contains(oscRSI))
    }

    func testTechnicalIndicatorsZScore30DClampingAndZeroVariance() {
        let flat = (0..<20).map { PricePoint(timestamp: Double($0) * 86_400, close: 50.0) }
        XCTAssertEqual(TechnicalIndicators.zScore30D(points: flat, spotPrice: 50.0), 0.0, accuracy: 1e-9)
        XCTAssertEqual(TechnicalIndicators.zScore30D(points: flat, spotPrice: 99.0), 0.0, accuracy: 1e-9)
        XCTAssertEqual(TechnicalIndicators.zScore30D(points: [PricePoint(timestamp: 1, close: 50.0)], spotPrice: 60.0), 0.0, accuracy: 1e-9)

        let series = (0..<20).map { idx in
            PricePoint(timestamp: Double(idx) * 86_400, close: idx % 2 == 0 ? 99.0 : 101.0)
        }
        // Mean = 100.0, population std = 1.0
        XCTAssertEqual(TechnicalIndicators.zScore30D(points: series, spotPrice: 100.0), 0.0, accuracy: 1e-9)
        XCTAssertEqual(TechnicalIndicators.zScore30D(points: series, spotPrice: 102.0), 2.0, accuracy: 1e-9)
        XCTAssertEqual(TechnicalIndicators.zScore30D(points: series, spotPrice: 98.0), -2.0, accuracy: 1e-9)
        XCTAssertEqual(TechnicalIndicators.zScore30D(points: series, spotPrice: 500.0), 4.0, accuracy: 1e-9)
        XCTAssertEqual(TechnicalIndicators.zScore30D(points: series, spotPrice: -500.0), -4.0, accuracy: 1e-9)
        XCTAssertEqual(TechnicalIndicators.zScore30D(points: series, spotPrice: .nan), 0.0, accuracy: 1e-9)
    }

    func testTechnicalIndicatorsAnnualizedVolatilityPercentBoundsAndOrdering() {
        XCTAssertEqual(TechnicalIndicators.annualizedVolatilityPercent(points: []), 0.0, accuracy: 1e-9)
        XCTAssertEqual(
            TechnicalIndicators.annualizedVolatilityPercent(points: [
                PricePoint(timestamp: 1, close: 100),
                PricePoint(timestamp: 2, close: 101)
            ]),
            0.0,
            accuracy: 1e-9
        )

        let constant = (0..<20).map { PricePoint(timestamp: Double($0) * 86_400, close: 100.0) }
        XCTAssertEqual(TechnicalIndicators.annualizedVolatilityPercent(points: constant), 0.0, accuracy: 1e-9)

        let calm = (0..<25).map { idx in
            PricePoint(timestamp: Double(idx) * 86_400, close: idx % 2 == 0 ? 100.0 : 100.5)
        }
        let volatile = (0..<25).map { idx in
            PricePoint(timestamp: Double(idx) * 86_400, close: idx % 2 == 0 ? 100.0 : 105.0)
        }

        let calmVol = TechnicalIndicators.annualizedVolatilityPercent(points: calm)
        let noisyVol = TechnicalIndicators.annualizedVolatilityPercent(points: volatile)
        XCTAssertTrue(calmVol.isFinite && noisyVol.isFinite)
        XCTAssertGreaterThan(calmVol, 0.0)
        XCTAssertGreaterThan(noisyVol, calmVol * 5.0)
    }

    func testRegimeEngineEightLiveBreadthGaugesMetadataAndNewFourRatios() throws {
        let baseline = SnapshotStore.baselineSnapshot()
        let assessment = RegimeEngine.evaluate(snapshot: baseline)

        XCTAssertEqual(assessment.breadthMetrics.count, 8)
        XCTAssertEqual(
            assessment.breadthMetrics.map(\.id),
            [
                "breadth_curve_10y_3m",
                "breadth_hyg_credit",
                "breadth_copper_gold",
                "breadth_usdjpy_carry",
                "breadth_gold_silver",
                "breadth_rut_spx",
                "breadth_hyg_lqd",
                "breadth_tip_tlt"
            ]
        )

        let auAg = try XCTUnwrap(assessment.breadthMetrics.first { $0.id == "breadth_gold_silver" })
        XCTAssertEqual(auAg.linkedAsset, .silver)
        XCTAssertEqual(auAg.valueText, "83.8x")

        let rutSpx = try XCTUnwrap(assessment.breadthMetrics.first { $0.id == "breadth_rut_spx" })
        XCTAssertEqual(rutSpx.linkedAsset, .rut)
        XCTAssertTrue(rutSpx.valueText.contains("%"))

        let hygLqd = try XCTUnwrap(assessment.breadthMetrics.first { $0.id == "breadth_hyg_lqd" })
        XCTAssertEqual(hygLqd.linkedAsset, .lqd)
        XCTAssertTrue(hygLqd.valueText.contains("%"))

        let tipTlt = try XCTUnwrap(assessment.breadthMetrics.first { $0.id == "breadth_tip_tlt" })
        XCTAssertEqual(tipTlt.linkedAsset, .tip)
        XCTAssertTrue(tipTlt.valueText.contains("%"))
    }

    func testRegimeEngineFourNewBreadthGaugesRespondToExtremeRegimeOverrides() throws {
        let stressedSnap = makeNeutralSixteenSnapshot(overrides: [
            .gold: (4000.0, 0.0, 2.0),
            .silver: (44.0, 0.0, -3.0), // 90.9x >= 85 -> Defensive High
            .rut: (2500.0, -30.0, -6.0),
            .spx: (7500.0, 10.0, 1.0), // -7.0% <= -2.5 -> Narrowing
            .hyg: (74.0, -0.5, -5.0),
            .lqd: (104.0, 0.0, -1.0), // -4.0% <= -2.0 -> Risk-Off Spread
            .tip: (107.0, 0.4, 3.0),
            .tlt: (82.0, -0.5, -2.0) // +5.0% >= 2.0 -> Sticky Infl.
        ])
        let stressedEval = RegimeEngine.evaluate(snapshot: stressedSnap)
        let stressedByID = Dictionary(uniqueKeysWithValues: stressedEval.breadthMetrics.map { ($0.id, $0) })

        XCTAssertEqual(try XCTUnwrap(stressedByID["breadth_gold_silver"]).status(isChinese: false), "Defensive High")
        XCTAssertTrue(try XCTUnwrap(stressedByID["breadth_gold_silver"]).isElevatedStress)
        XCTAssertEqual(try XCTUnwrap(stressedByID["breadth_rut_spx"]).status(isChinese: false), "Narrowing")
        XCTAssertTrue(try XCTUnwrap(stressedByID["breadth_rut_spx"]).isElevatedStress)
        XCTAssertEqual(try XCTUnwrap(stressedByID["breadth_hyg_lqd"]).status(isChinese: false), "Risk-Off Spread")
        XCTAssertTrue(try XCTUnwrap(stressedByID["breadth_hyg_lqd"]).isElevatedStress)
        XCTAssertEqual(try XCTUnwrap(stressedByID["breadth_tip_tlt"]).status(isChinese: false), "Sticky Infl.")
        XCTAssertTrue(try XCTUnwrap(stressedByID["breadth_tip_tlt"]).isElevatedStress)

        let constructiveSnap = makeNeutralSixteenSnapshot(overrides: [
            .gold: (3600.0, 0.0, 1.0),
            .silver: (52.0, 0.5, 6.0), // 69.2x <= 72 -> Industrial Bid
            .rut: (2800.0, 35.0, 5.0),
            .spx: (7500.0, 10.0, 1.5), // +3.5% >= 1.5 -> Broadening
            .hyg: (80.0, 0.4, 3.0),
            .lqd: (105.0, 0.1, 0.5), // +2.5% >= 1.0 -> Risk-On Carry
            .tip: (104.0, -0.2, -1.0),
            .tlt: (90.0, 0.5, 3.0) // -4.0% <= -2.0 -> Disinflation
        ])
        let constructiveEval = RegimeEngine.evaluate(snapshot: constructiveSnap)
        let consByID = Dictionary(uniqueKeysWithValues: constructiveEval.breadthMetrics.map { ($0.id, $0) })

        XCTAssertEqual(try XCTUnwrap(consByID["breadth_gold_silver"]).status(isChinese: false), "Industrial Bid")
        XCTAssertTrue(try XCTUnwrap(consByID["breadth_gold_silver"]).isConstructive)
        XCTAssertEqual(try XCTUnwrap(consByID["breadth_rut_spx"]).status(isChinese: false), "Broadening")
        XCTAssertTrue(try XCTUnwrap(consByID["breadth_rut_spx"]).isConstructive)
        XCTAssertEqual(try XCTUnwrap(consByID["breadth_hyg_lqd"]).status(isChinese: false), "Risk-On Carry")
        XCTAssertTrue(try XCTUnwrap(consByID["breadth_hyg_lqd"]).isConstructive)
        XCTAssertEqual(try XCTUnwrap(consByID["breadth_tip_tlt"]).status(isChinese: false), "Disinflation")
        XCTAssertTrue(try XCTUnwrap(consByID["breadth_tip_tlt"]).isConstructive)
    }

    func testRegimeEngineNewAssetScoreContributionsAndExactAttributionParity() {
        let boostedSnap = makeNeutralSixteenSnapshot(overrides: [
            .lqd: (107.0, 0.5, 4.0),
            .eurusd: (1.1200, 0.01, 4.0),
            .rut: (2850.0, 30.0, 6.0),
            .nikkei: (61500.0, 500.0, 6.0),
            .tip: (106.0, 0.1, 0.5)
        ])
        let draggedSnap = makeNeutralSixteenSnapshot(overrides: [
            .lqd: (101.0, -0.8, -4.0),
            .eurusd: (1.0500, -0.01, -4.0),
            .rut: (2500.0, -30.0, -6.0),
            .nikkei: (55000.0, -500.0, -6.0),
            .tip: (102.0, -0.4, -3.5)
        ])

        let boosted = RegimeEngine.evaluate(snapshot: boostedSnap)
        let dragged = RegimeEngine.evaluate(snapshot: draggedSnap)
        XCTAssertGreaterThan(boosted.liquidityScore, dragged.liquidityScore)
        XCTAssertGreaterThan(boosted.growthScore, dragged.growthScore)
        XCTAssertGreaterThan(dragged.stressScore, boosted.stressScore)

        for snap in [boostedSnap, draggedSnap] {
            let eval = RegimeEngine.evaluate(snapshot: snap)
            let report = RegimeAttributionEngine.analyze(snapshot: snap, assessment: eval)
            let rawLiq = report.liquidityBaseline + report.liquidityFactors.reduce(0.0) { $0 + $1.pointsDelta }
            let rawGro = report.growthFactors.reduce(0.0) { $0 + $1.pointsDelta }
            let rawStr = report.stressFactors.reduce(0.0) { $0 + $1.pointsDelta }
            XCTAssertEqual(min(max(rawLiq, 0.0), 100.0), eval.liquidityScore, accuracy: 1e-9)
            XCTAssertEqual(min(max(rawGro, -100.0), 100.0), eval.growthScore, accuracy: 1e-9)
            XCTAssertEqual(min(max(rawStr, 0.0), 100.0), eval.stressScore, accuracy: 1e-9)
        }
    }

    func testMacroRegimeEncyclopediaProfileAllFourQuadrantsComplete() throws {
        var totalShare = 0
        for regime in MacroRegime.allCases {
            let profile = regime.encyclopediaProfile
            XCTAssertEqual(profile.regime, regime)
            XCTAssertFalse(profile.tagline(isChinese: false).isEmpty)
            XCTAssertFalse(profile.tagline(isChinese: true).isEmpty)
            XCTAssertNotEqual(profile.tagline(isChinese: false), profile.tagline(isChinese: true))
            XCTAssertFalse(profile.macroMechanism(isChinese: false).isEmpty)
            XCTAssertFalse(profile.macroMechanism(isChinese: true).isEmpty)
            XCTAssertNotEqual(profile.macroMechanism(isChinese: false), profile.macroMechanism(isChinese: true))
            XCTAssertGreaterThan(profile.historicalFrequencyPercent, 0)
            XCTAssertFalse(profile.favoredAssets.isEmpty)
            XCTAssertFalse(profile.vulnerableAssets.isEmpty)
            XCTAssertTrue(Set(profile.favoredAssets).isDisjoint(with: Set(profile.vulnerableAssets)))
            XCTAssertGreaterThanOrEqual(profile.keyWatchTriggers(isChinese: false).count, 3)
            XCTAssertGreaterThanOrEqual(profile.keyWatchTriggers(isChinese: true).count, 3)
            totalShare += profile.historicalFrequencyPercent

            let encoded = try JSONEncoder().encode(profile)
            let decoded = try JSONDecoder().decode(QuadrantProfile.self, from: encoded)
            XCTAssertEqual(decoded, profile)
        }
        XCTAssertEqual(totalShare, 100)
    }

    func testVerifiedMacroCalendarDec2026ExactDatesAndZeroBogusDec16FOMC() throws {
        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt

        let expectedDec2026: [(id: String, year: Int, month: Int, day: Int, hour: Int, minute: Int)] = [
            ("nfp_nov_2026", 2026, 12, 4, 13, 30),
            ("fomc_dec_2026", 2026, 12, 9, 19, 0),
            ("cpi_nov_2026", 2026, 12, 10, 13, 30),
            ("ppi_nov_2026", 2026, 12, 15, 13, 30),
            ("boe_dec_2026", 2026, 12, 17, 12, 0),
            ("ecb_dec_2026", 2026, 12, 17, 13, 15),
            ("boj_dec_2026", 2026, 12, 18, 3, 0),
            ("pce_nov_2026", 2026, 12, 23, 13, 30)
        ]

        for spec in expectedDec2026 {
            let ev = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == spec.id }, "Missing verified event \(spec.id)")
            let comps = utcCal.dateComponents([.year, .month, .day, .hour, .minute], from: ev.date)
            XCTAssertEqual(comps.year, spec.year, "\(spec.id) year mismatch")
            XCTAssertEqual(comps.month, spec.month, "\(spec.id) month mismatch")
            XCTAssertEqual(comps.day, spec.day, "\(spec.id) day mismatch")
            XCTAssertEqual(comps.hour, spec.hour, "\(spec.id) hour mismatch")
            XCTAssertEqual(comps.minute, spec.minute, "\(spec.id) minute mismatch")
        }

        // Regression guard: ensure ZERO bogus Dec 16, 2026 FOMC event exists anywhere in the calendar
        let bogusDec16FOMC = MacroEventSchedule.allEvents.filter { ev in
            let c = utcCal.dateComponents([.year, .month, .day], from: ev.date)
            return ev.code == "FOMC" && c.year == 2026 && c.month == 12 && c.day == 16
        }
        XCTAssertTrue(bogusDec16FOMC.isEmpty, "Bogus Dec 16, 2026 FOMC event must never exist")
    }

    func testVerifiedMacroCalendarRevised2027FOMCScheduleExactDates() throws {
        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt

        let expected2027: [(id: String, year: Int, month: Int, day: Int, hour: Int, minute: Int)] = [
            ("nfp_dec_2026", 2027, 1, 8, 13, 30),
            ("cpi_dec_2026", 2027, 1, 13, 13, 30),
            ("fomc_jan_2027", 2027, 1, 27, 19, 0),
            ("fomc_mar_2027", 2027, 3, 17, 18, 0),
            ("fomc_apr_2027", 2027, 4, 28, 18, 0),
            ("fomc_jun_2027", 2027, 6, 9, 18, 0),
            ("fomc_jul_2027", 2027, 7, 28, 18, 0),
            ("fomc_sep_2027", 2027, 9, 15, 18, 0),
            ("fomc_nov_2027", 2027, 11, 17, 19, 0)
        ]

        for spec in expected2027 {
            let ev = try XCTUnwrap(MacroEventSchedule.allEvents.first { $0.id == spec.id }, "Missing verified 2027 event \(spec.id)")
            let comps = utcCal.dateComponents([.year, .month, .day, .hour, .minute], from: ev.date)
            XCTAssertEqual(comps.year, spec.year)
            XCTAssertEqual(comps.month, spec.month)
            XCTAssertEqual(comps.day, spec.day)
            XCTAssertEqual(comps.hour, spec.hour)
            XCTAssertEqual(comps.minute, spec.minute)
        }
    }

    func testVerifiedMacroCalendarDefault168HourRecentWindowSurfacesDec9FOMCAndDec10CPI() throws {
        var comps = DateComponents()
        comps.calendar = Calendar(identifier: .gregorian)
        comps.timeZone = TimeZone(secondsFromGMT: 0)
        comps.year = 2026
        comps.month = 12
        comps.day = 12
        comps.hour = 12
        comps.minute = 0
        let dec12Noon = try XCTUnwrap(comps.date)

        let recent = MacroEventSchedule.recentEvents(from: dec12Noon)
        XCTAssertTrue(recent.contains { $0.id == "fomc_dec_2026" })
        XCTAssertTrue(recent.contains { $0.id == "cpi_nov_2026" })
        XCTAssertEqual(recent.first?.id, "cpi_nov_2026")

        let upcoming = MacroEventSchedule.upcomingEvents(from: dec12Noon)
        XCTAssertEqual(upcoming.first?.id, "ppi_nov_2026")
    }

    func testShockParametersSixFactorClampingProFlagsAndBackwardsCodable() throws {
        let creditOnly = ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 0, creditShockBps: 120, fxCarryShockPercent: 0)
        XCTAssertFalse(creditOnly.isNeutral)
        XCTAssertTrue(creditOnly.hasProShocks)
        XCTAssertTrue(creditOnly.compactSummary.contains("HY"))

        let carryOnly = ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 0, creditShockBps: 0, fxCarryShockPercent: -6.5)
        XCTAssertFalse(carryOnly.isNeutral)
        XCTAssertTrue(carryOnly.hasProShocks)
        XCTAssertTrue(carryOnly.compactSummary.contains("JPY"))

        let coreOnly = ShockParameters(rateShockBps: 50, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 0)
        XCTAssertFalse(coreOnly.isNeutral)
        XCTAssertFalse(coreOnly.hasProShocks)

        // Pro factor clamping bounds: credit (-100...250), fxCarry (-10...10)
        let over = ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 0, creditShockBps: 999, fxCarryShockPercent: 99)
        XCTAssertEqual(over.creditShockBps, 250.0, accuracy: 1e-9)
        XCTAssertEqual(over.fxCarryShockPercent, 10.0, accuracy: 1e-9)

        let under = ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 0, creditShockBps: -999, fxCarryShockPercent: -99)
        XCTAssertEqual(under.creditShockBps, -100.0, accuracy: 1e-9)
        XCTAssertEqual(under.fxCarryShockPercent, -10.0, accuracy: 1e-9)

        // Legacy 4-field JSON decodes credit & fxCarry as 0.0
        let legacy4F = Data("{\"rateShockBps\":75,\"oilShockPercent\":10,\"vixShockPoints\":8,\"dxyShockPercent\":3.0}".utf8)
        let decodedLegacy = try JSONDecoder().decode(ShockParameters.self, from: legacy4F)
        XCTAssertEqual(decodedLegacy.creditShockBps, 0.0, accuracy: 1e-9)
        XCTAssertEqual(decodedLegacy.fxCarryShockPercent, 0.0, accuracy: 1e-9)

        // Full 6-field Codable round-trip
        let full6F = ShockParameters(rateShockBps: 50, oilShockPercent: -10, vixShockPoints: 12, dxyShockPercent: 2.5, creditShockBps: 180, fxCarryShockPercent: -5.5)
        let encoded = try JSONEncoder().encode(full6F)
        let restored = try JSONDecoder().decode(ShockParameters.self, from: encoded)
        XCTAssertEqual(restored, full6F)
    }

    func testStressEngineCreditShockBpsWidensHYGAndRUTDrawdownsAndLiftsTreasuries() throws {
        let snapshot = SnapshotStore.baselineSnapshot()
        let creditStress = ShockParameters(
            rateShockBps: 0,
            oilShockPercent: 0,
            vixShockPoints: 0,
            dxyShockPercent: 0,
            creditShockBps: 200,
            fxCarryShockPercent: 0
        )
        let sim = StressEngine.simulate(snapshot: snapshot, shocks: creditStress)
        XCTAssertEqual(sim.impulses.count, 24)
        let byAsset = Dictionary(uniqueKeysWithValues: sim.impulses.map { ($0.asset, $0) })

        let hyg = try XCTUnwrap(byAsset[.hyg])
        let rut = try XCTUnwrap(byAsset[.rut])
        let lqd = try XCTUnwrap(byAsset[.lqd])
        let tlt = try XCTUnwrap(byAsset[.tlt])
        let vix = try XCTUnwrap(byAsset[.vix])

        XCTAssertLessThan(hyg.projectedReturnPercent, -8.0)
        XCTAssertLessThan(rut.projectedReturnPercent, -10.0)
        XCTAssertLessThan(lqd.projectedReturnPercent, -3.0)
        XCTAssertLessThan(hyg.creditContribution, -8.0)
        XCTAssertGreaterThan(tlt.projectedReturnPercent, 4.0)
        XCTAssertGreaterThan(vix.projectedAbsoluteChange, 6.0)
    }

    func testStressEngineFxCarryShockPercentMovesUSDJPYNikkeiAndNDX() throws {
        let snapshot = SnapshotStore.baselineSnapshot()
        let carryUnwind = ShockParameters(
            rateShockBps: 0,
            oilShockPercent: 0,
            vixShockPoints: 0,
            dxyShockPercent: 0,
            creditShockBps: 0,
            fxCarryShockPercent: -8.0
        )
        let sim = StressEngine.simulate(snapshot: snapshot, shocks: carryUnwind)
        let byAsset = Dictionary(uniqueKeysWithValues: sim.impulses.map { ($0.asset, $0) })

        let jpy = try XCTUnwrap(byAsset[.usdjpy])
        let nikkei = try XCTUnwrap(byAsset[.nikkei])
        let ndx = try XCTUnwrap(byAsset[.ndx])
        let sox = try XCTUnwrap(byAsset[.sox])
        let tlt = try XCTUnwrap(byAsset[.tlt])

        XCTAssertLessThan(jpy.projectedReturnPercent, -6.0)
        XCTAssertLessThan(nikkei.projectedReturnPercent, -5.0)
        XCTAssertLessThan(ndx.projectedReturnPercent, -4.0)
        XCTAssertLessThan(sox.projectedReturnPercent, -5.0)
        XCTAssertLessThan(nikkei.fxCarryContribution, -5.0)
        XCTAssertGreaterThan(tlt.projectedReturnPercent, 2.0)
    }

    func testStressEngineSixFactorExtremeCombinedShocksStayFiniteAcross24Assets() {
        let snapshot = SnapshotStore.baselineSnapshot()
        let maxStress = ShockParameters(
            rateShockBps: 150,
            oilShockPercent: 60,
            vixShockPoints: 35,
            dxyShockPercent: 10,
            creditShockBps: 250,
            fxCarryShockPercent: -10
        )
        let maxEase = ShockParameters(
            rateShockBps: -150,
            oilShockPercent: -40,
            vixShockPoints: -10,
            dxyShockPercent: -10,
            creditShockBps: -100,
            fxCarryShockPercent: 10
        )
        for shock in [maxStress, maxEase] {
            let sim = StressEngine.simulate(snapshot: snapshot, shocks: shock)
            XCTAssertEqual(sim.impulses.count, 24)
            for impulse in sim.impulses {
                XCTAssertTrue(impulse.projectedPrice.isFinite)
                XCTAssertGreaterThan(impulse.projectedPrice, 0.0)
                XCTAssertTrue(impulse.projectedReturnPercent.isFinite)
                XCTAssertTrue(impulse.creditContribution.isFinite)
                XCTAssertTrue(impulse.fxCarryContribution.isFinite)
            }
        }
    }

    func testStressEngineSingleFactorSensitivityReturnsFourSortedRowsForAll24Assets() throws {
        for asset in MacroAssetID.allCases {
            let rows = StressEngine.singleFactorSensitivity(for: asset)
            XCTAssertEqual(rows.count, 4, "\(asset.shortTicker) must have 4 canonical single-factor sensitivity rows")
            XCTAssertEqual(Set(rows.map(\.id)).count, 4)

            for idx in 0..<rows.count {
                let row = rows[idx]
                XCTAssertFalse(row.factor(isChinese: false).isEmpty)
                XCTAssertFalse(row.factor(isChinese: true).isEmpty)
                XCTAssertNotEqual(row.factor(isChinese: false), row.factor(isChinese: true))
                XCTAssertFalse(row.shockBadge.isEmpty)
                XCTAssertTrue(row.estimatedMovePercent.isFinite)
                XCTAssertFalse(row.shockParams.isNeutral)
                if idx > 0 {
                    XCTAssertGreaterThanOrEqual(
                        abs(rows[idx - 1].estimatedMovePercent) + 1e-6,
                        abs(row.estimatedMovePercent)
                    )
                }
            }
        }

        let tltTop = try XCTUnwrap(StressEngine.singleFactorSensitivity(for: .tlt).first)
        XCTAssertEqual(tltTop.id, "rate_50bp")
        XCTAssertLessThan(tltTop.estimatedMovePercent, -5.0)

        let eurTop = try XCTUnwrap(StressEngine.singleFactorSensitivity(for: .eurusd).first)
        XCTAssertEqual(eurTop.id, "dxy_2pct")
        XCTAssertLessThan(eurTop.estimatedMovePercent, -1.0)

        let wtiTop = try XCTUnwrap(StressEngine.singleFactorSensitivity(for: .wti).first)
        XCTAssertEqual(wtiTop.id, "oil_10pct")
        XCTAssertGreaterThan(wtiTop.estimatedMovePercent, 8.0)
    }

    func testStressEngineMatchHistoricalAnalogsNeutralReturnsThreeBaselineEpisodes() {
        let neutralAnalogs = StressEngine.matchHistoricalAnalogs(for: .neutral)
        XCTAssertEqual(neutralAnalogs.count, 3)
        XCTAssertEqual(neutralAnalogs.map(\.id), ["analog_2022_inflation", "analog_2024_yen_carry", "analog_2023_banks"])
        for analog in neutralAnalogs {
            XCTAssertTrue((0...99).contains(analog.matchPercent))
            XCTAssertFalse(analog.yearLabel.isEmpty)
            XCTAssertFalse(analog.title(isChinese: false).isEmpty)
            XCTAssertFalse(analog.title(isChinese: true).isEmpty)
            XCTAssertNotEqual(analog.title(isChinese: false), analog.title(isChinese: true))
            XCTAssertFalse(analog.lesson(isChinese: false).isEmpty)
            XCTAssertFalse(analog.lesson(isChinese: true).isEmpty)
            XCTAssertFalse(analog.keyWinners.isEmpty)
            XCTAssertFalse(analog.keyLosers.isEmpty)
            XCTAssertFalse(analog.referenceShocks.isNeutral)
        }
    }

    func testStressEngineMatchHistoricalAnalogsNonNeutralReturnsSixSortedAndExactCrisesHit90Plus() throws {
        let rates2022 = try XCTUnwrap(StressEngine.historicalCrises.first { $0.id == "crisis_2022_rates" })
        let matches2022 = StressEngine.matchHistoricalAnalogs(for: rates2022.shocks)
        XCTAssertEqual(matches2022.count, 6)
        for idx in 1..<matches2022.count {
            XCTAssertGreaterThanOrEqual(matches2022[idx - 1].matchPercent, matches2022[idx].matchPercent)
        }
        XCTAssertEqual(matches2022.first?.id, "analog_2022_inflation")
        XCTAssertGreaterThanOrEqual(matches2022.first?.matchPercent ?? 0, 90)

        let yen2024 = try XCTUnwrap(StressEngine.historicalCrises.first { $0.id == "crisis_2024_yen_carry" })
        let matches2024 = StressEngine.matchHistoricalAnalogs(for: yen2024.shocks)
        XCTAssertEqual(matches2024.count, 6)
        XCTAssertEqual(matches2024.first?.id, "analog_2024_yen_carry")
        XCTAssertGreaterThanOrEqual(matches2024.first?.matchPercent ?? 0, 90)

        let covid2020 = try XCTUnwrap(StressEngine.historicalCrises.first { $0.id == "crisis_2020_covid" })
        let matches2020 = StressEngine.matchHistoricalAnalogs(for: covid2020.shocks)
        XCTAssertEqual(matches2020.count, 6)
        XCTAssertEqual(matches2020.first?.id, "analog_2020_covid")
        XCTAssertGreaterThanOrEqual(matches2020.first?.matchPercent ?? 0, 90)
    }

    func testStressEngineMatchHistoricalAnalogsAllSixCanonicalArchetypesSelfMatch() throws {
        let seed = StressEngine.matchHistoricalAnalogs(
            for: ShockParameters(rateShockBps: 50, oilShockPercent: 10, vixShockPoints: 10, dxyShockPercent: 2)
        )
        XCTAssertEqual(seed.count, 6)

        for episode in seed {
            let selfRanked = StressEngine.matchHistoricalAnalogs(for: episode.referenceShocks)
            XCTAssertEqual(selfRanked.count, 6)
            let top = try XCTUnwrap(selfRanked.first)
            XCTAssertEqual(top.id, episode.id, "Episode \(episode.id) should self-match #1")
            XCTAssertGreaterThanOrEqual(top.matchPercent, 95)
        }
    }

    func testStressEngineCausalTransmissionChainThreeStagesForNeutralAndAllSixFactors() {
        let baseline = SnapshotStore.baselineSnapshot()

        // Neutral across all 4 macro quadrants
        for (_, snap) in makeQuadrantSnapshots() {
            let sim = StressEngine.simulate(snapshot: snap, shocks: .neutral)
            let chain = StressEngine.causalTransmissionChain(for: .neutral, simulation: sim)
            XCTAssertEqual(chain.count, 3)
            XCTAssertEqual(chain.map(\.stageIndex), [0, 1, 2])
            for node in chain {
                XCTAssertFalse(node.title(isChinese: false).isEmpty)
                XCTAssertFalse(node.title(isChinese: true).isEmpty)
                XCTAssertNotEqual(node.title(isChinese: false), node.title(isChinese: true))
                XCTAssertFalse(node.detail(isChinese: false).isEmpty)
                XCTAssertFalse(node.detail(isChinese: true).isEmpty)
                XCTAssertFalse(node.linkedAssets.isEmpty)
            }
        }

        // Dominant positive & negative shocks for all 6 factors
        let dominantCases: [ShockParameters] = [
            ShockParameters(rateShockBps: 100, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 0),
            ShockParameters(rateShockBps: -100, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 0),
            ShockParameters(rateShockBps: 0, oilShockPercent: 45, vixShockPoints: 0, dxyShockPercent: 0),
            ShockParameters(rateShockBps: 0, oilShockPercent: -30, vixShockPoints: 0, dxyShockPercent: 0),
            ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 28, dxyShockPercent: 0),
            ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: -8, dxyShockPercent: 0),
            ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 8.0),
            ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: -8.0),
            ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 0, creditShockBps: 200, fxCarryShockPercent: 0),
            ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 0, creditShockBps: -80, fxCarryShockPercent: 0),
            ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 0, creditShockBps: 0, fxCarryShockPercent: -8.0),
            ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 0, creditShockBps: 0, fxCarryShockPercent: 8.0)
        ]

        for shock in dominantCases {
            let sim = StressEngine.simulate(snapshot: baseline, shocks: shock)
            let chain = StressEngine.causalTransmissionChain(for: shock, simulation: sim)
            XCTAssertEqual(chain.count, 3)
            XCTAssertEqual(chain.map(\.stageIndex), [0, 1, 2])
            XCTAssertEqual(Set(chain.map(\.id)).count, 3)
            for node in chain {
                XCTAssertFalse(node.title(isChinese: false).isEmpty)
                XCTAssertFalse(node.title(isChinese: true).isEmpty)
                XCTAssertFalse(node.detail(isChinese: false).isEmpty)
                XCTAssertFalse(node.detail(isChinese: true).isEmpty)
                XCTAssertFalse(node.linkedAssets.isEmpty)
            }
        }
    }

    func testStressEnginePortfolioTiltSolutionsThreeTemplatesAndExactImprovementDelta() throws {
        let snapshot = SnapshotStore.baselineSnapshot()
        let rates2022 = try XCTUnwrap(StressEngine.historicalCrises.first { $0.id == "crisis_2022_rates" })
        let sim = StressEngine.simulate(snapshot: snapshot, shocks: rates2022.shocks)

        let aggressive = EducationalAssetMix(equitiesTech: 65, goldCommodities: 5, treasuriesCash: 5, digitalAssets: 25)
        let currentImpact = StressEngine.simulateEducationalMix(mix: aggressive, simulation: sim).totalImpactPercent
        let solutions = StressEngine.portfolioTiltSolutions(currentMix: aggressive, simulation: sim)

        XCTAssertEqual(solutions.count, 3)
        XCTAssertEqual(solutions.map(\.id), ["defensive_shield", "balanced_all_weather", "opportunistic_convexity"])

        for sol in solutions {
            XCTAssertEqual(sol.suggestedMix.totalWeight, 100.0, accuracy: 1e-6)
            XCTAssertFalse(sol.style(isChinese: false).isEmpty)
            XCTAssertFalse(sol.style(isChinese: true).isEmpty)
            XCTAssertNotEqual(sol.style(isChinese: false), sol.style(isChinese: true))
            XCTAssertFalse(sol.rationale(isChinese: false).isEmpty)
            XCTAssertFalse(sol.rationale(isChinese: true).isEmpty)
            XCTAssertEqual(sol.improvementVsCurrentPercent, sol.projectedImpactPercent - currentImpact, accuracy: 1e-9)
        }

        let defensive = try XCTUnwrap(solutions.first { $0.id == "defensive_shield" })
        XCTAssertGreaterThan(defensive.improvementVsCurrentPercent, 0.0)
    }

    func testScenarioComparisonEngineSixFactorLiveFadersAndExpandedNonAllocatableGauges() throws {
        let snapshot = SnapshotStore.baselineSnapshot()
        let proShocks = ShockParameters(
            rateShockBps: -20,
            oilShockPercent: -10,
            vixShockPoints: 18,
            dxyShockPercent: -3.0,
            creditShockBps: 180,
            fxCarryShockPercent: -8.0
        )
        let options = ScenarioComparisonEngine.allOptions(currentShocks: proShocks, savedScenarios: [])
        let liveOpt = try XCTUnwrap(options.first { $0.id == ScenarioComparisonEngine.currentFadersOptionID })
        let hawk = try XCTUnwrap(options.first { $0.id == "hawkish_repricing" })

        let result = ScenarioComparisonEngine.compare(snapshot: snapshot, mix: .balancedDefault, optionA: liveOpt, optionB: hawk)
        XCTAssertEqual(result.assetDeltas.count, 24)
        XCTAssertEqual(result.simA.shocks.creditShockBps, 180.0, accuracy: 1e-9)
        XCTAssertEqual(result.simA.shocks.fxCarryShockPercent, -8.0, accuracy: 1e-9)

        let hedge = try XCTUnwrap(result.asymmetricHedgeAsset)
        let excluded: Set<MacroAssetID> = [.us10y, .us3m, .vix, .usdjpy, .eurusd, .usdcny]
        XCTAssertFalse(excluded.contains(hedge))
    }

    func testMacroAlertMetricTwentySevenMetricsAndGoldSilverRatioFormatting() throws {
        XCTAssertEqual(MacroAlertMetric.allCases.count, 27)
        XCTAssertEqual(MacroAlertMetric.goldSilverRatio.shortCode, "AU/AG")
        XCTAssertEqual(MacroAlertMetric.goldSilverRatio.linkedAsset, .silver)
        XCTAssertEqual(MacroAlertMetric.goldSilverRatio.formatValue(85.0), "85.0x")

        let baseline = SnapshotStore.baselineSnapshot()
        let assessment = RegimeEngine.evaluate(snapshot: baseline)
        let ratio = MacroAlertEngine.currentValue(for: .goldSilverRatio, snapshot: baseline, assessment: assessment)
        XCTAssertEqual(ratio, 3660.10 / 43.68, accuracy: 1e-4)

        let highRatioRule = MacroAlertRule(
            id: "test_au_ag_high",
            metric: .goldSilverRatio,
            direction: .aboveOrEqual,
            threshold: 80.0,
            titleEN: "Gold/Silver Defensive",
            titleZH: "金银比避险高位"
        )
        let eval = try XCTUnwrap(
            MacroAlertEngine.evaluate(rules: [highRatioRule], snapshot: baseline, assessment: assessment).first
        )
        XCTAssertTrue(eval.isTriggered)
        XCTAssertEqual(eval.formattedCurrent, "83.8x")
        XCTAssertEqual(eval.linkedAsset, .silver)
    }

    func testMacroPulseChangelogV104CurrentVersionAndFiveHighlights() throws {
        XCTAssertEqual(MacroPulseChangelog.currentVersion, "1.05")
        let v104 = try XCTUnwrap(MacroPulseChangelog.releases.first { $0.id == "release_1_04" })
        XCTAssertEqual(v104.id, "release_1_04")
        XCTAssertEqual(v104.version, "1.04")
        XCTAssertEqual(v104.releaseDate, "2026-12-12")
        XCTAssertEqual(v104.highlights.count, 5)
        XCTAssertTrue(v104.summaryEN.contains("24"))
        XCTAssertTrue(v104.summaryZH.contains("24"))
        XCTAssertEqual(MacroPulseChangelog.releases.map(\.version), ["1.05", "1.04", "1.03", "1.02", "1.01", "1.00"])
    }

    func testObsidianThemeCategoryAccentCoversAllSevenCategoriesIncludingCredit() {
        let darkTraits = UITraitCollection(userInterfaceStyle: .dark)
        let lightTraits = UITraitCollection(userInterfaceStyle: .light)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0

        for cat in AssetCategory.allCases {
            let color = ObsidianTheme.categoryAccent(cat)
            let darkResolved = UIColor(color).resolvedColor(with: darkTraits)
            XCTAssertTrue(darkResolved.getRed(&r, green: &g, blue: &b, alpha: &a))
            XCTAssertGreaterThan(r + g + b, 0.20, "Dark accent for \(cat.rawValue) must never be pure black")

            let lightResolved = UIColor(color).resolvedColor(with: lightTraits)
            XCTAssertTrue(lightResolved.getRed(&r, green: &g, blue: &b, alpha: &a))
            XCTAssertGreaterThan(a, 0.90)
        }
    }

    @MainActor
    func testViewModelPeerAssetNavigationStackDrillPopAndClearOnDismiss() {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        XCTAssertTrue(vm.assetNavigationStack.isEmpty)

        vm.selectAsset(.us10y)
        XCTAssertEqual(vm.selectedAsset, .us10y)
        XCTAssertTrue(vm.assetNavigationStack.isEmpty)

        // Drilling into self is a safe no-op
        vm.drillIntoPeerAsset(.us10y)
        XCTAssertEqual(vm.selectedAsset, .us10y)
        XCTAssertTrue(vm.assetNavigationStack.isEmpty)

        // Recursive drill: US10Y -> TLT -> LQD
        vm.drillIntoPeerAsset(.tlt)
        XCTAssertEqual(vm.selectedAsset, .tlt)
        XCTAssertEqual(vm.assetNavigationStack, [.us10y])

        vm.drillIntoPeerAsset(.lqd)
        XCTAssertEqual(vm.selectedAsset, .lqd)
        XCTAssertEqual(vm.assetNavigationStack, [.us10y, .tlt])

        // Pop step-by-step
        vm.popPeerAsset()
        XCTAssertEqual(vm.selectedAsset, .tlt)
        XCTAssertEqual(vm.assetNavigationStack, [.us10y])

        // Dismissing sheet clears stack automatically
        vm.selectedAsset = nil
        XCTAssertTrue(vm.assetNavigationStack.isEmpty)
    }

    @MainActor
    func testViewModelDeepLinkTwentyFourAssetExpandedTickers() throws {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        let cases: [(String, MacroAssetID)] = [
            ("macropulse://asset/SILVER", .silver),
            ("macropulse://asset/NIKKEI", .nikkei),
            ("macropulse://asset/TIP", .tip),
            ("macropulse://asset/LQD", .lqd),
            ("macropulse://asset/EURUSD", .eurusd),
            ("macropulse://asset/USDCNY", .usdcny),
            ("macropulse://asset/NATGAS", .natgas),
            ("macropulse://asset/RUT", .rut),
            ("macropulse://asset/EUR/USD", .eurusd)
        ]

        for (rawURL, expectedAsset) in cases {
            vm.selectedTab = .calendar
            vm.selectedAsset = nil
            let url = try XCTUnwrap(URL(string: rawURL))
            vm.handleDeepLink(url)
            XCTAssertEqual(vm.selectedTab, .radar, "Deep link \(rawURL) should switch to Radar")
            XCTAssertEqual(vm.selectedAsset, expectedAsset, "Deep link \(rawURL) should select \(expectedAsset.shortTicker)")
        }
    }

    @MainActor
    func testViewModelSixFactorProShockSettersAndClamping() {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.applyPreset(StressEngine.presets[0])
        XCTAssertNotNil(vm.activePresetID)

        vm.setCreditShock(175.0)
        XCTAssertEqual(vm.shocks.creditShockBps, 175.0, accuracy: 1e-9)
        XCTAssertNil(vm.activePresetID)

        vm.setCreditShock(999.0)
        XCTAssertEqual(vm.shocks.creditShockBps, 250.0, accuracy: 1e-9)

        vm.setFxCarryShock(-7.5)
        XCTAssertEqual(vm.shocks.fxCarryShockPercent, -7.5, accuracy: 1e-9)

        vm.setFxCarryShock(-99.0)
        XCTAssertEqual(vm.shocks.fxCarryShockPercent, -10.0, accuracy: 1e-9)

        XCTAssertEqual(vm.historicalAnalogs.count, 6)
        XCTAssertEqual(vm.transmissionChain.count, 3)
        XCTAssertEqual(vm.portfolioTiltSolutions.count, 3)
    }

    @MainActor
    func testViewModelApplyHistoricalAnalogAndPortfolioTiltSolution() throws {
        let priorMixWeights = SnapshotStore.loadEducationalMixWeights()
        defer {
            if let priorMixWeights {
                SnapshotStore.saveEducationalMixWeights(priorMixWeights)
            } else {
                UserDefaults.standard.removeObject(forKey: "com.kzg.macropulse.educationalMix.v1")
            }
        }

        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.isCompareModeEnabled = true

        let analog = try XCTUnwrap(vm.historicalAnalogs.first)
        vm.applyHistoricalAnalog(analog)
        XCTAssertEqual(vm.shocks, analog.referenceShocks)
        XCTAssertFalse(vm.isCompareModeEnabled)
        XCTAssertNotNil(vm.activeCatalystTitle)
        XCTAssertNotNil(vm.activeCatalystRationale)

        let solution = try XCTUnwrap(vm.portfolioTiltSolutions.first { $0.id == "defensive_shield" })
        vm.applyEducationalMixSolution(solution)
        XCTAssertEqual(vm.educationalMix, solution.suggestedMix)
        XCTAssertEqual(vm.educationalMix.totalWeight, 100.0, accuracy: 1e-6)
    }

    @MainActor
    func testViewModelApplyFactorSensitivityShockSwitchesToStressTab() throws {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.selectedTab = .radar
        vm.selectedAsset = .tlt

        let topFactor = try XCTUnwrap(StressEngine.singleFactorSensitivity(for: .tlt).first)
        vm.applyFactorSensitivityShock(topFactor, for: .tlt)

        XCTAssertNil(vm.selectedAsset)
        XCTAssertEqual(vm.selectedTab, .stress)
        XCTAssertEqual(vm.shocks, topFactor.shockParams)
        XCTAssertTrue(vm.activeCatalystTitle?.contains("TLT") ?? false)
    }

    @MainActor
    func testViewModelRecentEventsUses168HourWindowAndQuadrantEncyclopediaSelection() {
        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        XCTAssertNil(vm.selectedEncyclopediaRegime)

        for regime in MacroRegime.allCases {
            vm.selectedEncyclopediaRegime = regime
            XCTAssertEqual(vm.selectedEncyclopediaRegime, regime)
        }
        vm.selectedEncyclopediaRegime = nil
        XCTAssertNil(vm.selectedEncyclopediaRegime)

        let now = Date()
        for event in vm.recentEvents {
            XCTAssertLessThanOrEqual(event.date, now.addingTimeInterval(5.0))
        }
    }

    func testL10nV104BilingualKeysNonEmptyAndDistinct() {
        let en = L10n(isChinese: false)
        let zh = L10n(isChinese: true)

        XCTAssertEqual(en.assetCategoryAll, "All (24)")
        XCTAssertEqual(zh.assetCategoryAll, "全部 24 项")
        XCTAssertFalse(en.detailRsiLabel.isEmpty)
        XCTAssertFalse(zh.detailRsiLabel.isEmpty)

        let distinctPairs: [(String, String)] = [
            (en.quadrantEncyclopediaTitle, zh.quadrantEncyclopediaTitle),
            (en.quadrantFavoredAssets, zh.quadrantFavoredAssets),
            (en.quadrantVulnerableAssets, zh.quadrantVulnerableAssets),
            (en.quadrantWatchTriggers, zh.quadrantWatchTriggers),
            (en.quadrantHistoricalShare, zh.quadrantHistoricalShare),
            (en.detailStatExtremesTitle, zh.detailStatExtremesTitle),
            (en.detailZScoreLabel, zh.detailZScoreLabel),
            (en.detailAnnVolLabel, zh.detailAnnVolLabel),
            (en.detailPeerWebTitle, zh.detailPeerWebTitle),
            (en.detailPeerWebHint, zh.detailPeerWebHint),
            (en.detailMacroSensitivityTitle, zh.detailMacroSensitivityTitle),
            (en.detailBackToPrevAsset, zh.detailBackToPrevAsset),
            (en.stressProVariablesToggle, zh.stressProVariablesToggle),
            (en.stressCreditSpreadLabel, zh.stressCreditSpreadLabel),
            (en.stressFxCarryLabel, zh.stressFxCarryLabel),
            (en.analogRadarTitle, zh.analogRadarTitle),
            (en.analogMatchBadge, zh.analogMatchBadge),
            (en.analogApplyButton, zh.analogApplyButton),
            (en.transmissionChainTitle, zh.transmissionChainTitle),
            (en.transmissionTapNodeHint, zh.transmissionTapNodeHint),
            (en.tiltSolutionsTitle, zh.tiltSolutionsTitle),
            (en.tiltApplyMixButton, zh.tiltApplyMixButton),
            (en.calendarRecentWindow7D, zh.calendarRecentWindow7D)
        ]

        for (lhs, rhs) in distinctPairs {
            XCTAssertFalse(lhs.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            XCTAssertFalse(rhs.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            XCTAssertNotEqual(lhs, rhs)
        }
    }

    func testSynthesizedFallbackHistoryCoversAllEightNewV104Benchmarks() {
        let now = Date(timeIntervalSince1970: 1_796_995_800)
        let expandedEight: [MacroAssetID] = [.tip, .lqd, .eurusd, .usdcny, .silver, .natgas, .rut, .nikkei]
        for asset in expandedEight {
            let quote = SnapshotStore.baselineQuote(for: asset, now: now)
            for tf in ChartTimeframe.allCases {
                let series = MacroDataService.synthesizedFallbackHistory(for: asset, timeframe: tf, anchorQuote: quote, now: now)
                XCTAssertGreaterThanOrEqual(series.count, 20)
                XCTAssertEqual(series.last?.close ?? 0.0, quote.price, accuracy: 1e-6)
                XCTAssertTrue(series.allSatisfy { $0.close.isFinite && $0.close > 0.0 })
            }
        }
    }

    // MARK: - v1.05 Tests: Multi-Currency Overlay, Regime History Ledger, Watchlist Desks, Risk Budget & ViewModel

    func testDisplayCurrencyMetadataAllFourCasesComplete() {
        XCTAssertEqual(DisplayCurrency.allCases, [.usd, .cny, .jpy, .eur])
        let codes = DisplayCurrency.allCases.map(\.code)
        XCTAssertEqual(codes, ["USD", "CNY", "JPY", "EUR"])
        let symbols = DisplayCurrency.allCases.map(\.symbol)
        XCTAssertEqual(symbols, ["$", "¥", "JP¥", "€"])

        for currency in DisplayCurrency.allCases {
            XCTAssertEqual(currency.id, currency.rawValue)
            let en = currency.label(isChinese: false)
            let zh = currency.label(isChinese: true)
            XCTAssertEqual(en, currency.code)
            XCTAssertFalse(zh.isEmpty)
            XCTAssertNotEqual(en, zh)
        }
    }

    func testDisplayCurrencyCodableRoundTrip() throws {
        let data = try JSONEncoder().encode(DisplayCurrency.allCases)
        let decoded = try JSONDecoder().decode([DisplayCurrency].self, from: data)
        XCTAssertEqual(decoded, DisplayCurrency.allCases)
    }

    func testCurrencyConversionSupportedAssetsExactElevenAndExcludesRatesVolIndices() {
        let expected: Set<MacroAssetID> = [
            .gold, .silver, .wti, .natgas, .copper,
            .btc, .eth, .tlt, .lqd, .hyg, .tip
        ]
        XCTAssertEqual(CurrencyConversionEngine.supportedAssets.count, 11)
        XCTAssertEqual(CurrencyConversionEngine.supportedAssets, expected)

        for asset in expected {
            XCTAssertTrue(CurrencyConversionEngine.supports(asset))
        }
        let unsupported: [MacroAssetID] = [
            .us10y, .us3m, .vix, .dxy, .spx, .ndx, .sox,
            .hstech, .rut, .nikkei, .usdjpy, .usdcny, .eurusd
        ]
        for asset in unsupported {
            XCTAssertFalse(CurrencyConversionEngine.supports(asset))
        }
    }

    func testCurrencyConversionRatePerUSDLiveQuotesAndEURInverse() {
        let snapshot = makeNeutralSixteenSnapshot(overrides: [
            .usdcny: (6.72, 0.0, 0.0),
            .usdjpy: (155.5, 0.0, 0.0),
            .eurusd: (1.10, 0.0, 0.0)
        ])
        XCTAssertEqual(CurrencyConversionEngine.ratePerUSD(for: .usd, snapshot: snapshot), 1.0, accuracy: 1e-9)
        XCTAssertEqual(CurrencyConversionEngine.ratePerUSD(for: .cny, snapshot: snapshot), 6.72, accuracy: 1e-9)
        XCTAssertEqual(CurrencyConversionEngine.ratePerUSD(for: .jpy, snapshot: snapshot), 155.5, accuracy: 1e-9)
        XCTAssertEqual(CurrencyConversionEngine.ratePerUSD(for: .eur, snapshot: snapshot), 1.0 / 1.10, accuracy: 1e-9)
    }

    func testCurrencyConversionRatePerUSDEURFloorAndNonPositiveFallback() {
        let extremeSnapshot = makeNeutralSixteenSnapshot(overrides: [
            .usdcny: (0.0, 0.0, 0.0),
            .usdjpy: (-10.0, 0.0, 0.0),
            .eurusd: (0.05, 0.0, 0.0)
        ])
        XCTAssertEqual(
            CurrencyConversionEngine.ratePerUSD(for: .cny, snapshot: extremeSnapshot),
            MacroAssetID.usdcny.fallbackPrice,
            accuracy: 1e-9
        )
        XCTAssertEqual(
            CurrencyConversionEngine.ratePerUSD(for: .jpy, snapshot: extremeSnapshot),
            MacroAssetID.usdjpy.fallbackPrice,
            accuracy: 1e-9
        )
        XCTAssertEqual(
            CurrencyConversionEngine.ratePerUSD(for: .eur, snapshot: extremeSnapshot),
            5.0,
            accuracy: 1e-9
        )

        let emptySnapshot = MarketSnapshot(quotes: [], updatedAt: Date(), freshness: .baseline, liveCount: 0, totalCount: 0)
        XCTAssertEqual(
            CurrencyConversionEngine.ratePerUSD(for: .cny, snapshot: emptySnapshot),
            MacroAssetID.usdcny.fallbackPrice,
            accuracy: 1e-9
        )
        XCTAssertEqual(
            CurrencyConversionEngine.ratePerUSD(for: .jpy, snapshot: emptySnapshot),
            MacroAssetID.usdjpy.fallbackPrice,
            accuracy: 1e-9
        )
        XCTAssertEqual(
            CurrencyConversionEngine.ratePerUSD(for: .eur, snapshot: emptySnapshot),
            1.0 / MacroAssetID.eurusd.fallbackPrice,
            accuracy: 1e-9
        )
    }

    func testCurrencyConversionGoldCNYPerGramExactBaseline() {
        XCTAssertEqual(CurrencyConversionEngine.troyOunceGrams, 31.1034768, accuracy: 1e-9)
        let baseline = SnapshotStore.baselineSnapshot()
        let result = CurrencyConversionEngine.convert(
            asset: .gold,
            priceUSD: MacroAssetID.gold.fallbackPrice,
            snapshot: baseline,
            to: .cny
        )
        XCTAssertEqual(result.currency, .cny)
        XCTAssertEqual(result.convertedPrice, 3660.10 * 6.6762, accuracy: 1e-4)
        XCTAssertEqual(result.formattedPrice, "¥24,436")
        XCTAssertEqual(result.fxRateCaption, "FX 6.68 CNY/USD")
        XCTAssertEqual(result.gramPriceFormatted, "¥785.6/克")
        XCTAssertEqual(result.gramPriceEN, "¥785.6/g")
        XCTAssertEqual(result.gramCaption(isChinese: true), "¥785.6/克")
        XCTAssertEqual(result.gramCaption(isChinese: false), "¥785.6/g")
    }

    func testCurrencyConversionSilverCNYPerGramTwoDecimals() {
        let baseline = SnapshotStore.baselineSnapshot()
        let result = CurrencyConversionEngine.convert(
            asset: .silver,
            priceUSD: MacroAssetID.silver.fallbackPrice,
            snapshot: baseline,
            to: .cny
        )
        XCTAssertEqual(result.currency, .cny)
        XCTAssertTrue(result.formattedPrice.hasPrefix("¥"))
        XCTAssertNotNil(result.gramPriceFormatted)
        XCTAssertNotNil(result.gramPriceEN)
        XCTAssertEqual(result.gramPriceFormatted, "¥9.38/克")
        XCTAssertEqual(result.gramPriceEN, "¥9.38/g")
        XCTAssertEqual(result.gramCaption(isChinese: true), "¥9.38/克")
        XCTAssertEqual(result.gramCaption(isChinese: false), "¥9.38/g")
    }

    func testCurrencyConversionGramPriceNilForNonPreciousAndNonCNY() {
        let baseline = SnapshotStore.baselineSnapshot()
        for asset in [MacroAssetID.btc, .wti, .tlt, .eth, .copper, .natgas, .lqd, .hyg, .tip] {
            let res = CurrencyConversionEngine.convert(asset: asset, priceUSD: asset.fallbackPrice, snapshot: baseline, to: .cny)
            XCTAssertNil(res.gramPriceFormatted, "\(asset.shortTicker) in CNY must not emit gram price")
            XCTAssertNil(res.gramPriceEN, "\(asset.shortTicker) in CNY must not emit EN gram price")
            XCTAssertNil(res.gramCaption(isChinese: true))
            XCTAssertNil(res.gramCaption(isChinese: false))
        }
        for asset in [MacroAssetID.gold, .silver] {
            for currency in [DisplayCurrency.usd, .jpy, .eur] {
                let res = CurrencyConversionEngine.convert(asset: asset, priceUSD: asset.fallbackPrice, snapshot: baseline, to: currency)
                XCTAssertNil(res.gramPriceFormatted, "\(asset.shortTicker) in \(currency.code) must not emit gram price")
                XCTAssertNil(res.gramPriceEN)
            }
        }
    }

    func testCurrencyConversionFormattingCommaGroupingDecimalsAndJPYZeroDecimal() {
        let baseline = SnapshotStore.baselineSnapshot()

        let btcUSD = CurrencyConversionEngine.convert(asset: .btc, priceUSD: 51906.14, snapshot: baseline, to: .usd)
        XCTAssertEqual(btcUSD.formattedPrice, "$51,906")
        XCTAssertEqual(btcUSD.fxRateCaption, "1:1 USD")

        let ethUSD = CurrencyConversionEngine.convert(asset: .eth, priceUSD: 1414.59, snapshot: baseline, to: .usd)
        XCTAssertEqual(ethUSD.formattedPrice, "$1,414.6")

        let wtiUSD = CurrencyConversionEngine.convert(asset: .wti, priceUSD: 82.39, snapshot: baseline, to: .usd)
        XCTAssertEqual(wtiUSD.formattedPrice, "$82.39")

        let goldJPY = CurrencyConversionEngine.convert(asset: .gold, priceUSD: 3660.10, snapshot: baseline, to: .jpy)
        XCTAssertEqual(goldJPY.formattedPrice, "JP¥590,045")
        XCTAssertFalse(goldJPY.formattedPrice.contains("."))
        XCTAssertTrue(goldJPY.formattedPrice.contains(","))
        XCTAssertEqual(goldJPY.fxRateCaption, "FX 161.2 JPY/USD")

        let silverJPY = CurrencyConversionEngine.convert(asset: .silver, priceUSD: 43.68, snapshot: baseline, to: .jpy)
        XCTAssertEqual(silverJPY.formattedPrice, "JP¥7,042")
        XCTAssertFalse(silverJPY.formattedPrice.contains("."))

        let copperJPY = CurrencyConversionEngine.convert(asset: .copper, priceUSD: 5.45, snapshot: baseline, to: .jpy)
        XCTAssertEqual(copperJPY.formattedPrice, "JP¥878.59")

        let silverEUR = CurrencyConversionEngine.convert(asset: .silver, priceUSD: 43.68, snapshot: baseline, to: .eur)
        XCTAssertEqual(silverEUR.formattedPrice, "€40.48")
        XCTAssertEqual(silverEUR.fxRateCaption, "FX 0.927 EUR/USD")

        let nanResult = CurrencyConversionEngine.convert(asset: .gold, priceUSD: .nan, snapshot: baseline, to: .usd)
        XCTAssertTrue(nanResult.convertedPrice.isFinite)
        XCTAssertEqual(nanResult.convertedPrice, 0.0, accuracy: 1e-9)
    }

    func testRegimeHistoryStoreDayKeyStrictUTCFormatting() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? TimeZone.current

        let justBeforeMidnight = try XCTUnwrap(
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 23, minute: 59, second: 59))
        )
        let justAfterMidnight = try XCTUnwrap(
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 0, minute: 0, second: 1))
        )
        XCTAssertEqual(RegimeHistoryStore.dayKey(for: justBeforeMidnight), "2026-12-14")
        XCTAssertEqual(RegimeHistoryStore.dayKey(for: justAfterMidnight), "2026-12-15")
    }

    func testRegimeHistoryStoreSaveLoadRoundTripAndSortingNewestFirst() throws {
        let suiteName = "com.kzg.macropulse.tests.ledger.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let baseDate = Date(timeIntervalSince1970: 1_797_300_000)
        let e1 = makeLedgerEntry(dayKey: "2026-12-10", date: baseDate.addingTimeInterval(-5 * 86_400), regime: .reflation, liq: 48, gro: 12, str: 42)
        let e2 = makeLedgerEntry(dayKey: "2026-12-15", date: baseDate, regime: .panicFlush, liq: 32, gro: -18, str: 74)
        let e3 = makeLedgerEntry(dayKey: "2026-12-12", date: baseDate.addingTimeInterval(-3 * 86_400), regime: .stagflation, liq: 40, gro: -6, str: 58)

        RegimeHistoryStore.save([e1, e2, e3], defaults: defaults)
        let loaded = RegimeHistoryStore.load(defaults: defaults)

        XCTAssertEqual(loaded.count, 3)
        XCTAssertEqual(loaded.map(\.dayKey), ["2026-12-15", "2026-12-12", "2026-12-10"])
        XCTAssertEqual(loaded[0].id, "2026-12-15")
        XCTAssertEqual(loaded[0].regime, .panicFlush)
        XCTAssertEqual(loaded[0].stressScore, 74.0, accuracy: 1e-6)
        XCTAssertEqual(loaded[1].regime, .stagflation)
        XCTAssertEqual(loaded[2].regime, .reflation)
    }

    func testRegimeHistoryStoreCorruptedDataReturnsEmptyArray() throws {
        let suiteName = "com.kzg.macropulse.tests.ledgerCorrupt.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        SnapshotStore.saveRegimeLedgerData(Data("{not valid json".utf8), defaults: defaults)
        let loaded = RegimeHistoryStore.load(defaults: defaults)
        XCTAssertTrue(loaded.isEmpty)
    }

    func testRegimeHistoryStoreRecordEmptySeedsFourPriorCheckpointsPlusToday() throws {
        let suiteName = "com.kzg.macropulse.tests.ledgerSeed.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let now = Date(timeIntervalSince1970: 1_797_312_000)
        let baseline = SnapshotStore.baselineSnapshot(now: now)
        let assessment = RegimeEngine.evaluate(snapshot: baseline, now: now)

        let entries = RegimeHistoryStore.record(
            snapshot: baseline,
            assessment: assessment,
            now: now,
            existing: nil,
            defaults: defaults
        )

        XCTAssertEqual(entries.count, 5, "Empty ledger should seed 4 prior checkpoints plus today")
        XCTAssertEqual(Set(entries.map(\.dayKey)).count, 5)
        XCTAssertEqual(entries.map(\.dayKey), entries.map(\.dayKey).sorted(by: >))
        XCTAssertEqual(entries.first?.dayKey, RegimeHistoryStore.dayKey(for: now))
        XCTAssertEqual(entries.first?.regime, assessment.regime)
        for entry in entries {
            XCTAssertGreaterThan(entry.us10y, 0.0)
            XCTAssertGreaterThan(entry.vix, 0.0)
            XCTAssertGreaterThan(entry.dxy, 0.0)
            XCTAssertGreaterThan(entry.gold, 0.0)
            XCTAssertGreaterThan(entry.btc, 0.0)
            XCTAssertTrue(entry.confidence.isFinite)
        }
    }

    func testRegimeHistoryStoreRecordUpsertsSameDayKeyWithoutDuplicate() throws {
        let suiteName = "com.kzg.macropulse.tests.ledgerUpsert.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? TimeZone.current
        let morning = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 8)))
        let evening = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 20)))

        let prior = makeLedgerEntry(dayKey: "2026-12-14", date: morning.addingTimeInterval(-86_400), regime: .reflation, liq: 50, gro: 10, str: 40)
        let baseline = SnapshotStore.baselineSnapshot(now: morning)
        let morningAssessment = makeLedgerAssessment(regime: .stagflation, liq: 44, gro: -4, str: 55, evaluatedAt: morning)
        let eveningAssessment = makeLedgerAssessment(regime: .panicFlush, liq: 29, gro: -22, str: 78, evaluatedAt: evening)

        let afterMorning = RegimeHistoryStore.record(snapshot: baseline, assessment: morningAssessment, now: morning, existing: [prior], defaults: defaults)
        XCTAssertEqual(afterMorning.count, 2)

        let afterEvening = RegimeHistoryStore.record(snapshot: baseline, assessment: eveningAssessment, now: evening, existing: afterMorning, defaults: defaults)
        XCTAssertEqual(afterEvening.count, 2)
        XCTAssertEqual(afterEvening.first?.dayKey, "2026-12-15")
        XCTAssertEqual(afterEvening.first?.regime, .panicFlush)
        XCTAssertEqual(afterEvening.first?.liquidityScore ?? 0.0, 29.0, accuracy: 1e-9)
        XCTAssertEqual(afterEvening.first?.stressScore ?? 0.0, 78.0, accuracy: 1e-9)
    }

    func testRegimeHistoryStoreRecordEnforcesMaxEntriesNinetyCap() throws {
        XCTAssertEqual(RegimeHistoryStore.maxEntries, 90)
        let suiteName = "com.kzg.macropulse.tests.ledgerCap.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let now = Date(timeIntervalSince1970: 1_797_312_000)
        let priorEntries: [RegimeLedgerEntry] = (1...95).map { offset in
            let dt = now.addingTimeInterval(-Double(offset) * 86_400.0)
            return makeLedgerEntry(
                dayKey: RegimeHistoryStore.dayKey(for: dt),
                date: dt,
                regime: .expansion,
                liq: 60.0,
                gro: 15.0,
                str: 25.0
            )
        }
        let baseline = SnapshotStore.baselineSnapshot(now: now)
        let assessment = makeLedgerAssessment(regime: .reflation, liq: 52.0, gro: 12.0, str: 38.0, evaluatedAt: now)

        let recorded = RegimeHistoryStore.record(
            snapshot: baseline,
            assessment: assessment,
            now: now,
            existing: priorEntries,
            defaults: defaults
        )
        XCTAssertEqual(recorded.count, 90)
        XCTAssertEqual(recorded.first?.dayKey, RegimeHistoryStore.dayKey(for: now))
        XCTAssertEqual(recorded.map(\.dayKey), recorded.map(\.dayKey).sorted(by: >))
        let evictedKey = RegimeHistoryStore.dayKey(for: now.addingTimeInterval(-95.0 * 86_400.0))
        XCTAssertFalse(recorded.contains(where: { $0.dayKey == evictedKey }))
    }

    func testRegimeHistoryStoreSessionDeltaReturnsNilWhenFewerThanTwoEntries() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? TimeZone.current
        let today = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 12)))
        let current = makeLedgerAssessment(regime: .panicFlush, liq: 30, gro: -20, str: 75, evaluatedAt: today)

        XCTAssertNil(RegimeHistoryStore.sessionDelta(current: current, entries: []))
        let single = makeLedgerEntry(dayKey: "2026-12-15", date: today, regime: .panicFlush, liq: 30, gro: -20, str: 75)
        XCTAssertNil(RegimeHistoryStore.sessionDelta(current: current, entries: [single]))

        let sameDayDuplicate = makeLedgerEntry(dayKey: "2026-12-15", date: today.addingTimeInterval(-3600), regime: .stagflation, liq: 42, gro: -5, str: 55)
        XCTAssertNil(RegimeHistoryStore.sessionDelta(current: current, entries: [single, sameDayDuplicate]))
    }

    func testRegimeHistoryStoreSessionDeltaComputesExactDeltasAndRegimeShift() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? TimeZone.current
        let today = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 10)))
        let priorDate = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 10)))
        let olderDate = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 8, hour: 10)))

        let todayEntry = makeLedgerEntry(dayKey: "2026-12-15", date: today, regime: .panicFlush, liq: 28.0, gro: -19.0, str: 77.0)
        let priorEntry = makeLedgerEntry(dayKey: "2026-12-12", date: priorDate, regime: .expansion, liq: 63.0, gro: 14.0, str: 24.0)
        let olderEntry = makeLedgerEntry(dayKey: "2026-12-08", date: olderDate, regime: .reflation, liq: 50.0, gro: 5.0, str: 40.0)

        let shifted = makeLedgerAssessment(regime: .panicFlush, liq: 28.0, gro: -19.0, str: 77.0, evaluatedAt: today)
        let delta = try XCTUnwrap(RegimeHistoryStore.sessionDelta(current: shifted, entries: [olderEntry, todayEntry, priorEntry]))
        XCTAssertEqual(delta.previousEntry.dayKey, "2026-12-12")
        XCTAssertEqual(delta.liquidityDelta, -35)
        XCTAssertEqual(delta.growthDelta, -33)
        XCTAssertEqual(delta.stressDelta, 53)
        XCTAssertTrue(delta.regimeChanged)
        XCTAssertEqual(delta.previousRegime, .expansion)
        XCTAssertEqual(delta.currentRegime, .panicFlush)
        XCTAssertEqual(delta.daysBetween, 3)

        let steady = makeLedgerAssessment(regime: .expansion, liq: 65.0, gro: 16.0, str: 22.0, evaluatedAt: today)
        let steadyDelta = try XCTUnwrap(RegimeHistoryStore.sessionDelta(current: steady, entries: [todayEntry, priorEntry]))
        XCTAssertFalse(steadyDelta.regimeChanged)
        XCTAssertEqual(steadyDelta.liquidityDelta, 2)
        XCTAssertEqual(steadyDelta.growthDelta, 2)
        XCTAssertEqual(steadyDelta.stressDelta, -2)
    }

    func testMacroWatchlistDeskSixCasesUniqueNonEmptyBilingualMetadata() {
        XCTAssertEqual(MacroWatchlistDesk.allCases.count, 6)
        XCTAssertEqual(
            MacroWatchlistDesk.allCases,
            [.all24, .pinned, .asiaChinaDesk, .usTechLiquidity, .inflationCommodities, .creditRecession]
        )
        let ids = MacroWatchlistDesk.allCases.map(\.id)
        XCTAssertEqual(Set(ids).count, 6)

        var seenEN = Set<String>()
        var seenZH = Set<String>()
        for desk in MacroWatchlistDesk.allCases {
            XCTAssertEqual(desk.id, desk.rawValue)
            XCTAssertFalse(desk.iconName.isEmpty)
            let titleEN = desk.title(isChinese: false)
            let titleZH = desk.title(isChinese: true)
            let subEN = desk.subtitle(isChinese: false)
            let subZH = desk.subtitle(isChinese: true)
            XCTAssertFalse(titleEN.isEmpty)
            XCTAssertFalse(titleZH.isEmpty)
            XCTAssertFalse(subEN.isEmpty)
            XCTAssertFalse(subZH.isEmpty)
            XCTAssertNotEqual(titleEN, titleZH)
            XCTAssertNotEqual(subEN, subZH)
            XCTAssertTrue(seenEN.insert(titleEN).inserted)
            XCTAssertTrue(seenZH.insert(titleZH).inserted)
        }
    }

    func testMacroWatchlistDeskCodableRoundTrip() throws {
        let data = try JSONEncoder().encode(MacroWatchlistDesk.allCases)
        let decoded = try JSONDecoder().decode([MacroWatchlistDesk].self, from: data)
        XCTAssertEqual(decoded, MacroWatchlistDesk.allCases)
    }

    func testMacroWatchlistDeskAll24ReturnsAllBenchmarks() {
        let assets = MacroWatchlistDesk.all24.assets(pinned: [])
        XCTAssertEqual(assets.count, 24)
        XCTAssertEqual(assets, MacroAssetID.allCases)
    }

    func testMacroWatchlistDeskPinnedPreservesOrderAndDeduplicates() {
        XCTAssertTrue(MacroWatchlistDesk.pinned.assets(pinned: []).isEmpty)
        let pinned = MacroWatchlistDesk.pinned.assets(pinned: [.btc, .gold, .us10y, .gold])
        XCTAssertEqual(pinned, [.btc, .gold, .us10y])
    }

    func testMacroWatchlistDeskFourCuratedDesksHaveExactEightUniqueAssets() {
        let expected: [(MacroWatchlistDesk, [MacroAssetID])] = [
            (.asiaChinaDesk, [.hstech, .usdcny, .usdjpy, .nikkei, .gold, .copper, .us10y, .dxy]),
            (.usTechLiquidity, [.ndx, .sox, .spx, .us10y, .vix, .dxy, .btc, .eth]),
            (.inflationCommodities, [.wti, .natgas, .gold, .silver, .copper, .tip, .us10y, .dxy]),
            (.creditRecession, [.hyg, .lqd, .rut, .tlt, .us10y, .us3m, .vix, .gold])
        ]
        for (desk, assets) in expected {
            let actual = desk.assets(pinned: [.btc])
            XCTAssertEqual(actual.count, 8, "\(desk.rawValue) must contain exactly 8 assets")
            XCTAssertEqual(Set(actual).count, 8, "\(desk.rawValue) assets must be unique")
            XCTAssertEqual(actual, assets, "\(desk.rawValue) asset list must match contract")
        }
    }

    func testRiskBudgetEvaluationNeutralShockStaysWithinBudget() {
        let baseline = SnapshotStore.baselineSnapshot()
        let sim = StressEngine.simulate(snapshot: baseline, shocks: .neutral)
        let eval = StressEngine.evaluateRiskBudget(maxDrawdownPercent: 8.0, mix: .balancedDefault, simulation: sim)

        XCTAssertEqual(eval.maxDrawdownPercent, 8.0, accuracy: 1e-9)
        XCTAssertEqual(eval.currentImpactPercent, 0.0, accuracy: 1e-9)
        XCTAssertFalse(eval.isBreached)
        XCTAssertEqual(eval.excessLossPercent, 0.0, accuracy: 1e-9)
        XCTAssertEqual(eval.utilizationRatio, 0.0, accuracy: 1e-9)
        XCTAssertEqual(eval.autoFitMix, EducationalAssetMix.balancedDefault.normalized())
        XCTAssertEqual(eval.autoFitImpactPercent, 0.0, accuracy: 1e-9)
    }

    func testRiskBudgetEvaluation2022CrisisBreachesFivePercentBudget() throws {
        let baseline = SnapshotStore.baselineSnapshot()
        let crisis2022 = try XCTUnwrap(StressEngine.historicalCrises.first { $0.id == "crisis_2022_rates" })
        let sim = StressEngine.simulate(snapshot: baseline, shocks: crisis2022.shocks)
        let eval = StressEngine.evaluateRiskBudget(maxDrawdownPercent: 5.0, mix: .balancedDefault, simulation: sim)

        XCTAssertEqual(eval.maxDrawdownPercent, 5.0, accuracy: 1e-9)
        XCTAssertLessThan(eval.currentImpactPercent, -5.0)
        XCTAssertTrue(eval.isBreached)
        XCTAssertGreaterThan(eval.excessLossPercent, 0.0)
        XCTAssertGreaterThan(eval.utilizationRatio, 1.0)
        XCTAssertLessThanOrEqual(eval.utilizationRatio, 1.5)
    }

    func testRiskBudgetEvaluationAutoFitMixValidNormalizedAndImprovesImpact() throws {
        let baseline = SnapshotStore.baselineSnapshot()
        let hawkish = try XCTUnwrap(StressEngine.presets.first { $0.id == "hawkish_repricing" })
        let scenarios = StressEngine.historicalCrises + [hawkish]

        for scenario in scenarios {
            let sim = StressEngine.simulate(snapshot: baseline, shocks: scenario.shocks)
            let eval = StressEngine.evaluateRiskBudget(maxDrawdownPercent: 5.0, mix: .balancedDefault, simulation: sim)

            for bucket in EducationalMixBucket.allCases {
                let weight = eval.autoFitMix.weight(for: bucket)
                XCTAssertTrue(weight.isFinite)
                XCTAssertGreaterThanOrEqual(weight, 0.0)
            }
            XCTAssertEqual(eval.autoFitMix.totalWeight, 100.0, accuracy: 0.01)
            XCTAssertGreaterThanOrEqual(eval.autoFitImpactPercent, eval.currentImpactPercent - 1e-9)

            let recomputed = StressEngine.simulateEducationalMix(mix: eval.autoFitMix, simulation: sim).totalImpactPercent
            XCTAssertEqual(eval.autoFitImpactPercent, recomputed, accuracy: 1e-6)
        }
    }

    func testRiskBudgetEvaluationSelectsOptimalHedgeByRegime() throws {
        let baseline = SnapshotStore.baselineSnapshot()
        let balanced = EducationalAssetMix.balancedDefault

        let crisis2022 = try XCTUnwrap(StressEngine.historicalCrises.first { $0.id == "crisis_2022_rates" })
        let inflationEval = StressEngine.evaluateRiskBudget(
            maxDrawdownPercent: 5.0,
            mix: balanced,
            simulation: StressEngine.simulate(snapshot: baseline, shocks: crisis2022.shocks)
        )
        XCTAssertGreaterThan(inflationEval.autoFitMix.goldCommodities, balanced.goldCommodities)

        let flush = try XCTUnwrap(StressEngine.presets.first { $0.id == "liquidity_flush" })
        let flushEval = StressEngine.evaluateRiskBudget(
            maxDrawdownPercent: 5.0,
            mix: balanced,
            simulation: StressEngine.simulate(snapshot: baseline, shocks: flush.shocks)
        )
        XCTAssertGreaterThan(flushEval.autoFitMix.treasuriesCash, balanced.treasuriesCash)
    }

    func testRiskBudgetEvaluationUtilizationRatioClampedAndBilingualGuidance() throws {
        let baseline = SnapshotStore.baselineSnapshot()
        let crisis2022 = try XCTUnwrap(StressEngine.historicalCrises.first { $0.id == "crisis_2022_rates" })
        let pivot = try XCTUnwrap(StressEngine.presets.first { $0.id == "soft_landing_pivot" })
        let hawkish = try XCTUnwrap(StressEngine.presets.first { $0.id == "hawkish_repricing" })

        let extreme = StressEngine.evaluateRiskBudget(
            maxDrawdownPercent: 2.0,
            mix: .balancedDefault,
            simulation: StressEngine.simulate(snapshot: baseline, shocks: crisis2022.shocks)
        )
        XCTAssertEqual(extreme.utilizationRatio, 1.5, accuracy: 1e-9)

        let positive = StressEngine.evaluateRiskBudget(
            maxDrawdownPercent: 8.0,
            mix: .balancedDefault,
            simulation: StressEngine.simulate(snapshot: baseline, shocks: pivot.shocks)
        )
        XCTAssertFalse(positive.isBreached)
        XCTAssertEqual(positive.utilizationRatio, 0.0, accuracy: 1e-9)

        let neutral = StressEngine.evaluateRiskBudget(
            maxDrawdownPercent: 8.0,
            mix: .balancedDefault,
            simulation: StressEngine.simulate(snapshot: baseline, shocks: .neutral)
        )
        let hawkishImpossible = StressEngine.evaluateRiskBudget(
            maxDrawdownPercent: 1.0,
            mix: .balancedDefault,
            simulation: StressEngine.simulate(snapshot: baseline, shocks: hawkish.shocks)
        )

        for eval in [neutral, positive, extreme, hawkishImpossible] {
            let en = eval.guidance(isChinese: false)
            let zh = eval.guidance(isChinese: true)
            XCTAssertFalse(en.isEmpty)
            XCTAssertFalse(zh.isEmpty)
            XCTAssertNotEqual(en, zh)
        }
    }

    func testRiskBudgetEvaluationExtremeImpossibleBudgetTerminatesAtBestDefense() throws {
        let baseline = SnapshotStore.baselineSnapshot()
        let hawkish = try XCTUnwrap(StressEngine.presets.first { $0.id == "hawkish_repricing" })
        let sim = StressEngine.simulate(snapshot: baseline, shocks: hawkish.shocks)
        let eval = StressEngine.evaluateRiskBudget(maxDrawdownPercent: 0.5, mix: .balancedDefault, simulation: sim)

        XCTAssertTrue(eval.isBreached)
        XCTAssertEqual(eval.autoFitMix.totalWeight, 100.0, accuracy: 0.01)
        XCTAssertGreaterThan(eval.autoFitImpactPercent, eval.currentImpactPercent)
        XCTAssertEqual(eval.autoFitMix.equitiesTech, 0.0, accuracy: 0.01)
        XCTAssertEqual(eval.autoFitMix.digitalAssets, 0.0, accuracy: 0.01)
    }

    func testMacroPulseChangelogV105CurrentVersionAndFiveHighlights() throws {
        XCTAssertEqual(MacroPulseChangelog.currentVersion, "1.05")
        let v105 = try XCTUnwrap(MacroPulseChangelog.releases.first)
        XCTAssertEqual(v105.id, "release_1_05")
        XCTAssertEqual(v105.version, "1.05")
        XCTAssertEqual(v105.releaseDate, "2026-12-15")
        XCTAssertEqual(v105.highlights.count, 5)
        XCTAssertEqual(MacroPulseChangelog.releases.map(\.version), ["1.05", "1.04", "1.03", "1.02", "1.01", "1.00"])
        XCTAssertFalse(v105.summaryEN.isEmpty)
        XCTAssertFalse(v105.summaryZH.isEmpty)
        XCTAssertNotEqual(v105.summaryEN, v105.summaryZH)

        for bullet in v105.highlights {
            XCTAssertFalse(bullet.tag(isChinese: false).isEmpty)
            XCTAssertFalse(bullet.tag(isChinese: true).isEmpty)
            XCTAssertFalse(bullet.title(isChinese: false).isEmpty)
            XCTAssertFalse(bullet.title(isChinese: true).isEmpty)
            XCTAssertFalse(bullet.detail(isChinese: false).isEmpty)
            XCTAssertFalse(bullet.detail(isChinese: true).isEmpty)
            XCTAssertNotEqual(bullet.title(isChinese: false), bullet.title(isChinese: true))
        }
    }

    func testL10nV105BilingualKeysNonEmptyAndDistinct() {
        let en = L10n(isChinese: false)
        let zh = L10n(isChinese: true)
        let pairs: [(String, String)] = [
            (en.riskBudgetTitle, zh.riskBudgetTitle),
            (en.riskBudgetWithinBadge, zh.riskBudgetWithinBadge),
            (en.riskBudgetBreachedBadge, zh.riskBudgetBreachedBadge),
            (en.riskBudgetAutoFitButton, zh.riskBudgetAutoFitButton),
            (en.riskBudgetLimitLabel, zh.riskBudgetLimitLabel),
            (en.briefExportPdfButton, zh.briefExportPdfButton),
            (en.briefPdfSubject, zh.briefPdfSubject),
            (en.currencySettingTitle, zh.currencySettingTitle),
            (en.currencySettingSubtitle, zh.currencySettingSubtitle),
            (en.watchlistDeskHeader, zh.watchlistDeskHeader),
            (en.watchlistPinnedEmptyHint, zh.watchlistPinnedEmptyHint),
            (en.regimeLedgerButtonLabel, zh.regimeLedgerButtonLabel),
            (en.regimeLedgerSheetTitle, zh.regimeLedgerSheetTitle),
            (en.regimeLedgerSubtitle, zh.regimeLedgerSubtitle),
            (en.regimeLedgerSessionDeltaTitle, zh.regimeLedgerSessionDeltaTitle),
            (en.regimeLedgerEntriesTitle, zh.regimeLedgerEntriesTitle),
            (en.currencyOverlayLabel, zh.currencyOverlayLabel),
            (en.currencyGoldGramTag, zh.currencyGoldGramTag),
            (en.regimeLedgerShiftBadge, zh.regimeLedgerShiftBadge),
            (en.regimeLedgerSteadyBadge, zh.regimeLedgerSteadyBadge),
            (en.regimeLedgerInitialSessionHint, zh.regimeLedgerInitialSessionHint),
            (en.regimeLedgerEntriesCountSuffix, zh.regimeLedgerEntriesCountSuffix),
            (en.a11yRegimeLedgerHint, zh.a11yRegimeLedgerHint)
        ]
        for (lhs, rhs) in pairs {
            XCTAssertFalse(lhs.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            XCTAssertFalse(rhs.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            XCTAssertNotEqual(lhs, rhs)
        }
    }

    func testMacroBriefPDFTransferableStoresExactPDFData() {
        let raw = "%PDF-1.4\n%MacroPulse\n"
        let payload = Data(raw.utf8)
        let pdf = MacroBriefPDF(pdfData: payload)
        XCTAssertFalse(pdf.pdfData.isEmpty)
        XCTAssertEqual(pdf.pdfData, payload)
        XCTAssertEqual(String(data: pdf.pdfData, encoding: .utf8), raw)
        let _: any Transferable = pdf
        let _: any Sendable = pdf
    }

    func testSnapshotStorePreferredCurrencyRoundTripIsolatedSuite() throws {
        let suiteName = "com.kzg.macropulse.tests.curr.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertNil(SnapshotStore.loadPreferredCurrencyRaw(defaults: defaults))
        for currency in DisplayCurrency.allCases {
            SnapshotStore.savePreferredCurrencyRaw(currency.rawValue, defaults: defaults)
            XCTAssertEqual(SnapshotStore.loadPreferredCurrencyRaw(defaults: defaults), currency.rawValue)
        }
    }

    func testSnapshotStoreActiveDeskRoundTripIsolatedSuite() throws {
        let suiteName = "com.kzg.macropulse.tests.desk.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertNil(SnapshotStore.loadActiveDeskRaw(defaults: defaults))
        for desk in MacroWatchlistDesk.allCases {
            SnapshotStore.saveActiveDeskRaw(desk.rawValue, defaults: defaults)
            XCTAssertEqual(SnapshotStore.loadActiveDeskRaw(defaults: defaults), desk.rawValue)
        }
    }

    func testSnapshotStoreRiskBudgetPercentRoundTripAndInvalidRejection() throws {
        let suiteName = "com.kzg.macropulse.tests.budget.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertNil(SnapshotStore.loadRiskBudgetPercent(defaults: defaults))
        SnapshotStore.saveRiskBudgetPercent(12.5, defaults: defaults)
        let stored = try XCTUnwrap(SnapshotStore.loadRiskBudgetPercent(defaults: defaults))
        XCTAssertEqual(stored, 12.5, accuracy: 1e-9)

        SnapshotStore.saveRiskBudgetPercent(-3.0, defaults: defaults)
        SnapshotStore.saveRiskBudgetPercent(0.0, defaults: defaults)
        SnapshotStore.saveRiskBudgetPercent(150.0, defaults: defaults)
        SnapshotStore.saveRiskBudgetPercent(.nan, defaults: defaults)
        let afterInvalid = try XCTUnwrap(SnapshotStore.loadRiskBudgetPercent(defaults: defaults))
        XCTAssertEqual(afterInvalid, 12.5, accuracy: 1e-9)
    }

    func testSnapshotStoreRegimeLedgerDataRoundTripIsolatedSuite() throws {
        let suiteName = "com.kzg.macropulse.tests.ledgerData.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertNil(SnapshotStore.loadRegimeLedgerData(defaults: defaults))
        let payload = Data("[{\"dayKey\":\"2026-12-15\"}]".utf8)
        SnapshotStore.saveRegimeLedgerData(payload, defaults: defaults)
        XCTAssertEqual(SnapshotStore.loadRegimeLedgerData(defaults: defaults), payload)
    }

    @MainActor
    func testViewModelSelectWatchlistDeskFiltersAssetsAndClearsCategoryFilter() {
        let backup = captureV105Defaults()
        defer { restoreV105Defaults(backup) }
        clearV105Defaults()

        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.radarCategoryFilter = .rates
        XCTAssertLessThan(vm.filteredOrderedAssets.count, 24)

        vm.selectWatchlistDesk(.asiaChinaDesk)
        XCTAssertEqual(vm.activeWatchlistDesk, .asiaChinaDesk)
        XCTAssertNil(vm.radarCategoryFilter)
        XCTAssertEqual(vm.filteredOrderedAssets.count, 8)
        XCTAssertEqual(vm.filteredOrderedAssets, MacroWatchlistDesk.asiaChinaDesk.assets(pinned: []))

        vm.selectWatchlistDesk(.all24)
        XCTAssertEqual(vm.activeWatchlistDesk, .all24)
        XCTAssertEqual(vm.filteredOrderedAssets.count, 24)
    }

    @MainActor
    func testViewModelSelectPreferredCurrencyAndConvertedValuation() throws {
        let backup = captureV105Defaults()
        defer { restoreV105Defaults(backup) }
        clearV105Defaults()

        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.selectPreferredCurrency(.cny)
        XCTAssertEqual(vm.preferredCurrency, .cny)

        let goldCNY = try XCTUnwrap(vm.convertedValuation(for: .gold))
        XCTAssertNotNil(goldCNY.gramPriceFormatted)
        XCTAssertEqual(goldCNY.gramPriceFormatted, "¥785.6/克")
        XCTAssertNil(vm.convertedValuation(for: .us10y))
        XCTAssertNil(vm.convertedValuation(for: .vix))

        vm.selectPreferredCurrency(.usd)
        let goldUSD = try XCTUnwrap(vm.convertedValuation(for: .gold))
        XCTAssertNil(goldUSD.gramPriceFormatted)
    }

    @MainActor
    func testViewModelSetMaxDrawdownBudgetClampsToTwoThroughTwentyFive() {
        let backup = captureV105Defaults()
        defer { restoreV105Defaults(backup) }
        clearV105Defaults()

        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        vm.setMaxDrawdownBudget(0.5)
        XCTAssertEqual(vm.maxDrawdownBudgetPercent, 2.0, accuracy: 1e-9)

        vm.setMaxDrawdownBudget(99.0)
        XCTAssertEqual(vm.maxDrawdownBudgetPercent, 25.0, accuracy: 1e-9)

        vm.setMaxDrawdownBudget(12.0)
        XCTAssertEqual(vm.maxDrawdownBudgetPercent, 12.0, accuracy: 1e-9)

        vm.setMaxDrawdownBudget(.nan)
        XCTAssertEqual(vm.maxDrawdownBudgetPercent, 12.0, accuracy: 1e-9)
    }

    @MainActor
    func testViewModelApplyRiskBudgetAutoFitImprovesImpactUnder2022Crisis() throws {
        let backup = captureV105Defaults()
        defer { restoreV105Defaults(backup) }
        clearV105Defaults()

        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        let crisis2022 = try XCTUnwrap(StressEngine.historicalCrises.first { $0.id == "crisis_2022_rates" })
        vm.educationalMix = .balancedDefault
        vm.applyPreset(crisis2022)
        vm.setMaxDrawdownBudget(5.0)

        let beforeEval = vm.riskBudgetEvaluation
        XCTAssertTrue(beforeEval.isBreached)

        vm.applyRiskBudgetAutoFit()
        let afterEval = vm.riskBudgetEvaluation
        XCTAssertEqual(vm.educationalMix.totalWeight, 100.0, accuracy: 0.01)
        XCTAssertGreaterThanOrEqual(afterEval.currentImpactPercent, beforeEval.currentImpactPercent - 1e-9)
    }

    @MainActor
    func testViewModelDeepLinkLedgerOpensRadarAndLedgerSheetAndInitSeedsLedger() throws {
        let backup = captureV105Defaults()
        defer { restoreV105Defaults(backup) }
        clearV105Defaults()

        let vm = MacroPulseViewModel(initialSnapshot: SnapshotStore.baselineSnapshot())
        XCTAssertEqual(vm.regimeLedger.count, 5)
        XCTAssertNotNil(vm.sessionDelta)

        vm.selectedTab = .calendar
        vm.showRegimeLedgerSheet = false
        let ledgerURL = try XCTUnwrap(URL(string: "macropulse://ledger"))
        vm.handleDeepLink(ledgerURL)

        XCTAssertEqual(vm.selectedTab, .radar)
        XCTAssertTrue(vm.showRegimeLedgerSheet)
    }

    // MARK: - v1.05 Test Helpers

    private struct V105DefaultsBackup: Sendable {
        let currency: String?
        let desk: String?
        let budget: Double?
        let ledger: Data?
        let mix: [Double]?
    }

    @MainActor
    private func captureV105Defaults() -> V105DefaultsBackup {
        V105DefaultsBackup(
            currency: SnapshotStore.loadPreferredCurrencyRaw(),
            desk: SnapshotStore.loadActiveDeskRaw(),
            budget: SnapshotStore.loadRiskBudgetPercent(),
            ledger: SnapshotStore.loadRegimeLedgerData(),
            mix: SnapshotStore.loadEducationalMixWeights()
        )
    }

    @MainActor
    private func clearV105Defaults() {
        RegimeHistoryStore.save([])
        let keys = [
            "com.kzg.macropulse.preferredCurrency.v1",
            "com.kzg.macropulse.activeDesk.v1",
            "com.kzg.macropulse.riskBudgetPercent.v1",
            "com.kzg.macropulse.regimeLedger.v1",
            "com.kzg.macropulse.educationalMix.v1"
        ]
        for key in keys {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    @MainActor
    private func restoreV105Defaults(_ backup: V105DefaultsBackup) {
        if let currency = backup.currency {
            SnapshotStore.savePreferredCurrencyRaw(currency)
        } else {
            UserDefaults.standard.removeObject(forKey: "com.kzg.macropulse.preferredCurrency.v1")
        }
        if let desk = backup.desk {
            SnapshotStore.saveActiveDeskRaw(desk)
        } else {
            UserDefaults.standard.removeObject(forKey: "com.kzg.macropulse.activeDesk.v1")
        }
        if let budget = backup.budget {
            SnapshotStore.saveRiskBudgetPercent(budget)
        } else {
            UserDefaults.standard.removeObject(forKey: "com.kzg.macropulse.riskBudgetPercent.v1")
        }
        if let ledger = backup.ledger {
            SnapshotStore.saveRegimeLedgerData(ledger)
        } else {
            UserDefaults.standard.removeObject(forKey: "com.kzg.macropulse.regimeLedger.v1")
        }
        if let mix = backup.mix {
            SnapshotStore.saveEducationalMixWeights(mix)
        } else {
            UserDefaults.standard.removeObject(forKey: "com.kzg.macropulse.educationalMix.v1")
        }
    }

    private func makeLedgerEntry(
        dayKey: String,
        date: Date,
        regime: MacroRegime,
        liq: Double,
        gro: Double,
        str: Double
    ) -> RegimeLedgerEntry {
        RegimeLedgerEntry(
            dayKey: dayKey,
            recordedAt: date,
            regime: regime,
            liquidityScore: liq,
            growthScore: gro,
            stressScore: str,
            confidence: 80.0,
            us10y: 4.50,
            vix: 18.0,
            dxy: 103.0,
            gold: 3650.0,
            btc: 52000.0
        )
    }

    private func makeLedgerAssessment(
        regime: MacroRegime,
        liq: Double,
        gro: Double,
        str: Double,
        evaluatedAt: Date
    ) -> RegimeAssessment {
        RegimeAssessment(
            regime: regime,
            liquidityScore: liq,
            growthScore: gro,
            stressScore: str,
            coordinate: QuadrantCoordinate(x: gro / 100.0, y: (liq - 50.0) / 50.0),
            confidence: 82.0,
            divergences: [],
            evaluatedAt: evaluatedAt
        )
    }

    // MARK: - Synthetic Fixture Helper

    private func makeNeutralSixteenSnapshot(
        overrides: [MacroAssetID: (Double, Double, Double)] = [:]
    ) -> MarketSnapshot {
        let defaults: [MacroAssetID: (Double, Double, Double)] = [
            .us10y: (4.20, 0.0, 0.0),
            .dxy: (101.5, 0.0, 0.0),
            .vix: (15.5, 0.0, 0.0),
            .gold: (3700.0, 0.0, 0.0),
            .wti: (76.0, 0.0, 0.0),
            .ndx: (28000.0, 0.0, 0.0),
            .sox: (10200.0, 0.0, 0.0),
            .btc: (62000.0, 0.0, 0.0),
            .spx: (7500.0, 0.0, 0.0),
            .hstech: (3.60, 0.0, 0.0),
            .us3m: (4.00, 0.0, 0.0),
            .hyg: (78.0, 0.0, 0.0),
            .copper: (5.80, 0.0, 0.0),
            .usdjpy: (150.0, 0.0, 0.0),
            .eth: (1900.0, 0.0, 0.0),
            .tlt: (86.0, 0.0, 0.0),
            .tip: (106.0, 0.0, 0.0),
            .lqd: (105.0, 0.0, 0.0),
            .eurusd: (1.0900, 0.0, 0.0),
            .usdcny: (6.6500, 0.0, 0.0),
            .silver: (46.0, 0.0, 0.0),
            .natgas: (3.80, 0.0, 0.0),
            .rut: (2700.0, 0.0, 0.0),
            .nikkei: (59000.0, 0.0, 0.0)
        ]

        let now = Date()
        let quotes = MacroAssetID.allCases.map { asset -> AssetQuote in
            let (price, d1, pct30) = overrides[asset] ?? defaults[asset] ?? (asset.fallbackPrice, 0.0, 0.0)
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
