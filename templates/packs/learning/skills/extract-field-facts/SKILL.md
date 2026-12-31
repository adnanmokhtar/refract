---
name: extract-field-facts
description: "Writes one page of this project's own facts per field (money, data, access, screens and so on) from its past fixes, rules and code, and gives it to that field's readers. For setup, for a reader who misses this project's faults, and after a fault nobody foresaw."
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# extract-field-facts

A strong model already knows its craft. What it misses in a project is what the code does not say where it looks: a column that holds something else than its name, a second place with the same list, a rule only the business knows. This writes those down, one page per field: `.claude/skills/<field>-facts/SKILL.md`.

Tried on real faults: a reader of 260 words with such a page found as many as one with 9,000 general words, and more than the model alone. Longer pages found no more.

## Which fields

One page for each field this project has **and** has a reader for: money (orders, claims, wages, fees, whatever is counted here), data, access, screens, outside services. Reports, imports and running it belong to the field whose figures or rows they touch. Fewer than about eight facts: no page, put them in the nearest one. Never write a page to fill a slot. No page on how the team thinks in general: tried twice, it foresaw no more than the model alone. What the model cannot know is what they once decided: that goes in the business's rules, each beside its file.

## Where facts come from, in this order

**First set the newest third of the fixes aside, unread:** they are how you find out whether the page is any good. (Every second one will not do: a fault and its twin often land a day apart.)

1. **Past fixes.** `git log --no-merges -i -E --grep='fix|bug|hotfix|revert|regression'`, two years or 300, whichever is fewer. Start with the files fixed most often; skip diffs over 15 KB, reformatting and one-off commands, which are most of what carries the word "fix". Read the diff and the code around it, not the title, and ask one question: **what did the author not know?** "They forgot a null check" is craft: drop it. "The total was already net of the discount" is a fact: keep it. Many small fixes in one file, or one fix made again in a second place, say most.
2. **Written rules:** decision records, `ai/`, `docs/`, long comments that begin with "because" or "never".
3. **The code as it is now:** a stored value whose unit, sign, or meaning when empty is not in its name; one rule kept in two places; a list kept by hand; every door that does the same act.
4. **The person**, last, in one round: only what 1 to 3 left open. Nobody to ask: say what the code does, never that it is meant, and list the question.

## What earns a line

- Someone who reads the change and the files it touches would still not see it.
- It is true **today**: open the code and check. Every name you write exists; a fact whose code has gone is dropped.
- It is said as a fact, not as a story: no date, commit, ticket, customer, person, key, address or host. `The due and the margin make up the price`, not `we once fixed the margin`.
- It says what is so, and the name to search for. Not what to do about it, unless the wrong way looks right.
- An intended rule that looks like a fault is worth a line: it stops a false finding.

A fault that is live today goes in your report, not on the page: a page that describes it makes it look intended.

Nothing invented: a fact you could not check is asked or left out, never written as a guess.

## The page

400 to 900 words. Headings by what the reader is about to touch ("Reading a big table", "Who bears a discount"), most costly first; a small table where a rule turns on two things. Frontmatter: `name: <field>-facts`; the description says "Use when writing, changing or reviewing …" with this project's own words for that field. Nothing the model knows, nothing another loaded page says.

Then hand it to its readers: add the name to `skills:` in the frontmatter of each agent of that field that is installed, so it is in front of them from the start. The usual ones: money → `domain-model-auditor`, `workflow-integrity`, `business-auditor`; data → `schema-reviewer`, `schema-architect`, `query-optimizer`; access → `security-auditor`, `auth-reviewer`, `tenant-isolation-reviewer`, `api-security-reviewer`; screens → `ui-reviewer`, `ux-reviewer`; outside services → `resilience-reviewer`, `api-reviewer`. No such agent installed: say so; the page is still found by its description, which is also how the code writer finds it.

## Is it any good

Open the third you set aside. Count only the fixes whose author lacked a fact, and give the rest as a separate number (craft). For how many would the page have told them? Then take their facts in too.

## Later

- **A fault nobody foresaw** (`/fix-bug`, `/learn-from-task`): the same question; if the answer is a fact, it goes in that turn. Over 900 words, the line that has helped least goes out.
- **A refresh** checks that every name on the page still exists, and never rewrites what a person wrote.

## Report

Per field: words, facts, how many came from fixes, rules, code and people, "would have told k of n set aside, c were craft", which agents hold it. A field with no page: why. Then the questions, and the faults you saw live.
