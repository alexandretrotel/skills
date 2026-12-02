# Component guidelines (from components.build)

A checkable paraphrase of https://www.components.build/, written 2026-12-02. IDs are for citing in review reports. The full spec is at https://www.components.build/llms.txt as Markdown, about 4,300 lines with one front-matter block per chapter: when a rule here seems off or a case isn't covered, grep the matching chapter there instead of loading it all. The spec uses React for its examples but says the principles hold in any framework. Where its sample code differs from the WAI-ARIA Authoring Practices (APG), follow the APG.

## Stack equivalents

The spec's examples use Radix and Tailwind. The rules hold on any stack. Keep the project's stack; when there is none, default to Base UI for primitives and Tailwind or StyleX for styling. Checked against Base UI 1.x and the StyleX docs on 2026-12-02.

| Rule | Radix + Tailwind (spec) | Base UI | StyleX |
|---|---|---|---|
| R1–R3 swap the element | `asChild` + `Slot` | `render={<a />}` or `render={(props, state) => …}`; your own parts use `useRender` + `mergeProps` | n/a |
| D1 state attributes | `data-state="open"` | presence attributes the primitive sets: `data-open`, `data-checked`, `data-active`, `data-disabled`, `data-starting-style`/`data-ending-style`. Use them; don't add a parallel `data-state` | n/a |
| Y2 caller overrides | `className`, merged with `cn()` last | `className` (string or function of state) | a `style?: StyleXStyles<…>` prop passed **last** to `stylex.props(…)`; no `className`/`style` next to a spread `stylex.props` |
| Y3 variants | CVA outside the component | as the styling layer | one `stylex.create` map per variant axis, picked by prop |
| Y4 tokens | CSS variables + `@theme inline` | as the styling layer | `stylex.defineVars` in a `*.stylex.ts` file; themes with `stylex.createTheme` |

## Classify first (T)

- **T1** Name what you're building before designing it. **Primitive**: behavior and a11y, no styling. **Component**: styled and reusable. **Block**: a product use case with its copy. **Page**: one route made of blocks. **Template**: several pages plus routing and providers. **Pattern**: a documented solution, not code. **Utility**: non-visual (hook, class helper, focus scope).
- **T2** Each kind has its own bar. A primitive is headless, has a single responsibility, covers all a11y for its role and almost never breaks. A component has a clear props API, styles you can override, works with keyboard and screen readers, and can be composed. A block takes data through props and stubs domain logic as handlers; it never hides a fetch without a documented adapter. A utility has no side effects and can be tree-shaken.
- **T3** Variants are props on one component (`size`, `variant`), not separate components.

## Composition (C)

- **C1** Split a component that does several jobs into cooperating parts instead of piling up props. An `Accordion data={[...]}` that renders container, trigger and content becomes Root, Item, Trigger and Content.
- **C2** Root owns the shared state and gives it to its parts through context. Parts read that context; they don't receive it by prop drilling.
- **C3** Name parts by convention: `Root`, `Trigger` (starts an action), `Content` (what is shown or hidden), `Header`/`Body`/`Footer`, `Title`/`Description`, plus `Item`, `Portal` and `Overlay` where they apply.
- **C4** Children are the default slot. Named slots are props (`icon`) or subcomponents. Use a render prop only when the parent must own the data and the caller must own all of the markup.
- **C5** A provider documents where it must be placed. A part used outside its Root fails with a clear error instead of rendering silently with default context.

## Props and types (P)

- **P1** One exported component wraps one element. A `Card` with `title`, `description` and `footer` props hard-codes its structure: split it into parts (C1).
- **P2** Props extend the native attributes of the wrapped element, e.g. `React.ComponentProps<"button"> & { variant?: ... }`.
- **P3** Spread the rest props onto the element **last**, so callers can override defaults. Merge `className` with `cn` rather than letting the spread replace it (Y2).
- **P4** `ref` reaches the DOM element. In React 19 `ComponentProps<"x">` already includes `ref`; in React 18 use `forwardRef`. This is not in the spec, but P2/P3 and `asChild` rely on it.
- **P5** Export each prop type as `<ComponentName>Props`.
- **P6** Custom props don't reuse native attribute names with a different meaning: use `heading`, not `title: string`, on a div.
- **P7** Document custom props with JSDoc, including their `@default`.
- **P8** Handlers follow the `on<Thing>Change` naming (`onOpenChange`, `onValueChange`).

## State (S)

- **S1** Stateful components support **both** modes. Uncontrolled: `defaultValue`/`defaultOpen`. Controlled: `value`/`open` plus `onValueChange`/`onOpenChange`.
- **S2** Merge the two modes with a single hook such as `useControllableState`. Radix's is internal but published as `@radix-ui/react-use-controllable-state`, and registries copy it. Don't keep `useState` and an `useEffect` syncing it from props.
- **S3** The change callback also fires in uncontrolled mode.

## Rendering: asChild and as (R)

- **R1** Let callers choose the rendered element so they can keep semantic HTML: `render` on Base UI, `asChild` with Radix `Slot` (merges props, composes handlers, forwards refs) or `as` (a simpler API, no dependency, HTML tags mainly). Prefer `asChild` in a library meant to compose with other components.
- **R2** With `asChild`, the child gets the component's props, data attributes and handlers; both handlers run. The child component must spread props and forward its ref (P3, P4), or the behavior silently disappears.
- **R3** An `asChild` part takes exactly one element child: no fragment, no list, no bare string. Document `asChild` on each part that supports it.
- **R4** A polymorphic `as` is typed with generics (`PolymorphicProps<E>`, props inferred from `E`), never `any`. Its default is the most meaningful element (`nav`, `article`, `h2`), not `div` by reflex.
- **R5** Changing the element keeps the semantics. A non-button that acts as a button gets `role="button"`, `tabIndex={0}` and Enter/Space handling; a dev-mode warning helps. Watch for invalid nesting (a button inside a button, a div inside a p).
- **R6** Pass a stable component to `as`, defined outside render, not created on every render.

