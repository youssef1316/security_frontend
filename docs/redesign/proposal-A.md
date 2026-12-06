# Proposal A: "Registry"

Council member A. Direction: calm, institutional, trustworthy. Proposal only, nothing is implemented.

---

## 1. Concept

**Registry.** SecureLearn should feel like a university registry office: the place where official records are kept and nobody argues with them. Records are filed, access is controlled, and every change is written down. The look comes from that world's materials, not its clichés. There is no crest, no navy and gold, no parchment. The frame of the app (app bar, rail, drawer, sign-in ground) is **archival board**, a cool grey-green like the boxes records are stored in. The work sits on clean white **record sheets** with hairline edges. One ink colour, **petrol** (a dark blue-green, between registry ink and the green-grey of security paper), is used only for actions, current selection and focus. The signature is the **registry rule**: the double hairline bookkeepers draw under a total to mean "checked and closed". It sits under the app bar and at the head of the sign-in panel. Its echo is the **gap ring**, a petrol focus ring drawn 2 px outside every control, so keyboard focus looks deliberate and the same everywhere.

Why this fits SecureLearn and its markers:
- **The product is literally a records system with an audit trail.** Audit log, access report, login attempts and grade versions are registry ideas. The look supports the security story instead of dressing it up as a hacker terminal.
- **Trust comes from restraint and precision** (PRODUCT.md principle 1). Small radii, flat surfaces, one accent, exact alignment.
- **The font choice is itself a security and accessibility decision.** Atkinson Hyperlegible was designed by the Braille Institute so that `I l 1`, `O 0` and `rn m` cannot be confused. That matters when a System Admin reads a one-time temporary password aloud, or a student checks a university ID or email. A marker can see the reason.
- It is an **Operate** world (task UI). The world only contributes type, palette, density and one signature move. Navigation, tables, forms and dialogs stay standard Material controls.

---

## 2. Colour tokens

Strategy: **Restrained with a committed shell.** Tinted neutrals plus one accent. The board-tinted frame does real work: it separates "where I am" (frame) from "what I am working on" (sheet).

Scene that decided light mode (FD14 stays): lecturers and markers at a desk or in a lecture room, daytime office light, often on a projector or a shared screen during a demo.

### 2.1 Core tokens (map 1:1 onto `ColorScheme` unless marked "ext")

| Token | Hex | `ColorScheme` slot | Usage |
|---|---|---|---|
| Ink | `#18211F` | `onSurface`, `inverseSurface`, `shadow` | Main text, icons on light surfaces, snackbar and tooltip background |
| Ink muted | `#4A5653` | `onSurfaceVariant` | Secondary text, metadata, table headers, inactive rail labels and icons |
| Ink disabled | `#8A9491` | (component themes) | Disabled text and icons only (WCAG exempts disabled controls) |
| Outline | `#6F7B78` | `outline` | Input borders, outlined button border, checkbox border (non-text UI, needs at least 3:1) |
| Rule | `#9AA6A2` | ext `ruleColor` | The registry rule lines, scrollbar thumb. Decorative only |
| Hairline | `#D3D9D6` | `outlineVariant` | Panel edges, dividers, table row lines |
| Board | `#E8ECE9` | `surfaceContainer` | App bar, navigation rail, drawer, sign-in page ground |
| Ground | `#F6F7F5` | `surface` (scaffold) | Content well behind the sheets |
| Ground low | `#F0F2F0` | `surfaceContainerLow` | Table heading row, read-only field fill |
| Board high | `#E0E5E2` | `surfaceContainerHigh` | Disabled filled-button fill |
| Board highest | `#D8DEDB` | `surfaceContainerHighest` | Code and secret wells (one-time password, audit JSON) |
| Sheet | `#FFFFFF` | `surfaceContainerLowest` | Cards, tables, inputs, dialogs, menus |
| Hover tint | `#EAF1F1` | ext `hoverTint` | Table row hover, list item hover |
| Petrol | `#1F5662` | `primary`, `surfaceTint` (set transparent in themes) | Filled buttons, links, selected rail item, focus ring, cursor |
| On petrol | `#FFFFFF` | `onPrimary` | Text and icons on petrol |
| Petrol deep | `#163F48` | ext `primaryHover` | Filled button hover |
| Petrol pressed | `#10323A` | ext `primaryPressed` | Filled button pressed |
| Petrol wash | `#D6E6E8` | `primaryContainer` | Info notices, selected drawer tile, info badge fill |
| On petrol wash | `#0E3640` | `onPrimaryContainer` | Text on petrol wash |
| Selection | `#C9DDE0` | ext (used by `textSelectionTheme`) | Selected text highlight |
| Petrol light | `#9CCFD8` | `inversePrimary` | Snackbar action text on ink |
| Graphite | `#3F4B4F` | `secondary` (and `tertiary`) | Rare. Tonal emphasis. No third accent on purpose |
| Graphite wash | `#E2E7E6` | `secondaryContainer` (and `tertiaryContainer`) | Tonal button fill, neutral badge fill |
| On graphite wash | `#1E2A2D` | `onSecondaryContainer` | Text on graphite wash |
| Error | `#A3261C` | `error` | Error text, error input border, destructive buttons |
| On error | `#FFFFFF` | `onError` | Text on destructive buttons |
| Error wash | `#F9E2DE` | `errorContainer` | Error badge fill |
| On error wash | `#6A140D` | `onErrorContainer` | Text on error wash |
| Success | `#22663A` | ext `success` | Success badge border, success icon |
| Success wash | `#DDEFE2` | ext `successContainer` | Success badge fill |
| On success wash | `#123F22` | ext `onSuccessContainer` | Success badge text |
| Warning | `#8A5700` | ext `warning` | Warning badge border, warning icon |
| Warning wash | `#FBEBCB` | ext `warningContainer` | Warning badge fill |
| On warning wash | `#5A3800` | ext `onWarningContainer` | Warning badge text |
| Scrim | `#18211F` at 40 % | `scrim` | Dialog barrier (calmer than black at 54 %) |

