# Content: anti-patterns

What an ordinary code review does not see.

## Publishing

- One row for draft and live: a half-finished edit goes public.
- "Approved" stays although the text changed after.
- Restoring an old version changes the draft; the live page stays wrong, and nobody notices.
- Scheduled, then edited to "not ready", and it still comes out.
- Two editors save; one paragraph is gone.
- Home page, feed, search and app each cache for their own time. The retracted text lives on in one.
- Status "published" with a future date: some lists check one, some the other.

## Leaks

- Feed, site map or API with scheduled items.
- A preview address that can be guessed or never ends.
- Images of an embargoed story at open addresses.
- Paid text hidden by style only.
- Draft titles in the search suggestions.
- Location inside a source's photo.
- Reviewer remarks sent along to the front end.

## Addresses

- The slug follows every title change.
- Redirect to a redirect to a missing page.
- A new article takes an old one's slug.
- `-2` added quietly.
- Section in the address, and sections change.
- The canonical address points to the test site.

## Text

- Pasted HTML, or a reader's comment, published raw.
- Rich text stored as HTML of one old front end.
- Images pasted into the text as data.
- File name used as description.
- Embeds from others that disappear, leaving a gap.

## Mail

- The job restarts and begins from the top.
- A list imported over those who left.
- Test sent to everybody.
- "Unsubscribe" asks for a password.
- Security scanners press the link: ask for one press on the page, and support the mail header way.
- Success counted by opens.
- Links in the mail go to an article not yet public.

## Comments

- Links of spammers followed by search engines.
- Deleting one removes the answers below.
- A banned person returns with a new address in a minute.
- Thread notices used to harass someone.
- Moderators named to the public.

## Assets

- Replaced picture changes ten old articles.
- Licence date stored, never checked.
- Full-size photo on a phone.
- Unused files deleted although old mails point to them.

## Rights and trust

- Takedown address nobody reads.
- Content removed, author not told.
- Hard delete during a legal case.
- "Updated" shown after a comma was fixed; not shown after a fact was.
- Paid content that loses its label in feeds, search and cards.
- Former staff still able to publish.
