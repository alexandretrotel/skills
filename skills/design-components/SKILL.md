---
name: design-components
description: Design and build a new UI component, primitive, block or component library, or audit and rework existing ones, following the components.build specification. Covers classifying the artifact (primitive, component, block, template), composition into Root/Trigger/Content parts, props that extend native HTML attributes and spread last, exported prop types, controlled and uncontrolled state, asChild/Slot and the as prop, data-state and data-slot, cn/tailwind-merge ordering, CVA variants, design tokens (Tailwind or StyleX), accessibility (semantic HTML, ARIA, keyboard maps, focus management, live regions, contrast), documentation, and distribution through a shadcn registry or npm. For a new component it writes the API first, then implements and verifies it. For existing components it greps for violations, reads and renders the real code, reports every gap with evidence and severity, and fixes them without breaking the call sites that depend on the current API. Use this whenever the user wants to create, scaffold, design, review, audit, refactor or "make reusable/accessible/composable" a React (or Vue, Svelte) component, design system, UI kit or registry, mentions components.build, shadcn/ui, Base UI, Radix, React Aria, Headless UI, asChild, Slot, a render prop, CVA, StyleX, compound components, data-slot or a registry.json, or asks how a component's props, parts, state, styling or a11y should look. Use it even if they only ask about one aspect, such as adding a variant or making one component keyboard accessible.
---

# Design components

