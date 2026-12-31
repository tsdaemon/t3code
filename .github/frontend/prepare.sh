#!/usr/bin/env bash
# Make a candidate commit in a temporary index. This never moves a branch.
set -euo pipefail
read -r base old < .github/frontend/base
tag=${1:?expected a stable release tag}
stable='^v[0-9]+\.[0-9]+\.[0-9]+$'
[[ $tag =~ $stable && $base =~ $stable && $old =~ ^[0-9a-f]{40}$ ]]
[[ $(git rev-parse "refs/tags/$base^{commit}") == "$old" ]] || {
  echo "The base tag has moved. Check its source before continuing." >&2
  exit 1
}
head=$(git rev-parse HEAD)
if [[ $tag == "$base" ]]; then
  echo "$head"
  exit 0
fi
[[ $(printf '%s\n' "$base" "$tag" | sort -V | tail -1) == "$tag" ]] || {
  echo "Refusing to downgrade $base to $tag" >&2
  exit 1
}
upstream=$(git rev-parse "refs/tags/$tag^{commit}")
# Unexpected fork changes need a decision, otherwise an update would drop them.
git diff --exit-code --name-only "$old" "$head" -- . ':!apps/web' ':!README.md' \
  ':!.github/frontend' ':!.github/workflows' >&2
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_INDEX_FILE="$tmp/index"
git read-tree "$upstream"
git diff --binary "$old" "$head" -- apps/web > "$tmp/web.patch"
git apply --cached --3way --whitespace=error "$tmp/web.patch"
# Do not import upstream deployment workflows into a personal fork.
git restore --source="$head" --staged --ignore-skip-worktree-bits -- \
  README.md .github/frontend .github/workflows
blob=$(printf '%s %s\n' "$tag" "$upstream" | git hash-object -w --stdin)
git update-index --add --cacheinfo 100644,"$blob",.github/frontend/base
git diff-index --cached --check "$upstream" >&2
git commit-tree "$(git write-tree)" -p "$head" -p "$upstream" \
  -m "chore(frontend): follow upstream $tag"
