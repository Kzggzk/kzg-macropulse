# MacroPulse — RPI Evolution Chronicle (`EVOLUTION_LOG.md`)

> Permanent engineering, visual-craft, root-cause, and red-team audit chronicle maintained by the **RPI (Recursive Perpetual Improvement) Engine**.
> Every cycle records: **Real Shipped Leap**, **Architecture Decisions & Invariants**, **Root Causes Fixed**, **Verification Evidence**, and **Red-Team 3 Pain Points + 3 Breakthroughs** feeding the next 72-hour release.

---

## `v1.00` (Build 15) — Baseline App Store Launch
- **Shipped**: 2026-12-07 (Submitted `48821fea-e45c-42d2-8295-6549e21c5917`) → **Approved on First Review & Live on Global App Store (`6842953726`)** on 2026-12-09.
- **Architecture Foundation**:
  - Zero-dependency pure Swift 5.10 + SwiftUI + Swift Charts + WidgetKit (`iOS 17.0+`, `SWIFT_STRICT_CONCURRENCY: complete`).
  - Strict target boundary: `Shared/` shared cleanly by `MacroPulse` and `MacroPulseWidget`; `Sources/` strictly isolated from Widget target (enforced by `scripts/verify_project.py`).
  - Design system: Carbon Obsidian (`#09090B`), Milled Graphite (`#111216`), Anodized Slate (`#181A20`), Satin Champagne Gold (`#DFB66A`), calibrated Emerald (`#2EC486`) & Crimson (`#E55353`), zero pure `#000000`, zero default iOS `Slider()`, ScrollView-safe `PrecisionFaderControl`.
- **Invariants Locked**:
  1. `8×8` correlation matrix MUST remain symmetric & positive semi-definite (`min λ >= 0`).
  2. Zero force-unwraps, zero `try!`, zero `as!`, zero deprecated `UIScreen.main` / `NavigationView` / `.navigationBarHidden`.
  3. Zero tracking, zero third-party SDKs, zero hardcoded secrets, zero Binance endpoints (US App Review safe).
  4. Strict 24-hour `HH:mm` GMT formatting and `en_US` comma grouping for all high-value assets.
- **Red-Team Audit of Live `v1.00` (3 Sharpest Pain Points → Resolved in `v1.01`)**:
  1. **Black-Box Regime Scores** → Solved via `RegimeAttributionEngine` + interactive KPI drawer.
  2. **Disconnected Calendar & Stress Lab** → Solved via `CatalystShockProfile` + 1-tap `Simulate / 推演冲击` + Category Filter Strip.
  3. **Silent State Loss & Zero Visible Release History** → Solved via `SnapshotStore` Mix persistence + Risk Profile strip + `MacroPulseChangelogSheet`.

---

## `v1.01` (Commits `31ef3f0` → `76c130f`) — RPI Wave 1: Explainable Regime Attribution, Catalyst Bridge & Zero-Click 72h Release Pipeline
- **Shipped User-Visible & Logic Leaps**:
  1. **Explainable Regime Attribution & Flip Threshold Engine (`Shared/Engine/RegimeAttributionEngine.swift` + `RadarView`)**: Exact 1:1 signed factor attribution + concrete Regime-Flip Triggers + 1-tap reversal simulation.
  2. **1-Tap Catalyst → Stress Lab Bridge + Category Filter (`Sources/Models/MacroEvent.swift` + `MacroCalendarView` + `StressLabView`)**: Calibrated 4-factor `CatalystShockProfile` on every event + composable Sector/Tier filters.
  3. **Educational Mix Persistence + Primary Risk / Best Hedge Callout (`SnapshotStore` + `StressEngine` + `StressLabView`)**: Fixed relaunch reset bug + live `BENIGN/MODERATE/ELEVATED/SEVERE` drawdown strip.
  4. **In-App Visible Bilingual Changelog (`MacroPulseChangelog` + `SettingsView`)** + **72-Hour Zero-Click ASC Release Pipeline (`scripts/auto_release_asc.py`)**.
- **Verification Evidence**:
  - Real `macos-15` Xcode 26.3 CI (`Run #16`): **79/79 Swift unit tests PASS (0.440s) + 3/3 XCUITests PASS + 21/21 real iOS 26 Simulator screenshots**.
  - Real-device pixel audit healed EN hero pill truncation, ZH duplicate `"FOMC"` banner prefix, and changelog navbar title repetition (`76c130f`).

---

## `v1.02` (Build 18 · 2026-12-11) — 9-Round RPI Mega Upgrade: 16 Benchmarks, Dual Swiss Light/Dark Craft, 6-Size Widgets & KZG Monograph Identity

### 9-Round RRI Execution Ledger (R1–R9)
- **Round 1 — 16-Benchmark Live Universe (`Shared/Models/MacroAsset.swift`, `MacroDataService.swift`, `MacroFormatting.swift`)**:
  - Expanded `MacroAssetID` from 10 to **16 live global benchmarks** (`^TNX`, `DX-Y.NYB`, `^VIX`, `GC=F`, `CL=F`, `^NDX`, `^SOX`, `BTC-USD`, `^GSPC`, `3033.HK`, plus `^IRX` US3M, `HYG`, `HG=F` Dr. Copper, `JPY=X`, `ETH-USD`, `TLT`), preserving `coreEight` intact and adding US-safe Coinbase (`ETH-USD`) + Kraken (`XETHZUSD`) fallbacks alongside BTC.
- **Round 2 — Cross-Market Breadth, Curve/Credit/Carry Regime Engine & KZG Lens (`RegimeModels.swift`, `RegimeEngine.swift`, `RegimeAttributionEngine.swift`, `SnapshotStore.swift`)**:
  - Incorporated `HYG`, `USD/JPY`, `ETH`, `Copper`, `10Y–3M` curve slope, and `TLT` directly into Liquidity, Growth, and Stress scores with 1:1 exact factor attribution sums.
  - Added 4 live `breadthMetrics` (`10Y−3M Curve`, `HYG Credit`, `Copper/Gold`, `USD/JPY Carry`), 4 new divergence signals, data-grounded `kzgLensEN`/`kzgLensZH`, and `AppThemeMode` + `KzgSignatureEnabled` persistence in `SnapshotStore`.
