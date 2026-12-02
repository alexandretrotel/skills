# Finding what is installed

The lockfile says what was resolved; the installed package says what is on disk. Use the cheapest command that answers the question, and grep its output instead of printing it all.

## Resolved version

| Ecosystem | Command | Notes |
|---|---|---|
| npm | `npm ls <pkg>` · `node -p "require('<pkg>/package.json').version"` | `require` fails on packages whose `exports` hide `package.json`; read `node_modules/<pkg>/package.json` directly |
| pnpm | `pnpm why <pkg>` · `pnpm ls <pkg> -r --depth 0` | monorepos can resolve different versions per workspace package; check the one you're editing |
| yarn | `yarn why <pkg>` | |
| bun | `bun pm ls \| grep <pkg>` | |
| Deno | `deno info` · `deno.lock` | |
| Python (uv) | `uv pip show <pkg>` · `uv tree --package <pkg>` | run inside the project venv |
| Python (pip) | `python -m pip show <pkg>` · `python -c "import x; print(x.__version__)"` | make sure it's the project's interpreter (`which python`) |
| Poetry | `poetry show <pkg>` | |
| Rust | `cargo tree -i <crate> --depth 0` · `Cargo.lock` | |
| Go | `go list -m <module>` · `go.sum` | |
| Ruby | `bundle info <gem>` | |
| PHP | `composer show <pkg>` | |
| JVM | `./gradlew dependencyInsight --dependency <name>` · `mvn dependency:tree -Dincludes=<g>:<a>` | slow; the lockfile or `gradle.lockfile`, if present, is cheaper |
| .NET | `dotnet list package` | |
| Swift | `Package.resolved` | |
| Dart | `dart pub deps` · `pubspec.lock` | |
| Elixir | `mix deps \| grep <dep>` · `mix.lock` | |
| Homebrew / system | `brew info <f>` · `<tool> --version` | |
| Docker image | `docker image inspect <img> --format '{{.Config.Labels}}'` | tags like `latest` say nothing; check the digest or labels |

## The API itself

| Ecosystem | Where to look |
|---|---|
| JS/TS | `node_modules/<pkg>/package.json` (`types`, `exports`), then the `.d.ts` files it points to. `grep -rn "export declare function name\|name(" node_modules/<pkg>/**/*.d.ts` |
| Python | `python -c "import x, inspect; print(inspect.signature(x.f))"`, `help(x.f)` piped through `head`, or the source under `site-packages/x/` |
| Rust | `~/.cargo/registry/src/*/<crate>-<ver>/src/`, or `cargo doc -p <crate> --no-deps` for a local HTML build |
| Go | `go doc <pkg>.<Symbol>` (versioned by `go.mod`) |
| Ruby | `gem contents <gem>`, `ri Class#method` |
| CLIs | `tool --version`; `tool help <sub>` / `tool <sub> --help`; `man tool`. Some tools print config schemas: `tool config --help`, `tool --print-config`, JSON schemas shipped in the package |
| Config files | The tool's JSON schema (often in the package, or `$schema` URL in the file) lists every valid key and type |

## Reading the source

Resolve the copy that runs, find the entry point, grep, then read a small window around each hit (`grep -n` then `sed -n 'START,ENDp'`).

| Ecosystem | Which copy runs | Entry point / readable source |
|---|---|---|
| JS/TS | `node -p "require.resolve('<pkg>')"` from the directory of the file you're editing (ESM-only packages: `node --input-type=module -e "console.log(import.meta.resolve('<pkg>'))"`) | `exports` / `main` in its `package.json`. Prefer `src/` if shipped; otherwise `*.map` files often embed the original code in `sourcesContent`. Minified `dist/` only: read the repo at the installed tag |
| Python | `python -c "import x; print(x.__file__)"` with the project's interpreter (`uv run python …`) | `__init__.py`, then the module that defines the symbol. One function: `python -c "import inspect, x; print(inspect.getsource(x.f))"` |
| Rust | `cargo metadata --format-version 1 \| jq -r '.packages[] \| select(.name=="<crate>") \| .manifest_path'` | `src/lib.rs`, then the module the symbol is re-exported from |
| Go | `go list -m -f '{{.Dir}}' <module>` | `go doc -src <pkg>.<Symbol>` prints just that symbol's source |
| Ruby | `bundle info <gem> --path` | `lib/<gem>.rb` |
| PHP | `composer show <pkg> --path` | `composer.json` `autoload` → `src/` |
| JVM | sources jar if downloaded (`~/.m2`, `~/.gradle/caches`); else the repo at the tag | |

Greps that answer common questions in a few hundred tokens (adapt names per language):

| Question | Grep for |
|---|---|
| What's the default? | the option name, then its assignment (`= `, `??`, `default:`, `.get("name",`) |
| Why does it throw? | the error message text, or `throw new` / `raise` near the symbol |
| Is it deprecated? | `deprecat` |
| What env vars does it read? | `process.env.` / `os.environ` / `os.getenv` / `std::env::var` |
| Is this option real? | the option name across the package; zero hits usually means this version doesn't support it (check the types too, in case the name is built dynamically) |

Tests and examples shipped in the package (`test/`, `examples/`, doctests) show real usage of the installed version.

## Traps

- Manifest ranges (`^1.2.0`, `>=3`) are not versions. Always resolve.
- Several versions can be installed at once (hoisting, workspaces, transitive deps). The one imported by the file you're editing is the one that matters.
- Global installs differ from the project's: `npx tool` / `pnpm exec tool` / `uv run tool` run the project's copy; a bare `tool` may run a global one.
- Docs sites usually describe latest. If the installed major is older, the docs may be wrong *for this project*.
- Types can lag behind runtime (`@types/x` vs `x`): check both versions when they're separate packages.
