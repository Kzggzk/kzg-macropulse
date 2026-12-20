import CoreGraphics
import Foundation

public enum RegimeCompassGeometry: Sendable {
    /// Maps a normalized quadrant coordinate `[-1, 1]` into the safe visual corridor inside `plotRect`.
    public static func plotPoint(for coordinate: QuadrantCoordinate, in plotRect: CGRect) -> CGPoint {
        let safeX = coordinate.x.isFinite ? coordinate.x : 0.0
        let safeY = coordinate.y.isFinite ? coordinate.y : 0.0
        let normX = min(max(0.5 + safeX * 0.34, 0.15), 0.85)
        let normY = min(max(0.5 - safeY * 0.31, 0.18), 0.82)
        return CGPoint(
            x: plotRect.minX + plotRect.width * CGFloat(normX),
            y: plotRect.minY + plotRect.height * CGFloat(normY)
        )
    }

    /// Computes a collision-free position for the `T-28d` / `28日前` trajectory start capsule
    /// that steers away from the first departing trajectory segment AND clears both crosshair axes
    /// and the central origin jewel.
    public static func startLabelPosition(
        start: CGPoint,
        next: CGPoint,
        center: CGPoint,
        plotRect: CGRect
    ) -> CGPoint {
        let dx = next.x - start.x
        let dy = next.y - start.y
        let segLen = hypot(dx, dy)

        // Default vector points opposite the departing trajectory segment (into open space)
        var awayX: CGFloat = segLen > 2.0 ? (-dx / segLen) : (start.x >= center.x ? 1.0 : -1.0)
        var awayY: CGFloat = segLen > 2.0 ? (-dy / segLen) : (start.y <= center.y ? -1.0 : 1.0)

        // Keep horizontal & vertical components decisive so the pill never hugs an axis line
        if abs(awayX) < 0.45 {
            awayX = awayX >= 0 ? 0.65 : -0.65
        }
        if abs(awayY) < 0.45 {
            awayY = awayY <= 0 ? -0.65 : 0.65
        }
        let norm = max(hypot(awayX, awayY), 1e-4)
        awayX /= norm
        awayY /= norm

        var candidate = CGPoint(
            x: start.x + awayX * 26.0,
            y: start.y + awayY * 22.0
        )

        // Enforce strict vertical clearance away from the horizontal crosshair line (`center.y`)
        let minAxisClearanceY: CGFloat = 17.0
        if abs(candidate.y - center.y) < minAxisClearanceY {
            candidate.y = center.y + (awayY <= 0 ? -minAxisClearanceY : minAxisClearanceY)
        }

        // Enforce strict horizontal clearance away from the vertical crosshair line (`center.x`)
        let minAxisClearanceX: CGFloat = 24.0
        if abs(candidate.x - center.x) < minAxisClearanceX {
            candidate.x = center.x + (awayX >= 0 ? minAxisClearanceX : -minAxisClearanceX)
        }

        // Clamp cleanly inside plotRect with safe margin from outer bezel & corner quadrant tags
        let insetX: CGFloat = plotRect.width >= 80.0 ? 40.0 : max(0.0, plotRect.width * 0.5)
        let insetY: CGFloat = plotRect.height >= 52.0 ? 26.0 : max(0.0, plotRect.height * 0.5)
        let minXBound = plotRect.minX + insetX
        let maxXBound = max(minXBound, plotRect.maxX - insetX)
        let minYBound = plotRect.minY + insetY
        let maxYBound = max(minYBound, plotRect.maxY - insetY)
        let safeX = candidate.x.isFinite ? min(max(candidate.x, minXBound), maxXBound) : plotRect.midX
        let safeY = candidate.y.isFinite ? min(max(candidate.y, minYBound), maxYBound) : plotRect.midY
        return CGPoint(x: safeX, y: safeY)
    }
}

public enum RegimeEngine: Sendable {
    private struct CoreScores {
        let liquidityScore: Double
        let growthScore: Double
        let stressScore: Double
        let coordinate: QuadrantCoordinate
        let regime: MacroRegime
        let confidence: Double
    }

    public static func evaluate(snapshot: MarketSnapshot, now: Date = Date()) -> RegimeAssessment {
        let map = snapshot.quoteMap

        let tnx = priceAndChanges(for: .us10y, in: map)
        let dxy = priceAndChanges(for: .dxy, in: map)
        let vix = priceAndChanges(for: .vix, in: map)
        let gold = priceAndChanges(for: .gold, in: map)
        let wti = priceAndChanges(for: .wti, in: map)
        let ndx = priceAndChanges(for: .ndx, in: map)
        let sox = priceAndChanges(for: .sox, in: map)
        let btc = priceAndChanges(for: .btc, in: map)
        let spx = priceAndChanges(for: .spx, in: map)
        let hstech = priceAndChanges(for: .hstech, in: map)
        let us3m = priceAndChanges(for: .us3m, in: map)
        let hyg = priceAndChanges(for: .hyg, in: map)
        let copper = priceAndChanges(for: .copper, in: map)
        let usdjpy = priceAndChanges(for: .usdjpy, in: map)
        let eth = priceAndChanges(for: .eth, in: map)
        let tlt = priceAndChanges(for: .tlt, in: map)
        let tip = priceAndChanges(for: .tip, in: map)
        let lqd = priceAndChanges(for: .lqd, in: map)
        let eurusd = priceAndChanges(for: .eurusd, in: map)
        let silver = priceAndChanges(for: .silver, in: map)
        let rut = priceAndChanges(for: .rut, in: map)
        let nikkei = priceAndChanges(for: .nikkei, in: map)

        let core = evaluateCore(
            tnx: tnx, dxy: dxy, vix: vix, gold: gold, wti: wti,
            ndx: ndx, sox: sox, btc: btc, spx: spx, hstech: hstech,
            us3m: us3m, hyg: hyg, copper: copper, usdjpy: usdjpy, eth: eth, tlt: tlt,
            tip: tip, lqd: lqd, eurusd: eurusd, rut: rut, nikkei: nikkei
        )

        let divergences = detectDivergences(
            tnx: tnx,
            dxy: dxy,
            vix: vix,
            gold: gold,
            wti: wti,
            ndx: ndx,
            sox: sox,
            btc: btc,
            spx: spx,
            hstech: hstech,
            us3m: us3m,
            hyg: hyg,
            copper: copper,
            usdjpy: usdjpy,
            lqd: lqd,
            rut: rut,
            silver: silver
        )

        let trajectory = computeTrajectory(snapshot: snapshot, current: core)

        let breadthMetrics = computeBreadthMetrics(
            tnx: tnx,
            us3m: us3m,
            hyg: hyg,
            copper: copper,
            gold: gold,
            usdjpy: usdjpy,
            silver: silver,
            rut: rut,
            spx: spx,
            lqd: lqd,
            tip: tip,
            tlt: tlt
        )

        let lens = buildKzgLens(
            core: core,
            tnx: tnx,
            us3m: us3m,
            dxy: dxy,
            vix: vix,
            hyg: hyg,
            copper: copper,
            usdjpy: usdjpy,
            sox: sox
        )

        return RegimeAssessment(
            regime: core.regime,
            liquidityScore: core.liquidityScore,
            growthScore: core.growthScore,
            stressScore: core.stressScore,
            coordinate: core.coordinate,
            confidence: core.confidence,
            divergences: divergences,
            trajectory: trajectory,
            breadthMetrics: breadthMetrics,
            kzgLensEN: lens.en,
            kzgLensZH: lens.zh,
            evaluatedAt: now
        )
    }