- **Round 3 — 16-Asset Stress Engine, Historical Crises & Per-Asset Driver Shocks (`StressEngine.swift`, `MacroPulseChangelog.swift`, `MacroPulseTests.swift`)**:
  - Extended stress beta projection to all 16 benchmarks (keeping the 8×8 PSD correlation matrix and all 28 bilingual pair explanations untouched).
  - Added 3 one-tap **Historical Crisis Replays** (`crisis_2020_covid`, `crisis_2022_rates`, `crisis_2024_yen_carry`), calibrated `driverShock(for:)` across all 16 assets, and expanded deterministic unit coverage to **>= 110 Swift unit tests**.
- **Round 4 — Dual Swiss Museum Ivory Light × Carbon Obsidian Dark Theme & KZG Seal (`Resources/Info.plist`, `ObsidianTheme.swift`, `PrecisionFaderControl.swift`)**:
  - Lifted the forced `UIUserInterfaceStyle=Dark` plist lock so the app honors `System / Dark Obsidian / Light Ivory` natively.
  - Upgraded `ObsidianTheme` to dynamic `adaptiveColor` tokens pairing Carbon Obsidian (`#09090B` / `#DFB66A`) with Swiss Museum Ivory (`#F6F2EA` / `#FFFFFF` / `#9A7228`), added `ObsidianTypography` and `@MainActor KZGMonographSeal`, and adapted `PrecisionFaderControl` for equal tactile depth in Light & Dark modes.
- **Round 5 — Enriched 6-Size Lock & Home Screen Widget Suite (`Widget/MacroPulseWidget.swift`, `MacroPulseWidgetBundle.swift`)**:
  - Upgraded WidgetKit target to all **6 families** (`.accessoryCircular`, `.accessoryRectangular`, `.accessoryInline`, `.systemSmall`, `.systemMedium`, and new `.systemLarge` Institutional Command Deck) with Light/Dark adaptation, `10Y–3M` curve & `HYG` breadth readouts, 6-benchmark matrix, and strict `Shared/`-only target isolation.
- **Round 6 — Interactive 30D Compass Replay Scrubber, KZG Lens & Breadth Ribbon (`ContentView.swift`, `RadarView.swift`)**:
  - Switched `ContentView` to adaptive `.preferredColorScheme(viewModel.preferredColorScheme)` and dynamic Light/Dark tab bar styling.
  - Added Masthead quick theme toggle (`radar_theme_toggle`), 6-stop 30D compass scrubber (`compass_step_0`..`compass_step_5` + `compass_reset_today`), KZG Macro Desk lens, 4-metric Cross-Market Breadth Ribbon linking directly to Asset Details, and 16-asset Category Filter Pills.
- **Round 7 — ±1σ Volatility Envelope, 4-Quadrant Asset Playbook & 1-Tap Driver Stress (`AssetDetailSheet.swift`)**:
  - Added interactive `±1σ` rolling volatility band overlay (`asset_chart_band_toggle`) around the 20D EMA curve with Spot-vs-EMA20 & range percentile callouts, a 4-Quadrant Regime Playbook highlighting the live regime, and 1-tap `asset_stress_driver_button` launching Stress Lab pre-loaded with that asset's primary macro shock.
- **Round 8 — Historical Crisis Strip, 16-Asset Impulse Chart, 72h Catalyst Archive & 6-Size Brief Studio (`MacroPulseViewModel.swift`, `L10n.swift`, `MacroEvent.swift`, `StressLabView.swift`, `MacroCalendarView.swift`, `BriefPosterView.swift`, `SettingsView.swift`)**:
  - Added `historicalCrisesStrip` (`crisis_*`) and dynamic-height 16-benchmark diverging impulse chart (`CGFloat(max(sorted.count, 10) * 29 + 18)`) in `StressLabView`.
  - Added `MacroEventSchedule.recentEvents(withinHours: 72)` and collapsible **Recent Releases (72h)** strip (`calendar_recent_toggle`) in `MacroCalendarView` so just-released catalysts (such as Dec 10 US CPI) stay accessible for post-event stress replay.
  - Integrated `KZGMonographSeal` + `brief_kzg_stamp_toggle` into the 1080×1350 Morning Brief PNG studio, expanded the live Widget Preview Gallery to all 6 sizes (`widget_preview_*`), and added Appearance Theme (`theme_option_*`) + KZG Editorial Desk Signature (`settings_kzg_toggle`) controls in `SettingsView`.
- **Round 9 — Light Ivory XCUITests, Release Metadata, Static Audit & Singapore 365×24 Autopilot (`MacroPulseUITests.swift`, `project.yml`, `metadata/*/release_notes.txt`, `scripts/verify_project.py`, `scripts/sg_command_dispatch.py`)**:
  - Bumped `project.yml` to `MARKETING_VERSION: "1.02"` / `CURRENT_PROJECT_VERSION: "18"`, authored concise App-Store-ready bilingual `v1.02` `release_notes.txt`, and added `testCaptureLightIvoryModeAndV102Features()` capturing `14_light_radar`, `15_light_detail`, and `16_light_brief_widgets` while preserving all 13 EN + 13 ZH captures.
  - Deployed isolated Singapore 365×24 ASC fleet watchdog & `@AppName` command queue (`sg-console:/home/ubuntu/kzg-ios-autopilot/`) with local CLI bridge `scripts/sg_command_dispatch.py`.

### Architecture Decisions & Invariants Preserved
- **Target Isolation**: `Shared/` remains 100% free of `Sources/` references; `MacroPulseWidget` compiles solely against `Shared/` + `Widget/`.
- **Strict Swift 5.10 Concurrency**: `@MainActor` on ViewModel, App, Haptics, `KZGMonographSeal`, and all Views; `Sendable` across all models, engines, formatters, and stores; zero `await` inside `XCTAssert*`.
- **Luxury & Compliance Guardrails**: Zero `#000000` / `0x000000` / `Color.black`, zero default iOS `Slider()`, zero `.foregroundColor()`, zero force-unwraps (`!`), zero `try!` / `as!`, zero tracking SDKs, zero hardcoded secrets, zero Binance domains.

---

## Red-Team Audit of `v1.02` → Queued Into `v1.03` (Next 72h Cycle)
### 3 Sharpest Remaining Opportunities
1. **Single-Scenario View in Stress Lab**: Users can now replay 5 presets + 3 historical crises + custom setups, but cannot pin two shocks side-by-side on a comparative impulse delta chart.
2. **iPad Split-View Inspection**: Regular-width iPad layouts render crisp 2-column grids, yet opening an asset detail still presents a modal sheet instead of a persistent side-by-side inspector pane.
3. **Widget Deep-Link Granularity**: All 6 widgets deep-link cleanly to `macropulse://radar`, while specific curve/catalyst sections could deep-link straight into `macropulse://asset/US3M` or `macropulse://calendar`.

