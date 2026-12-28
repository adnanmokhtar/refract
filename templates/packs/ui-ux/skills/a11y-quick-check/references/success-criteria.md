# The 55 success criteria and who checks each

WCAG 2.2 level A (31) and AA (24); 4.1.1 is obsolete. `@ux-reviewer` prints one line per criterion on a full review. `cs` is `a11y-code-scan`, `as` is `a11y-scan` (both frontend pack), `us` is `ui-state-scan`. The group is where the answer normally comes from; print what **this run** reached, never the group. Without the frontend pack, `a11y-quick-check` §1 to §9 answers the `cs` rows by reading; an `as` row with no render is `blocked`.

## Tool

| SC | Source |
|---|---|
| 1.1.1 | as §1 (`image-alt`, `svg-img-alt`, `role-img-alt`); cs §2; alt quality by a person |
| 1.3.1 | as §1; cs §2, §6, §8; read the table caption and `aria-sort` |
| 1.3.4 | as §6 (experimental `css-orientation-lock`, viewport flip); as grep 6 |
| 1.4.3 | as §3, light and dark; `incomplete` reasons by a person |
| 1.4.4 | as §6 (axe `meta-viewport`); as grep 6 is a static fact |
| 1.4.10 | as §6 (320×256) |
| 1.4.11 | as §3 (`contrastOf`, focus ring); no axe rule |
| 1.4.12 | as §6 (spacing injected) |
| 2.1.1 | as §4 reachability, §2; cs §1, §9 |
| 2.1.2 | as §4, §2 |
| 2.4.1 | as §1 (`bypass` needs review, `region`, landmarks); the first Tab stop |
| 2.4.2 | as §1 (`document-title`); cs §5 route titles |
| 2.4.3 | as §4, §2 (focus in and back); cs §4, §8 |
| 2.4.4 | as §1 (`link-name`); wording by a person |
| 2.4.7 | as §4 delta, normal and forced colours; cs §3 |
| 2.4.11 | as §4 `covered`; read the exceptions |
| 2.5.3 | as §1 experimental pass (`label-content-name-mismatch`); cs §2 |
| 2.5.8 | as §5 (axe `target-size`, needs `wcag22aa`) |
| 3.1.1 | as §1 (`html-has-lang`, `html-lang-valid`); as grep 6 |
| 3.3.2 | as §1 (`label`); cs §2 |
| 4.1.2 | as §1, §2; cs §1, §2, §8, §9 |

## Read

| SC | Source |
|---|---|
| 1.2.2 | cs §12 (`<track>`); axe `video-caption` needs review |
| 1.3.2 | cs §8 (visual reorder); as §4 stop order |
| 1.3.5 | cs §11; axe `autocomplete-valid` checks values only |
| 1.4.1 | cs §7; axe `link-in-text-block`; greyscale by a person |
| 1.4.2 | cs §12; axe `no-autoplay-audio` needs review |
| 1.4.13 | cs §13; V99 when a test exists |
| 2.1.4 | `a11y-quick-check` script §10 |
| 2.2.1 | cs §14; V100 when a test exists |
| 2.2.2 | `motion-audit`; cs §12 |
| 2.4.5 | `@ux-reviewer`: navigation plus search or a sitemap |
| 2.5.1, 2.5.2, 3.2.6 | `@ux-reviewer` |
| 2.5.4 | `@ux-reviewer`; N/A with no motion API |
| 2.5.7 | cs §10; a click-only path |
| 3.2.1 | cs §14 |
| 3.2.2 | cs §14; ArrowDown in a select changes no URL |
| 3.2.3 | `@ux-reviewer`: shared shells across routes |
| 3.3.1 | cs §6; us §14; `toHaveAccessibleErrorMessage` V93 |
| 3.3.4 | us §13 (confirm or undo); the review step on legal and financial flows |
| 3.3.8 | cs §11; paste probe V97 |
| 4.1.3 | cs §6; live region present V93; what is spoken, by a person |

## Manual

1.2.1 (cs §12 lists the media) · 1.2.3 · 1.2.4 · 1.2.5 (these four N/A with no media) · 1.3.3 · 1.4.5 · 2.3.1 · 2.4.6 (axe `empty-heading` is best practice only) · 3.1.2 (axe `valid-lang` checks marked parts only) · 3.2.4 · 3.3.3 · 3.3.7 (`@ux-reviewer` walks the flow).

## Native screens

`mobile-a11y-scan` (mobile pack): §1 labels (1.1.1, 4.1.2), §2 roles (4.1.2), §3 targets (2.5.8, and the 44 pt / 48 dp platform minimum of `THR-A11Y`, reported as the platform rule), §4 font scaling (1.4.4), §5 reading order (1.3.2), §6 custom actions (2.5.1), §7 announcements (4.1.3), §8 contrast (1.4.3). Without it those rows are `blocked (mobile-a11y-scan not installed)`.
