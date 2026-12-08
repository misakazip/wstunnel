#!/usr/bin/env bash
# Mirror upstream tags to origin, then select the latest stable version from origin's tags.
set -euo pipefail

upstream=https://github.com/erebe/wstunnel.git
git fetch --no-tags "$upstream" '+refs/tags/*:refs/upstream-tags/*'

# Push only tags origin lacks; tags already on origin (including ones replaced by hand) are kept.
existing=$(git ls-remote --tags --refs origin | awk '{ sub(/^refs\/tags\//, "", $2); print $2 }')
# Ref names cannot contain whitespace or glob characters, so word splitting is safe here.
refspecs=($(
  git for-each-ref --format='%(refname:strip=2)' refs/upstream-tags |
    grep -vxFf <(printf '%s\n' "$existing") |
    sed 's|.*|refs/upstream-tags/&:refs/tags/&|' || true
))
if (( ${#refspecs[@]} )); then
  printf 'Pushing %d upstream tags to origin\n' "${#refspecs[@]}"
  git push origin "${refspecs[@]}"
fi

git fetch --no-tags origin '+refs/tags/*:refs/source-tags/*'
# Select from origin's tags, excluding tags with mismatched versions.
tags=$(bash "$(dirname "${BASH_SOURCE[0]}")/list-upstream-versions.sh")
tag=$(printf '%s\n' "$tags" | tail -n 1)
[[ -n $tag ]] || { printf 'No stable tag found on origin\n' >&2; exit 1; }
sha=$(git rev-parse "refs/source-tags/$tag^{commit}")
printf 'Selected tag: %s (%s)\n' "$tag" "$sha"
if [[ -n ${GITHUB_OUTPUT:-} ]]; then
  printf 'tag=%s\nsha=%s\n' "$tag" "$sha" >> "$GITHUB_OUTPUT"
fi
