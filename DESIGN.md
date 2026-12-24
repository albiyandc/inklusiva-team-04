---
name: "Inklusiva — Material 3 Expressive"
description: "A vibrant, tactile Material 3 Expressive (Android 16 / Google Pixel) design system for Inklusiva, a professional blind massage therapy booking app in Indonesia."
---

## Overview

Inklusiva is a modern, inclusive Android mobile application connecting users in Indonesia with certified, professional visually impaired massage therapists (*mitra terapis netra profesional*). Styled in **Material 3 Expressive** (Android 16 / Google Pixel aesthetic), the interface pairs bold editorial typography, extra-rounded 24px–32px bento containers, Pixel-style grouped tonal lists, and rich Deep Teal & Mint color blocking with WCAG AAA contrast.

## Colors

Anchored on Deep Teal (`#006A60`), the palette uses vibrant tonal blocking rather than washed-out greys or thin borders: luminous Mint/Teal containers (`#A7F3D0`), rich Dark Teal hero cards (`#004D45` with crisp white text), warm Tangerine/Amber highlights (`#FFEDD5` / `#F59E0B`) for ratings and active accents, and a clean soft-tinted surface (`#F3F7F6`).

- **Primary (`#006A60`):** Primary actions, active pill indicators, and brand focus.
- **Primary Hero (`#004D45`):** Rich dark teal hero cards (revenue summary, active status) with crisp `#FFFFFF` text.
- **Primary Container (`#A7F3D0`):** Luminous mint highlight for squircles, active pills, and selected states.
- **Tertiary Container (`#FFEDD5`):** Warm tangerine/amber highlight for ratings, stars, and high-impact companion support.

```yaml
colors:
  primary: "#006A60"
  on-primary: "#FFFFFF"
  primary-hero: "#004D45"
  on-primary-hero: "#FFFFFF"
  primary-container: "#A7F3D0"
  on-primary-container: "#003832"
  secondary: "#1B5E57"
  on-secondary: "#FFFFFF"
  secondary-container: "#D1FAE5"
  on-secondary-container: "#003832"
  tertiary: "#B45309"
  on-tertiary: "#FFFFFF"
  tertiary-container: "#FFEDD5"
  on-tertiary-container: "#7C2D12"
  accent-amber: "#F59E0B"
  error: "#BA1A1A"
  on-error: "#FFFFFF"
  error-container: "#FFDAD6"
  on-error-container: "#410002"
  surface: "#F3F7F6"
  surface-container-lowest: "#FFFFFF"
  surface-container-low: "#FFFFFF"
  surface-container: "#E9F2F0"
  surface-container-high: "#DFECE9"
  surface-container-highest: "#D3E4E0"
  on-surface: "#0F1716"
  on-surface-variant: "#33413F"
  outline: "#526461"
  outline-variant: "#C4D5D1"
  inverse-surface: "#1E2927"
  inverse-on-surface: "#ECF4F2"
```

## Typography

Clean, balanced **Plus Jakarta Sans** (Medium 500 for titles, labels, and list items; SemiBold 600 for large display headers and key figures, substituting Google Sans on Google Fonts) drives screen hierarchy without heavy visual weight, paired with crisp 16px **Roboto** (Regular 400) body copy for effortless readability.

```yaml
typography:
  display-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 36px
    fontWeight: 600
    lineHeight: 42px
    letterSpacing: -0.5px
  display-sm-mobile:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 32px
    fontWeight: 600
    lineHeight: 38px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 32px
    fontWeight: 600
    lineHeight: 38px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 28px
    fontWeight: 600
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 24px
    fontWeight: 500
    lineHeight: 30px
    letterSpacing: 0px
  title-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 22px
    fontWeight: 500
    lineHeight: 28px
    letterSpacing: 0px
  title-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 16px
    fontWeight: 500
    lineHeight: 22px
    letterSpacing: 0px
  title-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 20px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Roboto"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0.25px
  body-md:
    fontFamily: "Roboto"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0.15px
  body-sm:
    fontFamily: "Roboto"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0.25px
  label-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 20px
    letterSpacing: 0.1px
  label-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.25px
  label-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.25px
```

## Layout & Spacing

Mobile-first Android layout targeting a 390px viewport width with 20px horizontal page margins and a strict 4px/8px grid. Related list items and options use **Pixel Grouped Tonal Lists**: 4px (`gutter-xs`) gaps between items with 24px outer corners and 8px inner corners.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 16px
  gutter-lg: 24px
  gutter-xl: 32px
  section: 40px
  page-margin: 20px
```

## Elevation & Depth

Material 3 Expressive relies on bold tonal surface contrast (`surface` `#F3F7F6`, `surface-container-low` `#FFFFFF`, `surface-container-high` `#DFECE9`, and `primary-hero` `#004D45`) rather than thin grey divider lines or heavy drop shadows. Detached floating pill navigation bars use a soft ambient shadow for clear separation above scrolled content.

## Shapes

Bold shape contrast defines Material 3 Expressive:
- **Hero Bento Cards & Grouped List Outer Corners:** `rounded-lg` (`24px`) and `rounded-xl` (`32px`).
- **Grouped List Inner Corners & Connected Button Inner Edges:** `rounded-sm` (`8px`).
- **Inputs & Standard Containers:** `rounded-md` (`16px`).
- **Buttons, Tags & Floating Navigation Bar:** Full pill (`rounded-full`, `9999px`).

```yaml
rounded:
  xs: 4px
  sm: 8px
  DEFAULT: 16px
  md: 16px
  lg: 24px
  xl: 32px
  full: 9999px
```

## Motion & Micro-interaction

Spring-inspired Material 3 Expressive transitions respond crisply within 150ms–250ms, honoring `prefers-reduced-motion`.

```yaml
motion:
  state-change:
    duration: 150ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-enter:
    duration: 250ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 150ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

All visible UI copy, labels, and buttons remain 100% Bahasa Indonesia—warm, respectful, and inclusive.

## Components

- `components/button.html`
- `components/card.html`
- `components/input-field.html`
- `components/typography.html`
