# Audit guidance against official skills

When asked to audit CLAUDE.md, AGENTS.md, rules files or local skills (user, project, org): for each piece naming an outside tool, find its official skill (rung 0) and classify it. **Duplicate** or **copy** of what the owner maintains: propose replacing it with the official skill. **Override** ("we use TanStack Router, not the App Router"): keep as one line with its reason, or the official skill will quietly win. **Own** (internal processes, preferences): keep. **Stale**: propose removal. Propose per file; apply only what the user approves.