"ext" tokens live in a `ThemeExtension` called `RegistryColors` (section 6), so status colours stop borrowing `secondaryContainer` and `tertiaryContainer` the way `StatusChip` does today.

Petrol (hue about 190°) and success green (about 140°) are clearly different hues. Status is still never colour alone: every badge has its word, and errors have an icon plus text.

### 2.2 Contrast ratios (WCAG 2.x relative luminance, computed)

| Foreground | Background | Ratio | Needed | Pass |
|---|---|---|---|---|
| Ink `#18211F` | Sheet `#FFFFFF` | 16.46 | 4.5 | AA, AAA |
| Ink | Ground `#F6F7F5` | 15.31 | 4.5 | AA, AAA |
| Ink | Board `#E8ECE9` | 13.80 | 4.5 | AA, AAA |
| Ink | Ground low `#F0F2F0` | 14.63 | 4.5 | AA, AAA |
| Ink | Board highest `#D8DEDB` | 12.06 | 4.5 | AA, AAA |
| Ink | Selection `#C9DDE0` | 11.68 | 4.5 | AA, AAA |
| Ink | Hover tint `#EAF1F1` | 14.38 | 4.5 | AA, AAA |
| Petrol (row action text) | Hover tint | 7.15 | 4.5 | AA, AAA |
| Ink muted | Hover tint | 6.68 | 4.5 | AA |
| Ink muted `#4A5653` | Sheet | 7.64 | 4.5 | AA, AAA |
| Ink muted | Ground | 7.11 | 4.5 | AA, AAA |
| Ink muted | Ground low | 6.79 | 4.5 | AA |
| Ink muted | Board | 6.41 | 4.5 | AA |
| Ink muted | Petrol wash `#D6E6E8` | 5.95 | 4.5 | AA |
| On petrol `#FFFFFF` | Petrol `#1F5662` | 8.18 | 4.5 | AA, AAA |
| On petrol | Petrol deep `#163F48` | 11.42 | 4.5 | AA, AAA |
| Petrol (link text) | Sheet | 8.18 | 4.5 | AA, AAA |
| Petrol | Ground | 7.62 | 4.5 | AA, AAA |
| Petrol | Board | 6.86 | 4.5 | AA |
| On petrol wash `#0E3640` | Petrol wash | 10.09 | 4.5 | AA, AAA |
| On graphite wash `#1E2A2D` | Graphite wash `#E2E7E6` | 11.80 | 4.5 | AA, AAA |
| Error `#A3261C` | Sheet | 7.37 | 4.5 | AA, AAA |
| Error | Ground | 6.85 | 4.5 | AA |
| On error `#FFFFFF` | Error | 7.37 | 4.5 | AA, AAA |
| On error wash `#6A140D` | Error wash `#F9E2DE` | 9.87 | 4.5 | AA, AAA |
| Success `#22663A` | Sheet | 6.93 | 4.5 | AA |
| On success wash `#123F22` | Success wash `#DDEFE2` | 9.96 | 4.5 | AA, AAA |
| Warning `#8A5700` | Sheet | 6.10 | 4.5 | AA |
| On warning wash `#5A3800` | Warning wash `#FBEBCB` | 8.92 | 4.5 | AA, AAA |
| Sheet text `#FFFFFF` | Ink (snackbar, tooltip) | 16.46 | 4.5 | AA, AAA |
| Petrol light `#9CCFD8` | Ink (snackbar action) | 9.66 | 4.5 | AA, AAA |
| **Non-text (1.4.11, needs 3:1)** | | | | |
| Outline `#6F7B78` (input border) | Sheet | 4.39 | 3 | Pass |
| Outline | Ground | 4.09 | 3 | Pass |
| Outline | Board | 3.68 | 3 | Pass |
| Petrol (focus ring) | Ground | 7.62 | 3 | Pass |
| Petrol (focus ring) | Board | 6.86 | 3 | Pass |
| Petrol (selected rail indicator) | Board | 6.86 | 3 | Pass |
| **Exempt / decorative** | | | | |
| Ink disabled `#8A9491` | Sheet | 3.12 | exempt | Disabled controls only |
| Rule `#9AA6A2` | Board | 2.11 | none | Decorative line, carries no meaning |

The implementation adds a unit test that recomputes every non-exempt row of this table from the theme, so the claim stays true if a token changes (section 6, step 2).

---

## 3. Typography

### 3.1 Families

| Role | Family | Licence | Source |
|---|---|---|---|
| UI (everything) | **Atkinson Hyperlegible Next** (Braille Institute, 2025) | SIL Open Font License 1.1 | Official release on Google Fonts / the Braille Institute's GitHub repository (googlefonts/atkinson-hyperlegible-next) |
| Code and secrets only | **Atkinson Hyperlegible Mono** (Braille Institute, 2025) | SIL Open Font License 1.1 | Same publisher (googlefonts/atkinson-hyperlegible-next-mono) |
| CanvasKit default (not used by the theme) | Roboto, Regular only (already bundled) | Apache 2.0 | Kept from FD9 |

