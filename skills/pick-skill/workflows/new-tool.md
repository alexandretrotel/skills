# New tool from scratch

Takes a CLI, script or small tool from an idea to something you can ship: check that it should exist, check the facts it builds on, design the interface, then build and test it.

## When to use it

When you're about to build a command-line tool or a small utility. The example here is a CLI that syncs dotfiles between machines; swap in your own tool.

If you already know exactly what to build, skip step 1.

## Steps

### 1. Question the tool

With [think-first-principles](../../think-first-principles/). Is a new tool the right answer, or is it a script, a flag on an existing tool, or nothing?

```
/think-first-principles i want to write a cli to sync my dotfiles between machines, is that the right move or is there a simpler way
```

What you get: the real goal, the assumptions behind "write a CLI", two or three options with a recommendation and a cheap test.

### 2. Load the official guidance

With [use-official-skills](../../use-official-skills/). The teams behind your framework, libraries and services often publish agent skills; use theirs instead of improvising.

```
/use-official-skills we're building the dotsync cli in typescript with commander and simple-git
```

What you get: the owner's skill for each tool, loaded for this task, and a suggestion on whether to add it to the project.

### 3. Check what you'll build on

With [find-evidence](../../find-evidence/). Libraries change between versions; check the ones you'll use before writing against them.

```
/find-evidence check the installed version and current API of the arg parser and the git library we'll use
```

What you get: each API you'll call, confirmed against the installed version or its docs, with sources.

### 4. Design and build the interface

With [design-cli](../../design-cli/). Spec first (commands, flags, output, exit codes), then implementation.

```
/design-cli design and build the dotsync cli: push, pull and status subcommands
```

What you get: an interface spec, then a CLI that follows clig.dev: help text, stdout/stderr split, exit codes, `--json`, `--dry-run` where it matters.

### 5. Test it on real input

Run the project's tests and the tool itself against real data, including a failing case. Fix what breaks.
