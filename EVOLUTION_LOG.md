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
- **Engineering Status**: **Code 100% Complete, Verified on Real `macos-15` Xcode 26.3 CI (`Run #16`), Ready for Instant Zero-Click App Store Release**.
- **Shipped User-Visible & Logic Leaps**:
  1. **Explainable Regime Attribution & Flip Threshold Engine (`Shared/Engine/RegimeAttributionEngine.swift` + `RadarView`)**:
     - Computes exact signed score contributions matching `RegimeEngine` math 1:1 across Liquidity (5 factors from 52.0 base), Growth (6 factors), and Stress (4 factors).
     - Computes closest neighboring **Regime-Flip Triggers** with concrete live benchmark thresholds (EN & ZH) and 1-tap Stress Lab reversal simulation verified across 15/15 baseline & quadrant transitions.
  2. **1-Tap Catalyst → Stress Lab Bridge + Category Filter (`Sources/Models/MacroEvent.swift` + `MacroCalendarView` + `StressLabView`)**:
     - Empirically calibrated 4-factor `CatalystShockProfile` mapped onto every calendar catalyst (`FOMC`, `US CPI`, `US NFP`, `BOJ`, `CORE PCE`, `ECB`, `NVDA`, `TSM`).
     - Composable Category Filter pills (`All Sectors / Central Bank / Inflation / Labor / Semi Earnings`) + 1-tap `Stress-Test / 一键压力推演` hero CTA & per-card `Simulate / 推演冲击` pills launching Stress Lab with an active catalyst origin banner and auto-scroll to top.
  3. **Educational Mix Persistence + Primary Risk / Best Hedge Callout (`SnapshotStore` + `StressEngine` + `StressLabView`)**:
     - Fixed `v1.00` relaunch reset bug: `EducationalAssetMix` persists via `SnapshotStore` (App Group + standard `UserDefaults`) with 4-element positive-sum validation.
     - Added live `EducationalDrawdownSeverity` (`BENIGN / MODERATE / ELEVATED / SEVERE`) and `Primary Drag / Best Hedge` risk attribution strip inside the Mix card.
  4. **In-App Visible Bilingual Changelog (`Shared/Models/MacroPulseChangelog.swift` + `SettingsView`)**:
     - Interactive `Evolution Log · v1.01` card & Carbon Obsidian sheet rendering `v1.01` and `v1.00` release histories in EN & ZH.
  5. **Automated 72-Hour Zero-Click App Store Continuous Release Pipeline (`scripts/auto_release_asc.py` + `.github/workflows/ios-ci.yml`)**:
     - Enforces Active Review Guard (exit 2), >=72h Anti-Abuse Cadence Guard (exit 3), Live App Privacy Guard (exit 4), target version creation (`AFTER_APPROVAL`, `--copy-metadata-from`), bilingual `whatsNew` sync, build `VALID` wait+attach, hard `asc validate` gate (exit 6), and atomic `asc review submit --confirm`.
- **Verification Evidence**:
  - `python3 scripts/verify_project.py`: **16/16 PASS · 0 WARN · 0 FAIL** across 28 Swift files, 115 app types, 8 widget types, 0 target leaks, 176 bilingual L10n pairs, PSD `8×8` matrix (`min λ = 0.0700`), 10/10 live Yahoo + 2/2 BTC fallback feeds.
  - Real `macos-15` Xcode 26.3 CI (`Run #16`, ID `48781460689`): **79/79 Swift unit tests PASS (0.440s) + 3/3 XCUITests PASS + 21/21 real iOS 26 Simulator screenshots**.
  - Live ASC Dry-Run (`./scripts/auto_release_asc.py --app-id 6842953726 --version 1.01 --build-number 17 --dry-run`): **PASS (`DRY_RUN_ELIGIBLE`, 102.61h elapsed >= 72.0h, 0 active reviews)**.
- **Real-Device Visual Pixel Audit & Root-Cause Heals (`76c130f`)**:
  1. `04_calendar` (EN): `"Stress-Test Catalyst"` pill compressed `"Hawkish Dot-Plot Surprise"` into `"Hawkish Dot-Plot Surpr..."` → shortened EN CTA to `"Stress-Test"` and enabled `lineLimit(2)` on scenario title.
  2. `zh_12_catalyst_to_stress`: Banner showed duplicate `"US FOMC · FOMC 鹰派点阵图冲击"` → removed redundant `"FOMC "` prefix from `scenarioTitleZH` so it reads cleanly as `"US FOMC · 鹰派点阵图冲击"`.
  3. `13_changelog_sheet` & `zh_13_changelog_sheet`: Navbar repeated exact masthead `"MacroPulse Evolution"` / `"宏观脉搏进化日志"` → set navbar principal to concise `"Evolution Log"` / `"版本更新日志"`.
- **Current External Release Gate (Honest Status)**:
  - Run #17 (`76c130f`) hit GitHub Actions free private-repo spending limit (`"recent account payments have failed or your spending limit needs to be increased"`). Once the owner lifts the GitHub Actions spending limit (or configures Xcode Cloud / switches repo visibility), a single `workflow_dispatch` (`release_testflight: true`, `submit_appstore: true`) archives Build #18 (`v1.01`) and submits straight to Apple App Store Review with **zero clicks**.

---

## Red-Team Audit of `v1.01` → Queued Directly Into `v1.02` (Next 72h Cycle)
### 3 Sharpest Remaining Pain Points
1. **Static 30D Compass Trajectory**: The 30-day Champagne Gold trajectory spline shows where the macro regime moved from `T-28d` to `Today`, but users cannot drag/scrub along those 6 historical checkpoints to inspect what `Liquidity / Growth / Stress` and the 10 benchmarks looked like 14 or 28 days ago.
2. **Recently Elapsed Catalysts Vanish Too Quickly**: Once a Tier-1 event (such as yesterday's `Dec 10 US CPI`) passes the 2-hour post-release cutoff, it disappears from Calendar entirely instead of remaining accessible under a 72-hour `"Recent Releases"` review strip.
3. **Single-Scenario Stress Lab Only**: Users testing `FOMC Hawkish Surprise` vs `BOJ Yen Carry Unwind` have to switch back and forth mentally instead of pinning Scenario A against Scenario B side-by-side.

### 3 Highest-Leverage Breakthroughs for `v1.02`
1. **Interactive 30D Regime Replay Scrubber on the Sapphire Compass**: Tap or scrub across the 6 trajectory checkpoints (`T-28d → Today`) to dynamically animate the KPI ledger and factor attribution back in time.
2. **72-Hour Post-Release Catalyst Archive Strip**: Keep recently released catalysts visible under a collapsible `"Recent (72h)"` drawer on Calendar so traders can still run post-event stress replays.
3. **Asset Detail Regime-Sensitivity Matrix**: Inside `AssetDetailSheet`, show how the inspected benchmark typically behaves across `Q1 / Q2 / Q3 / Q4` regimes plus 1-tap stress-test pre-loaded with that asset's primary macro driver.