    private static func evaluateCore(
        tnx: Metrics,
        dxy: Metrics,
        vix: Metrics,
        gold: Metrics,
        wti: Metrics,
        ndx: Metrics,
        sox: Metrics,
        btc: Metrics,
        spx: Metrics,
        hstech: Metrics,
        us3m: Metrics,
        hyg: Metrics,
        copper: Metrics,
        usdjpy: Metrics,
        eth: Metrics,
        tlt: Metrics,
        tip: Metrics,
        lqd: Metrics,
        eurusd: Metrics,
        rut: Metrics,
        nikkei: Metrics
    ) -> CoreScores {
        // 1. Global Liquidity Score (0...100): higher = easier dollar, credit, carry & digital liquidity
        let yieldLevelTerm = (4.25 - tnx.price) * 11.5
        let yieldTrendTerm = clamp(-tnx.change30D * 0.90, min: -10.0, max: 10.0)
        let dxyLevelTerm = (102.0 - dxy.price) * 1.95
        let dxyTrendTerm = clamp(-dxy.change30D * 1.35, min: -8.5, max: 8.5)
        let btcLiquidityTerm = clamp(btc.change30D * 0.28, min: -11.0, max: 11.0)
        let vixDragTerm = -max(0.0, vix.price - 16.0) * 0.95
        let goldReserveTerm = clamp(gold.change30D * 0.25, min: -5.0, max: 7.0)
        let hygLiquidityTerm = clamp(hyg.change30D * 1.15, min: -7.0, max: 7.0)
        let usdjpyCarryTerm = clamp(
            (154.0 - usdjpy.price) * 0.30 - max(0.0, -usdjpy.change30D - 3.5) * 0.80,
            min: -5.0,
            max: 5.0
        )
        let ethLiquidityTerm = clamp(eth.change30D * 0.10, min: -5.0, max: 5.0)
        let lqdCreditTerm = clamp(lqd.change30D * 0.45, min: -4.0, max: 4.0)
        let eurusdLiquidityTerm = clamp(eurusd.change30D * 0.45, min: -4.0, max: 4.0)

        let rawLiquidity = 52.0
            + yieldLevelTerm
            + yieldTrendTerm
            + dxyLevelTerm
            + dxyTrendTerm
            + btcLiquidityTerm
            + vixDragTerm
            + goldReserveTerm
            + hygLiquidityTerm
            + usdjpyCarryTerm
            + ethLiquidityTerm
            + lqdCreditTerm
            + eurusdLiquidityTerm
        let liquidityScore = clamp(rawLiquidity, min: 0.0, max: 100.0)

        // 2. Growth & Risk Momentum Score (-100...+100): higher = cyclical expansion
        let equity30DComposite = (spx.change30D * 2.8)
            + (ndx.change30D * 2.2)
            + (sox.change30D * 1.8)
            + (hstech.change30D * 0.85)
        let shortTermImpulse = (spx.change1D * 4.0) + (sox.change1D * 2.8) + (ndx.change1D * 2.2)
        let semiLeadership = clamp((sox.change30D - spx.change30D) * 1.0, min: -14.0, max: 14.0)
        let oilGrowthTax = wti.price > 92.0 ? -(wti.price - 92.0) * 1.4 : (wti.price < 62.0 ? -(62.0 - wti.price) * 0.8 : 2.5)
        let volContractionDrag = -max(0.0, vix.price - 21.0) * 2.4
        let copperGrowthTerm = clamp(copper.change30D * 0.60 + copper.change1D * 0.45, min: -10.0, max: 10.0)
        let curveSlopeBps = (tnx.price - us3m.price) * 100.0
        let curveSlopeGrowthTerm = curveSlopeBps < 0.0
            ? clamp(curveSlopeBps * 0.07, min: -8.0, max: 0.0)
            : clamp(curveSlopeBps * 0.035, min: 0.0, max: 5.0)
        let rutGrowthTerm = clamp(rut.change30D * 0.70 + rut.change1D * 0.55, min: -9.0, max: 9.0)
        let nikkeiGrowthTerm = clamp(nikkei.change30D * 0.45, min: -6.0, max: 6.0)

        let rawGrowth = equity30DComposite
            + shortTermImpulse
            + semiLeadership
            + oilGrowthTax
            + volContractionDrag
            + copperGrowthTerm
            + curveSlopeGrowthTerm
            + rutGrowthTerm
            + nikkeiGrowthTerm
        let growthScore = clamp(rawGrowth, min: -100.0, max: 100.0)

        // 3. Cross-Asset Stress Score (0...100): higher = tighter volatility, credit, carry & duration risk
        let vixLevelStress = clamp((vix.price - 12.0) * 2.15, min: 0.0, max: 40.0)
        let vixSpikeStress = clamp(max(0.0, vix.change1D) * 1.25, min: 0.0, max: 12.0)
        let yieldStress = clamp(max(0.0, tnx.price - 4.25) * 12.5 + max(0.0, tnx.change30D) * 0.65, min: 0.0, max: 18.0)
        let dollarStress = clamp(max(0.0, dxy.price - 102.5) * 2.2, min: 0.0, max: 12.0)
        let drawdownStress = clamp(max(0.0, -spx.change30D) * 1.9 + max(0.0, -btc.change30D) * 0.30, min: 0.0, max: 20.0)
        let creditStress = clamp(max(0.0, -hyg.change30D) * 2.0 + max(0.0, -hyg.change1D) * 1.5, min: 0.0, max: 13.0)
        let carryStress = clamp(
            max(0.0, usdjpy.price - 155.0) * 1.05 + max(0.0, -usdjpy.change30D - 2.0) * 1.50,
            min: 0.0,
            max: 11.0
        )
        let tltBondStress = clamp(max(0.0, -tlt.change30D) * 1.05 + max(0.0, -tlt.change1D) * 0.80, min: 0.0, max: 9.0)
        let igCreditStress = clamp(max(0.0, -lqd.change30D) * 0.85 + max(0.0, -lqd.change1D) * 0.60, min: 0.0, max: 6.0)
        let tipBreakevenStress = clamp(
            max(0.0, (tip.change30D - tlt.change30D) - 1.0) * 0.95 + max(0.0, -tip.change30D) * 0.60,
            min: 0.0,
            max: 6.0
        )

        let rawStress = vixLevelStress
            + vixSpikeStress
            + yieldStress
            + dollarStress
            + drawdownStress
            + creditStress
            + carryStress
            + tltBondStress
            + igCreditStress
            + tipBreakevenStress
        let stressScore = clamp(rawStress, min: 0.0, max: 100.0)

        // 4. Orthogonal Quadrant Coordinate (geometrically aligned 1:1 with MacroRegime)
        let xCoord = clamp(growthScore / 100.0, min: -0.92, max: 0.92)
        let yCoord = clamp((liquidityScore - 50.0) / 50.0, min: -0.92, max: 0.92)
        let coordinate = QuadrantCoordinate(x: xCoord, y: yCoord)

        let regime: MacroRegime
        if growthScore >= 0.0 && liquidityScore >= 50.0 {
            regime = .expansion
        } else if growthScore >= 0.0 && liquidityScore < 50.0 {
            regime = .reflation
        } else if growthScore < 0.0 && liquidityScore >= 50.0 {
            regime = .stagflation
        } else {
            regime = .panicFlush
        }

        // Confidence reflects distance from the neutral origin (more decisive signal -> higher confidence)
        let distanceFromOrigin = hypot(xCoord, yCoord)
        let confidence = clamp(54.0 + distanceFromOrigin * 42.0, min: 52.0, max: 96.0)

        return CoreScores(
            liquidityScore: liquidityScore,
            growthScore: growthScore,
            stressScore: stressScore,
            coordinate: coordinate,
            regime: regime,
            confidence: confidence
        )
    }

