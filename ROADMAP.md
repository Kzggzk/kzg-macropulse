# MacroPulse — RPI Evolution Roadmap (`ROADMAP.md`)

> **Operating Cadence**: 72-hour anti-abuse continuous App Store release loop (`v1.00 → v1.01 → v1.02 → ...`) governed by the **RPI (Recursive Perpetual Improvement) 6-Step Flywheel**: Dissect → Architect → Real-Device Verify → Red-Team Audit → Root-Cause Heal → Level-Up.
> **Core Principle**: Every version bump (`+0.01`) MUST ship at least one visibly sharper UX/UI craft leap AND one higher-leverage user-logic breakthrough — zero no-op churn, zero fluff.

---

## Shipped Baseline

### `v1.00` (Live on App Store · Build 15 · Approved 2026-12-09)
- 4-Quadrant Macro Regime Compass (`Q1 Expansion / Q2 Stagflation / Q3 Deleveraging / Q4 Reflation`) with 30-day Champagne Gold trajectory spline.
- 10-Benchmark Live Global Pulse (Yahoo Finance v8 + Coinbase/Kraken BTC fallbacks) with Grid/Heatmap toggle, 1D/30D switch, and Watchlist Pinning.
- 4-Factor Stress Lab (US10Y / WTI / VIX / DXY) with ScrollView-safe `PrecisionFaderControl`, 8×8 positive-semi-definite correlation matrix, custom scenario presets, and Educational Asset Mix sensitivity.
- 2026–2027 Tier-1/Tier-2 Macro Catalyst Calendar with live countdowns, 3-bullet institutional prep checklists, and local reminders.
- Swiss Monograph 1080×1350 Morning Brief PNG Exporter (3 editions: Obsidian Gold, Editorial Ivory, Midnight Emerald) + Home & Lock Screen Widgets + Instant ZH/EN bilingual switch.

---

## Active Cycle — `v1.01` (Shipping Now · Zero-Click Auto-Release)

### Theme: **Explainable Regime Attribution, Catalyst-to-Stress Workflow Bridge & Transparent Evolution Ledger**
1. **Regime Factor Attribution & Regime-Flip Trigger Drawer (`RadarView` + `RegimeAttributionEngine`)**:
   - Solves the #1 user comprehension gap in `v1.00`: tapping the 3-column KPI ledger (`Liquidity / Growth / Stress`) or the `Factor Breakdown / 驱动拆解` disclosure directly expands **exact quantitative factor attributions** (which benchmarks are pulling Liquidity, Growth, and Stress right now, in exact signed score points) AND **Regime-Flip Trigger Thresholds** (exact distance in points and concrete market trigger conditions required to flip from the current quadrant into neighboring quadrants).
   - Includes 1-tap **"Stress-Test Relief / Reversal" (`推演反转情景`)** shortcut directly from the attribution drawer into Stress Lab.
2. **1-Tap Catalyst → Stress Lab Simulation Bridge & Category Filter (`MacroCalendarView` + `MacroEvent`)**:
   - Connects the previously siloed Calendar and Stress Lab into a cohesive institutional workflow: every macro event (`FOMC`, `US CPI`, `US NFP`, `BOJ`, `CORE PCE`, `ECB`, `NVDA`, `TSM`) now carries an empirically calibrated `suggestedShock` vector and bilingual `shockScenarioLabel`.
   - Tapping **"Simulate Shock / 推演冲击"** on the Next Catalyst hero card or any event card loads that catalyst's shock vector straight into Stress Lab, activates a clear catalyst source banner (`Active Catalyst: US FOMC · +12bp / +1.2% DXY / +3.5 VIX`), and smoothly switches to the Stress Lab tab with haptic confirmation.
   - Adds **Category Filter Pills** (`All / Central Bank / Inflation / Labor / Semi Earnings`) composable with Tier filters (`All / Tier 1 / Tier 2`).
3. **Educational Mix Persistence Fix + Risk Driver & Best Hedge Attribution (`StressLabView` + `SnapshotStore` + `StressEngine`)**:
   - Fixes a real `v1.00` UX bug where customized `EducationalAssetMix` weights silently reset to `40/20/30/10` on every app relaunch — now persisted reliably in `SnapshotStore` (App Group + standard `UserDefaults`).
   - Adds **Risk Driver & Best Hedge Strip** (`最大回撤来源` / `最佳对冲资产`) directly inside the Educational Mix Sensitivity card so users immediately see *which* bucket hurts or protects their simulated mix under any shock or catalyst.
4. **User-Visible In-App Evolution Changelog (`SettingsView` + `MacroPulseChangelog`)**:
   - Replaces the static version footer with an interactive **Evolution Log (`更新日志 / What's New`)** trigger & luxury obsidian modal sheet displaying structured bilingual release notes (`v1.01`, `v1.00`) so returning App Store users clearly see every 72-hour craft upgrade.
5. **Reusable 72-Hour Zero-Click App Store Continuous Delivery Pipeline (`scripts/auto_release_asc.py` + `.github/workflows/ios-ci.yml`)**:
   - Enforces Apple-safe >=72-hour submission spacing, verifies prior version is `READY_FOR_DISTRIBUTION` (never interrupts active reviews), creates the next App Store version (`releaseType: AFTER_APPROVAL`), syncs bilingual `whatsNew` from `metadata/*/release_notes.txt`, attaches the freshly processed `VALID` build, runs `asc validate` as a hard gate, and submits cleanly via `asc review submit --confirm`.

---

## Queued Evolution Waves (Next 72-Hour Cycles)

### `v1.02` (T+72h — Queued from Red-Team Audit)
- **Interactive 30-Day Regime Replay Scrubber on Compass**: Scrub backward across the 6 trajectory checkpoints (`T-28d → Today`) directly on the sapphire dial to watch Liquidity / Growth / Stress and the 10-asset pulse animate historically.
- **Asset Detail Cross-Asset Beta & Regime Performance Matrix**: Show how the inspected asset historically behaves across `Q1 / Q2 / Q3 / Q4` regimes + 1-tap "Pin & Compare" against US10Y or SPX.
- **Catalyst Post-Release Archive & Surprise Tracker**: Keep recently elapsed Tier-1 events visible for 72h under a "Recent Releases" collapsible strip so yesterday's CPI doesn't vanish abruptly.

### `v1.03` (T+144h)
- **Side-by-Side Scenario Comparison Mode in Stress Lab**: Pin Scenario A (e.g., *Hawkish Repricing*) against Scenario B (e.g., *Oil Supply Shock*) to compare 10-asset impulses and portfolio mix resilience on a dual bar chart.
- **iPad Pro Multi-Column Command Deck**: Persistent sidebar / 2-pane split dashboard on iPad showing Radar Compass + Asset Detail simultaneously without modal cover.
- **Widget Deep-Link to Specific Catalyst & Stress Presets**: Lock Screen & Medium Home Widgets tapping straight into the next FOMC/CPI countdown or live regime breakdown.

### `v1.04` (T+216h)
- **Historical Stress Replay Library (2020 COVID Liquidity Shock, 2022 Aggressive Tightening, 2024 Yen Carry Unwind)** calibrated as one-tap benchmark shock profiles with narrative overlays.
- **Morning Brief Executive PDF / High-DPI Dual-Slide Export** adding Regime Attribution + Next Catalyst Shock Summary to the Swiss Monograph poster studio.
