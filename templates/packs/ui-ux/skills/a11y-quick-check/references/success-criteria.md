# The 55 success criteria and who checks each

WCAG 2.2 level A (31) and AA (24). 4.1.1 is obsolete. `@ux-reviewer` prints one line per criterion on a full review. `cs` is `a11y-code-scan`, `as` is `a11y-scan` (both frontend pack), `us` is `ui-state-scan`. The Default column is where the answer normally comes from; print what this run reached, never the default. Without the frontend pack, `a11y-quick-check` §1 to §9 answers the `cs` rows by reading; an `as` row with no render is `blocked`.

| SC | Level | Default | Source |
|---|---|---|---|
| 1.1.1 Non-text Content | A | tool | as §1 (`image-alt`, `svg-img-alt`, `role-img-alt`); cs §2; alt quality manual |
| 1.2.1 Audio-only and Video-only | A | manual | cs §12 inventory; N/A with no media |
| 1.2.2 Captions (Prerecorded) | A | read | cs §12 (`<track>`); axe `video-caption` is needs-review |
| 1.2.3 Audio Description or Media Alternative | A | manual | — |
| 1.2.4 Captions (Live) | AA | manual | N/A with no live media |
| 1.2.5 Audio Description (Prerecorded) | AA | manual | — |
| 1.3.1 Info and Relationships | A | tool | as §1; cs §2, §6, §8; table caption and `aria-sort` read here |
| 1.3.2 Meaningful Sequence | A | read | cs §8 (visual reorder); as §4 stop order |
| 1.3.3 Sensory Characteristics | A | manual | instructions that rely on shape, position or sound |
| 1.3.4 Orientation | AA | tool | as §6 (experimental `css-orientation-lock` + viewport flip); as grep 6 |
| 1.3.5 Identify Input Purpose | AA | read | cs §11; axe `autocomplete-valid` checks values only |
| 1.4.1 Use of Color | A | read | cs §7; axe `link-in-text-block`; greyscale review manual |
| 1.4.2 Audio Control | A | read | cs §12; axe `no-autoplay-audio` is needs-review |
| 1.4.3 Contrast (Minimum) | AA | tool | as §3, light and dark; `incomplete` reasons manual |
| 1.4.4 Resize Text | AA | tool | as §6 (axe `meta-viewport`); as grep 6 is a static fact |
| 1.4.5 Images of Text | AA | manual | — |
| 1.4.10 Reflow | AA | tool | as §6 (320×256) |
| 1.4.11 Non-text Contrast | AA | tool | as §3 (`contrastOf`, focus ring); no axe rule |
| 1.4.12 Text Spacing | AA | tool | as §6 (spacing injection) |
| 1.4.13 Content on Hover or Focus | AA | read | cs §13; keyboard path V99 when a test exists |
| 2.1.1 Keyboard | A | tool | as §4 reachability, §2; cs §1, §9 |
| 2.1.2 No Keyboard Trap | A | tool | as §4, §2 |
| 2.1.4 Character Key Shortcuts | A | read | `a11y-quick-check` script §10 |
| 2.2.1 Timing Adjustable | A | read | cs §14; clock fast-forward V100 when a test exists |
| 2.2.2 Pause, Stop, Hide | A | read | `motion-audit` (this pack); cs §12 |
| 2.3.1 Three Flashes or Below Threshold | A | manual | — |
| 2.4.1 Bypass Blocks | A | tool | as §1 (`bypass` needs-review, `region`, landmarks); the first Tab stop |
| 2.4.2 Page Titled | A | tool | as §1 (`document-title`); cs §5 route titles |
| 2.4.3 Focus Order | A | tool | as §4, §2 (focus in and back); cs §4, §8 |
| 2.4.4 Link Purpose (In Context) | A | tool | as §1 (`link-name`); wording manual |
| 2.4.5 Multiple Ways | AA | read | `@ux-reviewer`: navigation plus search or a sitemap |
| 2.4.6 Headings and Labels | AA | manual | wording; axe `empty-heading` is best-practice |
| 2.4.7 Focus Visible | AA | tool | as §4 delta, normal and forced colours; cs §3 |
| 2.4.11 Focus Not Obscured (Minimum) | AA | tool | as §4 `covered`; exceptions read here |
| 2.5.1 Pointer Gestures | A | read | `@ux-reviewer` |
| 2.5.2 Pointer Cancellation | A | read | `@ux-reviewer` |
| 2.5.3 Label in Name | A | tool | as §1 experimental pass (`label-content-name-mismatch`); cs §2 |
| 2.5.4 Motion Actuation | A | read | `@ux-reviewer`; N/A with no motion API |
| 2.5.7 Dragging Movements | AA | read | cs §10; a click-only path |
| 2.5.8 Target Size (Minimum) | AA | tool | as §5 (axe `target-size`, needs `wcag22aa`) |
| 3.1.1 Language of Page | A | tool | as §1 (`html-has-lang`, `html-lang-valid`); as grep 6 |
| 3.1.2 Language of Parts | AA | manual | axe `valid-lang` checks marked parts only |
| 3.2.1 On Focus | A | read | cs §14 |
| 3.2.2 On Input | A | read | cs §14; ArrowDown in a select changes no URL |
| 3.2.3 Consistent Navigation | AA | read | `@ux-reviewer`: shared shells across routes |
| 3.2.4 Consistent Identification | AA | manual | one function, one name across pages |
| 3.2.6 Consistent Help | A | read | `@ux-reviewer` |
| 3.3.1 Error Identification | A | read | cs §6; us §14; `toHaveAccessibleErrorMessage` V93 |
| 3.3.2 Labels or Instructions | A | tool | as §1 (`label`); cs §2 |
| 3.3.3 Error Suggestion | AA | manual | error copy |
| 3.3.4 Error Prevention (Legal, Financial, Data) | AA | read | us §13 (confirm or undo); the review step on legal and financial flows |
| 3.3.7 Redundant Entry | A | manual | `@ux-reviewer` walks the flow |
| 3.3.8 Accessible Authentication (Minimum) | AA | read | cs §11; paste probe V97 |
| 4.1.2 Name, Role, Value | A | tool | as §1, §2; cs §1, §2, §8, §9 |
| 4.1.3 Status Messages | AA | read | cs §6; live-region presence V93; spoken output manual |

**Native screens** map the same SCs to `mobile-a11y-scan` (mobile pack, when installed): §1 labels (1.1.1, 4.1.2), §2 roles (4.1.2), §3 targets (2.5.8 and the 44 pt / 48 dp platform minimum in `THR-A11Y`, reported as the platform rule), §4 font scaling (1.4.4), §5 reading order (1.3.2), §6 custom actions (2.5.1), §7 announcements (4.1.3), §8 contrast (1.4.3). Without it those rows are `blocked (mobile-a11y-scan not installed)`.
