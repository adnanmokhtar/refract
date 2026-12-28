# Prompt and model call lens: domain `ai`

Read by `@security-auditor` on top of its own review. Name the text sent or the value lost; "looks risky" is no finding. A prompt change with no `/prompt-eval` result is one. **!** blocks the merge.

- **!** Which text did a user, document, page or tool write? Does any reach the system message?
- **!** Can the client send its own history, with a false `assistant` or `system` turn?
- **!** What can the answer do (SQL, HTML, a tool, a payment)? Is it checked in code there, with the user's own permission?
- **!** Was a safety line removed? What replaces it?
- **!** Which fields does the serializer send: a secret, needless personal data, another tenant's?
- **!** Is spend limited before the call, and safe for two at once?
- Are prompts and answers logged whole?
- Model, cap or context changed: what does a call cost before and after?
- Is the deadline shorter than the caller waits?
- Cut off, refused, empty, bad schema: a planned answer, or half of one? Is an error stored as an answer?
- Is the prompt's version, with tenant and model, in the key of an answer cache?
- Do the cases cover the new behaviour, an attack and the fixed bug?
