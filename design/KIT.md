# Offload design kit

## Feel
Calm, quiet, native. Like Journal.app (macOS 26, Journal 2.0) as a bounded
pilot: measured side panel, soft cards, quiet labels, one accent. Offload
keeps its 5-step wizard, copy, mock data, and 760×560 window.

## Reference

- `design/reference/journal-dark.png`, `design/reference/journal-light.png`:
  Journal 2.0 main window, 2 entries ("Weekend plan" on top, "Morning walk"
  below), captured with `screencapture -x -o -l15493` at 2x, window content
  only, no shadow. Both are 1836×1500 px = 918×750 pt at scale 2.
- Measurements ran with `design/tools/measure.swift` (vendored from the BAMA
  `design-from-app` skill; MIT, see `design/tools/LICENSE-bama`) and
  `--scale 2` (points = pixels / 2). Crop and corner scripts used the same
  2x pixel coordinates.
- Journal's window and sidebar are **translucent over the desktop wallpaper**.
  Evidence: the same window-relative point (x=500, y=700) in dark mode reads
  `#2A1A2F` on the 1x display and `#24182C` on the 2x display; the content
  background also shifts top-to-bottom (`#070811` → `#2A1A2F`). The measured
  surface hexes are therefore ranges, not stable tokens. Text, accent,
  divider, card fill, and selection colors are stable and are copied.
- Offload surfaces are opaque tokens chosen from the measured range midpoints
  so snapshots stay stable. Every adapted value is marked **adapted**.

## Tokens

### Palette (measured)
| Name | Light | Dark | Where measured |
| --- | --- | --- | --- |
| textStrong | `#282828` | `#DCDCE0` | page title ink (`ink` at 230,55 300×25) |
| text | `#2C2C2C` | `#E0E0E0` | card title/body ink (240,142 300×18) |
| textMuted | `#888888` → `#6C6C6C` (**adapted**) | `#A4A0A4` | card meta ink (240,208 200×14) |
| sidebarLabel | `#787474` → `#6C6868` (**adapted**) | `#ACACAC` | "Journals" header ink (10,262 100×20) |
| rowCount | `#6C6868` | `#B0B0B4` | sidebar row count ink (180,296 20×22) |
| accent | `#6054F4` | `#6D7CFF` | selected sidebar row text/icon ink (45,296 100×22) |
| selection | `#F1EDED` | `#2E2B33` | selected sidebar row fill (ink background / `hline y=300`) |
| card | `#FCFCFC` | `#201C24` | content card fill (`palette` 260,135 500×50) |
| divider | `#E9E9E9` | `#3C3943` | card divider (`vline x=500 y=185..215`) |
| sidebarSurface | `#FAF8F7`–`#FCF4F8` | `#13141C`–`#241828` | `palette` 20,500 170×150 + `vline x=100`; translucent |
| contentSurface | `#F6F4F3`–`#EBE6EB` | `#070811`–`#2A1A2F` | `palette` 250,500 600×150 + `hline y=700`; translucent |
| windowMargin | `#EFE9EF` | `#2B1C30` | `hline y=700`; translucent |
| sidebarBorder | `#FFFEFF` (inner highlight) | `#5F4368` (1 px) | `hline y=500`, `hline y=700`; translucent |

Light-mode `secondaryLight` (`#6C6C6C`) and `sidebarLabelLight` (`#6C6868`)
are **adapted** from Journal's measured `#888888` / `#787474` for WCAG AA on
Offload's opaque surfaces: `#6C6C6C` is 4.68:1 on `Ink.content` (`#F4F1F2`),
5.04:1 on `Ink.sidebar` (`#FBFAFA`), and 4.51:1 on `Ink.window` (`#EFEDEE`);
`#6C6868` is 5.28:1 on `Ink.sidebar` and 4.90:1 on `Ink.content`. Dark-mode
values are copied unchanged (`#A4A0A4`, `#ACACAC`).

Journal's purple "Insights" gradient card and Places map are brand/illustration
and are **not** copied.