One family for all UI text (Operate rule: no display/body pairing). The mono is used only for real code and data: the audit-log JSON and the one-time temporary password. It is not decoration.

**This fixes a real defect in the incumbent.** `one_time_secret_dialog.dart` and `audit_details_dialog.dart` ask for `fontFamily: 'monospace'`. CanvasKit has no generic `monospace` family, so both fall back to proportional Roboto. The dialog's own comment admits it. A bundled mono makes the temporary password truly fixed-width and unambiguous.

### 3.2 Files to bundle (`assets/fonts/`)

| File | Weight / style | Why |
|---|---|---|
| `AtkinsonHyperlegibleNext-Regular.ttf` | 400 | Body |
| `AtkinsonHyperlegibleNext-Italic.ttf` | 400 italic | Existing italic use, if any, and the safety net |
| `AtkinsonHyperlegibleNext-Medium.ttf` | 500 | Existing `FontWeight.w500` uses (receipt card, paged table labels) |
| `AtkinsonHyperlegibleNext-SemiBold.ttf` | 600 | Titles, labels, buttons |
| `AtkinsonHyperlegibleNext-Bold.ttf` | 700 | Rare emphasis. Stops faux-bold if `FontWeight.bold` appears |
| `AtkinsonHyperlegibleMono-Regular.ttf` | 400 | Audit JSON |
| `AtkinsonHyperlegibleMono-Medium.ttf` | 500 | One-time password |
| `AtkinsonHyperlegible_OFL.txt` | licence | One copy of OFL 1.1 covers both families (same copyright holder). If the two releases ship different copyright lines, keep both files |
| `Roboto-Regular.ttf`, `Roboto_LICENSE.txt` | keep | CanvasKit default family (see risk R2) |
| `Roboto-Italic.ttf`, `Roboto-Medium.ttf`, `Roboto-Bold.ttf` | **remove** | No longer used. Saves about 0.5 MB |

Use the **static** TTFs from the release zip, not the variable font. The names above follow the release's `static/` folder. The implementer checks them against the downloaded zip, and if a name differs the pubspec maps by weight anyway. Flutter's pubspec fonts take TTF/OTF only. Payload is about 7 files at roughly 60 to 90 KB each.

pubspec block:

```yaml
fonts:
  - family: AtkinsonHyperlegibleNext
    fonts:
      - asset: assets/fonts/AtkinsonHyperlegibleNext-Regular.ttf
      - asset: assets/fonts/AtkinsonHyperlegibleNext-Italic.ttf
        style: italic
      - asset: assets/fonts/AtkinsonHyperlegibleNext-Medium.ttf
        weight: 500
      - asset: assets/fonts/AtkinsonHyperlegibleNext-SemiBold.ttf
        weight: 600
      - asset: assets/fonts/AtkinsonHyperlegibleNext-Bold.ttf
        weight: 700
  - family: AtkinsonHyperlegibleMono
    fonts:
      - asset: assets/fonts/AtkinsonHyperlegibleMono-Regular.ttf
      - asset: assets/fonts/AtkinsonHyperlegibleMono-Medium.ttf
        weight: 500
  # CanvasKit's default family. Not used by the theme; bundled so the
  # engine never looks for it elsewhere (FD9).
  - family: Roboto
    fonts:
      - asset: assets/fonts/Roboto-Regular.ttf
```

### 3.3 Type scale (fixed, ratio about 1.14 to 1.2, mapped to Material `TextTheme`)

Sizes stay at the Material 3 defaults on purpose. Flutter widget tests render every font as the same test font, so only size, line height and letter spacing change test layout. Keeping sizes and dropping tracking to near zero (Atkinson is already wide) keeps the "no overflow at 200 %" tests safe.

| Slot | Size | Weight | Line height | Tracking | Used for |
|---|---|---|---|---|---|
| `displaySmall` | 32 | 600 | 40 (1.25) | -0.4 | Reserved, not used today |
| `headlineMedium` | 28 | 600 | 36 (1.29) | -0.3 | Reserved |
| `headlineSmall` | 24 | 600 | 32 (1.33) | -0.2 | "SecureLearn" on sign-in, status pages (403, 404, server unavailable) |
| `titleLarge` | 20 | 600 | 28 (1.4) | -0.1 | App bar title, dialog title |
| `titleMedium` | 16 | 600 | 24 (1.5) | 0 | Section headings, card and announcement titles, drawer user name |
| `titleSmall` | 14 | 600 | 20 (1.43) | 0 | Tabs, popup menu header name |
| `bodyLarge` | 16 | 400 | 24 (1.5) | 0 | Text typed into inputs, guidance prose |
| `bodyMedium` | 14 | 400 | 20 (1.43) | 0 | Default body, table cells, dialog text |
| `bodySmall` | 12 | 400 | 16 (1.33) | 0.1 | Metadata (author and date, email under a name). Colour: ink muted |
| `labelLarge` | 14 | 600 | 20 (1.43) | 0.1 | Buttons, table headers |
| `labelMedium` | 12 | 600 | 16 (1.33) | 0.2 | Status badges, input helper text |
| `labelSmall` | 11 | 600 | 16 (1.45) | 0.3 | Compact rail labels |
| ext `mono` | 13 | 400 | 20 | 0 | Audit JSON (Atkinson Hyperlegible Mono) |
| ext `secret` | 18 | 500 | 28 | 0.5 | One-time temporary password (Atkinson Hyperlegible Mono) |

