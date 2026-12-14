#!/usr/bin/env bash
# Builds the web app from $SOURCE's latest published stable release into <site>.
set -euo pipefail
site="${1:?site directory required}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# GitHub returns 404 when it has no published stable release.
latest_release_tag() {
  local reply
  if reply="$(gh api "repos/$SOURCE/releases/latest" --jq '.tag_name' 2>&1)"; then
    printf '%s\n' "$reply"
  elif [[ "$reply" != *"(HTTP 404)"* ]]; then
    printf '%s\n' "$reply" >&2
    return 1
  fi
}

tag="$(latest_release_tag)"
if [ -z "$tag" ]; then
  echo "No stable FieldCraft release is published yet."
  echo "changed=false" >>"$GITHUB_OUTPUT"
  exit 0
fi
if [[ ! "$tag" =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  echo "Expected a stable FieldCraft release tag, got: $tag" >&2
  exit 1
fi
wanted="$(gh api "repos/$SOURCE/commits/refs/tags/$tag" --jq .sha)"
[[ "$wanted" =~ ^[a-f0-9]{40}$ ]]
echo "wanted: $tag ($wanted)"

if [ -n "${PAGE_URL:-}" ] && [ "${FORCE:-false}" != true ]; then
  live="$(curl -fsSL --max-time 20 "$PAGE_URL/source-commit.txt" 2>/dev/null || true)"
  if [ "$live" = "$wanted" ]; then
    echo "$wanted is already live"
    echo "changed=false" >>"$GITHUB_OUTPUT"
    exit 0
  fi
fi

src="$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/fieldcraft-source.XXXXXX")"
trap 'rm -rf -- "$src"' EXIT
git init --quiet "$src"
git -C "$src" fetch --quiet --depth 1 "https://github.com/$SOURCE.git" "refs/tags/$tag"
if [ "$(git -C "$src" rev-parse 'FETCH_HEAD^{commit}')" != "$wanted" ]; then
  echo "Release tag $tag moved before checkout." >&2
  exit 1
fi
git -C "$src" checkout --quiet --detach "$wanted"
# The release's own web build (.github/workflows/pages.yml, "Build the web app"), served from the
# root of its own domain instead of /fieldcraft/app/. No DWARF: the deployed wasm never uses it, and
# carrying it through wasm-bindgen and wasm-opt runs the build out of memory.
(cd "$src/apps/fieldcraft-web" &&
  CARGO_PROFILE_RELEASE_DEBUG=false trunk build --release --locked --public-url /)

current_tag="$(latest_release_tag)"
if [ "$current_tag" != "$tag" ]; then
  echo "$tag is no longer the latest stable FieldCraft release."
  echo "changed=false" >>"$GITHUB_OUTPUT"
  exit 0
fi
current_commit="$(gh api "repos/$SOURCE/commits/refs/tags/$tag" --jq .sha)"
if [ "$current_commit" != "$wanted" ]; then
  echo "Release tag $tag moved during the build." >&2
  exit 1
fi
mkdir -p "$site"
cp -R "$src"/dist/web/. "$site"/
test -s "$site/index.html"
cp "$here/CNAME" "$site/CNAME"
printf '%s' "$wanted" >"$site/source-commit.txt"
echo "changed=true" >>"$GITHUB_OUTPUT"
