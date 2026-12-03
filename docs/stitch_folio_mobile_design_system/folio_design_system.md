---
name: "Folio — Mobile Design System"
description: "Material Design 3 dark tonal structure combined with calm, content-first glassmorphism for Folio, a Brazilian Portuguese mobile photo gallery and editor."
---

## Overview

**Folio** is a calm, premium, content-first mobile photo gallery app (portrait `390x844`) that reads images on the phone, groups them by folder, and includes a zoomable viewer and built-in image editor. All UI copy is in **Brazilian Portuguese (`pt-BR`)**.

The visual language pairs **Material Design 3** structure (tonal dark color scheme, generous rounded shapes, segmented buttons, floating action button, action snackbars) with **glassmorphism** (translucent frosted-glass panels with backdrop blur floating over a softly lit gradient canvas). Photos remain the hero: glass surfaces step back so imagery leads, and glass is never applied to individual photos.

**Tone:** Quiet and confident, never playful.

---

## Colors

Dark UI only. The ambient canvas background uses `#121318` layered with three large, soft blurred color glows (no hard edges, no patterns):

- **Top-left:** Blue-violet glow `rgba(122, 128, 255, 0.34)`
- **Right (~28% height):** Pink glow `rgba(255, 128, 190, 0.20)`
- **Bottom-left:** Teal glow `rgba(60, 200, 210, 0.20)`

Outside the `390x844` phone viewport, the page background is `#07070A`. Behind photos in the viewer and editor stages, the stage background is `#0A0A0B`.

```yaml
colors:
  background: "#121318"
  on-background: "#E3E1E9"
  stage: "#0A0A0B"
  canvas-outer: "#07070A"
  surface: "#1E1F25"
  on-surface: "#E3E1E9"
  surface-raised: "#292A31"
  on-surface-muted: "#C5C5D0"
  outline: "#44454F"
  primary: "#BFC2FF"
  on-primary: "#272A78"
  secondary-container: "#3F4165"
  on-secondary-container: "#DFE0FF"
  danger: "#FFB4AB"
  on-danger: "#690005"
  snackbar: "#E3E1E9"
  on-snackbar: "#121318"
  snackbar-action-text: "#3B3E8F"
```

### Glass Surfaces & Tints (CSS Values)

- **Normal glass** (folder cards, segmented button, unselected chips, pressed icon buttons): `background: rgba(255, 255, 255, 0.07)`
- **Strong glass** (floating action bars, menus, bottom sheets, dialogs): `background: rgba(34, 35, 44, 0.62)`
- **FAB glass** (folders screen only): `background: rgba(122, 128, 255, 0.28)` with `primary` (`#BFC2FF`) plus icon
- **Glass border:** `1px solid rgba(255, 255, 255, 0.14)`
- **Backdrop filter:** `backdrop-filter: blur(22px) saturate(1.5)`
- **Top inner highlight:** `box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.11)`
- **Floating bar shadow:** `0 10px 30px rgba(0, 0, 0, 0.35)`
- **Neutral dialog pill:** `rgba(255, 255, 255, 0.10)`
- **Snackbar action tint:** `rgba(59, 62, 143, 0.12)`

---

## Typography

**Plus Jakarta Sans** is used exclusively across the entire system. Big numbers use `tabular-nums` (`fontFeature: "tnum"`).

Icons use an **outline** style with `1.8px` stroke, round caps and round joins, sized at `24px` (`22px` in menus and editor tabs). Standard set: back arrow, forward arrow, search, plus, three vertical dots, heart (outline, or filled in `#BFC2FF` when favorited), info (circle with i), share (three connected nodes), lock, trash, magic wand (editor entry), pencil, play, copy, folder, folder with arrow (move), open-with (arrow out of tray), printer, phone, check, close (X), crop, filters (three overlapping circles), adjust (two sliders), brush, text (T), rotate left/right, flip, undo, loading ring.

```yaml
typography:
  display-num:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 64px
    fontWeight: 800
    lineHeight: 70px
    letterSpacing: -0.03em
    fontFeature: "tnum"
  display-num-mobile:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 32px
    fontWeight: 800
    lineHeight: 36px
    letterSpacing: -0.02em
    fontFeature: "tnum"
  screen-title:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 34px
    fontWeight: 800
    lineHeight: 40px
    letterSpacing: -0.035em
  screen-title-mobile:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 32px
    fontWeight: 800
    lineHeight: 38px
    letterSpacing: -0.03em
  sheet-title:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 22px
    fontWeight: 800
    lineHeight: 28px
    letterSpacing: -0.02em
  topbar-title:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 20px
    fontWeight: 700
    lineHeight: 26px
    letterSpacing: -0.015em
  button-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 17px
    fontWeight: 700
    lineHeight: 22px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  item-title:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 16px
    fontWeight: 700
    lineHeight: 22px
    letterSpacing: -0.01em
  menu-label:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 15px
    fontWeight: 400
    lineHeight: 22px
    letterSpacing: 0px
  button-ghost:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 15px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0px
  label-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 18px
    letterSpacing: 0px
  caption-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  label-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 13px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0px
  caption-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 13px
    fontWeight: 400
    lineHeight: 18px
    letterSpacing: 0px
```