### Meaning (Offload reads only this layer)
| Token | Light | Dark | Used for |
| --- | --- | --- | --- |
| `Ink.window` | `#EFEDEE` | `#17141B` | window canvas behind the sidebar (midpoint of measured `windowMargin`; **adapted** to opaque) |
| `Ink.sidebar` | `#FBFAFA` | `#1F1B26` | sidebar panel fill (midpoint of measured range; **adapted** to opaque) |
| `Ink.content` | `#F4F1F2` | `#1A1620` | right content column fill (midpoint; **adapted** to opaque) |
| `Ink.card` | `#FCFCFC` | `#201C24` | sidebar device card and card surfaces (copied) |
| `Ink.selection` | `#F1EDED` | `#2E2B33` | selected sidebar row fill (copied) |
| `Ink.divider` | `#E9E9E9` | `#3C3943` | card divider, header/footer hairlines (copied) |
| `Ink.border` | `#E4E1E2` | `#38333F` | panel edge, button edge, empty pip stroke (**adapted** from measured translucent border) |
| `Ink.text` | `#2C2C2C` | `#E0E0E0` | titles, values, control labels (copied) |
| `Ink.secondary` | `#6C6C6C` | `#A4A0A4` | meta, reasons, build stamp, row labels (light **adapted** from `#888888` for WCAG AA: 4.68:1 on `Ink.content`, 5.04:1 on `Ink.sidebar`, 4.51:1 on `Ink.window`) |
| `Ink.sidebarLabel` | `#6C6868` | `#ACACAC` | sidebar section headers (light **adapted** from `#787474` for WCAG AA: 5.28:1 on `Ink.sidebar`, 4.90:1 on `Ink.content`) |
| `Ink.accent` | `#6054F4` | `#6D7CFF` | selected row text/icon, primary button fill, filled pips, checkbox checked (copied) |
| `Ink.onAccent` | `#FFFFFF` | `#FFFFFF` | text and check glyph on accent fill (**adapted**: Journal shows no accent buttons) |
| `Ink.highlight` | `#FFFFFF` | `#FFFFFF` | primary button hover overlay, 6% (**adapted**) |
| `Ink.pressShade` | `#000000` | `#000000` | pressed overlay, 6% secondary / 10% primary (**adapted**) |
| `Ink.statusOK` | system green | system green | connected/unlocked device dot (Offload Q23; **adapted**, not from Journal) |
| `Ink.statusLocked` | system yellow | system yellow | locked device dot (Offload Q23; **adapted**, not from Journal) |

