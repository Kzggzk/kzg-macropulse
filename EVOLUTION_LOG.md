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
- **Red-Team Audit of Live `v1.00` (3 Sharpest Pain Points → Fed Directly Into `v1.01`)**:
  1. **Black-Box Regime Scores**: Users see `Q3 DELEVERAGING 95%` and `Liquidity 0 / Growth -30 / Stress 73`, but cannot inspect *which* assets are driving each score or *what exact thresholds* flip the market into `Q1 Expansion` or `Q4 Reflation`.
  2. **Disconnected Calendar & Stress Lab**: Calendar lists upcoming `FOMC` / `BOJ` / `CPI` / `NVDA` catalysts with volatility tags, and Stress Lab simulates macro shocks, yet there is **no 1-tap workflow connecting an upcoming catalyst directly into a Stress Lab simulation** — and no category filter (`Central Bank / Inflation / Labor / Semi Earnings`) on Calendar.
  3. **Silent State Loss & Zero Visible Release History**: Custom `EducationalAssetMix` weights reset to `40/20/30/10` on every app relaunch (missing persistence in `SnapshotStore`), the mix card hides which asset bucket is the primary risk driver vs best hedge, and returning users have no in-app visible Changelog (`更新日志`) to discover new capabilities.

---

## `v1.01` (In Progress — RPI Wave 1 Live App Store Continuous Update)
- **Target Release**: 2026-12-11 (>102 hours after `v1.00` submission — passes 72h anti-abuse gate).
- **Shipped User-Visible & Logic Leaps**:
  1. **Explainable Regime Attribution & Flip Threshold Engine (`Shared/Engine/RegimeAttributionEngine.swift` + `RadarView`)**:
     - Computes exact signed score contributions matching `RegimeEngine` math 1:1 (invariant: factor deltas sum cleanly to raw Liquidity, Growth, and Stress scores before clamping).
     - Computes exact quantitative **Regime-Flip Triggers** (e.g., how many Liquidity / Growth points separate the current quadrant from `Q1 Expansion`, `Q4 Reflation`, or `Q2 Stagflation`, with concrete market conditions in EN & ZH).
     - Interactive expandable **Factor Breakdown & Flip Triggers Drawer** embedded seamlessly under the 3-column KPI ledger on `RadarView`, with a 1-tap **"Simulate Reversal"** bridge to Stress Lab.
  2. **1-Tap Catalyst → Stress Lab Bridge + Category Filter (`Sources/Models/MacroEvent.swift` + `MacroCalendarView` + `StressLabView`)**:
     - Every calendar catalyst (`FOMC`, `US CPI`, `US NFP`, `BOJ`, `CORE PCE`, `ECB`, `NVDA`, `TSM`) now maps to an empirically calibrated `CatalystShockProfile` (`ShockParameters` + bilingual headline/rationale).
     - One tap on **"Simulate Shock / 推演冲击"** on either the Next Catalyst hero card or any event card injects the shock profile into `MacroPulseViewModel`, displays an active catalyst origin pill in Stress Lab, and navigates straight to the Stress Lab tab.
     - Composable Category Filter row (`All / Central Bank / Inflation / Labor / Semi Earnings`) cleanly layered with Tier filters without visual clutter.
  3. **Educational Mix Persistence + Primary Risk / Best Hedge Callout (`SnapshotStore` + `StressEngine` + `StressLabView`)**:
     - Root-cause fix: `EducationalAssetMix` now saves/loads via `SnapshotStore` (matching `pinnedAssets` App Group + standard `UserDefaults` pattern) so user weights survive restarts.
     - `EducationalMixSensitivityResult` now exposes `worstContributorBucket`, `bestHedgeBucket`, and `drawdownGuardLevel` rendered as a quiet Swiss-monograph risk strip inside the Mix card.
  4. **In-App Visible Bilingual Changelog (`Shared/Models/MacroPulseChangelog.swift` + `SettingsView`)**:
     - Interactive `Evolution Log / 更新日志` card & modal sheet in `SettingsView` presenting `v1.01` and `v1.00` improvements in EN & ZH.
  5. **Automated 72-Hour Zero-Click App Store Continuous Release Gate (`scripts/auto_release_asc.py` + `.github/workflows/ios-ci.yml`)**:
     - Enforces >=72h review spacing, blocks duplicate submissions while another review is active, creates `v1.01` with `releaseType: AFTER_APPROVAL`, updates bilingual `whatsNew`, attaches the validated build, gates on `asc validate`, and submits cleanly via `asc review submit --confirm`.
- **Verification Status**: *Pending Xcode 26.3 macos-15 CI build, 75+ unit tests, real iOS 26 Simulator visual pixel audit, and live ASC `WAITING_FOR_REVIEW` receipt.*
