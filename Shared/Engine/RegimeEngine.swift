import CoreGraphics
import Foundation

public enum RegimeCompassGeometry: Sendable {
    /// Maps a normalized quadrant coordinate `[-1, 1]` into the safe visual corridor inside `plotRect`.
    public static func plotPoint(for coordinate: QuadrantCoordinate, in plotRect: CGRect) -> CGPoint {
        let normX = min(max(0.5 + coordinate.x * 0.34, 0.15), 0.85)
        let normY = min(max(0.5 - coordinate.y * 0.31, 0.18), 0.82)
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
        let clampedX = min(max(candidate.x, plotRect.minX + 40.0), plotRect.maxX - 40.0)
        let clampedY = min(max(candidate.y, plotRect.minY + 26.0), plotRect.maxY - 26.0)
        return CGPoint(x: clampedX, y: clampedY)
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

        let core = evaluateCore(
            tnx: tnx, dxy: dxy, vix: vix, gold: gold, wti: wti,
            ndx: ndx, sox: sox, btc: btc, spx: spx, hstech: hstech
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
            hstech: hstech
        )

        let trajectory = computeTrajectory(snapshot: snapshot, current: core)

        return RegimeAssessment(
            regime: core.regime,
            liquidityScore: core.liquidityScore,
            growthScore: core.growthScore,
            stressScore: core.stressScore,
            coordinate: core.coordinate,
            confidence: core.confidence,
            divergences: divergences,
            trajectory: trajectory,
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
        hstech: Metrics
    ) -> CoreScores {
        // 1. Global Liquidity Score (0...100): higher = easier dollar & funding conditions
        let yieldLevelTerm = (4.25 - tnx.price) * 14.5
        let yieldTrendTerm = clamp(-tnx.change30D * 1.1, min: -12.0, max: 12.0)
        let dxyLevelTerm = (102.0 - dxy.price) * 2.5
        let dxyTrendTerm = clamp(-dxy.change30D * 1.8, min: -10.0, max: 10.0)
        let btcLiquidityTerm = clamp(btc.change30D * 0.40, min: -16.0, max: 16.0)
        let vixDragTerm = -max(0.0, vix.price - 16.0) * 1.15
        let goldReserveTerm = clamp(gold.change30D * 0.35, min: -6.0, max: 8.0)

        let rawLiquidity = 52.0
            + yieldLevelTerm
            + yieldTrendTerm
            + dxyLevelTerm
            + dxyTrendTerm
            + btcLiquidityTerm
            + vixDragTerm
            + goldReserveTerm
        let liquidityScore = clamp(rawLiquidity, min: 0.0, max: 100.0)

        // 2. Growth & Risk Momentum Score (-100...+100): higher = cyclical expansion
        let equity30DComposite = (spx.change30D * 3.1)
            + (ndx.change30D * 2.4)
            + (sox.change30D * 2.0)
            + (hstech.change30D * 0.9)
        let shortTermImpulse = (spx.change1D * 4.5) + (sox.change1D * 3.0) + (ndx.change1D * 2.5)
        let semiLeadership = clamp((sox.change30D - spx.change30D) * 1.1, min: -15.0, max: 15.0)
        let oilGrowthTax = wti.price > 92.0 ? -(wti.price - 92.0) * 1.4 : (wti.price < 62.0 ? -(62.0 - wti.price) * 0.8 : 2.5)
        let volContractionDrag = -max(0.0, vix.price - 21.0) * 2.4

        let rawGrowth = equity30DComposite + shortTermImpulse + semiLeadership + oilGrowthTax + volContractionDrag
        let growthScore = clamp(rawGrowth, min: -100.0, max: 100.0)

        // 3. Cross-Asset Stress Score (0...100): higher = tighter volatility & deleveraging risk
        let vixLevelStress = clamp((vix.price - 12.0) * 2.45, min: 0.0, max: 46.0)
        let vixSpikeStress = clamp(max(0.0, vix.change1D) * 1.35, min: 0.0, max: 14.0)
        let yieldStress = clamp(max(0.0, tnx.price - 4.25) * 14.5 + max(0.0, tnx.change30D) * 0.75, min: 0.0, max: 22.0)
        let dollarStress = clamp(max(0.0, dxy.price - 102.5) * 2.6, min: 0.0, max: 14.0)
        let drawdownStress = clamp(max(0.0, -spx.change30D) * 2.1 + max(0.0, -btc.change30D) * 0.35, min: 0.0, max: 24.0)
        let stressScore = clamp(vixLevelStress + vixSpikeStress + yieldStress + dollarStress + drawdownStress, min: 0.0, max: 100.0)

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
    /// from the 10 benchmarks' 30D closing histories, terminating identically at `current`.
    private static func computeTrajectory(
        snapshot: MarketSnapshot,
        current: CoreScores
    ) -> [RegimeTrajectoryPoint] {
        let map = snapshot.quoteMap
        let seriesByAsset: [MacroAssetID: [Double]] = Dictionary(
            uniqueKeysWithValues: MacroAssetID.allCases.map { asset in
                let rawHistory = (map[asset]?.history ?? []).map(\.close).filter { $0.isFinite && $0 > 0 }
                if rawHistory.count >= 2 {
                    return (asset, rawHistory)
                }
                return (asset, asset.fallback30DCloses)
            }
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

            let scores = evaluateCore(
                tnx: tnx, dxy: dxy, vix: vix, gold: gold, wti: wti,
                ndx: ndx, sox: sox, btc: btc, spx: spx, hstech: hstech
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
        let series = seriesByAsset[asset] ?? asset.fallback30DCloses
        guard !series.isEmpty else {
            return Metrics(price: asset.fallbackPrice, change1D: 0, change30D: 0, bps1D: 0)
        }
        let price = interpolateSeries(series, at: fraction)
        let prevFraction = max(0.0, fraction - (1.0 / Double(max(series.count - 1, 1))))
        let prevPrice = interpolateSeries(series, at: prevFraction)
        let startPrice = series[0]

        let c1 = prevPrice > 0 ? ((price - prevPrice) / prevPrice) * 100.0 : 0.0
        let c30 = startPrice > 0 ? ((price - startPrice) / startPrice) * 100.0 : 0.0
        return Metrics(price: price, change1D: c1, change30D: c30, bps1D: (price - prevPrice) * 100.0)
    }

    private static func interpolateSeries(_ series: [Double], at fraction: Double) -> Double {
        guard series.count > 1 else { return series.first ?? 0.0 }
        let f = clamp(fraction, min: 0.0, max: 1.0)
        let scaled = f * Double(series.count - 1)
        let lowIdx = Int(floor(scaled))
        let highIdx = min(lowIdx + 1, series.count - 1)
        let t = scaled - Double(lowIdx)
        return series[lowIdx] * (1.0 - t) + series[highIdx] * t
    }

    private struct Metrics {
        let price: Double
        let change1D: Double
        let change30D: Double
        let bps1D: Double
    }

    private static func priceAndChanges(for asset: MacroAssetID, in map: [MacroAssetID: AssetQuote]) -> Metrics {
        if let quote = map[asset] {
            return Metrics(
                price: quote.price,
                change1D: quote.change1DPercent,
                change30D: quote.change30DPercent,
                bps1D: quote.change1DBps
            )
        }
        let price = asset.fallbackPrice
        let prev = asset.fallbackPreviousClose
        let c1 = prev > 0 ? ((price - prev) / prev) * 100.0 : 0.0
        let first = asset.fallback30DCloses.first ?? prev
        let c30 = first > 0 ? ((price - first) / first) * 100.0 : 0.0
        return Metrics(price: price, change1D: c1, change30D: c30, bps1D: (price - prev) * 100.0)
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
        hstech: Metrics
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

        // Always keep at least one calm equilibrium card if markets are tightly aligned
        if signals.isEmpty {
            signals.append(DivergenceSignal(
                id: "cross_asset_aligned",
                code: "CROSS-ASSET",
                titleEN: "Cross-Asset Correlations Aligned",
                titleZH: "跨资产相关性处于均衡区间",
                detailEN: "Rates, FX, volatility, and equities are moving within normal historical dispersion bands without acute regime fractures.",
                detailZH: "利率、汇率、波动率与权益资产走势保持历史常态联动，暂未出现极端跨市场背离。",
                primaryAsset: .spx,
                secondaryAsset: .us10y,
                metricTag: "NORMAL",
                severity: .constructive
            ))
        }

        return signals.sorted { $0.severity > $1.severity }
    }

    private static func clamp(_ value: Double, min lower: Double, max upper: Double) -> Double {
        Swift.min(Swift.max(value, lower), upper)
    }
}
