#!/bin/sh
# Compares the plugin tags in plugins.txt with the newest release tag (vX.Y.Z, no pre-releases) of each repository.
# Prints one line per plugin; exits 1 if any plugin is outdated (the weekly plugins workflow turns red), 2 on errors.
# Read only: run it locally or in CI, then bump the tag in plugins.txt by hand (read the release notes first).
set -eu
cd "$(dirname "$0")"
outdated=0
errors=0
# read from a file, not a pipe: the counters must survive the loop
grep -vE '^[[:space:]]*(#|$)' plugins.txt > "${TMPDIR:-/tmp}/plugins.$$"
trap 'rm -f "${TMPDIR:-/tmp}/plugins.$$"' EXIT
while read -r name module tag; do
  case "$module" in
    github.com/*/*) ;;
    *) echo "ERROR $name: unexpected module '$module'"; errors=$((errors + 1)); continue ;;
  esac
  if ! tags=$(git ls-remote --tags --refs "https://$module.git" 2>/dev/null); then
    echo "ERROR $name: cannot list tags of $module"; errors=$((errors + 1)); continue
  fi
  latest=$(printf '%s\n' "$tags" | sed -n 's#.*refs/tags/\(v[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)$#\1#p' \
    | sort -t. -k1.2,1n -k2,2n -k3,3n | tail -n 1)
  if [ -z "$latest" ]; then
    echo "ERROR $name: no vX.Y.Z tags in $module"; errors=$((errors + 1))
  elif [ "$latest" = "$tag" ]; then
    echo "ok       $name $tag"
  else
    echo "OUTDATED $name $tag -> $latest (https://$module/releases/tag/$latest)"
    [ -n "${GITHUB_ACTIONS:-}" ] && echo "::warning title=plugin $name outdated::$tag -> $latest"
    outdated=$((outdated + 1))
  fi
done < "${TMPDIR:-/tmp}/plugins.$$"
[ "$errors" -gt 0 ] && exit 2
[ "$outdated" -gt 0 ] && exit 1
exit 0
