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

### 9-Round RPI Execution Ledger (R1–R9)
- **Round 1 — 16-Benchmark Live Universe (`Shared/Models/MacroAsset.swift`, `MacroDataService.swift`, `MacroFormatting.swift`)**:
  - Expanded `MacroAssetID` from 10 to **16 live global benchmarks** (`^TNX`, `DX-Y.NYB`, `^VIX`, `GC=F`, `CL=F`, `^NDX`, `^SOX`, `BTC-USD`, `^GSPC`, `3033.HK`, plus `^IRX` US3M, `HYG`, `HG=F` Dr. Copper, `JPY=X` USD/JPY, `ETH-USD`, `TLT`), preserving `coreEight` intact and adding US-safe Coinbase (`ETH-USD`) + Kraken (`XETHZUSD`) fallbacks alongside BTC.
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
3. **Widget Deep-Link Granularity**: All 6 widgets deep-link cleanly to `macropulse://radar`, while tapping specific curve/catalyst sections could deep-link straight into `macropulse://asset/US3M` or `macropulse://calendar`.

### 3 Highest-Leverage Breakthroughs for `v1.03`
1. **Dual-Scenario Compare Mode (A vs B)** inside `StressLabView` for side-by-side 16-asset & educational-mix resilience comparison.
2. **iPad Persistent Master-Detail Command Deck** eliminating modal context-switching on regular-width screens.
3. **Section-Aware Deep-Links on Large & Medium Widgets** opening the exact tapped benchmark or catalyst directly.

---

## `v1.03` (Build `#22` · 2026-12-12) — RPI Cycle 3: Scenario Comparison (A vs B), Macro Threshold Watch, Widget Deep-Links, Dual-Page Brief & iPad Command Deck
- **Prior Release Proof**: `v1.02` (`Build #21`, Submission `cb6df67d-dd92-48f2-a145-cec34034366f`) passed Apple Review on the **first try in <12 hours** (`READY_FOR_DISTRIBUTION`, 0 clicks, \$0 Public-Repo `macos-15` CI).
- **Shipped User-Visible & Logic Leaps (`v1.03`)**:
  1. **Side-by-Side Scenario Comparison (`Sources/Engine/ScenarioComparisonEngine.swift` + `StressLabView`)**: Compare any 2 crises, presets, saved scenarios, or live faders head-to-head with Portfolio Mix spread `Δ`, Asymmetric Hedge callout, and 16-asset divergence bars sorted by spread magnitude.
  2. **Macro Threshold Watch & Live Alerts (`Shared/Engine/MacroAlertEngine.swift` + `Sources/Views/MacroAlertsSheet.swift` + `RadarView`)**: 5 institutional default triggers (`VIX ≥ 22`, `US10Y ≥ 5.00%`, `10Y–3M ≤ 0 bps`, `USD/JPY ≥ 160`, `Stress ≥ 75`) + custom user watches across all 16 benchmarks, local persistence, Masthead bell badge, and compact triggered watch strip.
  3. **Interactive Widget Deep-Links (`Widget/MacroPulseWidget.swift` + `MacroPulseViewModel`)**: Section-aware `Link(destination:)` targets inside `.systemMedium` and `.systemLarge` widgets routing directly to `macropulse://asset/<ticker>`, `macropulse://stress/compare`, `macropulse://alerts`, and `macropulse://brief/scorecard`.
  4. **Dual-Page Executive Morning Brief Studio (`BriefPosterView`)**: Adds Page 2 (**Regime Attribution & Risk Scorecard**, `1080×1350`, all 3 museum themes + optional KZG Seal) showing factor drivers, closest flip triggers, next catalyst shock, and active threshold watch status.
  5. **iPad Adaptive 2-Column Command Deck (`RadarView`)**: Regular-width iPad layouts display the Compass + Triad + Breadth + Divergences on the left alongside the 16-benchmark grid/heatmap on the right.
- **Zero-Cost Continuous Auto-Release Architecture & Verification**:
  - Public `Kzggzk/kzg-macropulse` repo delivers \$0 unlimited `macos-15` Xcode 26.3 testing + TestFlight signing with zero credentials in source (all signing assets isolated in GitHub Secrets).
  - Verified **148/148 Swift unit tests PASS + 5/5 XCUITests PASS** and uploaded as **`v1.03` Build `#22` (`VALID`)** on Apple TestFlight, paired with Singapore 365×24 Watchdog (`auto_release_enabled: true`).

---

## `v1.04` (Build `#23` · 2026-12-12) — RRI Mega-Wave: 24-Asset Depth, Recursive Discovery, 6-Factor Analog/Causal Lab, Verified Calendar & iPad Pro Dual-Pane CI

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

## `v1.05` (Build `#25` · 2026-12-15) — RRI Cycle 5: Multi-Currency Valuation Overlay, Institutional Desks, Realized Regime Ledger, Drawdown Risk Budget Solver & 2-Page Executive PDF Monograph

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
   - Expanded deterministic Swift unit tests from **186 → 226 tests** (`MacroPulseTests.swift`), added `testCaptureV105DesksCurrencyLedgerAndRiskBudget()` (`23_v105_currency_gold_cny`, `24_v105_regime_ledger`, `25_v105_risk_budget_autofit`), and added full `verify_v105_desk_currency_pdf_invariants` static gating in `scripts/verify_project.py`.

### Queued Next Waves (`v1.06`)
- **`v1.06`**: Opt-in `BGAppRefreshTask` background threshold-breach local notifications, CSV export for the 90-day Regime History Ledger, and customizable Watchlist Desk pinning order.



