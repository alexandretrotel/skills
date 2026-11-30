# CLI guidelines (from clig.dev)

A paraphrased, checkable version of the Command Line Interface Guidelines at https://clig.dev/. Each rule has an ID so reports can cite it (e.g. `[O7]`). When the user asks "why", link the matching section of clig.dev.

Sections: [Principles](#principles) · [Basics B](#basics-b) · [Help H](#help-h) · [Docs D](#documentation-d) · [Output O](#output-o) · [Errors X](#errors-x) · [Args & flags A](#arguments-and-flags-a) · [Interactivity I](#interactivity-i) · [Subcommands S](#subcommands-s) · [Robustness R](#robustness-r) · [Future-proofing F](#future-proofing-f) · [Signals G](#signals-g) · [Config C](#configuration-c) · [Env vars E](#environment-variables-e) · [Naming N](#naming-n) · [Distribution T](#distribution-t) · [Analytics Y](#analytics-y) · [Libraries](#libraries)

## Principles

Use these to decide cases the rules don't cover.

- **Human-first.** If people mostly run it by hand, design for them, not for a 1970s teletype.
- **Composable.** Standard streams, exit codes, signals, line-based text; JSON when structure is needed.
- **Consistent.** Follow conventions people already know. Break one only on purpose, when it clearly helps.
- **Say just enough.** Not silent for so long it looks hung, not a flood of debug output.
- **Discoverable.** Help, examples, suggested next steps, suggestions in errors.
- **A conversation.** Suggest corrections, show state, confirm before scary actions, offer dry runs.
- **Robust.** Handle bad input gracefully, be idempotent where possible, no scary stack traces.
- **Empathetic.** The user should feel the tool is on their side.

## Basics (B)

- **B1** Parse arguments with a library, not by hand.
- **B2** Exit 0 on success, non-zero on failure. Map distinct non-zero codes to the failure modes that matter to scripts.
- **B3** Primary output, including machine-readable output, goes to stdout.
- **B4** Messages, logs, warnings and errors go to stderr.
- **B5** If the command expects piped input and stdin is an interactive terminal, show help (or a hint on stderr) and exit rather than silently waiting like `cat`.

## Help (H)

- **H1** `-h` and `--help` show full help, on the main command and every subcommand. Don't give `-h` any other meaning.
- **H2** `-h`/`--help` work anywhere on the line and override other args (`mytool deploy --prod -h` shows help).
- **H3** Running the command bare, when required args are missing, prints concise help: a description, 1–2 examples, the main flags (unless there are many), and "run `mytool --help` for more". Exception: tools that are interactive by default (like `npm init`).
- **H4** Subcommand tools also support `mytool help` and `mytool help <sub>`.
- **H5** Top-level help includes where to get support (website or issue tracker).
- **H6** Help links to web docs, ideally the page for that subcommand.
- **H7** Lead with examples, starting with common and complex uses. Show real output when it's short. Move long example lists to a separate page.
- **H8** Most-used flags and commands come first.
- **H9** Help is readable without escape codes (bold headings are fine on a TTY, plain text when piped or paged).
- **H10** On a likely typo, suggest the right command or flag. Don't silently run the guess. If an alternate spelling is accepted on purpose, document it.

## Documentation (D)

- **D1** Web docs that are searchable and linkable.
- **D2** Terminal docs that match the installed version and work offline.
- **D3** Consider man pages (tools like ronn generate them from Markdown).
- **D4** Make docs reachable from the tool itself (`mytool help <topic>`), since not everyone uses `man`.

## Output (O)

- **O1** Human-readable output by default. Decide per stream with isatty whether a human is reading it.
- **O2** Offer machine-readable output when it doesn't hurt the human output.
- **O3** `--plain`: stable, one record per line, tabular, no wrapping or decoration, for `grep`/`awk`.
- **O4** `--json`: structured output. Keep its shape stable.
- **O5** On success print something brief, not nothing (unless silence is the convention, like `cp`). `-q`/`--quiet` suppresses non-essential output so scripts don't need `2>/dev/null`.
- **O6** When state changes, say what changed and the new state.
- **O7** Provide a way to see current state (like `git status`), with hints for changing it.
- **O8** In multi-step workflows, suggest the next command.
- **O9** Say explicitly when the tool crosses its own boundary: reads or writes files the user didn't pass (excluding internal caches), or talks to a remote server.
- **O10** Use layout and alignment to pack information (like `ls -l`).
- **O11** Use color sparingly and for meaning.
- **O12** Disable color when: the stream isn't a TTY (check stdout and stderr separately), `NO_COLOR` is set and non-empty, `TERM=dumb`, or `--no-color` is passed. Optionally `MYTOOL_NO_COLOR`. `FORCE_COLOR` forces it on.
- **O13** No spinners or animations when the stream isn't a TTY (keeps CI logs clean).
- **O14** Symbols and emoji only when they add clarity.
- **O15** Developer-only details go behind a verbose/debug mode.
- **O16** Don't format stderr like a log file (no `ERR`/`WARN` prefixes, timestamps) unless in verbose mode.
- **O17** Page long output only when stdout is a TTY. `less -FIRX` is a good default, and respect `PAGER`.

## Errors (X)

- **X1** Catch expected errors and rewrite them for humans, with what to do next (e.g. "can't write to file.txt; try `chmod +w file.txt`").
- **X2** Keep signal-to-noise high. Group many similar errors under one header.
- **X3** Put the most important information where the eye lands: at the end. Use red sparingly.
- **X4** Unexpected errors: show debug info and a traceback only with `--debug` (or write it to a file), plus how to report the bug.
- **X5** Write verbose debug logs to a file, not the terminal.
- **X6** Make bug reports easy, ideally with a URL that pre-fills version, OS and command.

## Arguments and flags (A)

- **A1** Prefer flags to positional args. They are clearer and easier to extend.
- **A2** Every flag has a long form. Short forms only for the most common flags.
- **A3** Several positional args are fine for the same kind of thing (`rm a b c`). Two or more positional args with different meanings is a smell, except for a core action like `cp <src> <dst>`.
- **A4** Use standard names where they apply:

  | Flag | Meaning |
  |---|---|
  | `-a, --all` | all items |
  | `-d, --debug` | debug output |
  | `-f, --force` | skip safeguards and confirmations |
  | `--json` | JSON output |
  | `-h, --help` | help, only |
  | `-n, --dry-run` | describe changes without making them |
  | `--no-input` | never prompt |
  | `-o, --output` | output file |
  | `-p, --port` | port |
  | `-q, --quiet` | less output |
  | `-u, --user` | user |
  | `--version` | version |
  | `-v` | ambiguous (verbose or version). Prefer `-d` for verbose, and `-v` for version or nothing |

- **A5** Defaults should fit most users. Most people never discover non-default flags.
- **A6** Prompt for missing input when interactive, but never require a prompt: every prompt has a flag or arg equivalent.
- **A7** Confirm dangerous actions by severity. Mild (delete a file): optional, not needed if the command name says it (`delete`). Moderate (delete a directory, remote change, hard-to-undo bulk edit): prompt, and offer `--dry-run`. Severe (delete an app or server): make the user type its name, with `--confirm=<name>` for scripts. `--force` skips mild and moderate prompts. Without a TTY and without `--force`/`--confirm`, refuse with a non-zero exit and name the flag. Never fall through to doing it.
- **A8** Watch for non-obvious destructive effects (a config change that silently deletes data is severe).
- **A9** Accept `-` for stdin/stdout wherever a file is taken.
- **A10** For optional values use a word like `none`, not an empty string.
- **A11** Flags and subcommands should be order-independent where possible (`mytool --debug sub` = `mytool sub --debug`).
- **A12** Never take secrets as flag values (they leak to `ps` and shell history). Use `--password-file`, stdin, or a credential store.

## Interactivity (I)

- **I1** Prompt only when stdin is a TTY. Otherwise fail and say which flag to pass.
- **I2** `--no-input` disables all prompts. If required input is missing, fail with the flag name.
- **I3** Don't echo passwords as they're typed.
- **I4** Ctrl-C always works, including during network waits. If the tool wraps another (ssh, tmux), document how to escape.

## Subcommands (S)

- **S1** Use subcommands to group related actions under one tool.
- **S2** Subcommands share global flags, help style, config and storage.
- **S3** Same flag names and output style for the same things across subcommands.
- **S4** For two levels, pick one order and keep it (noun-verb like `docker container create` is most common). Keep verbs consistent across nouns.
- **S5** Avoid confusable names (`update` vs `upgrade`).

## Robustness (R)

- **R1** Validate input early, before doing anything harmful, with understandable errors.
- **R2** Print something within ~100ms, especially before a network request. Responsive beats fast.
- **R3** Show progress for long work (spinner, bar, ETA) using a library. Don't hand-roll parallel progress bars.
- **R4** Parallel work must not interleave output into a mess.
- **R5** Hide logs on success, show them on failure.
- **R6** Network calls have a timeout, configurable, with a sensible default. Never hang forever.
- **R7** Make work resumable: rerunning after a transient failure picks up where it stopped.
- **R8** Prefer crash-only design: minimal cleanup on exit, deferred to the next run, so the program can always exit immediately.
- **R9** Expect misuse: scripts, bad networks, many concurrent instances, odd filesystems (case-insensitive macOS).

## Future-proofing (F)

- **F1** Subcommands, args, flags, config files, env vars and exit codes are an interface. Change them only through a documented deprecation. A major version bump isn't an excuse to break things often.
- **F2** Prefer additive changes (a new flag rather than changing an old one's behavior).
- **F3** Before removing or changing something, warn on stderr when the old form is used, with how to migrate. Stop warning once the user has migrated.
- **F4** Human-readable output may change. Tell scripts to use `--plain`/`--json`.
- **F5** No catch-all default subcommand (`mytool foo` meaning `mytool run foo`): it blocks future command names.
- **F6** No automatic prefix abbreviations of subcommands. Explicit, stable aliases are fine.
- **F7** No time bombs: don't depend on external services that may vanish, and never block on telemetry.

## Signals (G)

- **G1** On Ctrl-C, print something right away and exit as soon as possible. Put a timeout on cleanup.
- **G2** If cleanup is slow, a second Ctrl-C skips it. Say so ("press Ctrl+C again to force"), especially if skipping is destructive.
- **G3** Assume the last run may have exited uncleanly, and cope with leftovers.

## Configuration (C)

- **C1** Put each setting where it belongs. Per-invocation (debug, dry-run): flags, maybe env. Per-user or per-machine (paths, color, proxy): flags and env, plus a config file if it gets complex. Per-project and shared: a versioned project file.
- **C2** Follow XDG: user config in `$XDG_CONFIG_HOME/<tool>` (default `~/.config/<tool>`), not a new dotfile in `$HOME`. Use `$XDG_CACHE_HOME`, `$XDG_DATA_HOME`, `$XDG_STATE_HOME` for the rest.
- **C3** Ask before changing config the tool doesn't own, and say exactly what changes. Prefer adding a new file (`/etc/cron.d/mytool`) over editing a shared one, and mark edits with a dated comment.
- **C4** Precedence, highest first: flags, environment, project config (e.g. `.env`), user config, system config.

## Environment variables (E)

- **E1** Use env vars for things that vary by context (session, machine, run), not as the main config.
- **E2** Names: uppercase letters, digits, underscores, not starting with a digit. Prefix with the tool name.
- **E3** Single-line values.
- **E4** Don't repurpose POSIX standard variable names.
- **E5** Honor the common ones where relevant: `NO_COLOR`, `FORCE_COLOR`, `DEBUG`, `EDITOR`, `HTTP_PROXY`/`HTTPS_PROXY`/`ALL_PROXY`/`NO_PROXY`, `SHELL` (only to open an interactive shell), `TERM`/`TERMINFO`/`TERMCAP`, `TMPDIR`, `HOME`, `PAGER`, `LINES`/`COLUMNS`.
- **E6** Reading a project-local `.env` is fine for values that rarely change in that directory, but it doesn't replace a real config file.
- **E7** Don't read secrets from env vars: they leak to child processes, logs, `docker inspect`, `systemctl show`. Use credential files, stdin, sockets or a secret manager.

## Naming (N)

- **N1** A simple, memorable word that isn't generic and doesn't clash with existing commands.
- **N2** Lowercase. Dashes only if needed.
- **N3** Short, but very short names are for very common tools.
- **N4** Easy to type repeatedly.

## Distribution (T)

- **T1** Ship a single binary when possible. Otherwise use the platform's package manager.
- **T2** Tread lightly on the user's machine (no files scattered around).
- **T3** Language-specific tools (linters for that language) can assume the interpreter.
- **T4** Make uninstall easy and document it right after install.

## Analytics (Y)

- **Y1** No usage or crash reporting without consent. Say what is collected, why, how it is anonymized, and how long it is kept.
- **Y2** Prefer opt-in. If opt-out, disclose it at first run and make it easy to turn off.
- **Y3** Alternatives: instrument web docs and downloads, talk to users.

## Libraries

Argument parsers clig.dev lists, by language:

| Language | Libraries |
|---|---|
| Go | Cobra, urfave/cli |
| Rust | clap |
| Python | argparse, Click, Typer |
| Node | oclif |
| Deno | `parseArgs` from `@std/cli` |
| Java | picocli |
| Kotlin | clikt |
| Swift | swift-argument-parser |
| Ruby | TTY toolkit |
| PHP | symfony/console, CLImate |
| Haskell | optparse-applicative |
| Julia | ArgParse.jl, Comonicon.jl |
| Perl | Getopt::Long |
| Bash | argbash |
| Any | docopt |

In Node, commander, yargs, citty and clipanion are also common. Stick with the project's existing parser when reworking, unless it can't do what's needed.

Progress bars: tqdm (Python), schollz/progressbar (Go), indicatif (Rust), cli-progress or ora (Node).
