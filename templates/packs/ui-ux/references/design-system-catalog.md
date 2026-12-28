# Open design systems a project can adopt

For a person choosing a system to **adopt**: nothing is passed off as original, and its tokens, components, accessibility work and documentation come with it. **Never** use it to fill the three directions of `/art-direct`: a look picked from a menu and called new is a borrowed skin.

## Before adopting

- **Read the licence at the source, today.** Components, icons, documentation and fonts often differ; a free library with a closed typeface is common.
- **Check the platform.** Most are for the web. A Flutter or React Native project takes the language (scale, spacing, colour roles), not the code.
- **It is a commitment.** Its upgrades and opinions become yours.

## The catalog

| System | What it is | Reads as | Adopt when |
|---|---|---|---|
| **Material Design 3** | full specification and libraries, many platforms | Google, systematic, dynamic colour | you want the best documented one and the Android look is fine |
| **shadcn/ui** | components copied in, over Radix or Base UI, and Tailwind | restrained, neutral, current | you want to **own** the code: the least lock-in |
| **Radix Themes** | React components and tokens | quiet, accessible | accessible parts matter more than a distinct look |
| **IBM Carbon** | full system, several platforms | enterprise, dense | internal tools heavy with data |
| **Microsoft Fluent** | full system, several platforms | Microsoft, soft, familiar | the product sits beside Microsoft screens |
| **GitHub Primer** | system, React and CSS | developer tool | you build a developer tool |
| **Ant Design** | very large React set | dense, many forms | back office with many tables and forms |
| **Chakra UI** | library with a theme layer | friendly, rounded | speed matters more than identity |

Each is recognisable until you restyle it a lot. To be unmistakably yours, use `/art-direct --reimagine`.

## Show them, do not list them

Nobody can choose from adjectives. Shortlist 3 or 4 with the person, then have [`design-canvas`](../skills/design-canvas/SKILL.md) (`$SOURCE=independent`, `$FIDELITY=hifi`) draw **the same screen of theirs**, same copy and data, one artboard per system. The samples are **characterisations, not reproductions**:

1. Draw from the system's **published values**, read at that moment, never from memory. Cannot read them: draw fewer and say which you dropped.
2. Label each artboard: *"characterization of <system> for comparison — not a reproduction"*.
3. Nothing is built from a sample; `/clone-design` reproduces the chosen one and measures it.

The screen must show a **dense** region (a table or form row), an **input** at rest and in error, a **status** colour, and the app's **longest real string** in its real language.

## After the choice

`/clone-design <reference>`, then `--adopt=tokens`; `design-system-architect` puts the values into this project's token layers; `/redesign <surface> --from-canvas` rebuilds the screens.

**Right-to-left projects:** all of these start left-to-right. Budget for logical properties, mirrored icons, a typeface that carries Arabic, and a type scale checked again with it: the most underestimated cost here. See [`rtl.md`](../ai-patterns/rtl.md).
