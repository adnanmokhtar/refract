# Prompt and model call lens: domain `ai`

Read by `@security-auditor` on top of its own review. Every finding cites `path:line` with the text sent or the value lost. "Looks risky" is not a finding. A prompt change with no `/prompt-eval` result is one.

## Checklist

**Outside text**
- Which text did a user, a document, a page or a tool write? Does any of it reach the system message, or stand unmarked?
- Can the client send its own history, or a false `assistant` or `system` turn?
- What can the answer do: SQL, HTML, a shell, a tool, a payment? Is it checked in code at that point, with the user's own permission?
- Was a safety line removed? What replaces it?

**Data that leaves**
- Which fields does the serializer send? Any secret, payment data, or personal data the task does not need? Another tenant's?
- Are prompts and answers logged whole?

**Cost**
- Output cap? Bounded history and lists? A cheaper model that passes?
- One row per call, failed ones too? A limit checked before the call?
- Model, cap or context changed: what does a call cost before and after?

**When it goes wrong**
- Deadline shorter than the caller waits? Retries in one layer?
- Cut off, refused, empty, bad schema: does the user see a planned answer, or half of one?
- Is an error swallowed, or stored as an answer?

**Shape and tests**
- Still one builder, with its layers and versions? Is the version in the key of an answer cache, with tenant and model?
- Do language and tone rules survive the edit?
- Do the cases cover the new behaviour, an attack and the fixed bug?

## Severity

- **BLOCKER**: outside text in the system layer, or an answer trusted by code that acts; secrets or needless personal data sent; a safety rule removed with nothing in its place; no cap on spend.
- **HIGH**: cost doubled with no decision record; unbounded history; no planned failure; no eval run.
- **LOW**: a missing case, wording.