    private static func computeBreadthMetrics(
        tnx: Metrics,
        us3m: Metrics,
        hyg: Metrics,
        copper: Metrics,
        gold: Metrics,
        usdjpy: Metrics,
        silver: Metrics,
        rut: Metrics,
        spx: Metrics,
        lqd: Metrics,
        tip: Metrics,
        tlt: Metrics
    ) -> [MacroBreadthMetric] {
        // 1. 10Y - 3M Yield Curve Slope
        let slopeBps = (tnx.price - us3m.price) * 100.0
        let normalizedSlope = abs(slopeBps) < 0.5 ? 0.0 : slopeBps
        let slopeText = String(format: "%+.0f bps", normalizedSlope)
        let slopeStatusEN: String
        let slopeStatusZH: String
        let slopeConstructive: Bool
        let slopeElevated: Bool
        if slopeBps < -10.0 {
            slopeStatusEN = "Inverted"
            slopeStatusZH = "曲线倒挂"
            slopeConstructive = false
            slopeElevated = true
        } else if slopeBps < 20.0 {
            slopeStatusEN = "Flat"
            slopeStatusZH = "曲线走平"
            slopeConstructive = false
            slopeElevated = false
        } else {
            slopeStatusEN = "Steep"
            slopeStatusZH = "陡峭正常"
            slopeConstructive = true
            slopeElevated = false
        }

        // 2. HYG High-Yield Credit Pulse
        let hygText = MacroFormatting.signedPercent(hyg.change30D, decimals: 1)
        let hygStatusEN: String
        let hygStatusZH: String
        let hygConstructive: Bool
        let hygElevated: Bool
        if hyg.change30D <= -2.5 {
            hygStatusEN = "Widening"
            hygStatusZH = "利差走阔"
            hygConstructive = false
            hygElevated = true
        } else if hyg.change30D >= 1.0 {
            hygStatusEN = "Tight Bid"
            hygStatusZH = "信用强劲"
            hygConstructive = true
            hygElevated = false
        } else {
            hygStatusEN = "Orderly"
            hygStatusZH = "平稳运行"
            hygConstructive = true
            hygElevated = false
        }

        // 3. Copper / Gold Global Growth Ratio (HG / GC * 1000)
        let cuAuRatio = gold.price > 1e-6 ? (copper.price / gold.price) * 1000.0 : 0.0
        let cuAuSpread30D = copper.change30D - gold.change30D
        let cuAuText = String(format: "%.2f", cuAuRatio)
        let cuAuStatusEN: String
        let cuAuStatusZH: String
        let cuAuConstructive: Bool
        let cuAuElevated: Bool
        if cuAuSpread30D >= 2.5 {
            cuAuStatusEN = "Cyclical Lift"
            cuAuStatusZH = "工业扩张"
            cuAuConstructive = true
            cuAuElevated = false
        } else if cuAuSpread30D <= -2.5 {
            cuAuStatusEN = "Defensive"
            cuAuStatusZH = "防御偏弱"
            cuAuConstructive = false
            cuAuElevated = true
        } else {
            cuAuStatusEN = "Balanced"
            cuAuStatusZH = "周期均衡"
            cuAuConstructive = true
            cuAuElevated = false
        }

        // 4. USD/JPY Yen Carry Tension
        let jpyText = String(format: "¥%.1f", usdjpy.price)
        let jpyStatusEN: String
        let jpyStatusZH: String
        let jpyConstructive: Bool
        let jpyElevated: Bool
        if usdjpy.change30D <= -3.5 {
            jpyStatusEN = "Carry Unwind"
            jpyStatusZH = "套息平仓"
            jpyConstructive = false
            jpyElevated = true
        } else if usdjpy.price >= 158.0 {
            jpyStatusEN = "Stretched"
            jpyStatusZH = "高位紧绷"
            jpyConstructive = false
            jpyElevated = true
        } else if usdjpy.price >= 152.0 {
            jpyStatusEN = "Elevated"
            jpyStatusZH = "偏高警戒"
            jpyConstructive = false
            jpyElevated = false
        } else {
            jpyStatusEN = "Orderly"
            jpyStatusZH = "套息平稳"
            jpyConstructive = true
            jpyElevated = false
        }

        // 5. Gold / Silver Ratio (Defensive vs Industrial Precious Metals)
        let auAgRatio = silver.price > 1e-6 ? (gold.price / silver.price) : 0.0
        let auAgText = String(format: "%.1fx", auAgRatio)
        let auAgStatusEN: String
        let auAgStatusZH: String
        let auAgConstructive: Bool
        let auAgElevated: Bool
        if auAgRatio >= 85.0 {
            auAgStatusEN = "Defensive High"
            auAgStatusZH = "避险偏高"
            auAgConstructive = false
            auAgElevated = true
        } else if auAgRatio <= 72.0 {
            auAgStatusEN = "Industrial Bid"
            auAgStatusZH = "工业走强"
            auAgConstructive = true
            auAgElevated = false
        } else if auAgRatio >= 80.0 {
            auAgStatusEN = "Cautious"
            auAgStatusZH = "偏防谨慎"
            auAgConstructive = false
            auAgElevated = false
        } else {
            auAgStatusEN = "Neutral Band"
            auAgStatusZH = "区间均衡"
            auAgConstructive = true
            auAgElevated = false
        }

        // 6. RUT / SPX Small-Cap Equity Breadth (30D Relative Spread)
        let rutSpxSpread = rut.change30D - spx.change30D
        let rutSpxText = MacroFormatting.signedPercent(rutSpxSpread, decimals: 1)
        let rutSpxStatusEN: String
        let rutSpxStatusZH: String
        let rutSpxConstructive: Bool
        let rutSpxElevated: Bool
        if rutSpxSpread >= 1.5 {
            rutSpxStatusEN = "Broadening"
            rutSpxStatusZH = "广度扩散"
            rutSpxConstructive = true
            rutSpxElevated = false
        } else if rutSpxSpread <= -2.5 {
            rutSpxStatusEN = "Narrowing"
            rutSpxStatusZH = "广度收窄"
            rutSpxConstructive = false
            rutSpxElevated = true
        } else {
            rutSpxStatusEN = "Orderly"
            rutSpxStatusZH = "结构平稳"
            rutSpxConstructive = true
            rutSpxElevated = false
        }

        // 7. HYG / LQD Credit Appetite Spread (30D HY vs IG Relative Performance)
        let hygLqdSpread = hyg.change30D - lqd.change30D
        let hygLqdText = MacroFormatting.signedPercent(hygLqdSpread, decimals: 1)
        let hygLqdStatusEN: String
        let hygLqdStatusZH: String
        let hygLqdConstructive: Bool
        let hygLqdElevated: Bool
        if hygLqdSpread <= -2.0 {
            hygLqdStatusEN = "Risk-Off Spread"
            hygLqdStatusZH = "信用承压"
            hygLqdConstructive = false
            hygLqdElevated = true
        } else if hygLqdSpread >= 1.0 {
            hygLqdStatusEN = "Risk-On Carry"
            hygLqdStatusZH = "信用扩张"
            hygLqdConstructive = true
            hygLqdElevated = false
        } else {
            hygLqdStatusEN = "Stable"
            hygLqdStatusZH = "利差平稳"
            hygLqdConstructive = true
            hygLqdElevated = false
        }

        // 8. TIP / TLT Real-Rate Breakeven Pulse (30D TIPS vs Nominal Long Duration)
        let tipTltSpread = tip.change30D - tlt.change30D
        let tipTltText = MacroFormatting.signedPercent(tipTltSpread, decimals: 1)
        let tipTltStatusEN: String
        let tipTltStatusZH: String
        let tipTltConstructive: Bool
        let tipTltElevated: Bool
        if tipTltSpread >= 2.0 {
            tipTltStatusEN = "Sticky Infl."
            tipTltStatusZH = "通胀粘性"
            tipTltConstructive = false
            tipTltElevated = true
        } else if tipTltSpread <= -2.0 {
            tipTltStatusEN = "Disinflation"
            tipTltStatusZH = "去通胀顺风"
            tipTltConstructive = true
            tipTltElevated = false
        } else {
            tipTltStatusEN = "Anchored"
            tipTltStatusZH = "预期锚定"
            tipTltConstructive = true
            tipTltElevated = false
        }

        return [
            MacroBreadthMetric(
                id: "breadth_curve_10y_3m",
                code: "10Y − 3M",
                titleEN: "Yield Curve Slope",
                titleZH: "美债期限利差",
                valueText: slopeText,
                statusEN: slopeStatusEN,
                statusZH: slopeStatusZH,
                isConstructive: slopeConstructive,
                isElevatedStress: slopeElevated,
                linkedAsset: .us3m
            ),
            MacroBreadthMetric(
                id: "breadth_hyg_credit",
                code: "HYG",
                titleEN: "High-Yield Credit",
                titleZH: "高收益信用脉搏",
                valueText: hygText,
                statusEN: hygStatusEN,
                statusZH: hygStatusZH,
                isConstructive: hygConstructive,
                isElevatedStress: hygElevated,
                linkedAsset: .hyg
            ),
            MacroBreadthMetric(
                id: "breadth_copper_gold",
                code: "CU / AU",
                titleEN: "Copper / Gold Ratio",
                titleZH: "铜金比增长脉冲",
                valueText: cuAuText,
                statusEN: cuAuStatusEN,
                statusZH: cuAuStatusZH,
                isConstructive: cuAuConstructive,
                isElevatedStress: cuAuElevated,
                linkedAsset: .copper
            ),
            MacroBreadthMetric(
                id: "breadth_usdjpy_carry",
                code: "USD/JPY",
                titleEN: "Yen Carry Tension",
                titleZH: "日元套息张力",
                valueText: jpyText,
                statusEN: jpyStatusEN,
                statusZH: jpyStatusZH,
                isConstructive: jpyConstructive,
                isElevatedStress: jpyElevated,
                linkedAsset: .usdjpy
            ),
            MacroBreadthMetric(
                id: "breadth_gold_silver",
                code: "AU / AG",
                titleEN: "Gold / Silver Ratio",
                titleZH: "金银比避险温度",
                valueText: auAgText,
                statusEN: auAgStatusEN,
                statusZH: auAgStatusZH,
                isConstructive: auAgConstructive,
                isElevatedStress: auAgElevated,
                linkedAsset: .silver
            ),
            MacroBreadthMetric(
                id: "breadth_rut_spx",
                code: "RUT / SPX",
                titleEN: "Small-Cap Breadth",
                titleZH: "小盘股风险广度",
                valueText: rutSpxText,
                statusEN: rutSpxStatusEN,
                statusZH: rutSpxStatusZH,
                isConstructive: rutSpxConstructive,
                isElevatedStress: rutSpxElevated,
                linkedAsset: .rut
            ),
            MacroBreadthMetric(
                id: "breadth_hyg_lqd",
                code: "HYG / LQD",
                titleEN: "Credit Appetite",
                titleZH: "高低信用利差",
                valueText: hygLqdText,
                statusEN: hygLqdStatusEN,
                statusZH: hygLqdStatusZH,
                isConstructive: hygLqdConstructive,
                isElevatedStress: hygLqdElevated,
                linkedAsset: .lqd
            ),
            MacroBreadthMetric(
                id: "breadth_tip_tlt",
                code: "TIP / TLT",
                titleEN: "Real-Rate Breakeven",
                titleZH: "通胀盈亏平衡",
                valueText: tipTltText,
                statusEN: tipTltStatusEN,
                statusZH: tipTltStatusZH,
                isConstructive: tipTltConstructive,
                isElevatedStress: tipTltElevated,
                linkedAsset: .tip
            )
        ]
    }

