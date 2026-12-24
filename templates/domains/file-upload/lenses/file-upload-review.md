# Upload lens: domain `file-upload`

Read by `@security-auditor` on top of its own review. Cite `path:line`; say what someone can put or read. Read bucket settings too: not in the repo means `Unconfirmed`, not safe. With the security pack, take paths, archives and downloads from `file-access-scan`.

## Checklist

**Asking**
- May this person attach to this record? Are key and limit set by the server?
- Does storage enforce the size, or only the form? Small files: limited while streaming?
- How many can one user ask for, and how much can a tenant store?

**Checking**
- Is the type read from the bytes, against a list for this purpose?
- Can anyone read the file before the check ends?
- Can the user replace it after the check?
- What does "scan failed" or "too large" become?
- Does "finish" check whose upload it is? What does a second event do?

**Opening it here**
- Images, PDF, archives, video: in a job, with limits on pixels, pages, unpacked size, time?
- Which tool opens it, and can the file make it read a path or address?
- Is place and device data gone from what others see?

**Handing out**
- Private bucket? Tenant and right checked on each link? How long does it live?
- Which domain, which `Content-Type`, `nosniff`, download or inline? HTML and SVG?
- Is the user's name in a key, path or header?

**Afterwards**
- What removes unfinished uploads, files without a record, and copies when the record goes?
- Which origins may upload?

## Severity

- **BLOCKER**: public bucket; no size limit; type by name only; readable before the check; replaceable after it; user's name in a path; another tenant's file; long-lived or permanent link; large body held in server memory; HTML or SVG run on the app's domain.
- **HIGH**: no scan where others open the file; scan failure lets it pass; no pixel or unpack limit; place data passed on; no limit on requests; unfinished uploads kept.
