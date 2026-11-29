# Skills

Personal agent skills.

| Skill | Description |
|---|---|
| [clean-my-mac](clean-my-mac/) | Exhaustive macOS cleanup: audits memory, CPU, battery, disk, caches, dev tools, Homebrew, apps, login items and background processes, then cleans only what you approve. |
| [update-dependencies](update-dependencies/) | Updates dependencies and package managers (pnpm, npm, yarn, bun, deno, mise, cargo, uv, go) for the current project or globally, keeping the two strictly separate. Respects supply-chain release-age cutoffs, vets majors and suggests GitHub Actions bumps. |

## Install

Install with the [skills CLI](https://github.com/vercel-labs/skills):

```bash
npx skills add alexandretrotel/skills
```

Install a single skill globally:

```bash
npx skills add alexandretrotel/skills --skill clean-my-mac -g
```