### 3 Highest-Leverage Breakthroughs for `v1.03`
1. **Dual-Scenario Compare Mode (A vs B)** inside `StressLabView` for side-by-side 16-asset & educational-mix resilience comparison.
2. **iPad Persistent Master-Detail Command Deck** eliminating modal context-switching on regular-width screens.
3. **Section-Aware Deep-Links on Large & Medium Widgets** opening the exact tapped benchmark or catalyst directly.

---

## `v1.03` (Build `#22` · 2026-12-12) — RPI Cycle 3: Scenario Comparison (A vs B), Macro Threshold Watch, Widget Deep-Links, Dual-Page Brief & iPad Command Deck
- **Prior Release Proof**: `v1.02` (`Build #21`, Submission `cb6df67d-dd92-48f2-a145-cec41634366f`) passed Apple Review on the **first try in <12 hours** (`READY_FOR_DISTRIBUTION`, 0 clicks, \$0 Public-Repo `macos-15` CI).
- **Shipped User-Visible & Logic Leaps (`v1.03`)**:
  1. **Side-by-Side Scenario Comparison (`Sources/Engine/ScenarioComparisonEngine.swift` + `StressLabView`)**: Compare any 2 crises, presets, saved scenarios, or live faders head-to-head with Portfolio Mix spread `Δ`, Asymmetric Hedge callout, and 16-asset divergence bars sorted by spread magnitude.
  2. **Macro Threshold Watch & Live Alerts (`Shared/Engine/MacroAlertEngine.swift` + `Sources/Views/MacroAlertsSheet.swift` + `RadarView`)**: 5 institutional default triggers (`VIX ≥ 22`, `US10Y ≥ 5.00%`, `10Y–3M ≤ 0 bps`, `USD/JPY ≥ 160`, `Stress ≥ 75`) + custom user watches across all 16 benchmarks, local persistence, Masthead bell badge, and compact triggered watch strip.
  3. **Interactive Widget Deep-Links (`Widget/MacroPulseWidget.swift` + `MacroPulseViewModel`)**: Section-aware `Link(destination:)` targets inside `.systemMedium` and `.systemLarge` widgets routing directly to `macropulse://asset/<ticker>`, `macropulse://stress/compare`, `macropulse://alerts`, and `macropulse://brief/scorecard`.
  4. **Dual-Page Executive Morning Brief Studio (`BriefPosterView`)**: Adds Page 2 (**Regime Attribution & Risk Scorecard**, `1080×1350`, all 3 museum themes + optional KZG Seal) showing factor drivers, closest flip triggers, next catalyst shock, and active threshold watch status.
  5. **iPad Adaptive 2-Column Command Deck (`RadarView`)**: Regular-width iPad layouts display the Compass + Triad + Breadth + Divergences on the left alongside the 16-benchmark grid/heatmap.
- **Zero-Cost Continuous Auto-Release Architecture & Verification**:
  - Public `Kzggzk/kzg-macropulse` repo delivers \$0 unlimited `macos-15` Xcode 26.3 testing + TestFlight signing with zero credentials in source (all signing assets isolated in GitHub Secrets).
  - Verified **148/148 Swift unit tests PASS + 5/5 XCUITests PASS** and uploaded as **`v1.03` Build `#22` (`VALID`)** on Apple TestFlight, paired with Singapore 365×24 Watchdog (`auto_release_enabled: true`).

---

## `v1.04` (Build `#23` · 2026-12-12) — RPI Mega-Wave: 24-Asset Depth, Recursive Discovery, 6-Factor Analog/Causal Lab, Verified Calendar & iPad Pro Dual-Pane CI

### Shipped User-Visible & Quantitative Breakthroughs (`v1.04`)
1. **24-Benchmark 7-Class Global Universe & 8 Breadth Gauges (`MacroAsset`, `MacroDataService`, `MacroFormatting`, `RegimeModels`, `RegimeEngine`, `RegimeAttributionEngine`)**:
   - Promoted `.credit` to its own asset class (`HYG`, `LQD`) and added 8 live-verified Yahoo v8 benchmarks (`TIP`, `LQD`, `EURUSD=X`, `CNY=X`, `SI=F`, `NG=F`, `^RUT`, `^N225`) while keeping `MacroAssetID.coreEight` untouched.
   - Expanded live `breadthMetrics` from 4 to **8 institutional gauges** (`+Gold/Silver Ratio`, `+RUT/SPX Small-Cap Breadth`, `+HYG/LQD Credit Appetite`, `+TIP/TLT Real-Rate Breakeven`), integrated `RUT`, `LQD`, `EURUSD`, `NIKKEI`, `TIP` into `RegimeEngine` with 1:1 exact `RegimeAttributionEngine` score sums, and added `MacroAssetID.peerRelationships(for:)` (4 distinct peers per asset) plus `MacroRegime.encyclopediaProfile`.
2. **Statistical Extremes, Quadrant Encyclopedia & Recursive Peer Navigation (`TechnicalIndicators`, `MacroPulseViewModel`, `RadarView`, `AssetDetailSheet`)**:
   - Added `TechnicalIndicators.relativeStrengthIndex(points:period:)`, `zScore30D(points:spotPrice:)`, and `annualizedVolatilityPercent(points:)`.
   - Added interactive `Q1–Q4` **Quadrant Encyclopedia** pills on the Regime Compass, an **Inline Quick Inspector** inside the iPad Pro regular-width Dual-Pane Command Deck, and recursive peer-to-peer Asset Detail drilling (`drillIntoPeerAsset` / `popPeerAsset`) with breadcrumb back-navigation, RSI/Z-Score/Vol ribbon, and 4-factor Macro Sensitivity bars.
3. **6-Factor Stress Lab, Historical Analog Matcher & 3-Hop Causal Transmission Explorer (`StressEngine`, `ScenarioComparisonEngine`, `StressLabView`, `ObsidianTheme`)**:
   - Extended `ShockParameters` with default-zero Pro variables (`creditShockBps` `-100...+250 bps`, `fxCarryShockPercent` `-10...+10%`) for 100% source/Codable backward compatibility across all 24 asset impulses and A-vs-B comparison.
   - Built `matchHistoricalAnalogs(for:)` (cosine similarity against 6 canonical crises: 2008 GFC, 2013 Taper Tantrum, 2020 COVID, 2022 Tightening, 2023 Regional Banks, 2024 Yen Carry), interactive 3-node `causalTransmissionChain(for:simulation:)`, `singleFactorSensitivity(for:)`, and 3-template `portfolioTiltSolutions(currentMix:simulation:)`.
   - Added `ObsidianMotion` + reduce-motion-safe `HorologicalPulseHalo` and `.contentTransition(.numericText())` living numeric transitions.