    private static func buildKzgLens(
        core: CoreScores,
        tnx: Metrics,
        us3m: Metrics,
        dxy: Metrics,
        vix: Metrics,
        hyg: Metrics,
        copper: Metrics,
        usdjpy: Metrics,
        sox: Metrics
    ) -> (en: String, zh: String) {
        let slopeBps = (tnx.price - us3m.price) * 100.0
        let slopeStr = String(format: "%+.0f bps", abs(slopeBps) < 0.5 ? 0.0 : slopeBps)
        let vixStr = String(format: "%.1f", vix.price)

        let driverCandidates: [(score: Double, en: String, zh: String)] = [
            (abs(4.25 - tnx.price) * 11.5, String(format: "US10Y at %.2f%%", tnx.price), String(format: "10年美债 %.2f%%", tnx.price)),
            (abs(102.0 - dxy.price) * 1.95, String(format: "DXY at %.1f", dxy.price), String(format: "美元指数 %.1f", dxy.price)),
            (max(0.0, vix.price - 16.0) * 1.85, "VIX hedging at \(vixStr)", "VIX 波动率 \(vixStr)"),
            (abs(hyg.change30D) * 2.1, "HYG credit (\(MacroFormatting.signedPercent(hyg.change30D, decimals: 1)) 30D)", "高收益信用债（30日 \(MacroFormatting.signedPercent(hyg.change30D, decimals: 1))）"),
            (abs(copper.change30D) * 1.05, "Dr. Copper (\(MacroFormatting.signedPercent(copper.change30D, decimals: 1)) 30D)", "铜博士（30日 \(MacroFormatting.signedPercent(copper.change30D, decimals: 1))）"),
            (max(0.0, usdjpy.price - 154.0) * 1.25 + max(0.0, -usdjpy.change30D) * 1.4, String(format: "USD/JPY carry at ¥%.1f", usdjpy.price), String(format: "美元/日元套息 ¥%.1f", usdjpy.price)),
            (abs(sox.change30D) * 1.45, "SOX semis (\(MacroFormatting.signedPercent(sox.change30D, decimals: 1)) 30D)", "费城半导体（30日 \(MacroFormatting.signedPercent(sox.change30D, decimals: 1))）")
        ]

        let topDriver = driverCandidates.max(by: { $0.score < $1.score }) ?? (0.0, "cross-asset balance", "跨资产均衡")

        switch core.regime {
        case .expansion:
            return (
                en: "10Y−3M sits at \(slopeStr) with VIX calm at \(vixStr); led by \(topDriver.en), benign funding costs and positive breadth keep Q1 Expansion intact.",
                zh: "10Y-3M 利差报 \(slopeStr)、VIX 维持 \(vixStr) 低位，在\(topDriver.zh)主导下融资环境温和，Q1 流动性扩张格局稳固。"
            )
        case .reflation:
            return (
                en: "With 10Y−3M at \(slopeStr) and VIX at \(vixStr), \(topDriver.en) tightens marginal liquidity while cyclical earnings resilience sustains Q4 Reflation.",
                zh: "10Y-3M 利差 \(slopeStr) 且 VIX 处 \(vixStr)，\(topDriver.zh)收紧边际流动性，但周期盈利韧性仍支撑 Q4 再通胀脉冲。"
            )
        case .stagflation:
            return (
                en: "10Y−3M tracks \(slopeStr) alongside VIX \(vixStr); \(topDriver.en) underscores slowing equity breadth paired with sticky real-asset defense in Q2.",
                zh: "10Y-3M 利差 \(slopeStr) 叠加 VIX \(vixStr)，\(topDriver.zh)凸显权益动能放缓与避险防御并存的 Q2 滞胀特征。"
            )
        case .panicFlush:
            return (
                en: "10Y−3M stands at \(slopeStr) with VIX elevated at \(vixStr); \(topDriver.en) anchors cross-asset tightening, keeping risk discipline central in Q3.",
                zh: "10Y-3M 利差报 \(slopeStr) 且 VIX 升至 \(vixStr)，\(topDriver.zh)牵引跨资产融资收紧，Q3 紧缩出清阶段宜聚焦流动性与波动率监测。"
            )
        }
    }

    private struct TrajectoryCheckpointSpec {
        let id: String
        let daysAgo: Int
        let fraction: Double
        let labelEN: String
        let labelZH: String
    }

