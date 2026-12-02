# Project guidance

## React best practices
- Prefer function components and hooks; never write class components
- Always pass a stable `key` when rendering lists; never use the array index
- Keep `useEffect` dependency arrays complete; don't silence the lint rule
- Derive values during render instead of syncing them with `useEffect` + `useState`
- Lift state up only as far as needed; colocate state with the component that uses it
- Wrap expensive child trees in `React.memo` only after measuring
- Use composition (children, slots) before adding boolean props
- Avoid barrel files; import from the module directly
- Load heavy components with `React.lazy` and `Suspense`
- Fetch data in parallel; avoid request waterfalls

## Routing
- We use TanStack Router with file-based routes in `src/routes/`, not React Router. Never add react-router-dom.

## Commits
- Conventional Commits, scope = folder name, lowercase subject, no period.
