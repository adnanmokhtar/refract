# LMS: anti-patterns

What an ordinary code review does not see.

## Quizzes

- Right answers sent along, "hidden".
- The clock runs in the browser.
- Attempts counted when handed in, so closing the page gives another.
- Questions edited, old attempts now show other questions.
- Shuffled anew on each load.
- 3.14 wrong because 3.1416 is stored; "Newton " wrong for the space; comma or point.
- Whole quiz saved at the end only.
- Time ends and nothing is handed in.
- Explanations shown while others still sit the exam.

## Progress

- Browser says "watched 7,200 seconds", certificate comes.
- One yes or no per lesson.
- A new lesson turns finished people into unfinished.
- Heartbeats of 10,000 people, each a write to the same row.
- Percent counts optional parts, so nobody reaches 100.
- A typo corrected, progress reset.

## Handing in and grades

- New version overwrites the old one and its remarks.
- "Handed in" shown before the file arrived.
- 23:59 of the server.
- Upload starts in time, ends late: which counts? Decide.
- Average with missing work as zero, or left out: decide and show.
- Rounded at each step.
- Notice "you have been marked" before release; the mark in the mail.
- Appeal changes the grade, nobody sees from what.
- Learner's name visible in anonymous marking: in the file name.
- Comments of the teacher wiped by the nightly sync.

## Access

- Lesson address works without enrolment.
- File links that work for ever.
- Refunded, still inside; subscription ended in the middle of an exam.
- Preview flag taken away, copy still in cache.
- Unpublished course vanishes for those who paid.
- List sync got an empty file and removed everyone.
- One account, forty people.

## Certificates

- Numbers in a row: change one, see the next person's.
- Check page says valid from a stored copy.
- Issued for "all seen" when the text says "passed".
- Name typed by the learner, freely.
- Two valid ones for one course and period.

## Classes

- Teacher copies a course: old dates, old remarks, old learners along.
- Release by calendar for people who join later.
- Learner moves class, grades stay behind.
- Discussion of last year shown to this year.

## Other tools

- Sign-in from another tool not checked for signature, age and single use.
- Package tells "completed" and "failed" at once: choose which wins.
- Grade returned twice, or for the wrong attempt.
- Uploads opened by the teacher without a virus check.
