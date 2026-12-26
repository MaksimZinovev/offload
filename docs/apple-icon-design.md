Here’s a focused list of the most useful **open-source tools**, **agent skills**, and related resources for designing simple, clean, beautiful **macOS app icons** (especially the modern layered / Liquid Glass style).

### Best Open-Source Tools for Creating macOS Icons

| Tool                 | Type                                            | Why it’s useful                                                                                                                                                                                | Link                                                                                         |
| -------------------- | ----------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- |
| **fresnel**          | Browser + desktop (macOS/Win/Linux) + CLI + MCP | Open-source Liquid Glass icon composer. Creates proper layered `.icon` bundles for macOS (and iOS/watchOS). Exports `.icns`, PNG sets, etc. Closest open alternative to Apple’s Icon Composer. | [github.com/kajisho5/fresnel](https://github.com/kajisho5/fresnel)                           |
| **IconComposerLite** | Native macOS app                                | Lightweight open-source editor for Apple’s `.icon` format. Supports backgrounds, SF Symbols, text, images, real-time preview, and export ready for Xcode.                                      | [github.com/StewartLynch/IconComposerLite](https://github.com/StewartLynch/IconComposerLite) |
| **macicon**          | CLI (Rust)                                      | Generates proper continuous-curvature squircle `.icns` following Apple HIG geometry. Themes, lettermarks, SF Symbols, auto-fetch from Simple Icons, etc.                                       | [github.com/DarkRader/macicon](https://github.com/DarkRader/macicon)                         |
| **Iconology**        | Native macOS app                                | Import any image → edit (scale, padding, squircle, shadow) → export Xcode `.appiconset`, `.icns`, etc. Great for polishing a single source image.                                              | [github.com/liamrosenfeld/Iconology](https://github.com/liamrosenfeld/Iconology)             |
| **appicongen**       | CLI                                             | Quick generation of full icon sets (including macOS Big Sur+ style) from one PNG.                                                                                                              | [github.com/fwcd/appicongen](https://github.com/fwcd/appicongen)                             |

**Honorable mentions**

- Browser-based specialized editor: [macosicons.com/editor](https://macosicons.com/editor) (free, vector tools + Liquid Glass effects + export to `.icns` / Icon Composer format — not fully open-source but extremely practical).
- Classic converter: various Icns Creator-style tools that add proper padding, continuous corners, and subtle shadows when turning a flat PNG into a full `.icns` set.

### Agent Skills (for Claude Code / Codex / Cursor etc.)

These teach agents how to design or generate HIG-compliant icons:

- **Dedicated icon skills**
  - Apple Icon Composer style skills (search for “Apple Icon Composer” or “app-icon” skills) — they guide the agent to produce proper layered SVG + `icon.json` for Liquid Glass icons.
  - Example style: skills that output flat vector layers only (no baked-in shadows/glass) so Apple’s system can render the glass correctly.
- **Broader HIG skills that cover app icons well**
  - [justinwetch/HIGAgentSkills](https://github.com/justinwetch/HIGAgentSkills) — comprehensive Apple HIG references including icons (macOS included).
  - [daft2/apple-hig-skill](https://github.com/daft2/apple-hig-skill) — distilled HIG with app-icon guidance.
  - [al1h3n/apple-skills](https://github.com/al1h3n/apple-skills) — has a specific `icon-composer` skill.
  - macOS-focused skills (e.g. `macos-app-design` style skills) often include icon guidance.

You can install most of these with the usual `npx skills add …` pattern or by dropping the `SKILL.md` folder into your agent’s skills directory.

### Official & Reference Resources (highly recommended)

- **Apple HIG – App Icons**  
[https://developer.apple.com/design/human-interface-guidelines/app-icons](https://developer.apple.com/design/human-interface-guidelines/app-icons)  

Current rules for layered icons, appearances (Default / Dark / Clear / Tinted), shape, etc.
- **Apple Design Resources**  
[https://developer.apple.com/design/resources/](https://developer.apple.com/design/resources/)  

Official production templates and Icon Composer download.
- **SF Symbols** (best free source for clean glyphs)  

Use SF Symbols app or the system library — they scale perfectly and look native.

### Quick Tips for “Simple + Clean + Beautiful”

1. Start with a strong, simple symbol (SF Symbol or custom monoline vector).
2. Work on a **1024×1024 square canvas** with proper content margins (roughly center 76–80% of the area).
3. Prefer **layered** design (background + 1–3 foreground layers) instead of a single flat image — this is what modern macOS expects.
4. **Do not** bake in rounded corners or drop shadows — the system applies the continuous-curvature mask and lighting.
5. Test at small sizes (16–32 px) early — that’s where most icons fail.
6. Provide variants for light/dark if you want the best result.