    private static let trajectorySpecs: [TrajectoryCheckpointSpec] = [
        TrajectoryCheckpointSpec(id: "t_28d", daysAgo: 28, fraction: 0.00, labelEN: "T-28d", labelZH: "28日前"),
        TrajectoryCheckpointSpec(id: "t_21d", daysAgo: 21, fraction: 0.25, labelEN: "T-21d", labelZH: "21日前"),
        TrajectoryCheckpointSpec(id: "t_14d", daysAgo: 14, fraction: 0.50, labelEN: "T-14d", labelZH: "14日前"),
        TrajectoryCheckpointSpec(id: "t_7d", daysAgo: 7, fraction: 0.75, labelEN: "T-7d", labelZH: "7日前"),
        TrajectoryCheckpointSpec(id: "t_3d", daysAgo: 3, fraction: 0.88, labelEN: "T-3d", labelZH: "3日前"),
        TrajectoryCheckpointSpec(id: "today", daysAgo: 0, fraction: 1.00, labelEN: "Today", labelZH: "今日")
    ]

    /// Computes a deterministic 6-checkpoint 30-day regime trajectory trail derived directly
    /// from all 36 benchmarks' 30D closing histories, terminating identically at `current`.
    private static func computeTrajectory(
        snapshot: MarketSnapshot,
        current: CoreScores
    ) -> [RegimeTrajectoryPoint] {
        let map = snapshot.quoteMap
        let seriesByAsset: [MacroAssetID: [Double]] = Dictionary(
            MacroAssetID.allCases.map { asset in
                let rawHistory = (map[asset]?.history ?? []).map(\.close).filter { $0.isFinite && $0 > 0 }
                if rawHistory.count >= 2 {
                    return (asset, rawHistory)
                }
                return (asset, asset.fallback30DCloses)
            },
            uniquingKeysWith: { _, latest in latest }
        )

        return trajectorySpecs.map { spec in
            if spec.daysAgo == 0 {
                return RegimeTrajectoryPoint(
                    id: spec.id,
                    daysAgo: 0,
                    labelEN: spec.labelEN,
                    labelZH: spec.labelZH,
                    coordinate: current.coordinate,
                    regime: current.regime,
                    liquidityScore: current.liquidityScore,
                    growthScore: current.growthScore,
                    stressScore: current.stressScore
                )
            }

            let tnx = sampledMetrics(for: .us10y, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let dxy = sampledMetrics(for: .dxy, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let vix = sampledMetrics(for: .vix, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let gold = sampledMetrics(for: .gold, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let wti = sampledMetrics(for: .wti, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let ndx = sampledMetrics(for: .ndx, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let sox = sampledMetrics(for: .sox, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let btc = sampledMetrics(for: .btc, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let spx = sampledMetrics(for: .spx, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let hstech = sampledMetrics(for: .hstech, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let us3m = sampledMetrics(for: .us3m, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let hyg = sampledMetrics(for: .hyg, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let copper = sampledMetrics(for: .copper, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let usdjpy = sampledMetrics(for: .usdjpy, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let eth = sampledMetrics(for: .eth, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let tlt = sampledMetrics(for: .tlt, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let tip = sampledMetrics(for: .tip, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let lqd = sampledMetrics(for: .lqd, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let eurusd = sampledMetrics(for: .eurusd, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let rut = sampledMetrics(for: .rut, fraction: spec.fraction, seriesByAsset: seriesByAsset)
            let nikkei = sampledMetrics(for: .nikkei, fraction: spec.fraction, seriesByAsset: seriesByAsset)

            let scores = evaluateCore(
                tnx: tnx, dxy: dxy, vix: vix, gold: gold, wti: wti,
                ndx: ndx, sox: sox, btc: btc, spx: spx, hstech: hstech,
                us3m: us3m, hyg: hyg, copper: copper, usdjpy: usdjpy, eth: eth, tlt: tlt,
                tip: tip, lqd: lqd, eurusd: eurusd, rut: rut, nikkei: nikkei
            )

            return RegimeTrajectoryPoint(
                id: spec.id,
                daysAgo: spec.daysAgo,
                labelEN: spec.labelEN,
                labelZH: spec.labelZH,
                coordinate: scores.coordinate,
                regime: scores.regime,
                liquidityScore: scores.liquidityScore,
                growthScore: scores.growthScore,
                stressScore: scores.stressScore
            )
        }
    }

    private static func sampledMetrics(
        for asset: MacroAssetID,
        fraction: Double,
        seriesByAsset: [MacroAssetID: [Double]]
    ) -> Metrics {
        let fallbackPrice = (asset.fallbackPrice.isFinite && asset.fallbackPrice > 0.0) ? asset.fallbackPrice : 1.0
        let series = seriesByAsset[asset] ?? asset.fallback30DCloses
        guard !series.isEmpty else {
            return Metrics(price: fallbackPrice, change1D: 0.0, change30D: 0.0, bps1D: 0.0)
        }
        let rawPrice = interpolateSeries(series, at: fraction)
        let price = (rawPrice.isFinite && rawPrice > 0.0) ? rawPrice : fallbackPrice
        let prevFraction = max(0.0, fraction - (1.0 / Double(max(series.count - 1, 1))))
        let rawPrevPrice = interpolateSeries(series, at: prevFraction)
        let prevPrice = (rawPrevPrice.isFinite && rawPrevPrice > 0.0) ? rawPrevPrice : price
        let rawStartPrice = series[0]
        let startPrice = (rawStartPrice.isFinite && rawStartPrice > 0.0) ? rawStartPrice : price

        let rawC1 = prevPrice > 0.0 ? ((price - prevPrice) / prevPrice) * 100.0 : 0.0
        let rawC30 = startPrice > 0.0 ? ((price - startPrice) / startPrice) * 100.0 : 0.0
        let rawBps1D = (price - prevPrice) * 100.0
        return Metrics(
            price: price,
            change1D: rawC1.isFinite ? rawC1 : 0.0,
            change30D: rawC30.isFinite ? rawC30 : 0.0,
            bps1D: rawBps1D.isFinite ? rawBps1D : 0.0
        )
    }

    private static func interpolateSeries(_ series: [Double], at fraction: Double) -> Double {
        guard series.count > 1 else { return series.first ?? 0.0 }
        let f = clamp(fraction, min: 0.0, max: 1.0)
        let scaled = f * Double(series.count - 1)
        let maxIdx = series.count - 1
        let rawFloor = floor(scaled)
        let lowIdx = rawFloor.isFinite ? Swift.min(Swift.max(Int(rawFloor), 0), maxIdx) : 0
        let highIdx = Swift.min(lowIdx + 1, maxIdx)
        let t = scaled - Double(lowIdx)
        let value = series[lowIdx] * (1.0 - t) + series[highIdx] * t
        return value.isFinite ? value : series[lowIdx]
    }

    private struct Metrics {
        let price: Double
        let change1D: Double
        let change30D: Double
        let bps1D: Double
    }

    private static func priceAndChanges(for asset: MacroAssetID, in map: [MacroAssetID: AssetQuote]) -> Metrics {
        let fallbackPrice = (asset.fallbackPrice.isFinite && asset.fallbackPrice > 0.0) ? asset.fallbackPrice : 1.0
        if let quote = map[asset] {
            let safePrice = (quote.price.isFinite && quote.price > 0.0) ? quote.price : fallbackPrice
            let safeC1 = quote.change1DPercent.isFinite ? quote.change1DPercent : 0.0
            let safeC30 = quote.change30DPercent.isFinite ? quote.change30DPercent : 0.0
            let safeBps1D = quote.change1DBps.isFinite ? quote.change1DBps : 0.0
            return Metrics(
                price: safePrice,
                change1D: safeC1,
                change30D: safeC30,
                bps1D: safeBps1D
            )
        }
        let price = fallbackPrice
        let prev = asset.fallbackPreviousClose
        let rawC1 = (prev.isFinite && prev > 0.0) ? ((price - prev) / prev) * 100.0 : 0.0
        let first = asset.fallback30DCloses.first ?? prev
        let rawC30 = (first.isFinite && first > 0.0) ? ((price - first) / first) * 100.0 : 0.0
        let rawBps1D = prev.isFinite ? (price - prev) * 100.0 : 0.0
        return Metrics(
            price: price,
            change1D: rawC1.isFinite ? rawC1 : 0.0,
            change30D: rawC30.isFinite ? rawC30 : 0.0,
            bps1D: rawBps1D.isFinite ? rawBps1D : 0.0
        )
    }

    private static func detectDivergences(
        tnx: Metrics,
        dxy: Metrics,
        vix: Metrics,
        gold: Metrics,
        wti: Metrics,
        ndx: Metrics,
        sox: Metrics,
        btc: Metrics,
        spx: Metrics,
        hstech: Metrics,
        us3m: Metrics,
        hyg: Metrics,
        copper: Metrics,
        usdjpy: Metrics,
        lqd: Metrics,
        rut: Metrics,
        silver: Metrics
    ) -> [DivergenceSignal] {
        var signals: [DivergenceSignal] = []

        // Signal 1: Rates vs Gold
        if tnx.change30D > 1.5 && gold.change30D < -2.0 {
            signals.append(DivergenceSignal(
                id: "rates_pressuring_gold",
                code: "RATES × GOLD",
                titleEN: "Rising Yields Pressuring Gold",
                titleZH: "美债走高承压黄金",
                detailEN: "US 10Y is up \(MacroFormatting.signedPercent(tnx.change30D)) over 30D while Gold softened \(MacroFormatting.signedPercent(gold.change30D)), reflecting real-rate headwinds.",
                detailZH: "10年美债30日走强 \(MacroFormatting.signedPercent(tnx.change30D)) 而黄金回调 \(MacroFormatting.signedPercent(gold.change30D))，反映实际利率抬升压制。",
                primaryAsset: .us10y,
                secondaryAsset: .gold,
                metricTag: String(format: "10Y %.2f%%", tnx.price),
                severity: .elevated
            ))
        } else if tnx.change30D > 1.5 && gold.change30D > 2.5 {
            signals.append(DivergenceSignal(
                id: "rates_gold_co_bid",
                code: "RATES × GOLD",
                titleEN: "Rates & Gold Rising Together",
                titleZH: "利率与黄金罕见同涨",
                detailEN: "Gold gained \(MacroFormatting.signedPercent(gold.change30D)) despite firmer yields—classic fiscal-risk or sovereign hedge divergence.",
                detailZH: "收益率走高背景下黄金仍涨 \(MacroFormatting.signedPercent(gold.change30D))，呈现典型财政风险与央行避险共振。",
                primaryAsset: .gold,
                secondaryAsset: .us10y,
                metricTag: MacroFormatting.signedPercent(gold.change30D),
                severity: .watch
            ))
        }

        // Signal 2: SOX vs NDX Leadership
        let semiSpread = sox.change30D - ndx.change30D
        if semiSpread >= 2.0 {
            signals.append(DivergenceSignal(
                id: "sox_leading_ndx",
                code: "SOX × NDX",
                titleEN: "Semis Outperforming Nasdaq",
                titleZH: "半导体领跑纳指100",
                detailEN: "PHLX Semiconductor leads Nasdaq 100 by \(MacroFormatting.signedPercent(semiSpread)) (30D), signaling resilient AI hardware cycle breadth.",
                detailZH: "费城半导体30日跑赢纳斯达克100达 \(MacroFormatting.signedPercent(semiSpread))，显示算力硬件周期景气度具韧性。",
                primaryAsset: .sox,
                secondaryAsset: .ndx,
                metricTag: MacroFormatting.signedPercent(semiSpread),
                severity: .constructive
            ))
        } else if semiSpread <= -2.0 {
            signals.append(DivergenceSignal(
                id: "sox_lagging_ndx",
                code: "SOX × NDX",
                titleEN: "Semis Lagging Mega-Cap Tech",
                titleZH: "半导体跑输纳指权重",
                detailEN: "SOX trails NDX by \(MacroFormatting.signedPercent(semiSpread)) over 30D, pointing to cyclical hardware caution vs software safety.",
                detailZH: "费城半导体近30日落后纳指100约 \(MacroFormatting.signedPercent(semiSpread))，资金更偏好大盘软件防御属性。",
                primaryAsset: .sox,
                secondaryAsset: .ndx,
                metricTag: MacroFormatting.signedPercent(semiSpread),
                severity: .watch
            ))
        }

        // Signal 3: VIX vs S&P 500
        if vix.price >= 19.0 && spx.change30D > -5.0 {
            signals.append(DivergenceSignal(
                id: "vix_elevated_vs_spx",
                code: "VIX × SPX",
                titleEN: "Elevated VIX vs Resilient Equities",
                titleZH: "VIX高位但标普相对抗跌",
                detailEN: "VIX at \(String(format: "%.2f", vix.price)) signals active institutional tail-hedging even as S&P 500 stays orderly (\(MacroFormatting.signedPercent(spx.change30D)) 30D).",
                detailZH: "VIX 处于 \(String(format: "%.2f", vix.price)) 高位而标普30日仅波动 \(MacroFormatting.signedPercent(spx.change30D))，显示机构尾部对冲仓位较重。",
                primaryAsset: .vix,
                secondaryAsset: .spx,
                metricTag: String(format: "VIX %.1f", vix.price),
                severity: vix.price >= 24.0 ? .elevated : .watch
            ))
        } else if vix.price >= 26.0 && spx.change30D <= -5.0 {
            signals.append(DivergenceSignal(
                id: "vix_spike_spx_deleveraging",
                code: "VIX × SPX",
                titleEN: "Acute Volatility & Equity Deleveraging",
                titleZH: "波动率急升与权益同步去杠杆",
                detailEN: "VIX jumped to \(String(format: "%.2f", vix.price)) alongside a \(MacroFormatting.signedPercent(spx.change30D)) 30D S&P 500 drawdown, signaling systematic risk-parity unwinding.",
                detailZH: "VIX 冲高至 \(String(format: "%.2f", vix.price)) 且标普30日回撤 \(MacroFormatting.signedPercent(spx.change30D))，系统性去杠杆压力显著升温。",
                primaryAsset: .vix,
                secondaryAsset: .spx,
                metricTag: String(format: "VIX %.1f", vix.price),
                severity: .elevated
            ))
        }

        // Signal 4: DXY vs BTC Liquidity Squeeze
        if dxy.change30D > 1.5 && btc.change30D < -8.0 {
            signals.append(DivergenceSignal(
                id: "dxy_squeezing_btc",
                code: "DXY × BTC",
                titleEN: "Dollar Squeeze Weighing on Crypto",
                titleZH: "强美元挤压高弹性加密流动性",
                detailEN: "DXY climbed \(MacroFormatting.signedPercent(dxy.change30D)) over 30D while BTC adjusted \(MacroFormatting.signedPercent(btc.change30D)), tracking offshore liquidity contraction.",
                detailZH: "美元指数30日上行 \(MacroFormatting.signedPercent(dxy.change30D))，比特币同期回撤 \(MacroFormatting.signedPercent(btc.change30D))，印证边际流动性收紧。",
                primaryAsset: .dxy,
                secondaryAsset: .btc,
                metricTag: String(format: "DXY %.1f", dxy.price),
                severity: .elevated
            ))
        } else if dxy.change30D < -1.0 && btc.change30D > 8.0 {
            signals.append(DivergenceSignal(
                id: "dxy_weak_btc_bid",
                code: "DXY × BTC",
                titleEN: "Softer Dollar Fueling Risk Beta",
                titleZH: "弱美元推动高弹性资产回暖",
                detailEN: "DXY eased \(MacroFormatting.signedPercent(dxy.change30D)) alongside BTC \(MacroFormatting.signedPercent(btc.change30D)) 30D expansion.",
                detailZH: "美元指数回落 \(MacroFormatting.signedPercent(dxy.change30D))，比特币30日走强 \(MacroFormatting.signedPercent(btc.change30D))，流动性释放信号明确。",
                primaryAsset: .btc,
                secondaryAsset: .dxy,
                metricTag: MacroFormatting.signedPercent(btc.change30D),
                severity: .constructive
            ))
        }

        // Signal 5: WTI vs US10Y Inflation Check
        if wti.change30D < -4.0 && tnx.price >= 4.75 {
            signals.append(DivergenceSignal(
                id: "oil_cooling_rates_sticky",
                code: "WTI × 10Y",
                titleEN: "Cooling Oil vs Sticky Treasury Yields",
                titleZH: "油价回落但美债利率维持粘性",
                detailEN: "WTI slipped \(MacroFormatting.signedPercent(wti.change30D)) (30D) yet 10Y holds \(String(format: "%.2f%%", tnx.price)), pointing to term-premium dominance over energy inflation.",
                detailZH: "WTI原油30日走弱 \(MacroFormatting.signedPercent(wti.change30D)) 而10年美债仍处 \(String(format: "%.2f%%", tnx.price))，说明期限溢价而非油价主导利率高位。",
                primaryAsset: .wti,
                secondaryAsset: .us10y,
                metricTag: String(format: "$%.1f", wti.price),
                severity: .watch
            ))
        }

        // Signal 6: HSTECH vs NDX Regional Tech Divergence
        let asiaTechSpread = hstech.change30D - ndx.change30D
        if abs(asiaTechSpread) >= 4.0 {
            let leading = asiaTechSpread > 0
            signals.append(DivergenceSignal(
                id: leading ? "hstech_leading_ndx" : "hstech_lagging_ndx",
                code: "HSTECH × NDX",
                titleEN: leading ? "HK Tech Outpacing US Tech" : "HK Tech Discount Widening vs NDX",
                titleZH: leading ? "恒生科技跑赢美股纳指" : "恒生科技相对纳指折价扩大",
                detailEN: "3033.HK vs NDX 30D spread sits at \(MacroFormatting.signedPercent(asiaTechSpread)), capturing cross-Pacific capital rotation.",
                detailZH: "恒生科技ETF与纳指100近30日相对剪刀差达 \(MacroFormatting.signedPercent(asiaTechSpread))，反映跨市场科技资金再平衡。",
                primaryAsset: .hstech,
                secondaryAsset: .ndx,
                metricTag: MacroFormatting.signedPercent(asiaTechSpread),
                severity: leading ? .constructive : .watch
            ))
        }

        // Signal 7: Yield Curve Inversion / Bear Steepening (10Y x 3M)
        let curveSlopeBps = (tnx.price - us3m.price) * 100.0
        if curveSlopeBps < -10.0 {
            signals.append(DivergenceSignal(
                id: "curve_10y_3m_inverted",
                code: "10Y × 3M",
                titleEN: "10Y−3M Treasury Curve Inverted",
                titleZH: "美债 10Y-3M 收益率曲线倒挂",
                detailEN: "US 10Y (\(String(format: "%.2f%%", tnx.price))) sits \(String(format: "%.0f bps", abs(curveSlopeBps))) below 3M T-Bills (\(String(format: "%.2f%%", us3m.price))), signaling restrictive front-end policy.",
                detailZH: "10年美债（\(String(format: "%.2f%%", tnx.price))）低于3月期国库券（\(String(format: "%.2f%%", us3m.price))）达 \(String(format: "%.0f bps", abs(curveSlopeBps)))，反映短端政策利率高度紧缩。",
                primaryAsset: .us3m,
                secondaryAsset: .us10y,
                metricTag: String(format: "%.0fbp", curveSlopeBps),
                severity: curveSlopeBps <= -50.0 ? .elevated : .watch
            ))
        } else if curveSlopeBps >= 75.0 && tnx.price >= 4.75 {
            signals.append(DivergenceSignal(
                id: "curve_bear_steepening",
                code: "10Y × 3M",
                titleEN: "Term-Premium Bear Steepening",
                titleZH: "长端期限溢价驱动曲线走陡",
                detailEN: "10Y−3M spread widened to \(String(format: "+%.0f bps", curveSlopeBps)) with 10Y at \(String(format: "%.2f%%", tnx.price)), signaling heavy long-end term-premium repricing.",
                detailZH: "10Y-3M 利差走阔至 \(String(format: "+%.0f bps", curveSlopeBps)) 且长端报 \(String(format: "%.2f%%", tnx.price))，体现显著的财政期限溢价重定价。",
                primaryAsset: .us10y,
                secondaryAsset: .us3m,
                metricTag: String(format: "+%.0fbp", curveSlopeBps),
                severity: .watch
            ))
        }

        // Signal 8: Credit vs Equities Fracture (HYG x SPX)
        let equityCreditSpread = spx.change30D - hyg.change30D
        if hyg.change30D <= -2.0 && equityCreditSpread >= 2.0 {
            signals.append(DivergenceSignal(
                id: "credit_equity_fracture",
                code: "HYG × SPX",
                titleEN: "High-Yield Credit Lagging Equities",
                titleZH: "高收益信用债走弱背离股市",
                detailEN: "HYG declined \(MacroFormatting.signedPercent(hyg.change30D, decimals: 1)) over 30D while S&P 500 held \(MacroFormatting.signedPercent(spx.change30D, decimals: 1))—credit stress often leads equity volatility.",
                detailZH: "高收益信用债30日回落 \(MacroFormatting.signedPercent(hyg.change30D, decimals: 1)) 而标普仍录得 \(MacroFormatting.signedPercent(spx.change30D, decimals: 1))，信用端承压往往领先股市波动。",
                primaryAsset: .hyg,
                secondaryAsset: .spx,
                metricTag: MacroFormatting.signedPercent(hyg.change30D, decimals: 1),
                severity: hyg.change30D <= -3.5 ? .elevated : .watch
            ))
        } else if hyg.change30D <= -2.5 && spx.change30D <= -2.5 {
            signals.append(DivergenceSignal(
                id: "credit_equity_co_stress",
                code: "HYG × SPX",
                titleEN: "Credit & Equity Stress Co-Widening",
                titleZH: "信用利差与权益同步承压",
                detailEN: "HYG (\(MacroFormatting.signedPercent(hyg.change30D, decimals: 1))) and SPX (\(MacroFormatting.signedPercent(spx.change30D, decimals: 1))) are retreating together, confirming broader funding tightening.",
                detailZH: "HYG（\(MacroFormatting.signedPercent(hyg.change30D, decimals: 1))）与标普（\(MacroFormatting.signedPercent(spx.change30D, decimals: 1))）同步回调，印证跨市场信用与权益融资收紧。",
                primaryAsset: .hyg,
                secondaryAsset: .spx,
                metricTag: MacroFormatting.signedPercent(hyg.change30D, decimals: 1),
                severity: .elevated
            ))
        }

        // Signal 9: Dr. Copper vs Gold Industrial Signal (CU x AU)
        let cuAuSpread = copper.change30D - gold.change30D
        if copper.change30D <= -5.0 && cuAuSpread <= -2.5 {
            signals.append(DivergenceSignal(
                id: "copper_lagging_gold_industrial",
                code: "CU × AU",
                titleEN: "Dr. Copper Underperforming Gold",
                titleZH: "铜博士跑输黄金释放工业降温",
                detailEN: "Copper fell \(MacroFormatting.signedPercent(copper.change30D, decimals: 1)) (30D), lagging Gold by \(MacroFormatting.signedPercent(cuAuSpread, decimals: 1)) and flashing cautious global manufacturing breadth.",
                detailZH: "铜期货30日回调 \(MacroFormatting.signedPercent(copper.change30D, decimals: 1))，跑输黄金达 \(MacroFormatting.signedPercent(cuAuSpread, decimals: 1))，释放全球工业需求降温信号。",
                primaryAsset: .copper,
                secondaryAsset: .gold,
                metricTag: MacroFormatting.signedPercent(cuAuSpread, decimals: 1),
                severity: .watch
            ))
        } else if copper.change30D >= 4.0 && cuAuSpread >= 3.0 {
            signals.append(DivergenceSignal(
                id: "copper_leading_gold_reflation",
                code: "CU × AU",
                titleEN: "Dr. Copper Outpacing Gold",
                titleZH: "铜博士领跑黄金印证工业扩张",
                detailEN: "Copper advanced \(MacroFormatting.signedPercent(copper.change30D, decimals: 1)) (30D), beating Gold by \(MacroFormatting.signedPercent(cuAuSpread, decimals: 1)) on firmer industrial demand.",
                detailZH: "铜期货30日走强 \(MacroFormatting.signedPercent(copper.change30D, decimals: 1))，领先黄金 \(MacroFormatting.signedPercent(cuAuSpread, decimals: 1))，印证制造业周期回暖。",
                primaryAsset: .copper,
                secondaryAsset: .gold,
                metricTag: MacroFormatting.signedPercent(cuAuSpread, decimals: 1),
                severity: .constructive
            ))
        }

        // Signal 10: Yen Carry Stress (USDJPY x VIX / US10Y)
        if usdjpy.change30D <= -3.5 && vix.price >= 18.0 {
            signals.append(DivergenceSignal(
                id: "yen_carry_unwind_stress",
                code: "JPY × VIX",
                titleEN: "Yen Carry Unwind & Volatility Spike",
                titleZH: "日元套息平仓与波动率共振",
                detailEN: "USD/JPY dropped \(MacroFormatting.signedPercent(usdjpy.change30D, decimals: 1)) toward ¥\(String(format: "%.1f", usdjpy.price)) alongside VIX \(String(format: "%.1f", vix.price)), signaling active carry-trade deleveraging.",
                detailZH: "美元/日元30日急跌 \(MacroFormatting.signedPercent(usdjpy.change30D, decimals: 1)) 至 ¥\(String(format: "%.1f", usdjpy.price)) 并伴随 VIX \(String(format: "%.1f", vix.price))，显示日元套息杠杆加速平仓。",
                primaryAsset: .usdjpy,
                secondaryAsset: .vix,
                metricTag: String(format: "¥%.1f", usdjpy.price),
                severity: .elevated
            ))
        } else if usdjpy.price >= 158.0 && tnx.price >= 4.50 {
            signals.append(DivergenceSignal(
                id: "yen_carry_stretch_zone",
                code: "JPY × 10Y",
                titleEN: "USD/JPY Carry Intervention Watch",
                titleZH: "美元/日元步入高位干预警戒区",
                detailEN: "USD/JPY stretched to ¥\(String(format: "%.1f", usdjpy.price)) with US 10Y at \(String(format: "%.2f%%", tnx.price)), raising asymmetric BOJ intervention and carry-snapback risk.",
                detailZH: "美元/日元升至 ¥\(String(format: "%.1f", usdjpy.price)) 叠加10年美债 \(String(format: "%.2f%%", tnx.price))，日央行政策干预与套息反转风险升温。",
                primaryAsset: .usdjpy,
                secondaryAsset: .us10y,
                metricTag: String(format: "¥%.1f", usdjpy.price),
                severity: usdjpy.price >= 160.0 ? .elevated : .watch
            ))
        }

        // Signal 11: Small-Cap Breadth Fracture (RUT x SPX)
        let smallCapSpread = rut.change30D - spx.change30D
        if smallCapSpread <= -2.5 {
            signals.append(DivergenceSignal(
                id: "rut_lagging_spx_breadth",
                code: "RUT × SPX",
                titleEN: "Small-Cap Breadth Narrowing",
                titleZH: "罗素小盘股跑输大盘广度收窄",
                detailEN: "Russell 2000 trails S&P 500 by \(MacroFormatting.signedPercent(smallCapSpread, decimals: 1)) (30D), signaling rate-sensitive refinancing pressure across domestic cyclicals.",
                detailZH: "罗素2000近30日跑输标普500达 \(MacroFormatting.signedPercent(smallCapSpread, decimals: 1))，显示高利率正挤压本土中小盘再融资弹性。",
                primaryAsset: .rut,
                secondaryAsset: .spx,
                metricTag: MacroFormatting.signedPercent(smallCapSpread, decimals: 1),
                severity: .watch
            ))
        } else if smallCapSpread >= 3.0 {
            signals.append(DivergenceSignal(
                id: "rut_leading_spx_breadth",
                code: "RUT × SPX",
                titleEN: "Small-Cap Cyclical Rotation",
                titleZH: "小盘股领涨印证广度扩散",
                detailEN: "Russell 2000 outpaces S&P 500 by \(MacroFormatting.signedPercent(smallCapSpread, decimals: 1)) (30D), confirming healthy risk-on breadth beyond mega-caps.",
                detailZH: "罗素2000近30日跑赢标普500达 \(MacroFormatting.signedPercent(smallCapSpread, decimals: 1))，印证资金由权重股向实体中小盘健康扩散。",
                primaryAsset: .rut,
                secondaryAsset: .spx,
                metricTag: MacroFormatting.signedPercent(smallCapSpread, decimals: 1),
                severity: .constructive
            ))
        }

        // Signal 12: HY vs IG Credit Tier Divergence (HYG x LQD) & Gold/Silver Ratio Stress
        let creditTierSpread = hyg.change30D - lqd.change30D
        if creditTierSpread <= -2.0 {
            signals.append(DivergenceSignal(
                id: "hyg_lagging_lqd_credit",
                code: "HYG × LQD",
                titleEN: "High-Yield Credit Trailing Investment Grade",
                titleZH: "高收益信用债相对投资级走弱",
                detailEN: "HYG lagged LQD by \(MacroFormatting.signedPercent(creditTierSpread, decimals: 1)) over 30D, reflecting rising quality preference inside corporate credit.",
                detailZH: "高收益债 HYG 近30日跑输投资级债 LQD 达 \(MacroFormatting.signedPercent(creditTierSpread, decimals: 1))，机构信用配置明显向高质量防御迁移。",
                primaryAsset: .hyg,
                secondaryAsset: .lqd,
                metricTag: MacroFormatting.signedPercent(creditTierSpread, decimals: 1),
                severity: creditTierSpread <= -3.5 ? .elevated : .watch
            ))
        } else if silver.price > 1e-6 {
            let ratio = gold.price / silver.price
            if ratio.isFinite && ratio >= 86.0 {
                signals.append(DivergenceSignal(
                    id: "gold_silver_defensive_stretch",
                    code: "AU × AG",
                    titleEN: "Gold/Silver Ratio Flashing Defensive Stress",
                    titleZH: "金银比攀升释放防御避险信号",
                    detailEN: "Gold/Silver stretched to \(String(format: "%.1fx", ratio)), pointing to safe-haven bullion preference over industrial silver beta.",
                    detailZH: "金银比拉升至 \(String(format: "%.1fx", ratio)) 高位，反映资金更青睐黄金主权避险属性而非白银工业弹性。",
                    primaryAsset: .silver,
                    secondaryAsset: .gold,
                    metricTag: String(format: "%.1fx", ratio),
                    severity: .watch
                ))
            }
        }

        // Always keep at least one calm equilibrium card if markets are tightly aligned
        if signals.isEmpty {
            signals.append(DivergenceSignal(
                id: "cross_asset_aligned",
                code: "CROSS-ASSET",
                titleEN: "Cross-Asset Correlations Aligned",
                titleZH: "跨资产相关性处于均衡区间",
                detailEN: "Rates, credit, FX, commodities, volatility, and equities are moving within normal historical dispersion bands without acute regime fractures.",
                detailZH: "利率、信用、汇率、商品、波动率与权益资产走势保持历史常态联动，暂未出现极端跨市场背离。",
                primaryAsset: .spx,
                secondaryAsset: .us10y,
                metricTag: "NORMAL",
                severity: .constructive
            ))
        }

        return signals.sorted { $0.severity > $1.severity }
    }

    private static func clamp(_ value: Double, min lower: Double, max upper: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return upper }
            if value == -.infinity { return lower }
            return Swift.min(Swift.max(0.0, lower), upper)
        }
        return Swift.min(Swift.max(value, lower), upper)
    }
}
