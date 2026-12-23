# Open design systems a project can adopt

Used by `/design-first` ("show me options" for an independent look) and by `/clone-design` when the reference is a system, not a site.

## The boundary

[`direction-vocabulary.md`](../ai-patterns/direction-vocabulary.md) refuses to be a style menu, because a look picked from a menu and called new is a borrowed skin. **Adopting** a documented system is different: nothing is passed off as original, and its tokens, components, accessibility work and documentation come with it. Use this file when the person chooses what to adopt, **never** to fill the three directions of `/art-direct`.

## Before adopting

- **Read the licence at the source, today.** Components, icons, documentation and fonts often differ; a free library with a closed typeface is common.
- **Check the platform.** Most are for the web. A Flutter or React Native project takes the language (scale, spacing, colour roles), not the code.
- **It is a commitment.** Its upgrades and opinions become yours. Usually still cheaper than keeping an invented one.

## The catalog

| System | What it is | Reads as | Adopt when |
|---|---|---|---|
| **Material Design 3** | full specification and libraries, many platforms | Google, systematic, dynamic colour | you want the best documented one and the Android look is fine |
| **shadcn/ui** | components copied in, over Radix and Tailwind | restrained, neutral, current | you want to **own** the code: the least lock-in |
| **Radix Themes** | React components and tokens | quiet, accessible | accessible parts matter more than a distinct look |
| **IBM Carbon** | full system, several platforms | enterprise, dense | internal tools heavy with data |
| **Microsoft Fluent** | full system, several platforms | Microsoft, soft, familiar | the product sits beside Microsoft screens |
| **GitHub Primer** | system, React and CSS | developer tool | you build a developer tool |
| **Ant Design** | very large React set | dense, many forms | back office with many tables and forms |
| **Chakra UI** | library with a theme layer | friendly, rounded | speed matters more than identity |

Each is recognisable until you restyle it a lot. To be unmistakably yours, use `/art-direct --reimagine`.

## Show them, do not list them

Nobody can choose from adjectives. Shortlist 3 or 4 with the person, then have [`design-canvas`](../skills/design-canvas/SKILL.md) (`$SOURCE=independent`, `$FIDELITY=hifi`) draw **the same screen of theirs**, same copy and data, one artboard per system.

The samples are **characterisations, not reproductions**:

1. Draw from the system's **published values**, read at that moment, never from memory. Cannot read them: draw fewer and say which you dropped.
2. Label each artboard: *"characterization of <system> for comparison — not a reproduction"*.
3. Nothing is built from a sample; `/clone-design` reproduces the chosen one and measures it.

The screen must show a **dense** region (a table or form row), an **input** at rest and in error, a **status** colour, and the app's **longest real string** in its real language.

## After the choice

- `/clone-design <reference>`, then `--adopt=tokens`.
- `design-system-architect` puts the values into this project's token layers (about 30 to 50 semantic tokens).
- `/redesign <surface> --from-canvas` rebuilds the screens.

## Arabic and other right-to-left projects

All of these start left-to-right. Budget for logical properties, mirrored icons, a typeface that carries Arabic, and a type scale checked again with Arabic's larger shapes and longer strings: the most underestimated cost here. See [`rtl.md`](../ai-patterns/rtl.md).