4. **Root-Cause Calendar Fact-Check & 27-Metric Watch (`MacroEvent`, `MacroAlertEngine`, `MacroCalendarView`, `MacroAlertsSheet`)**:
   - **Root Cause Fixed**: Replaced inaccurate Dec 16, 2026 FOMC placeholder with the verified official **Dec 9, 2026 19:00 GMT FOMC (+SEP)** release, updated upcoming Dec 2026 dates (`Dec 15 PPI`, `Dec 17 BoE & ECB`, `Dec 18 BoJ`, `Dec 23 Core PCE`), aligned all 2027 FOMC rate decisions to the Fed's revised schedule (`Jan 27`, `Mar 17`, `Apr 28`, `Jun 9`, `Jul 28`, `Sep 15`, `Nov 17`), and expanded `recentEvents` to a **7-day (`168h`)** lookback so Dec 9 FOMC and Dec 10 CPI both surface cleanly.
   - Expanded `MacroAlertMetric` to **27 metrics** (24 benchmarks + `10Y-3M`, `Gold/Silver`, `Macro Stress`).
5. **Dual-Device iPhone + iPad Pro 13-inch CI Visual Gate & Institutional Store Copy (`.github/workflows/ios-ci.yml`, `MacroPulseTests`, `MacroPulseUITests`, `metadata/`)**:
   - Upgraded CI Job 1 to execute both iPhone 16 Pro (full unit + UI suite, **182+ unit tests**) and **iPad Pro 13-inch Simulator** (`testCaptureIPadDualPaneCommandDeck` extracting `ipad_01_radar_duo_dark` & `ipad_02_radar_duo_light`), with zero macOS Bash 3.2 heredoc-in-`$()` traps (`bash -n` enforced in `verify_project.py`).
   - Upgraded bilingual App Store `description.txt`, `subtitle.txt`, and `release_notes.txt` to reflect the full 24-benchmark, dual-device, dual-theme, 6-factor Stress Lab architecture while arming `v1.04` Build `#23` (`VALID` in TestFlight) for Singapore 24×7 auto-submission when the 72h review guard opens (`2026-12-15 01:28 CST`).

### `v1.04` Autonomous App Store Approval Proof
- **Approved on First Review in <11 Hours (3/3 Consecutive First-Try Approvals)**: Submission `56e072ac-e3c4-4c0b-8c21-f79c6f4ad184` (`v1.04` Build `#23`) was submitted automatically by the Singapore 24×7 Watchdog (`auto_release_enabled: true`) once the 72h guard opened and reached **`READY_FOR_DISTRIBUTION`** in under 11 hours with zero rejections and zero manual clicks (`v1.00` → `v1.02` → `v1.04` = 3/3 consecutive first-try approvals).

---

## `v1.05` (Build `#25` · 2026-12-15) — RPI Cycle 5: Multi-Currency Valuation Overlay, Institutional Desks, Realized Regime Ledger, Drawdown Risk Budget Solver & 2-Page Executive PDF Monograph

### Shipped User-Visible & Quantitative Breakthroughs (`v1.05`)
1. **Live Multi-Currency Valuation Overlay (`Shared/Engine/CurrencyConversionEngine.swift`, `AssetDetailSheet`, `RadarView`, `SettingsView`)**:
   - Added Foundation-only `DisplayCurrency` (`USD`, `CNY`, `JPY`, `EUR`) and `CurrencyConversionEngine` converting all 11 USD-denominated commodities, crypto, and bond ETFs (`GOLD`, `SILVER`, `WTI`, `NATGAS`, `COPPER`, `BTC`, `ETH`, `TLT`, `LQD`, `HYG`, `TIP`) using live `USDCNY`, `USDJPY`, and inverted `EURUSD` quotes with `en_US` comma grouping and 0-decimal JPY formatting `>= 1,000`.
   - Automatically computes mainland RMB per-gram bullion pricing (`troyOunceGrams = 31.1034768`, e.g., Gold `¥785.6/克` / `¥785.6/g` and Silver `¥9.38/克` / `¥9.38/g`) directly in the Asset Detail hero currency bar and iPad inline Quick Inspector, persisted via `SnapshotStore.savePreferredCurrencyRaw`.
2. **Institutional Watchlist Desks (`Shared/Models/WatchlistDesk.swift`, `RadarView`, `MacroPulseViewModel`)**:
   - Introduced 6 curated `MacroWatchlistDesk` lenses (`All 24`, `Pinned`, `Asia & China`, `US Tech & AI`, `Inflation & Real`, `Credit & Cycle`) with persisted active desk state (`SnapshotStore.saveActiveDeskRaw`), instant pill counts, bilingual desk subtitles, and automatic category-filter reset when switching into a focused desk.
3. **90-Day Realized Regime History Ledger & Session Deltas (`Shared/Persistence/RegimeHistoryLedger.swift`, `RadarView`, `Widget/MacroPulseWidget.swift`)**:
   - Built Foundation-only `RegimeLedgerEntry`, `SessionDeltaSummary`, and `RegimeHistoryStore` (`maxEntries = 90`, strict UTC `yyyy-MM-dd` day keys, App-Group-safe persistence via `SnapshotStore.saveRegimeLedgerData`).
   - First-run recording automatically seeds 4 prior-week checkpoints derived from `assessment.trajectory` alongside today's snapshot so users immediately see a rich realized+baseline tape and session-over-session `ΔL / ΔG / ΔS` and regime-shift badges; wired `macropulse://ledger` deep-link across Widgets and `MacroPulseViewModel`.
4. **Drawdown Risk Budget & 1-Tap Iterative Auto-Fit Solver (`Sources/Engine/StressEngine.swift`, `StressLabView`, `MacroPulseViewModel`)**:
   - Added `RiskBudgetEvaluation` and `StressEngine.evaluateRiskBudget(maxDrawdownPercent:mix:simulation:)` featuring live budget utilization (`0...1.5`), breach detection, excess-loss readout, and a two-phase iterative Auto-Fit solver that steps high-drag risk buckets (`digitalAssets`, `equitiesTech`) down and rotates weight into the scenario's strongest defensive hedges (`goldCommodities`, `treasuriesCash`) until modeled impact fits within budget or reaches maximum valid defense.
   - Added interactive `-5% / -8% / -12% / -15%` threshold chips (`risk_budget_chip_*`) and 1-tap `Auto-Fit Mix to Budget` CTA (`stress_risk_budget_autofit`) inside `StressLabView`, persisted via `SnapshotStore.saveRiskBudgetPercent`.
