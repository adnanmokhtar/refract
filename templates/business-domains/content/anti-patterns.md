# Content: anti-patterns

## Publishing

- One row for draft and live: a half-finished edit goes public.
- Restoring an old version changes the draft; the live page stays wrong, and nobody notices.
- Scheduled, then edited to "not ready", and it still comes out.
- Status "published" with a future date: some lists check one, some the other.
- Home page, feed, search and app each cache for their own time. The retracted text lives on in one.

## Leaks

- A preview address that can be guessed, never ends, or is found by search engines.
- Images of an embargoed story at open addresses; draft titles in search suggestions.
- Paid text hidden by style only.
- Location inside a source's photo.
- Reviewer remarks sent along to the front end.

## Addresses

- The slug follows every title change; `-2` added quietly.
- A new article takes an old one's slug.
- Section in the address, and sections change.
- The canonical address points to the test site.

## Text and assets

- Rich text stored as HTML of one old front end; images pasted in as data.
- File name used as description.
- A replaced picture changes ten old articles.
- Unused files deleted although old mails point to them.

## Mail

- The job restarts and begins from the top.
- A list imported over those who left. Test sent to everybody.
- "Unsubscribe" asks for a password, or happens when a security scanner opens the link.
- Links in the mail go to an article not yet public.

## Comments

- Links of spammers followed by search engines.
- Deleting one removes the answers below.
- Thread notices used to harass someone. Moderators named to the public.

## Rights and trust

- Takedown address nobody reads. Hard delete during a legal case.
- "Updated" shown after a comma was fixed; not shown after a fact was.
- Paid content that loses its label in feeds, search and cards.