### Metric
| Token | Value | Why |
| --- | --- | --- |
| `windowMinWidth`, `windowMinHeight` | 760, 560 | Offload decision; window stays native and resizable; used by `OffloadApp` for `.frame(min/idealWidth/min/idealHeight)` and `.defaultSize` |
| `sidebarWidth` | **268** | measured 200 at 918-wide window; **adapted** so the longest value row fits: "destination folder" 106.1 + gap 8 + `~/Pictures/Offload` 110.5 = 224.6, plus 2×10 panel padding + 2×10 row inset = 264.6 → 268 |
| `sidebarInset` | 8 | measured: panel spans x 8..207.5, y 8..741.5 |
| `sidebarRadius` | 18 | measured outer edge: offsets 6.0/2.5/1.0 at dy 4/8/12 fit r=18 |
| `sidebarPadding` | 10 | measured: panel content starts x=18 (panel x=8) |
| `rowInset` | 10 | measured: row icon/text starts 10.5 pt inside the pill; rounded to 10 |
| `hairline` | 0.5 | measured: divider and hairline stroke (0.5 pt) |
| `disabledOpacity` | 0.4 | **adapted**: disabled controls fade to 40% (KIT parts tables) |
| `sidebarBlockGap` | 16 | measured card gap 16; adapted from 12 on 2026-12-26 for more section spacing within the 560 pt window |
| `foldGap` | 12 | adapted on 2026-12-26 for more space between Overview/Selected/Status sections within the 560 pt window |
| `foldHeaderGap` | 4 | **adapted**: header → rows |
| `rowGap` | 2 | **adapted**: value rows inside Overview/Selected |
| `checklistGap` | 6 | **adapted**: Status rows |
| `sidebarCardRadius` | 14 | measured (Insights card edge: 4.5/1.5 at dy 4/8) |
| `sidebarCardPadding` | 10 | measured card inner inset; **adapted** to fit 560 |
| `sidebarRowHeight` | 32 | measured: selected row y 291..322.5 |
| `sidebarRowRadius` | 8 | measured corner: 2.5/1.0 at dy 2/4 fit r=8 |
| `valueRowHeight` | 20 | **adapted** from 24 to fit Overview+Selected+Status in 560 pt |
| `foldHeaderHeight` | 20 | **adapted** from 24 to fit 560 pt |
| `rowIconSize` | 17 | measured row icon x 28.5..45.5, y band 17.5 |
| `rowIconGap` | 10 | measured icon end 45.5 → text start 56 = 10.5 |
| `contentPageMargin` | 20 | measured: card x 228 = content start 208 + 20; right edge 897.5 = 918 − 20 |
| `cardRadius` | 16 | measured: 3.5/2.0 at dy 6/8 fit r=16 |
| `cardPadding` | 16 | measured: card x 228 → title x 244.5 = 16.5 |
| `cardHeight` | 105 | measured: card 1 y 124.5..229.5, card 2 y 249.5..354.5 |
| `cardDividerOffset` | 75 | measured: card top 124.5 → divider 199.5 |
| `cardMetaRowHeight` | 30 | measured: divider 199.5 → card bottom 229.5 |
| `cardGap` | 20 | measured: 229.5 → 249.5 |
| `controlHeight` | **28** | **adapted** (mac-design 22–28; matches row radius 8) |
| `controlRadius` | 8 | matches measured row radius |
| `controlPadH` | 12 | **adapted** (mac-design spacing; 4 pt grid) |
| `pipSize` | 8 | **adapted** from existing 12 pt squares (mockup keeps square pips) |
| `pipRadius` | 2 | **adapted**; matches existing pip corner style |
| `pipGap` | 6 | measured Journal icon spacing is ~6–10; **adapted** to keep 5 pips ≤ 64 pt |
| `checkboxSize` | 14 | existing Offload checklist/checkbox size (kept) |
| `checkboxRadius` | 3 | existing Offload checkbox radius (kept) |
| `statusDot` | 10 | existing Offload device dot (kept, Q23) |
| `focusRing` | 2 | **adapted** (mac-design: 2 pt accent ring) |

### Motion
| Token | Curve | Used for |
| --- | --- | --- |
| `hover` | easeOut 0.12 s | hover fills on buttons and fold headers |
| `press` | easeOut 0.08 s | pressed control feedback |
| `fold` | easeInOut 0.12 s | fold content reveal (no bounce) |

No Liquid Glass, no macOS 14+/26-only APIs (offload target is macOS 13).

## Type
System font (SF Pro) everywhere. Widths measured on the reference ink and
matched with `NSFont.systemFont` width at 2x-derived point sizes.

| Role | Font | Size | Weight | Used for | Evidence |
| --- | --- | --- | --- | --- | --- |
| pageTitle | system | 26 | bold | step header "Step N/5 - title", Journal page title | "Journal" ink width 90.5 pt → 25.75 bold |
| sectionTitle | system | 17 | bold | large section headers (content "Today") | "Today" ink width 48.5 pt → 16.75 bold |
| cardTitle | system | 15 | semibold | card titles | "Weekend plan" ink width 99.0 pt → 14.75 semibold |
| body | system | 15 | regular | card body text | 69-char sentence ink width 527.5 pt → 15.00 regular |
| sidebarSection | system | 13 | bold | sidebar section headers ("Journals"; Offload "Overview", "Selected", "Status") | "Journals" ink width 55.5 pt → 12.75 bold |
| sidebarRow | system | 13 | regular | sidebar row labels and value rows | "Journal" row ink width 44.0 pt → 12.75 regular |
| meta | system | 10.5 | regular | dates, reasons, busy line, build stamp | "Friday 18 Dec" ink width 67.0 pt → 10.25 regular |
| stamp | system | 10.5 | regular, monospaced | build identity in sidebar footer | **adapted**: keeps existing monospaced build stamp at measured meta size |

