# Design System: MacroPulse — 宏观脉搏 (Wave 3 Luxury Edition · R148–R247)

> Single Source of Truth for Apple Design Award–caliber iOS visual craft.
> Synthesized from Google Labs `taste-design` + `design-md` + Swiss Horology / Financial Times / Flighty aesthetic discipline.

## 1. Visual Theme & Atmosphere
- **Philosophy:** *Private Bank Obsidian & Machined Champagne Horology*. Not a loud "crypto dashboard" — a quiet, razor-sharp institutional macro instrument that feels like milled black titanium, sapphire watch glass, and warm editorial rag paper.
- **Density:** `7/10` (Disciplined Institutional Editorial — high signal density achieved through typography contrast and hairline grids rather than noisy nested boxes).
- **Variance:** `6/10` (Confident Asymmetric Hierarchy — oversized sculptural numerals paired with quiet tracked micro-captions and generous negative space).
- **Motion:** `6/10` (Weighted Mechanical Horology — Apple spring physics `response: 0.36, dampingFraction: 0.84` with subtle CoreHaptics mechanical crown detents).

## 2. Color Palette & Functional Roles
**Strict Rule:** Zero pure `#000000` black. Zero generic navy-blue crypto tint. Zero AI purple/blue neon glow. Maximum **1 calibrated primary accent** (saturation < 62%) plus restrained semantic data inks.

- **Carbon Obsidian (`#09090B`)** — Primary app canvas background (warm machined carbon, never cold navy or `#000000`).
- **Milled Graphite (`#111216`)** — Primary elevated surface (hero compass panel, sheets, grouped telemetry bands).
- **Anodized Slate (`#181A20`)** — Secondary interactive surface (unselected pills, recessed fader troughs, subtle hover/press elevation).
- **Whisper Specular Hairline (`rgba(255,255,255,0.07)`)** — Primary structural separator (`0.5pt` borders & row dividers; **never** bright `#243047` thick outlines).
- **Top-Edge Specular Rim (`rgba(255,255,255,0.12)`)** — Ultra-subtle top highlight gradient on hero cards simulating chamfered glass/metal.
- **Alabaster Ink (`#F4F4F5`)** — Primary headlines and hero numeric readouts.
- **Brushed Platinum (`#A1A1AA`)** — Secondary labels, body commentary, and metadata.
- **Graphite Ash (`#63636E`)** — Tertiary axis ticks, timestamps, and subdued captions.
- **Calibrated Champagne Gold (`#DFB66A`)** — **SINGLE primary accent** for active selections, focus markers, trajectory trail, and primary CTA buttons (saturation 64%, refined satin brass rather than loud orange-yellow `#F5A623`).
- **Champagne Ink (`#09090B`)** — High-contrast ink exclusively on solid Champagne Gold active pills/CTAs.
- **Semantic Emerald (`#2EC486`)** — Positive market data / expansion regime ONLY (never decorative chrome).
- **Semantic Crimson (`#E55353`)** — Negative market data / contraction & stress regime ONLY (never decorative chrome).
- **Editorial Ivory (`#F6F2E9`)** — Light museum rag-paper surface for Editorial Ivory Poster theme, paired with Espresso Ink (`#171614`) and Burnished Ochre (`#9A6B2F`).

## 3. Typography Rules
- **Display Hero Numerals:** SF Pro Rounded/Display Light-to-Semibold (`36–46pt`), tight negative tracking (`-0.03em`), `.monospacedDigit()` (`tabular-nums`) for confidence `%`, countdown timers, asset prices, and Regime Index scores.
- **Section Titles:** Crisp SF Pro Display Semibold (`22–26pt`), tight tracking (`-0.02em`), left-aligned with clean negative space (zero loud vertical bar crutches, zero all-caps shouting).
- **Micro Labels & Tickers:** `10.5–11.5pt` SF Mono Medium, subtle tracking (`+0.06em`), Brushed Platinum (`#A1A1AA`) or Graphite Ash (`#63636E`).
- **Numeric Precision Law:** Every price >= 1,000 MUST include thousands commas (`$3,790`, `27,092`, `$50,507`). Every GMT timestamp MUST use 24-hour `HH:mm GMT`.

