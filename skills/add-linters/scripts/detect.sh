#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: detect.sh [DIR]" >&2
  echo "Lists the languages and file types in DIR (default: .) and the lint, format, hook and CI tooling already configured." >&2
}

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
esac
dir="${1:-.}"
[ -d "$dir" ] || { echo "detect.sh: not a directory: $dir" >&2; exit 2; }
cd "$dir"

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  files=$(git ls-files --cached --others --exclude-standard)
else
  files=$(find . -type f -not -path '*/node_modules/*' -not -path '*/.git/*' -not -path '*/target/*' -not -path '*/.venv/*' -not -path '*/dist/*' -not -path '*/build/*' | sed 's|^\./||')
fi

echo "== languages (files)"
printf '%s\n' "$files" | awk '
  function lang(f,   b, e) {
    b = f; sub(/.*\//, "", b)
    if (b == "Dockerfile" || b ~ /^Dockerfile\./ || b ~ /\.Dockerfile$/ || b == "Containerfile") return "Dockerfile"
    if (b == "Makefile" || b == "justfile" || b == "Justfile") return "Make/just"
    if (f ~ /^\.github\/workflows\/.*\.ya?ml$/) return "GitHub Actions"
    e = b; if (e !~ /\./) return ""
    sub(/.*\./, "", e)
    if (e ~ /^(ts|tsx|mts|cts)$/) return "TypeScript"
    if (e ~ /^(js|jsx|mjs|cjs)$/) return "JavaScript"
    if (e ~ /^(vue|svelte|astro)$/) return "Vue/Svelte/Astro"
    if (e ~ /^(css|scss|sass|less)$/) return "CSS"
    if (e ~ /^(html|htm)$/) return "HTML"
    if (e ~ /^(py|pyi)$/) return "Python"
    if (e == "ipynb") return "Jupyter"
    if (e == "rs") return "Rust"
    if (e == "go") return "Go"
    if (e ~ /^(yml|yaml)$/) return "YAML"
    if (e == "toml") return "TOML"
    if (e ~ /^(json|jsonc|json5)$/) return "JSON"
    if (e ~ /^(md|mdx|markdown)$/) return "Markdown"
    if (e ~ /^(sh|bash|zsh|ksh)$/) return "Shell"
    if (e == "sql") return "SQL"
    if (e == "php") return "PHP"
    if (e ~ /^(rb|rake|gemspec)$/) return "Ruby"
    if (e ~ /^(kt|kts)$/) return "Kotlin"
    if (e == "swift") return "Swift"
    if (e == "java") return "Java"
    if (e ~ /^(c|h|cc|cpp|cxx|hpp|hh|hxx)$/) return "C/C++"
    if (e == "cs") return "C#"
    if (e ~ /^(ex|exs)$/) return "Elixir"
    if (e == "dart") return "Dart"
    if (e == "lua") return "Lua"
    if (e == "nix") return "Nix"
    if (e ~ /^(tf|tfvars|hcl)$/) return "Terraform/HCL"
    if (e == "proto") return "Protobuf"
    if (e ~ /^(graphql|gql)$/) return "GraphQL"
    if (e == "zig") return "Zig"
    return ""
  }
  { l = lang($0); if (l != "") n[l]++ }
  END { for (l in n) printf "%6d  %s\n", n[l], l }
' | sort -rn

echo
echo "== existing tooling"
patterns='(^|/)(\.?eslint[^/]*|\.prettierrc[^/]*|prettier\.config\.[^/]+|biome\.jsonc?|\.oxlintrc\.json|oxlint\.config\.[^/]+|\.oxfmtrc[^/]*|ultracite\.config\.[^/]+|oxfmt\.config\.[^/]+|knip\.jsonc?|\.knip\.jsonc?|knip\.config\.[^/]+|\.fallowrc[^/]*|fallow\.(toml|json)|react-doctor\.config\.json|tsconfig[^/]*\.json|\.stylelintrc[^/]*|stylelint\.config\.[^/]+|ruff\.toml|\.ruff\.toml|mypy\.ini|\.mypy\.ini|pyrightconfig\.json|ty\.toml|\.flake8|\.pylintrc|setup\.cfg|clippy\.toml|\.clippy\.toml|rustfmt\.toml|\.rustfmt\.toml|deny\.toml|\.golangci\.ya?ml|\.golangci\.toml|\.yamllint(\.ya?ml)?|\.yamlfmt(\.ya?ml)?|\.?ryl\.toml|taplo\.toml|\.taplo\.toml|tombi\.toml|\.markdownlint[^/]*|\.rumdl\.toml|rumdl\.toml|\.shellcheckrc|\.hadolint\.ya?ml|\.sqlfluff|\.sqruff|\.squawk\.toml|mago\.toml|phpstan\.neon(\.dist)?|\.php-cs-fixer[^/]*|\.rubocop\.yml|\.standard\.yml|\.editorconfig|detekt\.yml|\.swiftlint\.yml|\.swift-format|\.clang-format|\.clang-tidy|\.tflint\.hcl|buf\.yaml|\.credo\.exs|analysis_options\.yaml|stylua\.toml|\.stylua\.toml|selene\.toml|_?typos\.toml|\.gitleaks\.toml|\.betterleaks\.toml|zizmor\.ya?ml|\.pre-commit-config\.ya?ml|prek\.toml|lefthook\.ya?ml|\.lefthook\.ya?ml|\.husky/[^/]+|\.lintstagedrc[^/]*|lint-staged\.config\.[^/]+|mise\.toml|\.mise\.toml|\.tool-versions|justfile|Justfile|Makefile|\.github/workflows/[^/]+|\.gitlab-ci\.yml)$'
printf '%s\n' "$files" | grep -E "$patterns" | grep -v -E '(^|/)node_modules/' | sort | head -80 || echo "(none)"

echo
echo "== manifests"
printf '%s\n' "$files" | grep -E '(^|/)(package\.json|pnpm-workspace\.yaml|pyproject\.toml|requirements[^/]*\.txt|Cargo\.toml|go\.mod|composer\.json|Gemfile|build\.gradle(\.kts)?|pom\.xml|Package\.swift|[^/]+\.csproj|mix\.exs|pubspec\.yaml|flake\.nix)$' | grep -v node_modules | sort | head -40 || echo "(none)"

if [ -f package.json ]; then
  echo
  echo "== package.json scripts and lint-related devDependencies"
  if command -v jq >/dev/null 2>&1; then
    jq -r '(.scripts // {} | to_entries[] | "script  \(.key): \(.value)"), ((.devDependencies // {}) + (.dependencies // {}) | to_entries[] | select(.key | test("eslint|prettier|biome|oxlint|oxfmt|tsgolint|tsrs|knip|fallow|react-doctor|stylelint|typescript|husky|lint-staged|lefthook|publint|arethetypeswrong|sherif|markdownlint|ultracite")) | "dep     \(.key)@\(.value)")' package.json
  else
    grep -E '"(lint|format|fmt|check|typecheck)[^"]*"\s*:' package.json || true
  fi
fi