## Icons
Source: SF Symbols (no Journal assets, no brand logo). Measured icon bands:
sidebar toggle 15.5 pt, row icon 17 pt, "+" glyph 16.5 pt in a 17 pt circle.
Offload icon sizes: chevron 11 pt semibold, checkmark 9 pt bold, inline
symbols 13–17 pt. One stroke weight, no filled/selected swap (Offload has no
icon rows). Status dots and pips are SwiftUI shapes, not assets.

## Window
- Journal reference: 918×750 pt, sidebar panel inset 8 pt, content column
  710 pt wide, traffic lights at y≈26, centers x≈26/49/72 (diameter 11.5,
  pitch ~22.5), unified toolbar ~44 pt tall, search field 36 pt tall inset 8 pt.
- Offload **adaptation**: keep the native macOS title bar (no hidden title
  bar), keep `760×560` min/default (decision). Layout: window canvas
  `Ink.window`; left sidebar panel inset 8 pt on left/top/bottom, width 268
  pt, radius 18 pt, `Ink.sidebar` fill with 0.5 pt `Ink.border`; content
  column fills the rest with `Ink.content`. Content starts at the sidebar
  panel's right edge (measured: panel edge 207.5, content starts 208); its
  20 pt page margin lives inside the content column.

## Parts

### Sidebar panel
Anatomy: inset panel with rounded corners, 10 pt inner padding.
Size: width 268, inset 8, radius 18, padding 10; rows inset 10.
| State | Fill | Edge |
| --- | --- | --- |
| rest | `Ink.sidebar` | 0.5 pt `Ink.border` |

### Sidebar card (device block)
Anatomy: label (`sidebarSection`) + 6 pt gap + row with 10 pt dot + 8 pt gap
+ device name (`sidebarRow`; wraps to at most 2 lines, `.help(name)` shows the
full name when truncated). Content-driven height (no fixed minimum).
Size: radius 14, padding 10, fill `Ink.card`, 0.5 pt `Ink.divider` edge.
| State | Fill | Text | Dot |
| --- | --- | --- | --- |
| connected, unlocked | `Ink.card` | `Ink.text` | `Ink.statusOK` |
| connected, locked | `Ink.card` | `Ink.text` | `Ink.statusLocked` |
| no phone | clear (measured: card frame belongs to a connection) | `Ink.secondary` | clear + 1 pt `Ink.secondary` ring |

### Sidebar section header (fold button)
Anatomy: label (`sidebarSection`, `Ink.sidebarLabel`), optional busy spinner
+ "Scanning iPhone…" (`meta`, `Ink.secondary`), chevron right/down 11 pt
semibold (`Ink.secondary`). A real `Button` with `KitFoldPressStyle` and a
`contentShape(Rectangle())` row; horizontal inset 10, height 20, spacing 8.
Collapsed rows are hidden.
| State | Fill | Text | Chevron |
| --- | --- | --- | --- |
| rest | none | `Ink.sidebarLabel` | `Ink.secondary` |
| hover | `Ink.selection` at radius 8 (only while hovered) | `Ink.sidebarLabel` | `Ink.secondary` |
| pressed | unchanged (hover fill if hovered); row dims to 0.85 opacity (`KitFoldPressStyle`) | `Ink.sidebarLabel` | `Ink.secondary` |
| focused | 2 pt `Ink.accent` overlay ring | `Ink.sidebarLabel` | `Ink.secondary` |

### Value row
Anatomy: label left (`sidebarRow`, `Ink.secondary`), value right
(`sidebarRow`, `Ink.text`, `.monospacedDigit()` for numbers), 8 pt minimum gap.
Size: height 20, baseline-aligned. Values that cannot be known stay "…"
(no invention). Rows never wrap; long values truncate with tooltip.
| State | Text |
| --- | --- |
| rest | label `Ink.secondary`, value `Ink.text` |

### Checklist row
Anatomy: 14×14 box (radius 3, 1 pt stroke) + 8 pt gap + 13 pt label.
| State | Box | Glyph | Text |
| --- | --- | --- | --- |
| undone | clear + 1 pt `Ink.secondary` | none | `Ink.secondary` |
| done | clear + 1 pt `Ink.secondary` | 9 pt bold checkmark, `Ink.accent` | `Ink.secondary` |
| disabled | opacity 0.4 | — | `Ink.secondary` |

