# Skills

Personal agent skills.

| Skill | Description |
|---|---|
| [clean-my-mac](clean-my-mac/) | Exhaustive macOS cleanup: audits memory, CPU, battery, disk, caches, dev tools, Homebrew, apps, login items and background processes, then cleans only what you approve. |
| [update-dependencies](update-dependencies/) | Updates a project's dependencies and package manager pin (pnpm, npm, yarn, bun, deno, mise, cargo, uv, go) to the latest versions. Respects supply-chain release-age cutoffs, vets majors and suggests GitHub Actions bumps. For global tools, see topgrade in clean-my-mac. |

## Install

Install with the [skills CLI](https://github.com/vercel-labs/skills):

```bash
npx skills add alexandretrotel/skills
```

Install a single skill globally:

```bash
npx skills add alexandretrotel/skills --skill clean-my-mac -g
```
