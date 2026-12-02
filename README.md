# Skills

Personal agent skills.

| Skill | Description |
|---|---|
| [clean-git](clean-git/) | Cleans a Git repo locally: stale or missing worktrees, merged, squash-merged or abandoned local branches, old stashes and throwaway local tags. Reports with evidence, deletes only what is clearly safe or approved, and never touches the remote or pull requests. |
| [clean-my-mac](clean-my-mac/) | Exhaustive macOS cleanup: audits memory, CPU, battery, disk, caches, dev tools, Homebrew, apps, login items and background processes, then cleans only what you approve. |
| [design-cli](design-cli/) | Designs a new command-line tool or reworks an existing one following [clig.dev](https://clig.dev/): writes the interface spec first, probes the real binary for help, streams, exit codes, color and hangs, reports gaps by severity with rule IDs, and fixes them without breaking scripts that depend on the current interface. |
| [first-principles](first-principles/) | Reasons about a problem from first principles: states the real goal, sorts every assumption into law, constraint or convention, estimates the theoretical best with numbers, rebuilds two or three options from what's actually true, and recommends one with the cheapest test to run first. |
| [update-dependencies](update-dependencies/) | Updates a project's dependencies, package manager and toolchain pins to the latest versions, for any ecosystem (JS, Rust, Python, Go, Ruby, JVM, Docker…). Respects supply-chain release-age cutoffs, vets majors, asks before touching runtimes (Node, Python, Rust…) and suggests GitHub Actions bumps. |

## Install

Install with the [skills CLI](https://github.com/vercel-labs/skills):

```bash
npx skills add alexandretrotel/skills
```

Install a single skill globally:

```bash
npx skills add alexandretrotel/skills --skill clean-my-mac -g
```
