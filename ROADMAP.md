# MacroPulse — RPI Evolution Roadmap (`ROADMAP.md`)

> **Operating Cadence**: 72-hour anti-abuse continuous App Store release loop (`v1.00 → v1.01 → v1.02 → ...`) governed by the **RPI (Recursive Perpetual Improvement) 6-Step Flywheel**: Dissect → Architect → Real-Device Verify → Red-Team Audit → Root-Cause Heal → Level-Up.
> **Core Principle**: Every version bump (`+0.01`) MUST ship at least one visibly sharper UX/UI craft leap AND one higher-leverage user-logic breakthrough — zero no-op churn, zero fluff.

---

## Shipped & Completed Releases

### `v1.00` (Live on App Store · Build 15 · Approved 2026-12-09)
- 4-Quadrant Macro Regime Compass (`Q1 Expansion / Q2 Stagflation / Q3 Deleveraging / Q4 Reflation`) with 30-day Champagne Gold trajectory spline.
- 10-Benchmark Live Global Pulse (Yahoo Finance v8 + Coinbase/Kraken BTC fallbacks) with Grid/Heatmap toggle, 1D/30D switch, and Watchlist Pinning.
- 4-Factor Stress Lab (US10Y / WTI / VIX / DXY) with ScrollView-safe `PrecisionFaderControl`, 8×8 positive-semi-definite correlation matrix, custom scenario presets, and Educational Asset Mix sensitivity.
- 2026–2027 Tier-1/Tier-2 Macro Catalyst Calendar with live countdowns, 3-bullet institutional prep checklists, and local reminders.
- Swiss Monograph 1080×1350 Morning Brief PNG Exporter (3 editions: Obsidian Gold, Editorial Ivory, Midnight Emerald) + Home & Lock Screen Widgets + Instant ZH/EN bilingual switch.

### `v1.01` (RPI Cycle 1 · Verified on `macos-15` Xcode 26.3 CI · 79 Unit Tests)
- **Explainable Regime Attribution & Flip Triggers (`RegimeAttributionEngine` + `RadarView`)**: Exact signed score breakdown across Liquidity, Growth, and Stress plus concrete quadrant-flip thresholds and 1-tap reversal stress simulation.
- **1-Tap Catalyst → Stress Lab Bridge & Category Filter (`MacroCalendarView` + `MacroEvent`)**: Composable sector + tier filters and empirically calibrated `CatalystShockProfile` on every event.
- **Educational Mix Persistence + Risk Driver / Best Hedge Attribution**: Local `SnapshotStore` persistence plus drawdown severity & hedge callouts.
- **In-App Bilingual Evolution Log (`MacroPulseChangelogSheet`)** + **72-Hour Zero-Click ASC Release Gate (`scripts/auto_release_asc.py`)**.

---

## Active Mega Cycle — `v1.02` (Build 18 · 9-Round RPI Institutional Upgrade)

### Theme: **16-Benchmark Cross-Market Depth, Dual Swiss Light/Dark Craft, 6-Size Live Widgets & KZG Monograph Editorial Identity**

1. **RPI Round 1 — 16-Benchmark Live Universe & Multi-Source Redundancy (`MacroAsset` + `MacroDataService` + `MacroFormatting`)**:
   - Expanded from 10 to **16 live global benchmarks** by adding `US3M` (`^IRX`), `HYG` (High-Yield Credit), `Dr. Copper` (`HG=F`), `USD/JPY Carry` (`JPY=X`), `Ethereum` (`ETH-USD`), and `TLT` (20Y+ Treasury ETF), with US-safe Coinbase + Kraken spot fallbacks for both BTC and ETH.
2. **RPI Round 2 — Curve, Credit, Copper & Yen Carry Regime Intelligence (`RegimeEngine` + `RegimeAttributionEngine`)**:
   - Upgraded Liquidity, Growth, and Stress scoring to integrate 10Y–3M yield curve slope, HYG credit breadth, Copper/Gold industrial growth ratio, and USD/JPY carry tension — keeping `RegimeAttributionEngine` 1:1 exact with `RegimeEngine` and adding 4 new cross-market divergence detectors + data-grounded KZG Macro Desk tactical lens (`kzgLensEN` / `kzgLensZH`).
3. **RPI Round 3 — 16-Asset Stress Engine, Historical Crises & Asset Driver Shocks (`StressEngine` + `MacroPulseTests`)**:
   - Extended beta-transmission impulses across all 16 benchmarks (preserving the PSD 8×8 correlation matrix), added one-tap **Historical Crisis Replays** (`2020 COVID Liquidity Freeze`, `2022 Inflation Tightening`, `2024 Yen Carry Unwind`) and per-asset `driverShock(for:)`, backed by `>= 110` deterministic Swift unit tests.