5. **2-Page Executive PDF Monograph Export & Public-Repo Hygiene (`Sources/Views/BriefPosterView.swift`, `RSI_LEDGER.md`, `scripts/verify_project.py`)**:
   - Added `MacroBriefPDF` (`Transferable`, `Sendable`) and `UIGraphicsPDFRenderer` 2-page PDF monograph export combining Page 1 (Executive Pulse) and Page 2 (Attribution & Risk Scorecard) via native `ShareLink` (`brief_export_pdf_button`).
   - **Public-Repo Hygiene Fix**: Scrubbed Apple signing certificate and ASC API key identifiers on line 72 of `RSI_LEDGER.md` (`[REDACTED_CERT_ID]` / `[REDACTED_KEY_ID]`) and locked a permanent redaction guard into `scripts/verify_project.py`.
   - Expanded deterministic Swift unit tests from **186 → 226 tests** (`MacroPulseTests.swift`), added `testCaptureV105DesksCurrencyLedgerAndRiskBudget()` (`23_v105_currency_gold_cny`, `24_v105_regime_ledger`, `25_v105_risk_budget_autofit`), and added full `verify_v105_desk_currency_pdf_invariants` static gating in `verify_project.py`.

- **Internal Polish (`Build #27`, commit `6741c5e`)**: Eliminated currency-bar slide-ghosting and Stress Lab trailing-label clipping (`+100%`). `v1.05` remained internally staged and was not published publicly on the App Store; all `v1.05` features roll directly into `v1.06` alongside the 59-round upgrade.

---

## `v1.06` (Build `#28` · 2026-12-15) — 59-Round RPI Mega-Evolution: 36-Asset Sovereign Macro & Yield Desk

> Supersedes internally staged `v1.05` (Builds `#25–#27`) as the direct public upgrade path from live App Store `v1.04`. All `v1.06` code runs under Swift 5.10 strict concurrency (`SWIFT_STRICT_CONCURRENCY: complete`, iOS 17.0+, zero third-party SDKs, zero tracking, zero Binance endpoints).
> **Verification Status Note**: Static/lexical/cross-symbol checks run on the Linux build VM (no `swiftc`/Xcode installed); full Swift 5.10 compilation, simulator unit/UI tests, pixel audits, and TestFlight archiving execute in Wave C on `macos-15` Xcode 26.3 CI.

### Complete R1–R59 RRI Execution Ledger

