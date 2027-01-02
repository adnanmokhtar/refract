---
purpose: What a finished screen is measured by, in thirteen areas, each with its number, how it is measured and where the number comes from.
---

# The screen standard

One sheet for drawing a screen and for judging it. An area is scored from 0 to 10 with its evidence: a number from
[`screen-numbers.mjs`](../skills/design-score/scripts/screen-numbers.mjs), a picture, or a walk through the working screen. Nothing measured: `NOT RUN`, never a guess.

**A screen is ready when no area is under 8 and the whole is 9 or more.** Below that, mend the lowest and measure again. Strong in one area never pays for weak in another: fast and plain, or pretty and slow, is not done.

**A bar is the floor, not the aim.** Reaching it scores 8. Once it holds, ask what the best version would show, and go for that: a list that fits nine rows and reads well beats one that stops at seven because seven was asked.

"Official" is a platform's or a standard's own number. "Ours" is a working number, moved only with evidence.

| # | Area | The bar | Measured by |
|---|---|---|---|
| 1 | **Look** | One thing leads, met first. At most 5 text sizes, 3 weights, 3 corner radii on a screen (ours). Like things line up and share one size. No hole, no box in a box | numbers, picture |
| 2 | **Brand** | The mark is on the app's first screen. Every colour is in the product's table. The accent marks the main act or the selected place, nothing else. Beside the product's other screens it is the same family | numbers, picture beside a picture |
| 3 | **Simple** | One main act, four acts at most under the thumb, the others behind one key that names them. Each fact once. What is not needed to decide is one press away. § Take away was done, and its list is shown | picture, the list |
| 4 | **Data on the screen** | A list used all day shows **7 whole rows or more** at 390×844, each with every fact the decision needs, and every other fact of the record reached without leaving the list; fixed bars take **30 % of the height at most** (ours). A row of two lines is about 72 high, of three about 88 (Material). The bar is for the usual view; a line that comes and goes (offline, saved) may cost one row. At 320 wide or 130 % text: 4 rows, 35 %; both together break nothing (`--hard` runs the four) | numbers |
| 5 | **The round** | Write the act repeated all day, press by press, and how a record moves to its next state. The common case: **one press a step**, no typing, no scrolling, no dialog. The next item comes by itself or by one press, **and that press already starts its work** (not "next", then "call"). Count the presses of twenty rounds and try to lower the number | walk |
| 6 | **Reach** | On a phone every act of the round is in the lower half, one act's place near the next. Targets 44 pt or 48 dp (official: Apple, Material), 24 px the least (WCAG 2.5.8) | numbers |
| 7 | **Mistakes** | A day, a reason, a person is never picked beforehand. What cancels, moves or sends takes a pick, then a named button. A press within 350 ms of a new step is ignored, and says so. Done by mistake: undone, beside the thing itself and until the next act, not in a line that leaves after seconds; the undo takes back that act alone, never a later one. What was just saved can still be moved on. A key that stays under the thumb never turns to another person or record without becoming another key. A choice lost by closing is told. The second press of an impatient thumb (up to 1 s) never starts the next step | walk |
| 8 | **Network** | All eight cases of § Network, each tried | walk |
| 9 | **Two people** | Changed by someone else, no longer yours, no longer allowed: each says what happened, keeps what was typed and offers the next step | walk |
| 10 | **Speed** | A press answers within 100 ms; the list shows its frame at once, never a blank. Built: cold start under 2 s (ours; 5 s is Google's limit for bad), no frame over 16 ms while scrolling | device; on a drawing `NOT RUN` |
| 11 | **Access** | Text 4.5:1, large text and controls 3:1 (WCAG). Body text 15 or more, a dense row's facts 14, nothing under 12 (Apple's least is 11). 130 % text and 320 wide break nothing. Nothing told by colour alone | numbers, picture |
| 12 | **Modern** | § Modern | picture beside two current apps of the same kind |
| 13 | **Original** | One idea that is this product's own, drawn from the work, that saves a press, a look or a doubt; not the answer any model gives first ([`an-idea-of-its-own.md`](../ai-patterns/an-idea-of-its-own.md)). Only correct: 6 at most. New but slower to use: 4 at most | the expected version beside it |

## Take away

A pass of its own, last, when every number holds: the page is right, and too much. Ideas and facts are added one by one, each for a good reason, and nobody is asked to remove. Blind judges took marks off for it in two contests running, from the version they chose.

1. Point at each thing on the screen and say, as the person at work, what they do with it. "What are these marks?" is an answer: it goes, however original. So does a chart whose reading takes longer than its number.
2. The same fact in two places: keep the one nearer the act. Two ways to one place: keep the one the thumb meets.
3. Words in a bar: more than four, and the rare ones go behind one key as full lines, each saying what it does.
4. Hide one thing at a time in the picture. Nothing missed in the next three rounds of work: it stays out.

Hand in the list of what was removed. Empty: the pass was not done.

## Network

Each tried with the connection really cut, not with a flag inside the page:

1. Opened with no network: the last data and its time.
2. Lost while reading: one quiet line; what is on the screen stays.
3. Lost at the press: which act was not sent, in words. Never shown as done; when it may have arrived, say that it is not known, not that it was not sent.
4. Sent, and the answer lost: pressing again does not do it twice.
5. Slow: the press shows at once that it was taken; after some seconds, a way out.
6. Back again: what was waiting goes by itself and says so. What must not go late (a payment, a cancel, a confirm) waits for a person.
7. The app closed or killed meanwhile: what was typed, what waits and **the step that was open** (a call with no result yet) are still there. Nothing waiting is ever dropped in silence; personal data of others is not left readable on the device.
8. Refused by the server: the reason, and what to do.

## Modern

Dated, whatever the colours: a card with a heavy shadow or a coloured stripe, a gradient, glossy or mixed icon sets, an icon alone for a rare act, a full-page spinner, a dialog for what a sheet does, a pie chart, hairline borders round everything, a form for what one press could do.

Current: one icon family of one weight, matched to the text beside it; large clear acts close to the thumb; a sheet over its context; the main act found at a glance by size and fill (Google measured key acts seen up to four times faster so); content to the edges, bars that step back; figures in tabular digits; motion that explains, and none on what is done every minute (Apple).

## The sheet

```
Screen: <name> · 390×844 · <light | dark>
| Area | Score | Evidence | To mend |
Total: <n>/10 · lowest: <area> <n> · NOT RUN: <areas>
```
A screen that replaces one is measured beside it, same data, same size.

Sources: Apple Human Interface Guidelines (accessibility, sheets, lists, motion, tab bars) · Material Design lists and Google's Material 3 Expressive research · WCAG 2.2 · Android vitals, launch time.