4. **RPI Round 4 — Dual Luxury Theme (Swiss Museum Ivory Light × Carbon Obsidian Dark) & Typography (`ObsidianTheme` + `PrecisionFaderControl` + `Info.plist`)**:
   - Removed the forced dark `Info.plist` lock and built adaptive `ObsidianTheme` tokens pairing Carbon Obsidian (`#09090B` / `#DFB66A`) with Swiss Museum Ivory (`#F6F2EA` / `#FFFFFF` / `#9A7228`), `ObsidianTypography`, Light/Dark-sculpted `PrecisionFaderControl`, and the Swiss horological `KZGMonographSeal`.
5. **RPI Round 5 — Full 6-Size Lock & Home Screen Widget Suite (`MacroPulseWidget` + `MacroPulseWidgetBundle`)**:
   - Enriched WidgetKit coverage across all 6 families: `.accessoryCircular` (Regime + Stress ring), `.accessoryRectangular` (3-row triad + 10Y-3M spread), `.accessoryInline` (clock-top live ticker), `.systemSmall`, `.systemMedium` (compass + 4 benchmarks + 10Y-3M curve pill), and **NEW `.systemLarge`** Institutional Command Deck (6-benchmark matrix + breadth + top divergence).
6. **RPI Round 6 — Interactive 30D Compass Replay Scrubber, KZG Lens & Macro Breadth Ribbon (`ContentView` + `RadarView`)**:
   - Added Masthead quick theme cycle toggle (`Dark → Light → System`), 6-stop tactile 30-day regime replay scrubber (`T-28d → Today`), KZG Macro Desk editorial lens, 4-metric Cross-Market Breadth Ribbon (`10Y-3M`, `HYG`, `Copper/Gold`, `USD/JPY`) tapping straight into asset details, and Category Filter Pills across all 16 benchmarks.
7. **RPI Round 7 — ±1σ Rolling Volatility Band, 4-Quadrant Regime Playbook & 1-Tap Driver Stress (`AssetDetailSheet`)**:
   - Added `±1σ` rolling volatility envelope toggle around the 20D EMA curve with Spot-vs-EMA20 & percentile callouts, a 4-Quadrant Regime Playbook highlighting the live regime, and 1-tap **"Stress-Test Primary Macro Driver"** jumping straight into Stress Lab.
8. **RPI Round 8 — Historical Crisis Strip, 16-Asset Impulse Chart, 72h Catalyst Archive & 6-Size Brief Studio (`StressLabView` + `MacroCalendarView` + `BriefPosterView` + `SettingsView`)**:
   - Added Historical Crisis Replay Strip and dynamic-height 16-benchmark impulse bar chart in Stress Lab, collapsible **Recent Releases (72h)** post-event archive in Calendar (retaining just-released prints like Dec 10 US CPI for post-event stress replay), `KZGMonographSeal` toggle + 6-size live widget gallery in Brief, and Appearance Theme + KZG Desk Signature controls in Settings.
9. **RPI Round 9 — Light Ivory XCUITest Suite, Singapore 365×24 Watchdog & Release Gate (`MacroPulseUITests` + `verify_project.py` + `sg_command_dispatch.py`)**:
   - Preserved all 13 EN + 13 ZH captures and added deterministic Light Ivory XCUITest captures (`14_light_radar`, `15_light_detail`, `16_light_brief_widgets`), bumped `MARKETING_VERSION: "1.02"` (Build `18`), and deployed the isolated Singapore 365×24 ASC fleet watchdog & `@AppName` command bridge.

---

## Queued Evolution Waves (Next 72-Hour Cycles)

### `v1.03` (T+72h — Queued from v1.02 Architecture)
- **Side-by-Side Scenario Comparison Mode in Stress Lab**: Pin Scenario A (e.g., *2022 Rate Shock*) against Scenario B (e.g., *2024 Yen Carry Unwind*) to compare 16-asset impulses and educational mix resilience side-by-side.
- **iPad Pro Persistent Multi-Column Command Deck**: 2-pane split dashboard on iPad showing Radar Compass + Asset Detail simultaneously without modal cover.
- **Interactive Widget Deep-Links to Specific Catalysts & Stress Presets**: Tap Large/Medium Home widgets straight into next FOMC/CPI countdown or active stress presets.

### `v1.04` (T+144h)
- **Morning Brief Executive Dual-Slide / PDF Monograph Export**: Add Regime Attribution + Next Catalyst Shock Summary page to the Swiss Monograph poster studio.
- **Custom Breadth Alert Thresholds**: Local opt-in alerts when `10Y–3M` crosses 0 bps, `VIX` breaches 25, or `USD/JPY` triggers carry-stress thresholds.
