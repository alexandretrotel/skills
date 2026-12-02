---
name: design-cli
description: Design and build a new command-line tool, or audit and rework an existing one, following the Command Line Interface Guidelines (clig.dev). Covers naming, subcommand layout, flags vs args, standard flag names, help text and examples, stdout/stderr, exit codes, TTY detection, color and NO_COLOR, --json/--plain output, prompts and --no-input, confirmations and --dry-run, errors, progress, Ctrl-C handling, config precedence and XDG paths, env vars, secrets, deprecation and distribution. For a new CLI it writes an interface spec first, then implements it with a proper argument-parsing library. For an existing CLI it probes the real binary, reports every gap with evidence and severity, and fixes them without breaking scripts that depend on the current interface. Use this whenever the user wants to create, scaffold, design, review, audit, polish, refactor or "make more user-friendly" a CLI, command-line tool, terminal app, dev tool, shell script with flags, or subcommands, mentions clig.dev, 12-factor CLI, Cobra, clap, Click, Typer, argparse, commander, oclif or yargs, or asks how a command's help, flags, output, errors or exit codes should look. Use it even if they only ask about one aspect, such as help text or a --json flag.
---

# Design CLI

Build CLIs the way [clig.dev](https://clig.dev/) describes: human-first, composable, consistent, and stable for the scripts that call them. The checklist, with rule IDs, is `references/guidelines.md`: read it before designing or reviewing.

Two ways to get this wrong. **Breaking users**: renaming a flag, changing an exit code or reshaping parsed output without a deprecation path; an existing CLI's interface is a public API. **Shallow compliance**: adding `--json` while help is useless, errors dump tracebacks and the tool hangs on stdin. Judge the tool by running it.

**One-aspect requests** ("add --json", "nicer errors"): do that part well and robustly (a mistyped flag next to it must be a usage error, not ignored); if that changes other behavior, say so in one line. Then list at most five other serious gaps, one plain sentence each, and offer a full review. Don't fix them unasked.

**Rule IDs** (`B4`) are for your bookkeeping and for full review reports, in parentheses. Otherwise describe problems in plain words ("errors print to stdout, so `2>/dev/null` can't hide them").

## New CLI

1. **Understand the job.** From the request and repo, infer the 3–5 most common tasks, who runs it (humans, scripts, both), the language (default to the repo's), whether it changes anything outside itself, and whether it needs config or credentials. Ask only what you can't infer, in one message.
2. **Write the interface spec first** and show it; renaming a flag now is free, later it needs a deprecation cycle. Sections: commands (one line each), global flags, per-command flags/args with defaults, output (stdout data vs stderr messages, `--json` shape), exit codes, config & env precedence, safety (destructive commands, confirmation, `--dry-run`/`--force`), 3–5 examples with sample output. Check it against the guidelines and explain any deliberate departure.
3. **Implement** with a real parser (B1). Put cross-cutting behavior in one place: an output module (TTY per stream, color, `--json`/`--quiet`), an error handler (human message, exit code, traceback only with `--debug`), config loading in precedence order. Hand-write help: one-line description, examples first, docs link. Handle Ctrl-C. Never take secrets via flags or env.
4. **Verify by running it**: `scripts/probe.sh` plus the spec's examples. Tests cover exit codes, stdout vs stderr, `--json` shape and non-TTY behavior.

## Rework an existing CLI

### 1. Find the CLI and its contract

Locate the entry point and parser. Find who depends on the interface: is it published? Do CI files, Makefiles, docs or other scripts call it or parse its output? That decides how careful each change must be.

### 2. Probe the real binary

```bash
bash <skill-dir>/scripts/probe.sh [--no-bare] [--sub <name>]... -- <command>   # e.g. -- python todo.py
```

It runs help, version, color, and (unless `--no-bare`) bare invocation, an unknown flag and a misspelled subcommand, all piped, with timeouts, and HOME/XDG pointed at a throwaway dir. **Read the entry point first**: a hand-rolled parser may act on bare invocation or unknown words, so pass `--no-bare` then, and only pass `--sub` for subcommands whose `--help` you've checked doesn't run them (a `clear --help` that wipes data). If the tool writes to the current directory, probe from a scratch copy. It can't test TTY behavior (prompts, spinners); read the code for that, plus config, env vars, secrets, signals, destructive commands and timeouts.

### 3. Report

Go through every guideline section; record each gap with evidence (probe output or `file:line`), a fix and its rule ID. Check whether any caller hides CLI failures.

```
## CLI review: <name> (<language>/<parser>, used by: <CI/scripts/users>)
Summary: N broken · N missing · N polish. Already good: <one line>

### Broken      harms users or scripts now: errors on stdout, exit 0 on failure, hangs on stdin,
                color in pipes, secrets in flags/env, unconfirmed destructive actions, Ctrl-C ignored
- Errors print to stdout: `todo get x 2>/dev/null` still shows "Error" (todo.py:88). Fix: stderr. (B4)
### Missing     no subcommand help, no examples, no --version, no --json for data, no --dry-run
### Polish      ordering, wording, naming, typo suggestions
### Breaking changes needed     each one with its deprecation plan
```

### 4. Fix without breaking anyone

Fix Broken and Missing unless the user asked for report-only; ask before Polish that touches many files.

- **Additive by default**: new flags, subcommands, `--json`/`--plain` are safe.
- **Renames** keep the old form as a hidden alias that prints a one-line deprecation warning to stderr. Never remove a flag, command or env var in the same change.
- **Exit codes and machine-readable output** are contract: change only with the user's OK. Fixing exit-0-on-failure or errors-on-stdout is a bug fix: do it and call it out for release notes.
- **Don't change what an existing flag means**, even a useless one (a `-v` that printed "not implemented" must not silently become `--version`). Keep it with a deprecation warning, or ask.
- **Safety beats compatibility**: a destructive command without a TTY and without `--force`/`--confirm` refuses with a non-zero exit naming the flag. Update in-repo callers to pass `--force` and list it under breaking changes.
- **Fix the callers** in the repo: if a script hides CLI failures (a pipe into `grep -c` without `pipefail` turns a crash into a pass), fix it in the same change. For one-aspect requests, touch a caller only if your change would break it.
- Status messages ("Added task 3") go to stderr so stdout carries only data, for tools whose output gets piped.
- Data migrations (e.g. moving a dotfile to XDG) must not lose existing data: read the old location as a fallback or move it.

Then rerun the probe and the project's tests and callers, and report before vs after.

## Next

Check the argument-parsing library and any API you build on against the installed version with the `find-evidence` skill. If you're unsure the tool should exist in this shape, run `think-first-principles` first. If you're not sure what to run, use `pick-skill`.
