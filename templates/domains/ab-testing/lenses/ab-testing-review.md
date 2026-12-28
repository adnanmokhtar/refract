# A/B testing lens: domain `ab-testing`

Read by `@code-reviewer` on top of its own review. Say what each finding does to the result. **!** blocks the merge.

- **!** Is the unit the same before and after sign-in, and on every device?
- **!** Can the caller set the arm or the unit?
- **!** Is exposure recorded where the arm is shown, once per unit, in **all** arms?
- **!** Which other experiments touch this surface or metric? Can one unit be in both?
- **!** Were sample size, primary metric and guardrails written before launch? Does a job or a person stop at the first `p < 0.05`?
- **!** Is the split compared with the plan before the decision?
- **!** Is consent checked before enrolling, and any email, name or spread user object kept out of the events?
- Do weights or salt change while it runs? Does it share a salt with another test?
- Can a page, CDN or query cache hand one arm to everybody?
- Is the analysis unit the assignment unit? Are only actions after exposure counted?
- Can the same query be run again for the same number, inside one tenant?
- Does the kill switch reach running clients with no deploy?