## Data attributes (D)

- **D1** Expose visual state as data attributes, not per-state class props (`openClassName`, `classes={{open}}`). Use `data-state="open|closed|active|inactive|on|off"`, `data-disabled`, `data-loading`, `data-orientation`, `data-side`, `data-align`, `data-placeholder`.
- **D2** Each part sets `data-slot="<kebab-case-name>"`, so parents and global CSS can target it (`has-[>[data-slot=x]]`, `[&_[data-slot=x]]`) without depending on element types or internal classes.
- **D3** Slot names are kebab-case, specific (`submit-button`, `card-header`), describe the part's purpose, and avoid styling or implementation words (not `blueButton`, `div-wrapper`, `input`).
- **D4** Split the job three ways. Props: variants, sizes, behavior, handlers. `data-state`: visual and layout state. `data-slot`: identity for targeting.

## Styling and tokens (Y)

- **Y1** Defaults look right with no props, and callers can override every visual choice: no hard-coded styles that `className` can't beat.
- **Y2** Combine classes with `cn()` (`clsx` and `tailwind-merge`) in this order: base, variant, state conditionals, the caller's `className` last. Concatenating strings or using a template literal lets conflicting classes both apply.
- **Y3** Declare variants with CVA (or the equivalent) **outside** the component, with `defaultVariants`, and type them with `VariantProps`.
- **Y4** Colors, radius and spacing come from semantic tokens (`--background`, `--foreground`, `--primary`, `--primary-foreground`, mapped in `@theme inline`, with `.dark` overrides), not raw palette values like `bg-blue-500` or hex codes in component code.
- **Y5** Dynamic values go through CSS variables (`style={{'--x': v}}` plus `bg-[var(--x)]`), never interpolated into class names (`bg-[${color}]` isn't generated).
- **Y6** Pull repeated class groups (focus ring, disabled) into shared constants.
- **Y7** Keep it light: no heavy dependencies for optional features, no needless re-renders. Virtualization stays opt-in.

## Accessibility (A)

- **A1** Use a semantic element first: `<button>`, `<a href>`, `<ul>/<li>`, `<nav>`, `<label>`, `<fieldset>/<legend>`. No `<div onClick>`.
- **A2** Use ARIA only where HTML falls short, without overriding native semantics. Never hide a focusable element from assistive technology.
- **A3** Every interactive element has an accessible name. An icon-only button gets `aria-label` or sr-only text, with the icon `aria-hidden`. Landmarks that repeat get labels (`<nav aria-label>`).
- **A4** Every interactive component declares a keyboard map and implements it. Examples: menus use arrows, Home/End and Escape; tabs use left/right arrows, Home/End and a roving `tabIndex`; anything that opens closes with Escape. Follow the APG pattern for the role.
- **A5** States and relationships are wired up: `aria-expanded`, `aria-controls`, `aria-selected` (tabs and options, not menu items), `aria-checked`, `aria-current`, `aria-invalid` plus `aria-describedby`/`aria-errormessage`, `aria-required`.
- **A6** Focus. Show it with `:focus-visible`, never with a bare `outline: none`. A modal moves focus inside, traps it, closes on Escape, restores focus on close, and sets `role="dialog"`, `aria-modal` and `aria-labelledby`. Portals keep these guarantees (the background becomes inert).
- **A7** Dynamic changes are announced: `role="status"`/`aria-live="polite"` for status, `role="alert"` for errors, `aria-busy` while loading. A progress bar has `role="progressbar"` with its value attributes.
- **A8** Contrast is at least 4.5:1 for text and 3:1 for large text, icons and borders. Never use color as the only signal (add text or an icon).
- **A9** Forms: a persistent `<label>` (a placeholder is not a label). Errors are linked to their field and announced. When a disabled control needs explaining, prefer `aria-disabled` with a description over `disabled`, which removes focus.
- **A10** Touch targets are at least 44×44 px; small icons get an expanded hit area. Never block zoom (no `user-scalable=no` or `maximum-scale=1`).
- **A11** Test with the keyboard and a screen reader. If the project already runs an a11y linter (Ultracite, Biome, oxlint, eslint-plugin-jsx-a11y), run it too.

## Docs (M)

- **M1** Each component page has an overview (what it's for and when to use it), a live demo with its code, a one-command install, a features list, examples (variants, states, composition, responsive behavior, edge cases), a props table (name, type, default, required, description), accessibility notes (keyboard map, ARIA, focus) and a changelog.
- **M2** Examples run and are tested. Docs change in the same change as the code. Breaking changes come with before/after migration code.

## Distribution (N)

- **N1** Pick the channel on purpose. **Registry** (copy the source, e.g. the shadcn CLI): callers own the code and can customize it. **npm**: versioned, managed dependencies, less customization. A **marketplace** (e.g. 21st.dev): hosting and discovery, at the cost of depending on the platform. Offering both a registry and npm is fine.
- **N2** Each registry item carries metadata: `name`, `type` (`registry:component`…), `description`, `dependencies`, `registryDependencies` and `files`. It's served as public JSON with CORS and `Content-Type: application/json`.
- **N3** The npm package has typed `exports` (`types` first), `files: ["dist"]`, `react`/`react-dom` as **peer** dependencies, `prepublishOnly` running the build, and an exported stylesheet if there is one. If it ships Tailwind classes, the README says to add `@source "../node_modules/<pkg>"`.
- **N4** Ship readable code, not a black box: source maps and readable output when published as a package.