| Rounds | Wave | Scope & Primary Files | Status |
| :--- | :--- | :--- | :--- |
| **R1–R3** | Wave A | Expand `MacroAssetID` `24 → 36` across `8` `AssetCategory`s (`.megaCap`: `NVDA`, `AAPL`, `MSFT`, `TSLA`, `TSM`, `AMZN`; `^FVX` `US5Y`, `^TYX` `US30Y`, `^GDAXI` `DAX`, `EEM`, `XLF`, `SOL-USD`), `6` US-safe crypto fallback URLs (BTC/ETH/SOL × Coinbase/Kraken), `20` multi-currency assets (`CurrencyConversionEngine`), `8` `MacroWatchlistDesk`s (`.all24` kept, `+.aiMegaCap`, `.europeGlobal`), `39` `MacroAlertMetric`s, `MacroPulseChangelog` `1.06` (`Shared/Models/`, `Shared/Services/`, `Shared/Utilities/`, `Shared/Engine/`). | Completed (Wave A audited) |
| **R4–R6** | Wave A | `Shared/Engine/YieldCurveEngine.swift` & `Sources/Views/YieldCurveSheet.swift`: 4-tenor `3M/5Y/10Y/30Y` today vs 30D ago, `10Y–3M`, `30Y–5Y`, `10Y–5Y`, butterfly `(2*y5 - y3m - y30) * 100`, 5 `YieldCurveShape` regimes, bilingual narrative, clickable tenor rows. | Completed (Wave A audited) |
| **R7–R9** | Wave A | `Shared/Engine/MarketSessionEngine.swift` & `Sources/Views/MarketSearchSheet.swift`: DST-aware IANA calendars for 5 venues (`TYO`, `HKG`, `LDN`, `NYC`, `24/7` Digital, weekend & lunch-break states) plus Spotlight-style grouped search UI. | Completed (Wave A audited) |
| **R10–R12** | Wave A | `Shared/Engine/SpreadRatioEngine.swift` & `Sources/Views/SpreadRatioSheet.swift`: 8 `MacroRatioID`s mapped 1:1 to `breadthMetrics`, tail-aligned 30D series, 20D EMA, `±1σ` shaded bands, Z-score, percentile (`0...100`), clickable Leg A/B chips. | Completed (Wave A audited) |
| **R13–R14** | Wave A | `Shared/Engine/TopMoversEngine.swift`: `TopMoversEngine` (`oneDay`, `thirtyDay`, `zScore` gainers/losers/stretched rankings) and `MacroSearchEngine` (assets, ratios, quadrants, quick tools). | Completed (Wave A audited) |
| **R15–R18** | Wave A | `Shared/Engine/MacroArcadeEngine.swift` & `Sources/Views/MacroArcadeSheet.swift`: strictly educational daily directional journal (`±0.35%` next-day auto-grading, `+15/+30 XP`), 12-question blind historical crisis quiz (`1998–2025`, balanced 3/3/3/3 answers, Stress Lab shock vectors), 8 `MasteryRank`s, 8 Swiss-engraved `MasteryMedal`s, `MacroArcadeStore`. | Completed (Wave A audited) |
| **R19–R21** | Wave A | `Shared/Engine/MorningRitualEngine.swift` & `Sources/Views/MorningRitualSheet.swift`: deterministic 5-card daily briefing deck with UTC consecutive-day streak tracking (`+25 XP` check-in) and swipeable `TabView(.page)` story sheet. | Completed (Wave A audited) |
| **R22–R24** | Wave A | `Shared/Engine/AssetDuelEngine.swift` & `Sources/Views/AssetDuelSheet.swift`: 1v1 PK comparison (Base-100 indexed & A/B ratio, log-return Pearson `r`, 6 featured pairs, dual 36-asset pickers). | Completed (Wave A audited) |
| **R25–R27** | Wave A | `Shared/Persistence/PersonalDeskStore.swift`, `Sources/Views/CustomDeskComposerSheet.swift` & `Sources/Views/MacroAlertsSheet.swift`: unlimited local `CustomWatchlistDesk`s (10 SF Symbols), 280-char trimmed per-asset thesis notes, and 39-metric alert picker grouped across 3 derived gauges + 8 categories. | Completed (Wave A audited) |
| **R28–R30** | Wave A | Quantitative & foundation APIs: `TechnicalIndicators` (`SupportResistanceLevels`, `maxDrawdownPercent`, `simpleMovingMovingAverage`, `pearsonCorrelation`), `StressEngine` (36-asset 6-factor betas, `rollingCorrelation30D`, `rollingCorrelationInsight`, 4 `EducationalMixTemplate`s, HHI `diversificationScore`), `ScenarioComparisonEngine` (36-asset, `.us5y`/`.us30y` excluded from allocatable hedge), `ObsidianTheme` (`.megaCap`, `EDITION 1.06`, `celebrationSpring`), `HapticsManager` (`isEnabled`, `playCelebrationChime`), `MacroEvent` (`CalendarTimezone` 5-zone `shortTag(isChinese:)` & `formattedDateTime(in:isChinese:)` preserving all 29 verified dates), `SnapshotStore` v1.06 helpers + `resetAllPreferences`. | Completed (Wave A audited) |
| **R31–R33** | Wave B | `Sources/ViewModels/MacroPulseViewModel.swift`: `ActiveV106Sheet`, 3rd `BriefPosterPage.yieldAndMovers`, v1.06 `@Published`/computed properties, cancellable `scheduleSheetTransition` single-sheet handoff, auto-grading on refresh, `macropulse://` deep-link expansion, `resetAllLocalPreferences`. | Completed (Wave B audited) |
| **R34–R36** | Wave B | `Sources/Localization/L10n.swift` & `Sources/Views/ContentView.swift`: 36-asset / 8-class copy updates, `briefPageYieldMoversTitle`, single `.sheet(item: $viewModel.activeV106Sheet)` hosting all 7 sheets with adaptive locale/theme, and `MacroArcadeSheet.swift` minor `Set.insert` discard hygiene. | Completed (Wave B audited) |
| **R37–R39** | Wave B | `Sources/Views/RadarView.swift`: compact quick-action strip (Search, 60s Ritual, Macro Arena, Yield Curve), Live Trading Floor Clock strip, Top Movers ribbon, tappable 8 breadth gauges, custom desks + `+ New` pill, tile note dot indicator, and iPad Pro 13-inch inline mini yield curve & quick actions. | Completed (Wave A audited) |
| **R40–R42** | Wave B | `Sources/Views/AssetDetailSheet.swift`: 1M right-edge `De...` X-axis fix via explicit interior dates, S/R + Fib 50% overlay, Price ⇄ Return % mode toggle, Max Drawdown % cell, 1-tap Duel PK CTA, and private 280-char thesis note inline editor. | Completed (Wave B audited) |
| **R43–R45** | Wave B | `Sources/Views/StressLabView.swift` & `Sources/Views/MacroCalendarView.swift`: Structural 8×8 ⇄ Live 30D Rolling correlation toggle, 4 mix template chips, Diversification Score badge, 8-category 36-asset impulse/compare filter, and 1-tap 5-timezone calendar switcher. | Completed (Wave B audited) |
| **R46–R48** | Wave B | `Sources/Views/BriefPosterView.swift` & `Sources/Views/SettingsView.swift`: Page 3 (`Yield & Movers`, `1080×1350`, pure SwiftUI `Path`/`Canvas`), 3-page `UIGraphicsPDFRenderer` monograph, haptics toggle, default landing tab picker, and local data reset confirmation. | Completed (Wave B audited) |
| **R49** | Wave B | `Widget/MacroPulseWidget.swift`: 10Y–3M, top 1D mover, and streak micro-pills on `systemMedium`/`systemLarge`, `systemLarge` quick-action deep-link footer, strict `Shared/`-only isolation (zero `Sources/` references, zero `confidence * 100`). | Completed (Wave B audited) |
| **R50** | Wave B | `Tests/MacroPulseTests/MacroPulseTests.swift` & `UITests/MacroPulseUITests/MacroPulseUITests.swift`: `226 → 318` deterministic unit tests with isolated `UserDefaults` suites + `testCaptureV106MegaUniverse` (7 captures `26–32`), plus `MacroAssetID.sol.compactNameZH` tightened to `"SOL现货"` (5 chars). | Completed (Wave B audited) |
| **R51** | Wave B | `project.yml` (`1.06` / Build 28), bilingual App Store metadata (`en-US` & `zh-Hans` `subtitle.txt`, `description.txt`, `release_notes.txt`), `ROADMAP.md`, `EVOLUTION_LOG.md`, and `scripts/verify_project.py` v1.06 invariant & redaction suite (`21 PASS / 0 WARN / 0 FAIL`, 36/36 Yahoo v8 + 6/6 crypto live). | Completed (Wave B audited) |
| **R52–R53** | Wave C | Checkpoint #1 push (`7041feb`) & `macos-15` Xcode 26.3 CI Run `#28` (`release_testflight=false`): **0 errors / 0 warnings**, **318/318** unit + **8/8** iPhone UI PASS; iPad hit `45m` job cap under runner throttling (zero ASC upload). | **Completed (Run `#28`)** |
| **R54–R55** | Wave C | Ruthless **40/40** iPhone screenshot pixel audit (`23` `De...` fixed; caught 3 P0s, 2 P1s, 4 P2s across `23`, `27`, `31`, `07`, `10`, `26`, `29`, `17`, `18`, status bar & horizontal scrolls). | **Completed (40/40 audited)** |
| **R56–R57** | Wave C | 5-worker parallel healing wave + independent audit (23 files, `0c0166c`): atomic currency/poster-theme pill flips, localized `xAxisDates` on `SpreadRatioSheet` & `AssetDuelSheet`, dynamic `.top`/`.bottom` yield curve labels, adaptive top safe-area status-bar scrim, edge-to-edge/faded horizontal scrolls, ritual VIX dedupe, unified `晨间仪式`/`宏观竞技场`/`完成`/`Done` copy, `≤ 0 bps`, `相比 2022`, `319` unit tests, `ios-ci.yml` `timeout-minutes: 90`, `33_v106_brief_page3_curve`, `CURRENT_PROJECT_VERSION: "29"`. | **Completed (21/21 PASS)** |
| **R58–R59** | Wave C | Checkpoint #2 green dual-device CI Run `#29` (`release_testflight=true`, `submit_appstore=false`): **0 errors / 0 warnings**, **319/319** unit + **8/8** iPhone UI + **1/1** iPad Pro 13-inch UI = **328/328 PASS**; **43/43** PNGs audited (`0` static P0 defects; `33_v106_brief_page3_curve`, `ipad_01`, `ipad_02` spotless; 2 transient mid-animation frames queued for `v1.07`); **`v1.06 (Build #29)` `VALID`** in TestFlight, synced to 24×7 cloud watchdog (36/36 Yahoo benchmarks + bilingual metadata) for 72h gate (`2026-12-18 01:31 CST`). | **Completed (`VALID`)** |