---

## Layout & Spacing

Designed for a **390x844 portrait** mobile viewport:

- **Photo grid:** 3-column square grid with `4px` gaps and `8px` side padding.
- **Folder grid:** 2-column grid of glass folder cards (`8px` card padding, `12px` bottom padding, `2px` collage gaps, `6px` side padding under the cover for folder name and count).
- **Floating action bars** (viewer and multi-select): detached from edges with `14px` side and bottom margins, `68px` height.
- **Menus:** `236px` wide, `8px` padding, `52px` tall rows (`22px` icon, `16px` gap, `16px` semibold label).
- **Dialogs:** `24px` side margin, `24px` internal padding, right-aligned `48px` pill action buttons.
- **Bottom sheets:** `28px` vertical / `24px` horizontal padding.

```yaml
spacing:
  collage-gap: 2px
  grid-gap: 4px
  label-inset: 6px
  grid-padding: 8px
  bar-margin: 14px
  gutter-md: 16px
  gutter-lg: 24px
  sheet-y: 28px
```

---

## Elevation & Depth

Depth is communicated through **tonal layering** and **frosted glassmorphism**, never heavy drop shadows on content cards:

- **Photo tiles & stages:** Zero glass, zero blur, zero shadow. Photos sit directly on `#121318` (grid) or `#0A0A0B` (viewer/editor stage).
- **Normal glass** (`rgba(255,255,255,0.07)` + `blur(22px) saturate(1.5)` + `1px` `rgba(255,255,255,0.14)` border + `1px` top inner highlight `rgba(255,255,255,0.11)`): Used for folder cards, segmented controls, and unselected assist chips.
- **Strong glass** (`rgba(34,35,44,0.62)` + `blur(22px) saturate(1.5)` + `1px` `rgba(255,255,255,0.14)` border + `1px` top inner highlight + `0 10px 30px rgba(0,0,0,0.35)`): Used for floating action bars, menus, bottom sheets, and dialogs.
- **FAB:** Tinted blue-violet glass (`rgba(122,128,255,0.28)`), glass border, soft shadow, present only on the folders screen.

---

## Shapes

Large Material 3 corner radii soften every container while keeping photo tiles crisp (`12px`):

- **Photo tiles & assist chips:** `12px`
- **Segmented button, FAB & folder square cover:** `20px`
- **Menus:** `24px`
- **Primary button, folder card, floating action bars, bottom sheet top corners & dialogs:** `28px`
- **Icon buttons (`44x44`), snackbar & dialog action pills (`48px`):** Full pill (`9999px`)

```yaml
rounded:
  xs: 4px
  sm: 12px
  DEFAULT: 12px
  md: 20px
  lg: 24px
  xl: 28px
  full: 9999px
```

---

## Motion & Micro-interaction

Motion is restrained, responsive, and content-respecting. Interactive states respond immediately (`100ms`), while glass sheets and dialogs decelerate smoothly into place (`240ms`). Photo zoom and pan follow direct touch physics without artificial bounce. Respect `prefers-reduced-motion`.

```yaml
motion:
  state-change:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 240ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 160ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
  snackbar-reveal:
    duration: 200ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
```

---

## Voice & Content Strategy

- **Language:** Brazilian Portuguese (`pt-BR`) throughout.
- **Tone:** Quiet, direct, and confident. Avoid exclamation marks, slang, or playful filler.
- **Capitalisation:** Sentence case for headings, buttons, menu items, chips, and snackbars (e.g., *"Mover para pasta"*, *"Excluir foto"*, *"Desfazer"*).
- **Terminology:** *Pastas* (folders), *Fotos* (photos), *Favoritas* (favorites), *Editor* (editor), *Lixeira* (trash).
- **Action labels:** Concise verb phrases naming the outcome (*"Salvar cópia"*, *"Desfazer"*, *"Excluir"*).
- **Counts & metadata:** Tabular numerals with concise Portuguese units (e.g., *"128 itens"*, *"24 de out."*, *"4032 × 3024"*).

---

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Chip** → `@components/chip.html` — `chip-action`, `chip-input`, `chip-with-icon`
- **Modal** → `@components/modal.html` — `modal-standard`, `modal-alert`, `modal-drawer`
- **Toast** → `@components/toast.html` — `toast-success`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`

## Do's and Don'ts

- **Do** keep photos completely free of glass, blur, or inner borders.
- **Do** use the exact Material 3 dark tonal hex values and glass RGBA fills specified above.
- **Do** keep all UI text in Brazilian Portuguese.
- **Don't** place the FAB on any screen other than the folders screen.
- **Don't** add patterns or hard edges to the ambient background glows.
