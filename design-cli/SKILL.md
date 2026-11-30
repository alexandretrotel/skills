---
name: design-cli
description: Design and build a new command-line tool, or audit and rework an existing one, following the Command Line Interface Guidelines (clig.dev). Covers naming, subcommand layout, flags vs args, standard flag names, help text and examples, stdout/stderr, exit codes, TTY detection, color and NO_COLOR, --json/--plain output, prompts and --no-input, confirmations and --dry-run, errors, progress, Ctrl-C handling, config precedence and XDG paths, env vars, secrets, deprecation and distribution. For a new CLI it writes an interface spec first, then implements it with a proper argument-parsing library. For an existing CLI it probes the real binary, reports every gap with evidence and severity, and fixes them without breaking scripts that depend on the current interface. Use this whenever the user wants to create, scaffold, design, review, audit, polish, refactor or "make more user-friendly" a CLI, command-line tool, terminal app, dev tool, shell script with flags, or subcommands, mentions clig.dev, 12-factor CLI, Cobra, clap, Click, Typer, argparse, commander, oclif or yargs, or asks how a command's help, flags, output, errors or exit codes should look. Use it even if they only ask about one aspect, such as help text or a --json flag.
---

# Design CLI

Build command-line tools the way [clig.dev](https://clig.dev/) describes: human-first, composable, consistent with the tools people already know, and stable for the scripts that call them. The full rule set, with an ID for each rule, is in `references/guidelines.md`. Read it before designing or auditing anything. This file covers the workflow.

There are two ways to get this wrong. The first is **breaking users**: renaming a flag, changing an exit code, or reshaping output that scripts parse, without a deprecation path. An existing CLI's interface is a public API even if nobody wrote it down. The second is **shallow compliance**: adding `--json` and color checks while the help is still useless, errors still dump stack traces, and the tool still hangs on stdin. The guidelines are about how the tool feels to use, so judge it by running it, not by grepping for flag names.

First decide the mode:
- **New CLI**: nothing exists yet, or the user wants a fresh tool. Go to [New CLI](#new-cli).
- **Rework**: there is an existing CLI (a binary, a script, a package with a `bin` entry, a `cmd/` dir, a `[project.scripts]` entry…). Go to [Rework](#rework-an-existing-cli).

If the user asks only about one aspect ("make the errors nicer", "add --json"), do that part well and make it robust (a mistyped flag next to it should be a usage error, not silently ignored). If making it robust changes any other behavior (extra words that used to be ignored are now rejected), say so in one line. Then mention at most the five most serious other gaps, one sentence each with no explanation, and offer the full review. The user asked for one thing, so the reply should be mostly about that thing. Don't fix them unasked, and don't dump the whole checklist.

**Writing for the user.** Rule IDs like `B4` are for you, to keep track while auditing. In anything the user reads, describe the problem in plain words ("errors print to stdout, so `2>/dev/null` can't hide them"). Add the ID in parentheses only in a full review report, where the user can look it up in the guidelines.

## New CLI

### 1. Understand the job

Get these from the request, the repo, and the conversation. Ask only about what you can't infer, in one batched message:

- What the tool does, and the 3–5 tasks people will run most. These drive the defaults and the examples.
- Who runs it: humans at a terminal, scripts and CI, or both. Most tools are both.
- Language and ecosystem. Default to the repo's language. If there is no repo, pick what suits distribution (single binary: Go or Rust; existing Python/Node users: those).
- Whether it changes anything outside itself (files, remote servers, accounts). This decides confirmation and `--dry-run` needs.
- Whether it needs config, credentials, or network access.

### 2. Write the interface spec first

Before writing code, write the interface as a short spec and show it to the user. Changing a flag name now is free. After release it needs a deprecation cycle. Use this shape:

```
# <name> — <one-line purpose>

## Commands
<name> <noun> <verb> [args]   one line each, with a one-line description

## Global flags
-h, --help · --version · -q, --quiet · -d/--debug or -v/--verbose · --no-color · --json · --no-input …

## Per-command flags and args
<command>: flag, type, default, description. Mark required ones.

## Output
What goes to stdout (data) vs stderr (messages). Human format, --json shape, --plain columns.

## Exit codes
0 success · 1 general failure · 2 usage error · others only for failure modes scripts need to tell apart

## Config & environment
Precedence: flags > env > project config > user config (XDG) > system. List each env var.

## Safety
Which commands are destructive, their severity, how they confirm, and their --dry-run / --force / --confirm=<name> behavior.

## Examples
3–5 real invocations for the most common tasks, with short sample output.
```

Check the spec against `references/guidelines.md` (naming N*, args A*, subcommands S*, config C*, env E*) before showing it. Explain any deliberate departure from a guideline.

### 3. Implement

- Use a real argument-parsing library (see "Libraries" in the guidelines). Don't hand-roll parsing: you lose `--flag=value`, `--`, combined short flags, typo suggestions and generated help.
- Put the cross-cutting behavior in one place, not in each command: a small output module (TTY detection per stream, color decision, `--json`/`--plain`/`--quiet`), an error handler (human message, exit code, debug detail behind `--debug`), and config loading in precedence order.
- Write the help text by hand, even with a generated skeleton: a one-line description, then examples first, most common flags first, and a link to docs or issues.
- Handle SIGINT: print something immediately, bound any cleanup with a timeout, and let a second Ctrl-C skip it.
- Never accept secrets as flag values or read them from env vars. Use `--token-file`, stdin, or the OS keychain.

### 4. Verify by running it

Build it and run `scripts/probe.sh` against it (see below), plus the spec's examples. Then fix what fails. Tests should cover exit codes, stdout vs stderr, `--json` shape, and non-TTY behavior, since those are the contract scripts depend on.

## Rework an existing CLI

### 1. Find the CLI and its contract

Locate the entry point and the parser setup (look for `bin` in package.json, `[project.scripts]`, `cmd/`, `main.rs` with clap, `click.group`, `argparse`, `cobra.Command`, `commander`, `yargs`, shell `getopts`/`case "$1"`). Then work out who depends on the current interface: is it published (npm, PyPI, crates, Homebrew, releases)? Do CI files, Makefiles, docs, or other repos call it? Is its output parsed anywhere? This decides how careful each change must be.

### 2. Probe the real binary

Static reading misses most issues: hangs, color in pipes, errors on stdout, wrong exit codes. Build or install the tool, then run:

```bash
bash <skill-dir>/scripts/probe.sh -- <command to run the cli>      # e.g. -- ./bin/mytool, -- node dist/cli.js, -- python -m mytool
```

Add `--sub <subcommand>` (repeatable) to also probe subcommands. The script only runs help, version, invalid-input and non-TTY checks, each with a timeout. Besides help and version flags, it runs the bare command, an unknown flag, and a misspelled subcommand (`hepl`). A well-behaved CLI refuses those, but a hand-rolled one might act on them, so read the entry point first. If any of those could do something (the tool acts on bare invocation, ignores unknown flags, or treats unknown words as input), pass `--no-bare` and say so. The same goes for `--sub`: a hand-rolled parser may ignore `--help` and run the subcommand (a `clear --help` that wipes data), so only pass `--sub` for subcommands whose code you've checked handles `--help`. The script points HOME and XDG dirs at a throwaway directory and reports anything written there, but it can't stop network calls or writes elsewhere. If the tool writes into the current directory, run the probe from a scratch copy. Read the whole output. Each line is a fact, not a verdict.

Then read the code for what probing can't show: config loading and precedence, env var names, how secrets are accepted, signal handling, destructive commands and their confirmations, network timeouts, telemetry.

### 3. Report

Go through every section of `references/guidelines.md` and record each gap with evidence (probe output or `file:line`), a fix, and its rule ID in parentheses. Also check the callers you found in step 1: does any of them hide a CLI failure? Sort by severity:

- **Broken**: harms users or scripts now. Errors or logs on stdout, exit 0 on failure, hanging on stdin, no way to skip prompts in CI, color/escape codes in pipes, secrets in flags or env, destructive actions without confirmation or `--force`, Ctrl-C that doesn't work.
- **Missing**: expected behavior that isn't there. No `--help` on subcommands, no examples, no `--version`, no `--json` where output is data, no `--dry-run` for risky operations, no progress on slow operations.
- **Polish**: help ordering, wording, naming consistency, typo suggestions, next-step hints.

Use this shape:

```
## CLI review: <name> (<language>/<parser>, <published? where>)
Summary: N broken · N missing · N polish · interface used by: <scripts/CI/users/unknown>

### Broken
- Errors print to stdout: `mytool get x 2>/dev/null` still shows "Error: not found" (src/cli.ts:88). Fix: write to stderr. (B4)

### Missing
...

### Polish
...

### Breaking changes needed
Each change to an existing flag, arg, command name, exit code or parsed output, with the deprecation plan.
```

Say what is already good in one line. It helps the user trust the rest.

### 4. Fix, without breaking anyone

Fix the Broken and Missing items unless the user asked for report-only. Ask before Polish items that touch many files. Rules for changes:

- **Additive by default**: new flags, new subcommands, new env vars, `--json`/`--plain`. These are safe.
- **Renames and behavior changes** keep the old form working as a hidden alias that prints a one-line deprecation warning to stderr naming the replacement. Never just remove a flag, command, or env var in the same change.
- **Exit codes and machine-readable output** are contract. Change them only with the user's explicit OK, and mention it in the changelog.
- **Human-readable output** may change freely. Point scripts to `--json`/`--plain`.
- Fixing "errors went to stdout" or "exit 0 on failure" is a behavior change, but it fixes a bug. Do it, and call it out in the summary so the user can note it in release notes.
- **Safety beats compatibility for destructive commands.** When a destructive command runs without a TTY and without `--force` (or `--confirm`), refuse: exit non-zero and say which flag to pass. A deprecation warning that still deletes everything protects no one, since nobody reads stderr in a cron job. Update the callers you can find in the repo to pass `--force`, and list the change under breaking changes.
- **Don't quietly change what an existing flag means**, even a useless one (a `-v` that printed "not implemented" shouldn't silently become `--version`). Keep it doing what it did with a deprecation warning, or ask.
- **Fix the callers too.** The scripts, CI jobs and docs in the repo that use the CLI are part of the job. If one has a bug that hides CLI failures (a pipe into `grep -c` without `pipefail` turns a crash into "0 problems, pass"), fix it in the same change and say so. Asking about it is not enough when it's in the same repo and clearly wrong. This applies to a rework. For a one-aspect request, only touch a caller if your change would otherwise break it, and list the rest among the other gaps.
- Status messages ("Added task 3") go to stderr, so stdout carries only the data a script would capture. That's the norm for tools whose stdout gets piped. For tools nobody pipes, stdout is fine. Pick one and be consistent.

Then rerun `scripts/probe.sh`, run the project's tests, and report what changed, before vs after.

## Probe script

`scripts/probe.sh` checks the behavior every guideline-following CLI should have, without a TTY (it always runs piped, which is how scripts see the tool):

- `-h`, `--help`, `help`: exit code, which stream, length, whether it has examples or a docs link, ANSI escapes in piped output.
- `--version`, `-V`, `-v`: what each does.
- Bare invocation with stdin as an open pipe: hang detection with a timeout.
- Unknown flag and a typo'd subcommand: exit code, stream, whether it suggests a fix, stack traces.
- `NO_COLOR=1` and `TERM=dumb`: ANSI escapes present or not.
- `--json`, `--no-input`, `--quiet`, `--dry-run`, `--no-color`: whether help mentions them.

It can't test interactive TTY behavior (prompts, spinners, password echo). Check those in the code, or ask the user to try them in a real terminal.