Build components the way [components.build](https://www.components.build/) describes: composable, accessible by default, customizable, lightweight, transparent. Read the checklist, with rule IDs, in `references/guidelines.md` before designing or reviewing.

There are two ways to fail. **Breaking callers**: an existing component's props, parts, exports and `data-*` attributes are a public API. Renaming a prop, splitting a component or changing an element type needs a deprecation path. **Shallow compliance**: adding `data-slot` everywhere while the menu still can't be used with a keyboard, or adding `asChild` to a child that never spreads props. Judge the component by using it: tab through it, read its markup.

**One-aspect requests** ("add a loading state", "make this accessible", "add a variant"): do that part well and completely, including its ARIA, its `data-*` state and its types. If it changes other behavior, say so in one line. Then list at most five other serious gaps, one plain sentence each, and offer a full review. Don't fix them unasked.

**Rule IDs** (`A4`) go in parentheses, in your bookkeeping and full review reports only. Elsewhere, describe problems in plain words ("the accordion headers are divs, so Tab skips them").

**Reuse the project's stack.** Primitives, styling, state helper, icon set and file layout come from the repo (`components.json`, `package.json`, existing `components/ui`). A Radix codebase stays on Radix; a Tailwind one stays on Tailwind. Only when nothing exists yet, ask once, in one question, with these defaults: primitives **Base UI** (`@base-ui/react`, preferred over Radix); styling **Tailwind** with `cn` and CVA, or **StyleX** for teams that don't want Tailwind. Map the spec's Radix/Tailwind examples to the chosen stack with the equivalents table in the guidelines. Check installed versions of anything you build on (React 18 vs 19 `ref`, Tailwind 3 vs 4, Base UI or Radix package names) with `find-evidence` instead of guessing.

## New component

1. **Classify it** (T1): primitive, component, block, template or utility. That sets the bar: a block takes data through props and stubs domain logic, and a primitive ships no styles. Find the closest existing component in the repo and match its conventions. If a headless primitive already covers the behavior (dialog, menu, combobox, tabs), build on it instead of re-implementing focus and keyboard handling: the project's library, else Base UI.
2. **Write and show the API first.** Renaming a part or prop now costs nothing; later it needs a deprecation cycle. Cover:
   - the parts tree with element per part (`Tabs` → `TabsList` `<div role=tablist>` → `TabsTrigger` `<button role=tab>`…)
   - props per part, with types and defaults
   - controlled and uncontrolled state names (`value`/`defaultValue`/`onValueChange`)
   - `data-state` values and `data-slot` names
   - variants
   - the keyboard map and ARIA wiring
   - where the caller can swap the element (`asChild`, or `render` on Base UI)
   - two or three usage examples

   Check it against the guidelines and explain any deliberate departure.
3. **Implement.** One element per exported part, props typed as `ComponentProps<"el"> & {…}`, the caller's style override applied last (`cn(…, className)`, or `stylex.props(…, style)`), rest props spread last, `ref` reaching the DOM, `data-slot` on every part. Shared state lives in context from Root, merged controlled/uncontrolled with one hook. Variants are declared outside the component (CVA or `stylex.create`), colors come from tokens, and prop types are exported. Write the keyboard map from the APG pattern for the role, not from memory.
4. **Verify.** Run the typecheck and the tests, then run `scripts/audit.sh` on the new files. Render the component (a test, a story or the app) and check the output markup: roles, `aria-*`, `data-state` flipping. Drive it with the keyboard alone. Add tests that cover the keyboard map, both state modes and `asChild`/`render` passing handlers through. If the project documents components, add the page (M1).

## Rework existing components

### 1. Find the components and their contract

Locate the component files and their stack (primitives, styling, state). Find who depends on them: in-repo call sites (grep imports), a published package, a registry, or consumers' copies. That decides how careful each change must be. Note which props, parts, exports and `data-*` attributes callers actually use.

### 2. Probe

```bash
bash <skill-dir>/scripts/audit.sh [path ...]   # e.g. src/components/ui
```

It greps `.tsx`/`.jsx` files for leads tagged with rule IDs:
- clickable divs, positive `tabIndex`, focus outlines removed, zoom blocked, images without `alt`, inputs with only a placeholder
- per-state class props, class strings built without `cn`, interpolated arbitrary values, raw palette colors
- `any`-typed props, components that never spread props or set `data-slot`

Every hit is a lead, not a verdict: read it in context before reporting it. Many violations can't be grepped: read the code, and render the component where possible, for keyboard maps, focus trap and restore, controlled/uncontrolled support, `asChild` children that drop props, multi-element components, context misuse and docs. If the project already runs an a11y linter, run that too.

### 3. Report

Go through every guideline section. Record each gap with evidence (`file:line` or rendered markup), a fix and its rule ID; every finding in the report ends with that ID in parentheses.

```
## Component review: <scope> (<React 19 / Radix / Tailwind 4 / registry>, used by: <call sites, package, registry>)
Summary: N broken · N missing · N polish. Already good: <one line>

### Broken      unusable or unsafe now: not keyboard reachable, no accessible name, focus lost or untrapped,
                caller props/className/handlers silently dropped, asChild child loses behavior
- Accordion headers are divs with onClick: Tab skips them (accordion.tsx:24). Fix: <button aria-expanded>. (A1)
### Missing     no controlled mode, no data-state/data-slot, monolithic API, prop types not exported, no docs
### Polish      naming, token use, variant structure, JSDoc
### Breaking changes needed     each one with its deprecation plan
```

### 4. Fix without breaking anyone

Fix Broken and Missing unless the user asked for a report only. Ask before Polish changes that touch many files.

- **Additive by default.** New parts, `data-*` attributes, `asChild`, a controlled mode next to the existing uncontrolled one and exported types are all safe.
- **Monolith to parts.** Build the compound parts, then keep the old all-in-one API as a thin wrapper composed from them (`<Accordion data=…>` renders Root/Item/Trigger/Content), marked `@deprecated` in its TSDoc with a pointer to the parts, plus a dev-only `console.warn` once. Never remove it in the same change.
- **Renamed or replaced props** (`openClassName` → `data-state` styling, `title` → `heading`) keep working as deprecated aliases, with a dev-only `console.warn` once.
- **Element changes are fixes when they fix a11y** (div → button). Do them, but check that call sites' styles and selectors still match (a `button` brings its own default styles and `type="submit"` inside forms; set `type="button"`). List them in the release notes.
- **Styling.** `className` merging with `cn` can change which class wins for callers who relied on concatenation order. Check the call sites that pass conflicting classes.
- **Update in-repo call sites** only where your change would otherwise break them, and leave the rest on the deprecated path unless asked.

Then rerun the audit, the typecheck and the tests, and re-render. Report before vs after.

## Next

Check the primitive library, Tailwind and React APIs you rely on against the installed versions with `find-evidence`. If the official skill for the stack exists (shadcn, a framework), load it with `use-official-skills`. If you're not sure the component should exist in this shape, run `think-first-principles` first. If you're not sure what to run, use `pick-skill`.
