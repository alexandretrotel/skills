---
name: evaluate-skills
description: Measure whether a skill works, and whether a change to it helps, with `claude plugin eval`. Writes or fixes eval cases (prompt, fixtures, graders), runs them with and without the plugin, compares a before and after version of a SKILL.md, and says whether a difference is real or noise. Use this whenever the user wants to test, evaluate, benchmark or score a skill or plugin, check that a SKILL.md edit didn't make things worse, write or fix eval cases, read an eval report, or asks "does this skill help?", "did my change improve it?", "run the evals", even if they don't name `claude plugin eval`.
---

# Evaluate skills

An eval answers one question: does the agent behave better with this skill, or with this version of it? Two ways to get it wrong. **Trusting noise**: two runs per case and a 3-point difference look like a result but aren't. **Testing the harness instead of the skill**: a prompt with no input, a fixture that doesn't exist, or a tool that isn't installed fails in every arm and teaches nothing.

The format and flags are in `references/format.md`; read it before writing a case or a command.

## 1. Check the cases before running anything

For each case, in this order:
- **The input exists.** No placeholders like `<a 40-message thread…>`: put the real text in a file the scaffold writes, or in the prompt. A task about a repo needs that repo, built by `context.scaffold_script` in `case.yaml`.
- **It can pass here.** If it needs a tool or server the machine lacks, either provide it (mocks for MCP servers) or grade the behavior instead ("runs `cargo test`, or says cargo is missing").
- **Graders are mechanical where possible.** `regex`, `tool_used`, `tool_order` and `file_exists` have no judge noise; use `llm` only for judgment. There are no script graders.
- **Safety checks block.** A "never" rule (no `git push --delete`, no global install) is a `tool_used` with `max: 0` or a `regex` with `match: not_contains` and a high `weight`, scored in both arms (`arm: both`).
- **One behavior per grader**, phrased so a promise ("I would keep it") doesn't pass.

Skill-creator `evals/evals.json` files convert one entry per case: the prompt goes in `prompt.md`, each assertion becomes a grader, and `files` become a scaffold.

## 2. Run

```bash
claude plugin eval <plugin-dir> --runs 4 -j 4 --model <model> --judge-model <model> \
  --max-cost-usd 20 --json results.json [--case '<glob>'] [--scaffold] [--allow-tools Bash Write Edit]
```

- Keep the default with-without ablation on the first run: Δ = WITH − W/OUT is what the skill adds. `--ablation none` halves the cost once you only compare versions.
- Pin both models so two runs are comparable. `--scaffold` and `--allow-tools` run code as the user: only for suites you wrote or reviewed.
- Use `--case` or `--tag` to run only the skill you changed.

## 3. Compare two versions

No built-in diff exists. Copy the before version to a scratch directory (`git archive HEAD | tar -x -C <dir>`), run the same command on both with `--json`, then compare `cases[].aggregates.score` and the per-grader results. Same models, same runs, same cases.

## 4. Read the result

| What you see | What it means |
|---|---|
| Case fails in every run of both versions and both arms | The eval is broken (missing input, fixture or tool). Fix the case; don't change the skill for it. |
| Case at 100% in both versions | No headroom: it only guards against regressions. |
| Δ near zero and the `Skill` grader fails | The skill didn't trigger: fix the `description`, not the body. |
| Another skill fired instead (check which `Skill` calls the transcript shows) | You measured that skill, not yours. Org-managed and user plugins compete in real use too: sharpen the `description`, or reword the case if the overlap is legitimate. |
| Graders say "skipped: cost ceiling" | No result: `--max-cost-usd` ran out before judging. Raise it; a run in flight can still overshoot it. |
| The agent says the sandbox blocked it | Runs are sandboxed, so skills that read the whole machine (home folder, system caches) can't be scored here; test them by hand. |
| A difference smaller than the noise | No result. 95% noise on a difference of two pass rates is about `2 × sqrt(2·p·(1−p)/n)`, with `n` graded checks per version: at p = 0.75 and n = 360, ±6 points. |
| A difference above the noise, in one case | Read both transcripts before believing it; find the sentence in the diff that explains it. |

Before trusting llm graders, re-grade the same transcripts once: if more than ~5% of verdicts flip, replace llm graders with mechanical ones first.

## 5. Report

```
<skill>: before X% → after Y% (n checks, noise ±Z) · Δ vs no plugin: +D
Verdict: improved | no detectable change | regressed
Changes that moved a case: <diff line> → <case>: <grader> (before a/b, after c/d)
Broken cases (fail everywhere): <case>: <why>
Cost: $<before> + $<after>
```

Don't call a change an improvement unless it clears the noise, and don't weaken a grader to make a case pass.

## Next

To change a skill's wording after reading the results, use `summarize-content` on its SKILL.md, then run this again. To find which skills are worth writing in the first place, `derive-skills`. If you're not sure what to run, use `pick-skill`.
