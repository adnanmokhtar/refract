# LMS: anti-patterns

## Quizzes

- Right answers sent along, "hidden". The clock runs in the browser.
- Attempts counted when handed in, so closing the page gives another.
- Questions edited, old attempts now show other questions; shuffled anew on each load.
- 3.14 wrong because 3.1416 is stored; "Newton " wrong for the space; comma or point.
- Explanations shown while others still sit the exam.

## Progress

- Browser says "watched 7,200 seconds", certificate comes.
- A new lesson turns finished people into unfinished.
- Heartbeats of 10,000 people, each a write to the same row.
- Percent counts optional parts, so nobody reaches 100.

## Handing in and grades

- "Handed in" shown before the file arrived.
- 23:59 of the server.
- Average with missing work as zero, or left out: undecided and not shown.
- The mark in the mail, the API or the export before release.
- Learner's name visible in anonymous marking: in the file name.
- Comments of the teacher wiped by the nightly sync.

## Access

- File links that work for ever.
- Unpublished course vanishes for those who paid.
- **List sync got an empty file and removed everyone.**
- One account, forty people.

## Certificates

- Numbers in a row: change one, see the next person's.
- Issued for "all seen" when the text says "passed".
- Name typed by the learner, freely.
- Two valid ones for one course and period.

## Classes

- Teacher copies a course: old dates, old remarks, old learners along.
- Release by calendar for people who join later.
- Learner moves class, grades stay behind.
- Discussion of last year shown to this year.

## Other tools

- Package tells "completed" and "failed" at once: choose which wins.
- Grade returned for the wrong attempt.
- Uploads opened by the teacher without a virus check.
