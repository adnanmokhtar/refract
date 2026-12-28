# Upload lens: domain `file-upload`

Read by `@security-auditor` on top of its own review. Say what someone can put or read. Read bucket settings too: not in the repo means `Unconfirmed`, not safe. With the security pack, take paths, archives and downloads from `file-access-scan`. **!** blocks the merge.

- **!** May this person attach to **this record**? Are key and limit set by the server?
- **!** Does storage enforce the size? Small files: limited while streaming, not once in memory?
- **!** Can anyone read the file before the check ends? Can the user replace it after?
- **!** Is the type read from the bytes, against a list for this purpose?
- **!** Private bucket? Tenant and right checked on each link, which ends soon?
- **!** Which domain, `Content-Type`, `nosniff`, download or inline, for HTML and SVG?
- What do "scan failed" and "too large to scan" become?
- Does "finish" check whose upload it is? What does a second event do?
- Images, PDF, archives, video: opened in a job, with limits on pixels, pages, unpacked size and time? Can the file make the tool read a path or address?
- Is place and device data gone from what others see?
- How many requests per user, how many bytes per tenant?
- What removes unfinished uploads, files with no record, and copies when the record goes?
- Which origins may upload?
