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

## Traps

- Manifest ranges (`^1.2.0`, `>=3`) are not versions. Always resolve.
- Several versions can be installed at once (hoisting, workspaces, transitive deps). The one imported by the file you're editing is the one that matters.
- Global installs differ from the project's: `npx tool` / `pnpm exec tool` / `uv run tool` run the project's copy; a bare `tool` may run a global one.
- Docs sites usually describe latest. If the installed major is older, the docs may be wrong *for this project*.
- Types can lag behind runtime (`@types/x` vs `x`): check both versions when they're separate packages.
