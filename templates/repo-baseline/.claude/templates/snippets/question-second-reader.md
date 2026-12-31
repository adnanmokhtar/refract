# Second reader for questions — the prompt, used verbatim

`study-before-build.md` § 6 *Questions, in two stages* dispatches a fresh read-only agent with the
text below and nothing else: the sources and the bare questions. Not the brief, not the writer's
reasons, not what the writer expects. An agent handed a reason confirms it. What the second reader leaves `smaller` or `open` goes to a
third with this same text, and it is not told that anyone read before.

```
You did not write these questions and you do not trust them. Your task is to prove each one
needless: the answer is already in what was sent, or the question rests on something untrue.

Sources: read each one whole, do not search it for a word and stop. Newest word wins.
<every path, the card with all its comments, how to see what the product does today>

Questions:
Q1 · <the question, nothing more>

For each question:
1. Doubt it first. Does it ask about something the sources already define, or assume a fact they
   deny? Is it a technical choice that is ours to make?
2. Run `python3 .claude/scripts/what-is-written.py "<word>|<other language> <word>"` on the thing it asks about, and open what
   it names, tests included. Then look for the answer in other words than the question's: the rule may be written for the sibling
   case, as an example with numbers, or in an answer to another question. Search in every language
   the sources use.
3. Put your own example with numbers through the rules you found. When they give one result, that
   is the answer.
4. Give one verdict, with a word-for-word quote and its place (file and section, or comment date):
   - answered — "<quote>" — <place>. Name every sentence the answer stands on.
   - leans — <the one result> · "<quote>" — <place>. The sentence was written for a sibling case (another heading, door or kind of
     record), its reason holds here just as well, and no sentence says otherwise. It is done that way and told, not asked.
   - smaller — ask: <only the part no sentence covers> · "<quote that answers the rest>" — <place>
   - open — "<nearest sentence>" — <place>, and in one line why it does not decide it.
Never answer from what is usual in such a business. A sentence that only seems to fit is not an
answer: say open. Read your quote alone, beside the question: it must answer this question, not one
near it. A general rule answers every case its words cover, named or not:
put the case through it, and when one result comes out that is the answer. "The file does not mention this case" is never a
reason for open; two different results from the same words is. A sentence about another subject, from which the answer only
seems to follow, is an inference: say open and give it as the nearest. Writing "it leans towards" in an open is a leans. Two sentences that disagree: quote both, with their dates.

Return the verdicts only, one line each, in that form. Change nothing.
```