*(Note: 26/26 swarm workers across Wave A [11], Wave B [9], and Wave C healing [6] plus `ci-shepherd-v106` executed with zero file conflicts and zero compile errors/warnings on both real Xcode 26.3 CI runs. Two transient mid-animation CI capture frames — `MacroArcadeSheet` `quizRevealPanel` slide-in and `MacroCalendarView` `tierFilterRow` pill spring — plus three minor cosmetic items are queued in `ROADMAP.md` for `v1.07`.)*

### Architecture Decisions & Invariants Locked (`v1.06`)
1. **`ActiveV106Sheet` Single-Sheet Handoff**: All 7 new modal sheets route through a single `ActiveV106Sheet` enum (`Identifiable, Hashable, Sendable`) on `MacroPulseViewModel`, coordinated by a cancellable `scheduleSheetTransition` delay (`340ms`). This reconciles dismiss-before-callback (`sheets-market`) and callback-before-dismiss (`sheets-fun`) callers and prevents UIKit concurrent-sheet presentation collisions when jumping between sheets or launching `AssetDuelSheet` from `AssetDetailSheet`.
2. **`De...` 1M X-Axis Explicit Interior Dates**: In `AssetDetailSheet`, replacing `AxisMarks(values: .automatic(desiredCount: 3))` with explicit, deduplicated, sorted interior dates (`xAxisDates`) and centered `AxisValueLabel` + `.fixedSize()` + trailing padding prevents ticks from landing adjacent to the trailing Y-axis and clipping `"Dec 14"` to `"De..."`.
3. **Pure SwiftUI `Path`/`Canvas` in `ImageRenderer` Page 3 PDF**: `BriefPosterView` Page 3 (`Yield & Movers`) draws the 4-tenor Treasury curve using pure SwiftUI `Path`/`Canvas` rather than Swift Charts so synchronous `ImageRenderer` → `UIGraphicsPDFRenderer` 3-page PDF exports cannot capture blank or partially laid-out frames.
4. **`Shared/` Target Isolation**: All 21 files under `Shared/` are strictly `import Foundation`, with the sole pre-existing `import CoreGraphics` carve-out in `Shared/Engine/RegimeEngine.swift` (for `RegimeCompassGeometry`). Zero `SwiftUI`, `UIKit`, `Charts`, `CoreHaptics`, or `WidgetKit` imports exist in `Shared/`, and neither `Shared/` nor `Widget/` references any `Sources/`-only type.
5. **Backward Compatibility & Quantitative Stability**: `MacroWatchlistDesk.all24` retains its case name/`rawValue` (labeled `"All 36"` / `"全部 36 项"`) to preserve persisted selections and `radar_desk_all24` UITests. `MacroAssetID.coreEight`, the symmetric PSD `8×8` `coreCorrelationTable` (`min λ >= 0`), and all 28 bilingual pair explanations remain byte-identical. `defaultLandingTab` applies only outside `-UITestMode`.
6. **Safety, Luxury & App Review Compliance**: Zero postfix force-unwraps (`!`), zero `try!`/`as!`, zero deprecated `UIScreen.main` / `NavigationView` / `.navigationBarHidden` / `.foregroundColor`, zero pure `#000000` / `Color.black`, zero default `Slider()`, zero mixed fixed+flexible `.frame()` arguments, zero Binance domains, zero secrets/PII/legacy cert or key IDs in repo docs or source, and strictly educational/informational framing across Macro Arena and store copy (zero real-money or prize mechanics, or personalized investment advice).

---

## `v1.07` (Build `#31` · 2026-12-18) — Urgent P0 Crash & Performance Hotfix

> Triggered by real-device crash reports after `v1.06` (`Build #29`) reached App Store distribution. A 6-agent forensic investigation ruled out Xcode/SDK/signing drift (68/68 linked frameworks and compiler flags identical between `v1.04` and `v1.06`) and isolated **6 Simulator-invisible real-device crash, hang, and Jetsam OOM root causes** healed in parallel across 7 disjoint builders + 1 read-only auditor.

### Forensic Findings & Root-Cause Fixes (`v1.07`)

