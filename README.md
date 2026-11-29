# Skills

Personal agent skills.

| Skill | Description |
|---|---|
| [clean-git](clean-git/) | Audits and cleans a Git repo locally and on its remote: stale worktrees, merged, squash-merged or abandoned branches, stashes and junk tags. Keeps release/version tags for libraries, reports stale pull requests with a suggestion for each, and asks before anything risky or outward-facing. |
| [clean-my-mac](clean-my-mac/) | Exhaustive macOS cleanup: audits memory, CPU, battery, disk, caches, dev tools, Homebrew, apps, login items and background processes, then cleans only what you approve. |
| [update-dependencies](update-dependencies/) | Updates a project's dependencies, package manager and toolchain pins to the latest versions, for any ecosystem (JS, Rust, Python, Go, Ruby, JVM, Docker…). Respects supply-chain release-age cutoffs, vets majors, asks before touching runtimes (Node, Python, Rust…) and suggests GitHub Actions bumps. For global tools, see topgrade in clean-my-mac. |

## Install

Install with the [skills CLI](https://github.com/vercel-labs/skills):

```bash
npx skills add alexandretrotel/skills
```

Install a single skill globally:

```bash
npx skills add alexandretrotel/skills --skill clean-my-mac -g
```
