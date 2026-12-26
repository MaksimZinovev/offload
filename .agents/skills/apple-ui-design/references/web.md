# Responsive web protocols

Use semantic landmarks, a single descriptive page heading, real links for destinations and buttons for actions. Preserve zoom, browser history and visible focus. Use the browser's system font stack, rem text, fluid spacing, bounded reading widths and content driven wrapping. Prefer natural document order. Do not simulate OS chrome.

## Mobile web

Start in one column. Place the main action within easy reach. Use viewport metadata with device width and initial scale. Respect safe areas when extending under screen edges. Use min height and dynamic viewport units with fallback for immersive sections. Let content grow past one screen. Open the software keyboard on the last field, verify it can scroll above the keyboard, then dismiss and rotate. Test a collapsed menu with expanded state, Escape, focus return and ordinary links. Aim for generous 44 CSS pixel touch areas as a project preference.

## Desktop responsive

Build a bounded grid that changes when content stops fitting. Keep reading columns comfortable, align headings to the grid and cap hero type. Reflow secondary panels below the primary task. Provide visible hover, active and focus states. Use Tab, Shift Tab, Enter and Escape. Confirm sticky headers leave focused content visible. Test fine and coarse pointers without relying on hover.

## Test matrix

Suggested CSS widths 320, 390, 768, 1024, 1440 and 1920 plus just either side of each layout transition. Test short landscape, Safari and another engine when available. At 200% text zoom check functionality. At 400% zoom on a 1280 CSS pixel window verify reflow at 320 CSS pixels except intrinsically two dimensional content. Check no unwanted horizontal scroll or occluded targets.

Apply [WCAG 2.2 AA](https://www.w3.org/TR/WCAG22/) including 4.5 to 1 normal text, 3 to 1 large text, 3 to 1 required nontext graphics and control boundaries, and 24 × 24 CSS pixel target size or applicable exceptions including spacing. Measure actual composited colors. Check pause for moving content, keyboard access, focus visibility and alternatives for dragging. These samples alone cannot establish conformance.
