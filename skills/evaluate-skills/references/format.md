# `claude plugin eval` reference

Checked against CLI 2.1.334 (`claude plugin eval --help`, `init --bare`) and https://code.claude.com/docs/en/plugin-evals.md. Re-check with `--help` if the CLI is much newer.

## Layout

```
evals/
  <case>/
    prompt.md            # frontmatter = case fields, body = prompt
    case.yaml            # optional; needed for scaffold, history, add_dirs
    graders/<name>.md    # frontmatter = grader type and options, body = rubric or pattern
    mocks/<server>/<tool>.md
  mocks/<server>/        # suite-wide mocks
  results/<timestamp>/   # aggregate-result.json, report.html
```

A case is any directory with `prompt.md` or `case.yaml` and at least one grader. `claude plugin eval init --bare <name>` writes a blank one.

## Case fields (`prompt.md` frontmatter)

| Field | Default | Notes |
|---|---|---|
| `name` | dir name | used by `--case` |
| `tags` | [] | used by `--tag` |
| `plugins` | nearest plugin | relative paths |
| `runs` | 3 | 1–50 |
| `model` | child default | `--model` overrides |
| `max_turns` | 10 | max 200 |
| `timeout_seconds` | 300 | max 3600 |
| `allowed_tools` | [] | Read, Glob, Grep, Skill… ; Bash/Write/Edit/WebFetch also need `--allow-tools` |
| `disallowed_tools` | — | removes built-in tools |
| `append_system_prompt`, `env` (`EVAL_*` keys), `description`, `expected_outcome` | — | |

Unknown keys are an error. In `case.yaml` (`schema_version: "1.1"`, `name`), execution fields go under `execution:`; `context.scaffold_script` (bash, run in the empty workspace, needs `--scaffold`, 120 s), `context.history_file`, `context.add_dirs` (read-only) and `graders:` live there too.

## Graders

Frontmatter: `type`, `weight` (default 1), `arm` (`with-only` | `both`).

| Type | Options | Passes when |
|---|---|---|
| `regex` | `pattern`, `flags`, `match` (contains, not_contains, count:N), `target` | JS regex matches |
| `tool_used` | `tool`, `input_match`, `min` (1), `max` | call count in range; `max: 0` = never called |
| `tool_order` | `before`, `after` | first `before` call precedes first `after` call |
| `file_exists` | `path` (glob), `exists` | a matching file was created |
| `llm` | `criteria`, `focus` | judge votes pass in 2 of 3 |
| `baseline` | `baseline_file`, `criteria` | at least as good as a reference transcript |

`target`/`focus`: `last_message` (default), `trace`, `files`, `{source: file, path}`, `mock_calls`. No script or command graders exist.

Scoring: run score = weighted share of passed graders; case score = mean over runs; a case passes at `>= --threshold` (default 1.0).

## Ablation

Default `with-without` when a plugin resolves: every case also runs without the plugin, reported as WITH, W/OUT and Δ. `tool_used` on `Skill`, graders on plugin mock calls and `arm: with-only` graders don't count toward the score in two-arm runs (they show as a "plugin-fired" indicator); use `arm: both` for checks that must score in both. Δ never changes the exit code.

## Flags

`--case` takes one glob and only the last `--case` counts; brace lists like `{a,b}` match nothing. To run a set of cases, use `--tag` (repeatable) or one invocation per case.

`--runs`, `-j/--concurrency` (1–8), `--max-cost-usd` (exit 2 with partial results), `--case`, `--tag`, `--threshold`, `--model`, `--judge-model` (pin it: help and docs disagree on the default), `--ablation none`, `--allow-tools`, `--scaffold`, `--trust-plugin`, `--mocks off`, `--allow-real-servers`, `--eval-dir`, `--output-dir`, `--json [path]`, `--report <path>`, `--no-publish`.

Exit codes: 0 pass, 1 below threshold or load/API error, 2 cost ceiling or auth, 130 interrupted.

## aggregate-result.json (from docs; tolerate unknown fields)

`aggregates.{overallScore, casesPassed, casesTotal, meanDelta}`, `cases[].{name, aggregates.{score, delta}, arms.with[] / without[] (graders[], error, aborted)}`, `costUsd`, `durationSeconds`, `partial`, `partialReason`.
