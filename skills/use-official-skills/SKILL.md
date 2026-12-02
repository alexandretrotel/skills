---
name: use-official-skills
description: Before writing code or scripts with any framework, library, CLI or SaaS tool (Next.js, uv, Vercel, Stripe, Supabase…), load the agent skill its owner publishes instead of improvising. Use the guidance a tool's owner maintains for agents instead of improvising or keeping your own copy. Before a task, finds the official skill for each tool, app, connector, file format, library, CLI, API or internal process the task touches (skills already loaded, skills shipped by MCP servers or inside installed packages, the vendor's plugin or skill repo, the org's catalog), checks it matches the version in use, and loads it, one-shot by default. In audit mode, reviews user, project and org guidance (CLAUDE.md, AGENTS.md, rules files, local skills, copied skills, plugins) and proposes replacing what duplicates officially maintained skills, keeping only real local decisions. Use this before working with any outside tool, framework, SaaS app or document format, when the user asks for "best practices", "the official way", "is there a skill for X", or to "clean up", "outsource" or "audit" their CLAUDE.md, AGENTS.md, rules or skills. Use it even if the user doesn't mention skills, whenever the tool's own team likely publishes agent guidance.
---

# Use official skills

A tool's owner knows best how to use it and keeps their agent guidance current; guidance you write or copy goes stale with nobody updating it. So use the owner's skill for the task, and keep your own files for what is truly yours (decisions, overrides, internal processes).

"Official" means published by whoever owns the tool, product or process: the vendor for a library, app or format; your organization for internal tools and processes. Anything else is third-party: label it and ask before relying on it.

Two failures: **improvising** when the owner published guidance, and **hoarding**: installing every skill found (~100 tokens of description per skill in every future session), or copying skills that never update.

## Mode 1: before a task

1. **List what this task touches** (not the whole stack): libraries, frameworks, CLIs, APIs, SaaS apps and connectors, file formats, internal tools or processes. For code, the files you'll edit and their imports say what; the manifests give installed versions.

2. **Look for the owner's skill, cheapest channel first.** Stop at the first official match.
   - **Already loaded**: the session's skills and plugins. Connected MCP servers often ship a skill or loader (a `get_*_skill`, `load_*_skill` or `retrieve_skill` tool, or instructions to read a skill first); follow those before the server's other tools.
   - **Shipped with the installed tool**, so it matches the version in use. Run `bash <skill-dir>/scripts/find-shipped.sh` from the project root: it lists `SKILL.md` files inside installed dependencies (npm, Python, Rust, Go, Ruby, PHP). Ecosystem entry points: `npx @tanstack/intent list` (intent-enabled packages), `pnpm approve` (pnpm 12.11+, links approved package skills), `npx skills sync` (npm packages).
   - **The owner's channels**: the harness's plugin or skill catalog (in Claude Code, the plugin marketplace and any skill search tool); the vendor's GitHub org (`npx skills add <org>/<repo> --list`, `npx skills find <tool> --owner <org>`); the vendor's docs, especially AI/agent pages and `llms.txt`. Get the org from the package's `repository` field or the product's domain, not a search result's name.
   - **Your organization's catalog** for internal tools and processes: managed or team plugins, shared skill repos.

3. **Check it before trusting it.** The publisher owns the tool (GitHub org or domain matches). It targets your version, API version, plan or edition: prefer a copy shipped with the installed tool, then one pinned to your version, then the default branch. If it targets another major, say so; `find-evidence` can confirm the details that differ.

4. **Load it, one-shot by default.** Read its `SKILL.md` (or `npx skills use <source>@<skill>`) and follow it for this task. Don't install anything without asking (see Scope).

5. **Report one line per tool**: which skill, from where, suggested scope. None exists: say so in one line and continue.

## Mode 2: audit

Run when asked, or suggest it when mode 1 finds an official skill overlapping guidance the user already keeps.

1. **Collect the guidance** by scope:
   - User: `~/.claude/CLAUDE.md` and other harnesses' global instructions, user skills folders, installed plugins and their settings, skill lockfiles.
   - Project: `CLAUDE.md`, `AGENTS.md`, `GEMINI.md`, `.claude/`, `.agents/skills/`, `.cursor/rules/`, `.github/copilot-instructions.md`, `skills-lock.json`, `package.json` `skills` field.
   - Org: managed plugins and shared catalogs the user can see.

2. **Classify each piece**; find the official source for anything naming an outside tool:

   | Kind | Example | Proposal |
   |---|---|---|
   | Duplicate | "Use Server Components by default" while Vercel publishes React skills | Replace with the official skill; remove the local text |
   | Copy | A skill copied from a vendor repo, or installed as a copy that never updates | Subscribe instead: the vendor's plugin, `skills sync`, or the package-shipped skill |
   | Override | "We use TanStack Router, not the App Router" | Keep, as one line naming what it overrides and why |
   | Own | Commit rules, internal processes, personal preferences | Keep; suggest the org catalog if the team needs it too |
   | Stale | Rules for a version or tool no longer used | Remove, after confirming |

3. **Propose, don't apply.** Per file: what moves out, which official source replaces it (install line and scope), what stays. Apply only what the user approves; never delete without asking. An override must keep its reason, or the official skill will quietly win.

## Scope

| Scope | When | How |
|---|---|---|
| One-shot (default) | Single task, exploring, rare tool, tool not in the project | Read the skill, or `npx skills use` |
| Project | A dependency of this repo; the team benefits; version-tied | Commit it: `npx skills add <source> --skill <name>` (writes `skills-lock.json`), a `package.json` `skills` field with `skills sync`, `pnpm approve`, or the harness's project plugin settings |
| User | A tool used in most of the user's work, not version-tied | The vendor's plugin, else `npx skills add <source> -g` |
| Org | The whole team needs it | Suggest asking an admin to add it to the org catalog |
| Don't add | Already covered, unofficial, unmaintained, wrong version, one-off | Say why in one line |

Prefer subscriptions (auto-updating plugins, package-shipped skills, `skills sync`) over copies, so the owner keeps maintaining it.

`--skill` takes the `name` from the skill's `SKILL.md`, which can differ from its folder (folder `react-best-practices`, name `vercel-react-best-practices`): use the names `npx skills add <source> --list` prints.

## Next

If a detail in the official skill seems wrong for your version, check it with `find-evidence`. If you're not sure what to run, use `pick-skill`.