### Step header and pips
Anatomy: title (`pageTitle`, `Ink.text`) left; 5 pips right (8×8, radius 2,
gap 6); 20 pt horizontal margin, 16 pt top / 12 pt bottom padding;
0.5 pt `Ink.divider` below. Footer has 20 pt horizontal margin and 12 pt
top/bottom padding.
| State | Pip fill | Pip stroke |
| --- | --- | --- |
| done / current | `Ink.accent` | none |
| upcoming | clear | 1 pt `Ink.secondary` |

### Footer buttons
Anatomy: real `Button`s. Primary = accent fill, `Ink.onAccent` label, radius 8,
height 28, horizontal padding 12, 13 pt medium. Secondary = `Ink.card` fill,
`Ink.text` label, 0.5 pt `Ink.border` edge, same size. Destructive text
buttons ("Cancel") use `Ink.text` + system red only in body screens (not the
shell). Reason line: `meta`, `Ink.secondary`, trailing, max 2 lines.
| State | Primary | Secondary |
| --- | --- | --- |
| rest | `Ink.accent` fill | `Ink.card` fill, `Ink.border` edge |
| hover | `Ink.accent` + 6% white overlay | `Ink.selection` fill |
| pressed | `Ink.accent` + 10% black overlay | `Ink.selection` + 6% black overlay |
| focused | 2 pt `Ink.accent` ring | 2 pt `Ink.accent` ring |
| disabled | `Ink.accent` at 0.4 opacity | `Ink.card` at 0.4 opacity, `Ink.text` at 0.4 |

### Build stamp
Anatomy: `stamp` role, `Ink.secondary`, pinned at the sidebar panel bottom,
single line, truncates. Text stays `Offload <version> · <commit>` (or
`Offload · dev` unbundled) — unchanged behavior.

## Copied vs adapted (summary)
- **Copied (measured):** palette ink/text/meta/accent/selection/card/divider,
  type sizes and weights, sidebar inset/width ratio source, sidebar radius,
  row height/radius/icon size/gap, card radius/padding/height/divider/gap,
  page margins, spacing rhythm.
- **Adapted:** opaque surfaces (Journal is translucent), light-mode
  `Ink.secondary` (`#6C6C6C`) and `Ink.sidebarLabel` (`#6C6868`) darkened for
  WCAG AA, sidebar width 268 at
  Offload's 760×560 (Journal 200 at 918), compact sidebar rhythm (value rows
  20, fold headers 20, section gaps 8–12) to fit all four blocks in 560 pt,
  native title bar kept, 28 pt body controls (Journal's 36 pt search is
  toolbar-only), pips/checkbox/focus ring (Offload parts not in Journal),
  monospaced build stamp, status dot colors, Offload strings and 5-step flow
  unchanged.
- **Not copied:** Journal logo/butterfly icon, purple Insights gradient,
  Places map, 3-column writing layout, search field, toolbar, Liquid Glass.

## Evidence commands
```sh
M="swift design/tools/measure.swift"
D=design/reference/journal-dark.png; L=design/reference/journal-light.png
$M info $D                                       # 918×750 pt at scale 2
$M hline $D 700 --tolerance 4                    # sidebar x 8..207.5
$M hline $L 700 --tolerance 4
$M vline $D 100 0 750 --tolerance 6              # sidebar blocks y 52..140, 156..244, row 291..322.5
$M hline $D 180 --tolerance 6                    # cards x 228..897.5
$M vline $D 500 0 750 --tolerance 4              # cards y 124.5..229.5, 249.5..354.5
$M rows $D 230 900 40 360 --tolerance 30         # text bands 58..77.5, 102..118.5, 144..158.5, 167..181.5, 210..220
$M cols $D 58 78 200 900 --tolerance 30          # title ink 232..322.5 (90.5 pt)
$M ink $D 230 55 300 25                          # #DCDCE0
$M palette $D 260 135 500 50                     # card #201C24
$M vline $D 500 185 215 --tolerance 3            # divider 199.5 #3C3943
```
