# CLI guidelines (from clig.dev)

A checkable paraphrase of <https://clig.dev/>, written 2026-11-30. IDs are for citing in review reports. The full guide is at <https://clig.dev/llms.txt> as Markdown: when a rule here seems off or a case isn't covered, read the matching section there (grep it, don't load it all). When a case isn't covered, prefer what is human-first, composable, consistent with existing tools, and robust.

## Basics (B)

- **B1** Parse arguments with a library, not by hand.
- **B2** Exit 0 on success, non-zero on failure; distinct codes only for failure modes scripts need to tell apart. Usage errors exit 2.
- **B3** Primary output, including machine-readable output, goes to stdout.
- **B4** Messages, logs, warnings and errors go to stderr.
- **B5** If the command expects piped input and stdin is a terminal, show help or a hint and exit instead of waiting silently.

## Help (H)

- **H1** `-h` and `--help` show help on the main command and every subcommand, and mean nothing else.
- **H2** `-h`/`--help` work anywhere on the line and override other args.
- **H3** Bare invocation with required args missing prints concise help: description, 1–2 examples, main flags, "run `mytool --help` for more".
- **H4** Subcommand tools also support `mytool help <sub>`.
- **H5** Top-level help says where to get support and links to web docs.
- **H6** Lead with examples, most common first. Most-used flags and commands first.
- **H7** Help is readable without escape codes when piped.
- **H8** On a likely typo, suggest the right command or flag; don't silently run the guess.

## Output (O)

- **O1** Human-readable by default; decide per stream with isatty.
- **O2** `--json` for structured output, `--plain` for one-record-per-line text. Keep their shape stable.
- **O3** On success print something brief. `-q`/`--quiet` suppresses non-essential output.
- **O4** When state changes, say what changed. Offer a way to see current state; suggest the next command in multi-step flows.
- **O5** Say when the tool reads or writes files the user didn't pass, or talks to a server.
- **O6** Color sparingly and for meaning. Disable it when the stream isn't a TTY (check stdout and stderr separately), `NO_COLOR` is non-empty, `TERM=dumb`, or `--no-color`. `FORCE_COLOR` forces it on.
- **O7** No spinners or animations when not a TTY.
- **O8** Developer detail goes behind `--debug`/`--verbose`. No log-style prefixes on stderr otherwise.
- **O9** Page long output only on a TTY (`less -FIRX`, respect `PAGER`).

## Errors (X)

- **X1** Rewrite expected errors for humans, with what to do next.
- **X2** Group similar errors; put the key information last, where the eye lands.
- **X3** Unexpected errors: traceback only with `--debug` (or to a file), plus how to report the bug.

## Arguments and flags (A)

- **A1** Prefer flags to positional args; every flag has a long form, short forms only for common ones.
- **A2** Standard names: `-a --all`, `-d --debug`, `-f --force`, `--json`, `-h --help`, `-n --dry-run`, `--no-input`, `-o --output`, `-p --port`, `-q --quiet`, `--version`. `-v` is ambiguous: prefer `-d` for verbose.
- **A3** Defaults fit most users.
- **A4** Prompt for missing input only when interactive; every prompt has a flag equivalent.
- **A5** Confirm dangerous actions by severity. Moderate (delete a directory, bulk or remote change): prompt and offer `--dry-run`. Severe: type the name, `--confirm=<name>` for scripts. `--force` skips prompts. Without a TTY and without `--force`/`--confirm`, refuse with a non-zero exit naming the flag; never fall through to doing it.
- **A6** Accept `-` for stdin/stdout where a file is taken.
- **A7** Flags and subcommands are order-independent where possible.
- **A8** Never take secrets as flag values (they leak to `ps` and history). Use `--token-file`, stdin or a keychain.

## Interactivity (I)

- **I1** Prompt only when stdin is a TTY; `--no-input` disables all prompts. If input is missing, fail and name the flag.
- **I2** Don't echo passwords.
- **I3** Ctrl-C always works.

## Subcommands (S)

- **S1** Subcommands share global flags, help style, config, and flag names for the same things.
- **S2** Pick one order for two levels (noun-verb is most common) and keep verbs consistent.
- **S3** Avoid confusable names (`update` vs `upgrade`).

## Robustness (R)

- **R1** Validate input early, before doing anything harmful.
- **R2** Print something within ~100 ms; show progress for long work, not interleaved across parallel tasks.
- **R3** Network calls have a configurable timeout.
- **R4** Rerunning after a failure picks up where it stopped; cope with leftovers of an unclean exit.

## Future-proofing (F)

- **F1** Commands, flags, config, env vars, exit codes and machine-readable output are an interface. Change them only through deprecation: keep the old form working and warn on stderr with the replacement.
- **F2** Prefer additive changes. Human-readable output may change; point scripts to `--json`/`--plain`.
- **F3** No catch-all default subcommand and no automatic prefix abbreviations.

## Signals (G)

- **G1** On Ctrl-C, print something immediately, bound cleanup with a timeout, and let a second Ctrl-C skip it.

## Configuration and environment (C)

- **C1** Precedence, highest first: flags, env, project config, user config, system config.
- **C2** User config under `$XDG_CONFIG_HOME/<tool>` (default `~/.config/<tool>`), data and cache under the other XDG dirs, not a new dotfile in `$HOME`.
- **C3** Ask before editing config the tool doesn't own.
- **C4** Env var names: uppercase, prefixed with the tool name, single-line values. Honor `NO_COLOR`, `FORCE_COLOR`, `DEBUG`, `EDITOR`, `PAGER`, `HTTP(S)_PROXY`, `TMPDIR`, `HOME`.
- **C5** Don't read secrets from env vars; they leak to child processes and logs.

## Naming and distribution (N)

- **N1** A short, lowercase, memorable name that doesn't clash with existing commands.
- **N2** Ship a single binary or use the platform's package manager; make uninstall easy.
- **N3** No telemetry without consent; prefer opt-in.

## Libraries

Go: Cobra, urfave/cli · Rust: clap · Python: argparse, Click, Typer · Node: commander, yargs, oclif, citty · Deno: `@std/cli` · Java: picocli · Swift: swift-argument-parser · Ruby: TTY · PHP: symfony/console · Bash: getopts. When reworking, keep the project's parser unless it can't do the job. Progress: tqdm, indicatif, schollz/progressbar, ora.