- Sentence case everywhere. No uppercase tracked labels and no eyebrows.
- Tables and dates request tabular figures (`FontFeature.tabularFigures()`) in `dataTextStyle` and the paging label. If the face has no `tnum` table the feature is silently ignored, so it is safe either way. The implementer checks this once in the browser.
- Body measure: guidance prose is capped at about 70 characters by `ResponsiveForm`'s 560 px width at 16 px. Tables may run wider.

---

## 4. Shape, spacing, elevation, borders, motion

### 4.1 Shape (tight radii = precision; Material's pills are the default being avoided)

| Element | Radius |
|---|---|
| Badges and status stamps, tooltips | 4 |
| Buttons (all kinds), inputs, menus, snackbars, rail indicator, drawer tiles | 6 |
| Cards, tables, panels (`panelRadius` 12 becomes 6) | 6 |
| Dialogs, sign-in panel | 8 |

No stadium (pill) shapes anywhere. The rail indicator becomes a rounded rectangle.

### 4.2 Spacing

4 pt base: **4, 8, 12, 16, 24, 32, 48**. The gaps already in the pages (8, 12, 16, 24) are on this scale, so **no page needs editing for spacing**. Shared widgets use:
- Page padding: 16 compact, 24 from 600 wide (horizontal, as today). Vertical 24 from 600 wide (today 16).
- Panel padding 16 (cards and announcements, as today). Sign-in panel 32, or 20 on compact.
- Table: heading row 48, data rows at least 52, horizontal margin 16, column gap 24 (as today).
- Dialog padding 24, 8 between action buttons.
- More space above a heading than below it: 24 or 32 above, 8 or 12 below (already the page pattern).

### 4.3 Elevation and borders

- **Flat in the flow.** Cards, tables, inputs, app bar and rail have elevation 0 and no surface tint. Separation comes from a 1 px hairline (`#D3D9D6`) and from the three surface levels: board frame, ground, white sheet.
- **Overlays get one soft shadow plus a hairline**: menus, tooltips and snackbars at elevation 2, dialogs at elevation 4, with `shadowColor` ink. The shadow has an offset and a soft blur. No coloured glows.
- **Inputs**: 1 px outline `#6F7B78`; focused 2 px petrol; error 1 px error, focused error 2 px error.
- **The registry rule** (signature): two 1 px lines of `#9AA6A2` with a 2 px gap (4 px total). Used in exactly two places: under the app bar (full width) and at the top inside the sign-in panel. Nowhere else, so it stays a signature and not a pattern.
- **The gap ring** (focus): a 2 px petrol ring drawn 2 px outside the control's shape, on every button and icon button. It shows on keyboard focus only (`WidgetState.focused`). Text fields keep Material's 2 px focused border in petrol.
- No coloured side borders on anything. No nested cards.

### 4.4 Motion

Motion only shows a change of state. Product users are in flow, so nothing makes them wait.

| Token | Duration | Curve | Used for |
|---|---|---|---|
| `quick` | 120 ms | `Curves.easeOut` | Button shape and state changes (`ButtonStyle.animationDuration`), focus ring appearing |
| `standard` | 180 ms | `Cubic(0.2, 0, 0, 1)` (Material emphasised decelerate) | Async content fading in when data arrives; `ErrorText` appearing (opacity plus size) |
| `entrance` | 240 ms | `Cubic(0.05, 0.7, 0.1, 1)` | **The one authored moment:** the sign-in panel fades in and rises 8 px, once, on first build |
| exits | Material defaults (about 150 ms) | Material defaults | Dialog and snackbar enter and exit stay Material's own fades |