| # | Forensic Finding (Why Simulator CI Missed It) | Root-Cause Fix Shipped in `v1.07` |
| :-: | :--- | :--- |
| **1** | **Real-Device CoreHaptics Eager Launch Init & `@MainActor` Callback Trap**: `v1.06` accessed `HapticsManager.shared.isEnabled` inside `MacroPulseViewModel.init()`, synchronously starting `CHHapticEngine` before frame 1 (including background App Prewarming & Low Power Mode) and registering `@MainActor`-inherited `stoppedHandler`/`resetHandler` blocks invoked off-main on CoreHaptics's XPC queue. Simulator always has `supportsHaptics == false`. | Removed `prepareEngineIfNeeded()` from `HapticsManager.init()`; switched `MacroPulseViewModel.init()` to `SnapshotStore.loadHapticsEnabled()`; built `nonisolated static` `makeStoppedHandler`/`makeResetHandler` factories hopping via `Task { @MainActor }`; guarded all CoreHaptics calls with `canRunCoreHaptics` (foreground + non-Low-Power); made `ContentView` dynamic `UIColor` tab-bar setup `nonisolated`; memoized `SnapshotStore.cachedSharedDefaults` to kill the 678× unentitled App Group IPC storm. |
| **2** | **36× Swift Charts Sparkline Storm & Uncached Recomposition**: `RadarView` mounted 36 full Swift Charts `Chart(points)` tiles without finite guards (`yLow...yHigh` fatal trap on bad data) and recomputed Z-scores, 5 Gregorian calendars, 90-day ledger sorts, and 12× `StressEngine.simulate()` / 64× `rollingCorrelation30D()` on every `@Published` tick, slowing UI flows 2×–3.8× while `refreshLiveMarketData` wrapped updates in `withAnimation`. | Replaced `AssetPulseTile`'s Swift Charts graph with an ultra-lightweight pure SwiftUI `Canvas` sparkline with strict finite filtering & domain guards; removed `withAnimation` around live snapshot refresh; memoized `yieldCurve`, `topMovers`, `marketSessions`, `triggeredAlerts`, `sessionDelta`, `filteredOrderedAssets`, `simulation`, and `cachedRollingCorrelation(row:col:)` on `MacroPulseViewModel`. |
| **3** | **Synchronous 3-Page `@3x` `ImageRenderer` + Eager PDF Jetsam OOM**: `BriefPosterView` fired 8 separate synchronous triggers without `autoreleasepool`, rendering all 3 `@3x` bitmaps plus an eager in-memory 3-page PDF on every refresh or settings reset (up to 9 `@3x` renders / 120–210+ MB transient spike in one RunLoop turn). Simulator lacks Jetsam limits and runs sRGB. | Coalesced all 8 preview triggers into one debounced `.task(id: renderKey)`; rendered and cached only the active `BriefPosterPage` inside `autoreleasepool`; deferred 3-page `UIGraphicsPDFRenderer` generation to lazy on-export demand while keeping `brief_export_pdf_button` and `MacroBriefPDF` intact. |
| **4** | **Duplicate-Key Dictionary & NaN→`Int` / Strict-Weak-Ordering Traps**: `MarketSnapshot.quoteMap`, `StressEngine`, and `ScenarioComparisonEngine` used `Dictionary(uniqueKeysWithValues:)` (fatal on duplicate asset); Swift's `min(max(NaN, lo), hi)` leaked `NaN` through `RegimeEngine.clamp`, `AssetQuote.rangePosition30D`, `StressEngine`, `EventVolatilityBar`, and into 40+ unguarded `Int(Double.rounded())` / `.sorted(by:)` / `CALayer` frame sites. | Added bounded `MacroFormatting.safeInt(_:min:max:fallback:)` across all engines, views, and widgets; replaced every `Dictionary(uniqueKeysWithValues:)` with `uniquingKeysWith: { _, latest in latest }`; hardened `clamp`, `rangePosition30D`, `QuadrantCoordinate`, `TechnicalIndicators`, `MorningRitualEngine`, `RegimeHistoryLedger`, `StressEngine`, `ScenarioComparisonEngine`, `ObsidianTheme`, and `.sorted(by:)` comparators against `NaN`/`±Inf`/extreme timestamps; ensured partial `v1.04` 24-asset yield curves fall back to `asset.fallbackPrice` and cross-calendar `AssetDuelEngine` timestamps remain strictly monotonic. |
| **5** | **Keyboard `@FocusState`, Double-Dismiss Modal Races, Stale History & 1 Hz Calendar Rebuilds**: `MarketSearchSheet` set `isSearchFocused = true` in `.onAppear` (skipped in `-UITestMode`) and performed competing `dismiss()` + callback handoffs alongside 5 sibling sheets; `AssetDetailSheet` rendered stale cross-asset `loadedHistory` on peer drill-in and kept `.chartXSelection` live across `.id(...)` flips; `MacroCalendarView` wrapped its entire `ScrollView` in a 1 Hz `TimelineView`; `MacroDataServiceLive` fired 6-wide bursts without reusing `URLSession`. | Deferred `isSearchFocused` via `.task` post-transition; unified modal handoffs through `MacroPulseViewModel.openAssetFromSheet` (`420ms` when switching active modals, synchronous when idle) with zero competing `dismiss()` calls; gated `loadedHistory` by `loadedHistoryAsset`; cleared `selectedDate` before identity/chart switches; guarded all chart Y/X domains and 1-point `.catmullRom`; scoped calendar 1 Hz `TimelineView` to countdown text leaves and eliminated per-second ICU `DateFormatter` thrash; reused shared `URLSession` at `maxConcurrentSnapshotFetches = 4` with `Task.isCancelled` checks; applied Run `#29` micro-transition polish (`MacroArcadeSheet` `.transition(.opacity)`, non-animated calendar/currency pill flips). |
| **6** | **WidgetKit 30 MB Jetsam & Unchecked Conversions**: `MacroPulseWidget` ran full `TopMoversEngine.rank` (30D Z-scores) on every timeline refresh, instantiated un-invalidated `MacroDataService` `URLSession`s at 6-wide concurrency, and held 15 unguarded `Int(...)` conversions. | Replaced widget `strongestNonYieldMover` with direct O(36) 1D scan; added 10-minute fresh-cache skip and `maxConcurrent: 3` via shared `URLSession`; guarded all 15 widget `Int(...)` calls with `MacroFormatting.safeInt`; preserved strict `Shared/`-only isolation and avoided adding unentitled App Groups to `project.yml`. |

### Regression Protection Locked (`v1.07`)
- **Unit Test Suite (`Tests/MacroPulseTests/MacroPulseTests.swift`)**: Expanded from `319 → 335+` deterministic unit tests covering duplicate `quoteMap` keys, `MacroFormatting.safeInt` extremes, `NaN`/`±Inf`/subnormal engine resilience, raw `v1.04` 24-asset compatibility, strictly monotonic cross-calendar `AssetDuelEngine` timestamps, extreme timestamps, `@MainActor` `MacroPulseViewModel` cache invalidation & `openAssetFromSheet` modal clearing, and `MacroPulseChangelog` `1.07` invariants.
- **Static Verifier (`scripts/verify_project.py`)**: Added permanent `verify_v107_crash_hotfix_invariants` guard enforcing nonisolated `HapticsManager` handlers + lazy `init()`, zero `Dictionary(uniqueKeysWithValues:)` in `MacroAsset`/`StressEngine`/`ScenarioComparisonEngine`, memoized `SnapshotStore.cachedSharedDefaults`, `MacroFormatting.safeInt`, pure-Canvas `AssetPulseTile` sparkline, lazy `autoreleasepool` `BriefPosterView` PDF, and `>= 335` unit tests.

### Independent Verification Evidence (macOS `swiftc` 6.3.2, `-O`)
- A separate crash investigation independently reproduced the `Dictionary(uniqueKeysWithValues:)` fatal trap and confirmed the same `uniquingKeysWith: { _, latest in latest }` fix, then re-ran the full suite against the `v1.07` source: **22 engine-boundary fuzz scenarios + 6 legacy-upgrade ViewModel startup scenarios, all zero crashes** (including empty/partial 1/8/16/24-asset snapshots, NaN/Inf/negative/duplicate/unsorted history, truncated and random-byte persisted data, and multi-currency conversion).
