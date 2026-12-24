---
name: feature-requirements
description: Use when asked, before any code, for a feature's requirements, acceptance criteria, risk or edge cases to test. Reads the code it lands on and writes criteria a test can decide. Not for building it (/add-feature).
kind: skill
pack: delivery
allowed-tools: Read, Grep, Glob, Bash
---

# feature-requirements: what must be true before anyone writes code

Give the risk, the criteria and the edge cases for one feature, from the code it will land on. Writes no code. In a run, `@product-analyst` follows § 2 to § 4 and writes them to `requirements.md`.

## 1. Read

The ask or the spec, whole. Then the code: the route, service and screen the feature joins, the record it changes with **every state it can be in**, how the app today resolves the tenant, checks a role, holds money, stops a repeat, writes an audit line and refuses with an error, and the shared components the screens use. A small project: read every source file. Search for the feature by what it does; one that exists is extended.

Read the project's rules for the area. What a rule or the code already settles is a criterion, not a question.

## 2. The risk, said first

Take the highest row that fits, and say what made it so:

| Tier | What puts it there | How much review |
|---|---|---|
| T0 trivial | text, a colour, a document | none: try it |
| T1 low | one place, a copy of what a sibling does, nothing written | one code review |
| T2 standard | a write, an endpoint, an outside call, a screen, a package, several modules | a plan, one code review, and a screen review when one changes |
| T3 high | **money moves; login, roles or who may see what; tenant separation; personal data; a change to a table with rows; pipelines; cryptography; a public API that breaks** | requirements and design approved by a person, tests locked before code, a second reader for the sensitive part, a way to switch it off and go back |

A small diff does not lower it. `python3 .claude/scripts/risk-tier.py --request="<the ask>" --json` gives the same reading when it can run; take the higher of the two.

## 3. The criteria

One sentence each, with an id, that a test can fail:

- `AC-001: WHEN <trigger> THE <system> SHALL <what can be seen>`
- `AC-002: IF <bad case> THEN THE <system> SHALL <refuse, with which answer, and what stays unchanged>`

Words like fast, properly, gracefully, all: put a number or a list in their place. Name the real states, fields, error codes and components from the code. Put **each question** to the feature. Every one that applies gives a criterion; one that does not is a line under *Out of scope* or *does not apply*:

| Ask | The criterion says |
|---|---|
| **Money?** | stored, sent and compared as whole minor units with its currency; a fraction, zero, a negative or more than allowed is refused; the exact sum in an example, one that rounds badly as a float |
| **The same request twice?** A double click, a retry after a timeout, two people at once | the work happens once, one record, and the second gets the first answer; the same key with other content is refused; a new write goes through the app's own way of stopping repeats |
| **Another tenant's record?** | refused with the app's own answer (which code), nothing about it shown, nothing changed |
| **A role that may not, or nobody signed in?** | refused on the server, and the control is hidden on the screen |
| **Each state the record can be in?** Go through the list, one by one | allowed only from these; from **each** other one refused with the reason and nothing changed: not yet done, already done, cancelled |
| **Wrong input?** Missing, too long, wrong type, unknown id, the limit and one past it | which answer, naming the field |
| **Something it calls fails** half way, times out or answers twice | what is saved, what is undone, what the person sees |
| **A screen or list?** | loading, error and **empty** states, through the app's shared component for it, not new markup; pages; labels and keyboard; every language |
| **What is done must be undone, or shown elsewhere?** | the way back, or a stated no; the totals, reports, exports and messages that show it |
| **Records from before the change?** | what they show and allow |
| **A trace?** | who did it, when, how much; no secret or personal data in a log |

Then **unchanged behaviour**: what the surface does today that must stay, each with `file:line`. Existing tests stay green.

A thing the ask, the rules and the code do not settle is a **question**, with today's behaviour, an example, options, and the one you recommend. Never bake a guess into a criterion. A claim about users or demand is cited, or called an assumption.

## 4. The tests

Per criterion, the case that would fail without it, at the lowest level that can prove it. Every refusal is its own test and also checks that **nothing changed**. The repeat is tested one after the other and at the same moment. Money is compared as exact minor units.

## Output

```
Risk: <T0 to T3, name>: <what made it so>. Review: <what it needs>
Problem: <who, when, what stops them, what it costs>
Criteria
  AC-001 …   (code it meets: <file:line>)
Unchanged: …
Edge cases to test: <case → what must happen>   (<AC ids>)
Out of scope: …
Questions: <question, options, my pick>
Success: <what should move> · Watch: <what must not get worse>
```

Before you answer, go down the table in § 3 once more: each row is a criterion, or named as not applying.