What does **not** animate:
- Page changes stay instant (the incumbent's `_NoPageTransition` is kept, for the reason written in `app_theme.dart`).
- Rail hide and show stay instant.
- No staggered lists, no skeleton shimmer, no hover lifts, and no loops except the progress indicator, which shows real state.

Implementation rules (these keep the tests stable):
- Content fade-in is **incoming-only**: a small `FadeIn` widget (opacity tween keyed on the state). **Never `AnimatedSwitcher`**, because it keeps the old child alive during the fade, so a `findsNothing` on the spinner would fail.
- All animations are finite, so the 271 `pumpAndSettle` calls in `test/` still settle.

**Reduced motion.** Finding: the Flutter web engine in this SDK reads `prefers-color-scheme` and high contrast from the browser but **never `prefers-reduced-motion`** (checked in `engine/src/flutter/lib/web_ui`). So `MediaQuery.disableAnimations` is always false on the web today. The fix:
- `lib/core/ui/reduced_motion.dart` uses the project's existing conditional-import pattern (like `visibility_listener.dart`): a web file reads `window.matchMedia('(prefers-reduced-motion: reduce)')` through `package:web` and listens for changes; the stub file returns false on the VM and in tests.
- A `ReducedMotionScope` widget, used once in `MaterialApp.router(builder:)` in `lib/app.dart`, sets `MediaQuery.disableAnimations: true` when the browser asks for it. Then every Flutter widget that respects that flag complies, as well as our own.
- `AppMotion.of(context)` returns `Duration.zero` for every token when `MediaQuery.disableAnimationsOf(context)` is true. `FadeIn` and the sign-in entrance then show their final state at once. The progress indicator stays, because it carries state.

---

## 5. Component treatment

All of this lives in `buildTheme` and `lib/core/ui/widgets`. Pages are not restyled one by one.

**App bar.** Board background (`#E8ECE9`), ink title in `titleLarge` 600, elevation 0, `scrolledUnderElevation` 0. The registry rule is the app bar's `bottom` (a 4 px `PreferredSize` widget in `AppScaffold`), replacing today's single hairline. Leading menu and hide/show toggle unchanged. The user menu icon is ink muted.

**Navigation rail.** Board background, the same field as the app bar, so the frame reads as one L-shaped piece of board around the content. A 1 px hairline divider separates it from the ground (as today). Widths stay 72 and 220 (tests and layout depend on them). Selected: a **solid petrol indicator** (rounded rectangle, radius 6) with a white icon (8.18:1), and the label in ink at 600. Unselected: ink muted icon and label at 500. This is the one place petrol fills an area, because it marks "you are here". Focus: `focusColor` petrol at 24 % inside the indicator shape (see risk R5 for the limit).

**Drawer.** Board background. Header: name in `titleMedium`, email in `bodySmall` muted, and the "Menu for role" dropdown as today. Tiles: radius 6 with 8 px side inset; selected tile in petrol wash with on-petrol-wash text at 600 (10.09:1). Focus: a 2 px petrol inset ring from a small focus wrapper in `app_scaffold.dart`, because `ListTile` cannot draw a ring by itself.

**Cards and panels.** White sheet, 1 px hairline, radius 6, elevation 0, padding 16. Announcement card: title `titleMedium`, author and date line `bodySmall` muted with tabular figures, body `bodyMedium`. Never a card inside a card.

**Tables (`PagedTable`).** One white sheet with a hairline edge and radius 6. Heading row on ground low (`#F0F2F0`), header text `labelLarge` 600 in ink muted (6.79:1), sentence case. Rows: 1 px hairline dividers, hover in hover tint (`dataRowColor` for the hovered state), tabular figures. Row actions as text buttons in petrol. Paging line ("Page 1 of 3 · 24 items") in `bodySmall` muted with tabular figures, and the chevrons are icon buttons with the gap ring. Compact card list: the same white cards, labels in `labelLarge` muted.

**Forms and inputs.** White fill, radius 6, 1 px outline border, 2 px petrol when focused. Floating label in ink muted, petrol when focused. Helper and error text `labelMedium` / `bodySmall`; error text is always words, the red border is only a second signal. Content padding keeps the field at least 48 high. Cursor petrol; text selection `#C9DDE0`. Read-only fields use the ground-low fill. Dropdowns and date fields share the same decoration (the hard-coded radius 4 in `date_range_field.dart`, `date_only_field.dart` and `date_time_field.dart` moves to the theme radius).

**Buttons** (all: height 48, radius 6, `labelLarge` 600, sentence case, gap ring on focus):
- Filled (primary action): petrol, white text; hover petrol deep, pressed petrol pressed; disabled board high with ink disabled text.
- Tonal: graphite wash, ink text.
- Outlined: 1 px outline, petrol text, hover tint on hover.
- Text: petrol text, hover tint on hover. No underline.
- Destructive (confirm dialog `destructive: true`): error fill, white text, same shape.
- Icon buttons: ink muted icons, 48 x 48, hover tint circle replaced by a radius-6 square to match.

**Status badges (`StatusChip`), called "stamps".** Rectangular, radius 4, padding 8 x 3, `labelMedium` 600. Fill from the tone's wash, a 1 px border in the tone's full colour, text in the tone's "on wash" colour. Tones: neutral (graphite wash / `#1E2A2D`), info (petrol wash / `#0E3640`), success, warning, error, all from `RegistryColors`. The word is always present, so colour is never the only signal. The look is quiet and administrative, like a rubber stamp, not a candy pill.

**Dialogs.** White, radius 8, 1 px hairline, elevation 4 with ink shadow, scrim ink at 40 %. Title `titleLarge` 600, body `bodyMedium`, actions right-aligned. Cancel is a text button; Confirm is filled (or destructive) and keeps `autofocus`. Secret and JSON wells: board highest fill, radius 6, mono styles from section 3.

**Snackbars.** Floating, ink background, white `bodyMedium` text, action in petrol light (9.66:1), radius 6, elevation 2. Behaviour and duration unchanged.

**Tooltips.** Ink background, white `bodySmall`, radius 4, 500 ms wait.

**Menus (user menu, enrolment status menu).** White, radius 6, hairline, elevation 2. The disabled header item (name and email) uses `titleSmall` / `bodySmall` muted.

**Tabs.** Start-aligned and scrollable (as today), `titleSmall` 600, a 2 px petrol underline indicator, unselected tabs in ink muted, hairline divider.

**Scrollbars.** Thumb in rule colour, `#6F7B78` on hover or drag, thickness 8, radius 4.

**Empty state** (`PagedTable` empty text, panel empty texts). The existing copy, centred in ink muted `bodyMedium` inside a white sheet with a hairline and 32 px padding. No icon filler, no illustration. Built with `DecoratedBox`, not `Card` (the compact table test counts `Card`s).

**Loading.** `CircularProgressIndicator` kept (a test checks its type and the "Loading" label), restyled: 28 px, stroke 2.5, petrol on a petrol-wash track, centred with 32 px padding. No skeletons: `AsyncValueView` cannot know each page's shape, and a shimmer would loop forever under `pumpAndSettle`.

**Error state.** `ErrorText` (icon plus words, error colour, live region) fades in over 180 ms. The "Try again" outlined button sits 16 px below. `ErrorText` keeps using `scheme.error` (a test checks it).

**Inline notice** (new shared widget `InlineNotice`, replacing the login page's private `_Notice`). Petrol wash fill, 1 px petrol border at 30 %, radius 6, info icon, on-petrol-wash text, live region kept. Same copy, same semantics, now reusable.

**Sign-in screen** (the one first-impression surface). The whole page ground is board. One white panel, 440 px max wide, centred, with the registry rule at its head. "SecureLearn" is set in `headlineSmall` 600 as a plain wordmark, with no logo (none is committed). Then the notice, the fields, a full-width petrol "Sign in" button and the "Security guidance" text button. The panel makes its one entrance (240 ms fade and 8 px rise, nothing under reduced motion). Copy, field order, autofill, validation and the busy label "Signing in…" are unchanged. The app bar still reads "Sign in", on board, with the registry rule. The panel is a shared widget (`AuthPanel`) so `/change-password` can use the same frame.

### 5.1 Wireframe: sign-in (1280 wide)

```
+------------------------------------------------------------------------+
| Sign in                                                                |  app bar, board #E8ECE9
|========================================================================|  registry rule (double hairline)
|                                                                        |
|                 board ground #E8ECE9                                   |
|                  +--------------------------------------+              |
|                  |======================================|  rule        |
|                  |                                      |              |
|                  |  SecureLearn                         |  24/32 600   |
|                  |                                      |              |
|                  |  +--------------------------------+  |              |
|                  |  | (i) You were signed out because |  |  InlineNotice|
|                  |  |     another account signed in...|  |  (if any)    |
|                  |  +--------------------------------+  |              |
|                  |  +- Email ------------------------+  |  white input |
|                  |  |                                |  |  1px #6F7B78 |
|                  |  +--------------------------------+  |              |
|                  |  +- Password ----------------( o )+  |              |
|                  |  |                                |  |              |
|                  |  +--------------------------------+  |              |
|                  |  (!) Error text, if any              |              |
|                  |                                      |              |
|                  |  [            Sign in             ]  |  petrol 48h  |
|                  |          Security guidance           |  text button |
|                  +--------------------------------------+              |
|                   white sheet, radius 8, 440 max, pad 32               |
+------------------------------------------------------------------------+
```

### 5.2 Wireframe: Student "My courses" (1280 wide, extended rail)

```
+-----------------+------------------------------------------------------+
| [=]  My courses                                              (acct) v  |  board app bar
|========================================================================|  registry rule
| [#] My courses  |  ground #F6F7F5                                      |
|  o  My          |  Latest announcements                    See all     |  titleMedium / text btn
|     submissions |  +------------------------------------------------+  |
|  o  My grades   |  | Exam timetable published                       |  |  white sheet,
|  o  Announce-   |  | Dr A. Lecturer · 12 Nov 2026, 09:00            |  |  hairline, r6
|     ments       |  | Body text, three lines at most...              |  |
|  o  Account     |  +------------------------------------------------+  |
|  o  Security    |                                                      |
|     guidance    |  My courses                                          |
|                 |  +------+--------------+---------+------+---------+  |
| board #E8ECE9   |  | Code | Title        | Year    | Term | Enrol.  |  |  heading row #F0F2F0
| [#] = petrol    |  +------+--------------+---------+------+---------+  |
|  indicator,     |  | CS301| Secure Syst..| 2026/27 | T1   | Active  |  |  hover #EAF1F1
|  white icon     |  | CS205| Databases    | 2025/26 | T2   |[Read-only] Open |  stamp badge
|                 |  +------------------------------------------------+  |
|                 |            <   Page 1 of 2 · 14 items   >            |  bodySmall muted, tnum
+-----------------+------------------------------------------------------+
```

(Columns shortened to fit; the real table keeps all six columns and the "Open" row action. The announcement text is a placeholder for seeded data.)

---

## 6. Implementation plan

### 6.1 Files to change

| File | Change |
|---|---|
| `assets/fonts/` | Add the 7 Atkinson TTFs and `AtkinsonHyperlegible_OFL.txt`. Remove `Roboto-Italic.ttf`, `Roboto-Medium.ttf`, `Roboto-Bold.ttf`. Keep `Roboto-Regular.ttf` and `Roboto_LICENSE.txt` |
| `pubspec.yaml` | Fonts block from section 3.2, with the comment rewritten for the new FD9 |
| `lib/core/ui/app_theme.dart` | `seedColor` replaced by a `RegistryPalette` const class (every hex in section 2). Explicit `ColorScheme(...)` for light. Dark keeps `ColorScheme.fromSeed(seedColor: petrol, brightness: dark)` as an unused fallback (FD14 parameter kept). `appFontFamily = 'AtkinsonHyperlegibleNext'`, new `monoFontFamily = 'AtkinsonHyperlegibleMono'`. Radius constants (`badgeRadius` 4, `controlRadius` 6, `panelRadius` 6, `dialogRadius` 8). `RegistryColors extends ThemeExtension` (status tones, hover tint, rule, petrol hover and pressed, plus `mono` and `secret` text styles), with `copyWith` and `lerp`. Full `TextTheme` from section 3.3. Component themes: app bar, card, divider, input, data table (with `dataRowColor`), tab bar, all four button themes plus icon button with the `_GapRingBorder` focus shape and `animationDuration` 120 ms, list tile, navigation rail (indicator shape and colour, icon themes), drawer, popup menu, dialog, snackbar, tooltip, scrollbar, progress indicator, text selection. Keep `_NoPageTransition` |
| `lib/core/ui/motion.dart` (new) | `AppMotion` tokens and `of(context)` (zero when animations are disabled), `FadeIn` widget (incoming-only) |
| `lib/core/ui/reduced_motion.dart`, `reduced_motion_stub.dart`, `reduced_motion_web.dart` (new) | Conditional import; the web file uses `matchMedia` through `package:web` (already a dependency; the security sweep does not ban it) |
| `lib/core/ui/widgets/registry_rule.dart` (new) | The 4 px double-hairline widget (also usable as `PreferredSize`) |
| `lib/core/ui/widgets/inline_notice.dart` (new) | Moved from the login page's `_Notice`, restyled |
| `lib/core/ui/widgets/auth_panel.dart` (new) | The sign-in panel: 440 max, registry rule head, one entrance animation |
| `lib/core/ui/widgets/widgets.dart` | Export the three new widgets |
| `lib/core/ui/widgets/app_scaffold.dart` | `AppBar.bottom: RegistryRule`; drawer tile inset and focus ring wrapper; vertical page padding 24 from 600 wide. No change to rail and drawer logic, tooltips or widths |
| `lib/core/ui/widgets/status_chip.dart` | Colours from `RegistryColors`, radius 4, border in the tone colour |
| `lib/core/ui/widgets/paged_table.dart` | Radius via `panelRadius`; empty state as a hairline sheet (`DecoratedBox`, not `Card`); tabular figures on the paging label |
| `lib/core/ui/widgets/async_value_view.dart` | Wrap data in `FadeIn`; restyle the loading indicator (keep type and label) |
| `lib/core/ui/widgets/error_text.dart` | `FadeIn` with a size reveal; keep `scheme.error` and the live region |
| `lib/core/ui/widgets/one_time_secret_dialog.dart` | `secret` style from `RegistryColors` (real mono); remove the `'monospace'` and `Courier New` fallback |
| `lib/core/ui/widgets/date_range_field.dart` | Use `controlRadius` instead of the literal 4 |
| `lib/features/security/presentation/widgets/audit_details_dialog.dart` | Use the `mono` style from the theme extension instead of `'monospace'` (a one-line style source change, no behaviour change) |
| `lib/features/courses/presentation/widgets/date_time_field.dart`, `lib/features/director/presentation/widgets/date_only_field.dart` | Use `controlRadius` instead of the literal 4 |
| `lib/features/auth/presentation/pages/login_page.dart` | Wrap the form in `AuthPanel`; use `InlineNotice`. Copy, order and logic unchanged |
| `lib/features/auth/presentation/pages/change_password_page.dart` | Optional: same `AuthPanel` frame |
| `lib/app.dart` | One wrapper: `builder: (context, child) => ReducedMotionScope(child: child!)` |
| `docs/design-decisions.md` | **FD9** rewritten (below). **FD14**: the last sentence "Colours still come only from the one seed" becomes "Colours come from the Registry palette in `app_theme.dart`". Optional new **FD15** "Registry visual system" holding the contrast table and the motion and reduced-motion rule |
| `FRONTEND_GUIDELINES.md` section 19 | Retitle "Theming". Replace the snippet with the real `buildTheme` outline (explicit scheme, `RegistryColors`, Atkinson). Bullets: custom palette with the contrast test; light only (FD14); motion only for state, from `AppMotion`, zero under reduced motion; no illustrations or decorative images; one `AppScaffold`; style only in `core/ui`. Also edit **section 18**, which says "Use the default Material 3 colours for contrast", to point to the palette contrast test |

New FD9 text, in short: *Bundled fonts: Atkinson Hyperlegible Next (UI) and Atkinson Hyperlegible Mono (code and secrets), both SIL OFL 1.1, static TTFs with `AtkinsonHyperlegible_OFL.txt` in `assets/fonts/`. Chosen for legibility (distinct I/l/1 and O/0) when reading credentials and IDs. Roboto Regular (Apache 2.0) stays bundled only as CanvasKit's default family. `fontFallbackBaseUrl` stays same-origin (F11). Risk: glyphs outside Latin show as boxes (accepted, Latin-only content).*

### 6.2 Step order (each step ends with `flutter analyze` and `flutter test` green)

1. **Fonts.** Download the official releases by hand (outside the build), check the OFL text, add the files and pubspec entries, switch `appFontFamily`, update `app_theme_test.dart`, and add a test that the pubspec declares every font file and the licence file exists.
2. **Palette.** `RegistryPalette`, the explicit `ColorScheme`, `RegistryColors`. Add `test/core/ui/palette_contrast_test.dart`: it computes the WCAG ratio for every non-exempt row of section 2.2 from the built theme and expects 4.5 (text) or 3.0 (non-text).
3. **Type.** The `TextTheme` from section 3.3. Run the overflow tests at text scale 2.0 straight away.
4. **Component themes**, including `_GapRingBorder`. Add a widget test: a focused `FilledButton` resolves the ring shape.
5. **Shared widgets**: `StatusChip`, `RegistryRule` in `AppScaffold`, `PagedTable` empty state, `InlineNotice`, `AuthPanel`, the drawer focus wrapper.
6. **Motion**: `AppMotion`, `FadeIn`, reduced-motion web and stub, `ReducedMotionScope` in `app.dart`. Test: with `disableAnimations: true`, `FadeIn` renders at full opacity in the first frame.
7. **Adopt in pages**: login (and optionally change-password), the mono style in both dialogs, the three date field radii.
8. **Docs**: FD9, FD14 (and FD15), guidelines sections 18 and 19.
9. **Release check** (manual, later): the `--csp --no-web-resources-cdn` build served by `tool/serve_csp.dart`; confirm in the network panel that only same-origin font requests happen; flip the OS "reduce motion" setting and confirm the sign-in entrance does not run; tab through the login, a table and a dialog to see the gap ring.

### 6.3 Risks to tests (from searching `test/`; there are no golden tests)

**Will break (intended, update in the same step):**
- `test/core/ui/app_theme_test.dart`
  - "buildTheme(light) is Material 3 with Roboto" and "buildTheme(dark) ..." check `bodyMedium.fontFamily == 'Roboto'`. They become `appFontFamily`.
  - "the font family name is exactly Roboto (FD9)". Rewrite it to "the theme font is the bundled Atkinson family, and Roboto is still declared for CanvasKit".
  - "light and dark use different schemes from the same seed" still passes, but its title is wrong. Rename it.
- `test/features/security/security_pages_test.dart:392` checks `s.style?.fontFamily == 'monospace'` on the audit JSON. It becomes `monoFontFamily`.

**At risk, watch these:**
- Overflow tests at text scale 2.0: `test/core/ui/app_scaffold_test.dart` (group "no overflow at text scale 2.0"), `test/core/ui/paged_table_test.dart:160`, `test/features/grades/grades_pages_test.dart:50`, `test/features/assignments/assignments_pages_test.dart:354`, `test/features/security/security_pages_test.dart:249`. They break if sizes, line heights or padding grow. Mitigation: Material default sizes, tracking near 0, a smaller badge padding (8 x 3 instead of 10 x 4), and the 4 px registry rule is the only height added to the app bar.
- `test/core/ui/paged_table_test.dart:58,82` count `Card` widgets (`findsNothing` on wide, `findsNWidgets(2)` on compact). The empty state must not be a `Card`.
- `test/core/ui/async_value_view_test.dart` expects `CircularProgressIndicator` with `semanticsLabel: 'Loading'`, and `findsNothing` after data. Keep the indicator, and fade in only the incoming child (no `AnimatedSwitcher`).
- `test/core/ui/error_text_test.dart` expects the message colour to be `scheme.error`. Keep that.
- `test/core/ui/app_scaffold_test.dart` and `test/core/routing/navigation_test.dart` find `NavigationRail`, `Drawer`, `Icons.menu` and the tooltips "Open navigation menu", "Hide menu", "Show menu" and "Account menu", and check the content is 1200 wide and centred. Keep the Material rail and drawer, the widths, `contentMaxWidth` and the horizontal padding. The registry rule goes in `AppBar.bottom`, which does not touch `leading`.
- `test/features/auth/login_test.dart` finds `FilledButton` with "Sign in" and exactly 2 `TextField`s. `AuthPanel` adds no fields or buttons.
- `test/app_smoke_test.dart` expects "Sign in" `findsWidgets` and later `findsNothing`. Unchanged.
- Any widget test that pumps once and taps immediately: `FadeIn` keeps hit testing on at any opacity, so taps still land.

---

## 7. Why not the obvious choice

The looks this proposal refuses on purpose:

1. **University navy with Material seed tones.** The incumbent's `#1F4E79` run through `ColorScheme.fromSeed`, with pill buttons and Roboto, is the default for a university LMS. It reads as "Flutter template", not "considered product".
2. **SaaS template blue.** Inter or a geometric sans, `#2563EB`-style blue or indigo, big rounded cards with soft shadows, a hero-metric dashboard. It is confident but anonymous, and it is probably near where a "modern and confident" proposal lands.
3. **The crest cliché.** Navy plus gold plus a serif display face, like a prospectus. It is the literal reading of "university" and feels like marketing, not a working tool.
4. **The security costume.** Dark terminal, neon green, monospace everywhere, padlock and shield icons. It shows security instead of being secure, it fails light-mode FD14, and it would tire a marker in ten minutes.
5. **Cream and serif "editorial".** Warm paper and an italic serif. This is the current AI default for anything "calm and trustworthy", and it fights dense tables.

Registry gets its calm from flat surfaces, tight radii and one restrained ink. It gets its point of view from three specific choices nobody would guess from the category alone: archival board for the frame, the bookkeeper's double rule as the signature, and a font chosen because it makes credentials unambiguous.

---

### Optional extension (needs the user's approval, outside the core scope)

An identity line at the foot of the rail ("signed in as" name and active role, using the existing `user.fullName` and `role.label` strings) would support principle 2 (role clarity) on wide screens, where the drawer header is not visible. It adds a visible element, so it is listed here only, not in the plan.