## 4. Component Stylings (Eliminating Box-in-Box Soup)
- **Hero Compass Surface:** Single unified Milled Graphite (`#111216`) container with `0.5pt` top-lit specular border (`24pt` continuous corner radius). Inside: **NO inner boxed border** around the quadrant canvas or commentary — separate the compass plot and editorial thesis using pure vertical spacing (`16pt`) and a hairline `0.5pt` horizontal divider!
- **KPI Metric Strip (Liquidity / Growth / Stress):** Replace 3 heavy individual bordered boxes with **ONE unified 3-column hairline-divided ledger bar** (vertical `0.5pt` hairlines between columns, sculptural `28pt` tabular numerals, ultra-slim `2pt` progress hairlines underneath).
- **Precision Tactile Fader (Replacing Default iOS Sliders in Stress Lab!):** Build a custom SwiftUI `PrecisionFaderControl` replacing clunky white-thumb `Slider`s:
  - Slim `3pt` recessed Anodized Slate trough with calibrated center-zero detent notch (`0`) and micro graduation ticks;
  - Monochrome Champagne Gold (`#DFB66A`) active fill from `0` to current shock value (NO rainbow blue/orange/red/yellow carnival sliders — ALL 4 faders share the cohesive satin Champagne Gold metal language, while ONLY the numeric delta readout uses semantic tint when non-zero!);
  - Machined capsule thumb (`22×14pt`, brushed Alabaster/Champagne edge, subtle shadow) responding to smooth `DragGesture` + CoreHaptics micro-ticks every step!
- **Divergence & Calendar Rows:** Replace heavy 8-pill cards with **editorial hairline cards** (`111216` fill, `0.5pt` whisper border). Display impacted tickers as clean monospaced dot-separated text (`US10Y · DXY · GOLD · NDX`) rather than 4 competing bordered pill boxes! Keep only ONE quiet Champagne accent action (`Remind` / `Checklist`).
- **Asset Grid & Heatmap Tiles:** Clean `18pt` continuous corners, `0.5pt` whisper stroke, large crisp tabular price/delta hierarchy; Heatmap uses refined dark-tinted translucent wash (`14–26%` opacity, never garish neon green/red blocks).
- **Seamless Obsidian Sheets:** Every modal sheet uses `#09090B` edge-to-edge with zero mismatched iOS grey nav-bar slab and a refined minimal close pill.
- **Museum Posters (1080×1350 @ 3×):** Upgrade Obsidian Gold, Editorial Ivory, and Midnight Emerald to true *Financial Times / Swiss Monograph* typography layouts — generous outer breathing margins, fine `0.5pt` double-rule masthead, clean borderless hairline benchmark table instead of 8 stacked pill boxes!

## 5. Layout & Responsive Principles
- **Breathing Rhythm:** Minimum `20pt` horizontal page margins on iPhone (`16pt` on 375pt SE), `22–28pt` vertical section rhythm so every screen feels calm, unhurried, and expensive.
- **Zero Chrome Clutter Above the Fold:** Compact minimal top header (`MacroPulse` refined title + quiet live dot & minimal icon button; no heavy bordered pill stack).
- **Zero Truncation Guarantee:** Every badge row wrapped in `ViewThatFits`, every price/axis label protected with `fixedSize` / `minimumScaleFactor`.
- **iPad Adaptive (`horizontalSizeClass == .regular`):** Centered `maxWidth: 1040`, balanced 2-column grids with clean hairline symmetry.

## 6. Motion & CoreHaptics Choreography
- Spring transitions: `.spring(response: 0.36, dampingFraction: 0.84)` on tab toggles, checklist expansions, and poster theme switches.
- Mechanical detents via `HapticsManager`: ultra-crisp micro-tick at every fader notch + distinct heavier detent when crossing `0` baseline.

## 7. Explicit Anti-Patterns (STRICTLY BANNED)
- **NO** box-inside-box-inside-box nested borders (`stroke` inside `stroke` inside `stroke`).
- **NO** rainbow multi-color slider tracks (blue + orange + red + yellow simultaneously).
- **NO** clunky default iOS `Slider` white circles in Stress Lab — use `PrecisionFaderControl`.
- **NO** `#000000` pure black or garish navy `#0D1526` crypto backgrounds.
- **NO** AI purple/blue neon glows, `//` fake-tech labels, emojis in UI chrome, or `...` text truncation.
- **NO** 4+ bordered pill tags stacked inside a single calendar/news card.
