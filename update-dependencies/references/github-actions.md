# GitHub Actions

In project scope, after the dependency update, look at `.github/workflows/*.yml` and `.github/actions/**/action.yml`. **Suggest** action bumps. Apply them only when the user says yes. Workflow changes run with repo secrets and are hard to test locally, so the user decides.

## Find what's outdated

`detect.sh project` already lists every `uses:` with counts. For each `owner/repo[/path]@ref`:

```bash
gh api repos/OWNER/REPO/releases/latest --jq '.tag_name + " " + .published_at'
gh api repos/OWNER/REPO/tags --jq '.[0:5][].name'          # for repos without releases
gh api repos/OWNER/REPO/git/ref/tags/vX.Y.Z --jq .object   # resolve tag → sha (dereference if type is "tag")
```
No `gh`? `git ls-remote --tags https://github.com/OWNER/REPO` works without auth. Recent pnpm can also do it: `pnpm outdated --include-github-actions` / `pnpm update --include-github-actions`. That still respects pnpm's cutoff. Use it if available, and still show the user the diff before keeping it.

Skip `docker://` refs and local `./` actions. Reusable workflows (`uses: org/repo/.github/workflows/x.yml@ref`) are treated the same as actions.

## Respect the cutoff here too

A release younger than the user's cutoff (take the longest one configured in the repo: `minimumReleaseAge`, Dependabot `cooldown`, Renovate `minimumReleaseAge`) isn't suggested. Go back to the newest release that is old enough, or put it in the one-line "waiting" note. Compromised actions are a real supply-chain vector (tj-actions/changed-files, 2025), so the cooldown matters at least as much here as it does for npm.

## Keep the existing pinning style

| Current | Suggest |
|---|---|
| `@v4` (major tag) | `@v5` when a new major is out; nothing for minors, since the tag floats |
| `@v4.1.0` (exact tag) | newest exact tag past the cutoff |
| `@<40-char sha> # v4.1.0` | the new sha **and** update the comment: `@<sha> # v4.2.2` |

Don't downgrade SHA pinning to tags. If the repo mixes styles, mention that SHA pinning is the safer one, but don't convert everything unasked.

## Majors

Majors of actions usually change the Node runtime or inputs/outputs. Read the release notes and check the inputs this workflow passes still exist (e.g. `actions/upload-artifact` v3→v4 changed artifact immutability and name collisions; `actions/cache` changed key semantics in places). Flag these in the suggestion.

Also worth suggesting when relevant:
- Toolchain versions in workflows (`node-version`, `pnpm/action-setup` `version:`, `rust-toolchain`) that drift from the version just bumped in `packageManager` / `mise.toml`. Better still, point them at the repo's file (`node-version-file`, `pnpm/action-setup` reading `packageManager`).
- If there's no Dependabot/Renovate for actions, a minimal `.github/dependabot.yml` with `package-ecosystem: github-actions` and a `cooldown:` matching the user's cutoff. Only suggest it, once, briefly.

## Suggestion format

```
GitHub Actions (not applied — say "apply actions" to update):
  actions/checkout        v4 → v5            major: node24 runtime, check self-hosted runners
  pnpm/action-setup       sha#v4.1.0 → sha#v4.2.0
  actions/setup-node      v4.0.2 → v4.4.0
```
