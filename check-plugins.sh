#!/bin/sh
# Compares the plugin tags in plugins.txt with the newest release tag (vX.Y.Z, no pre-releases) of each repository.
#
#   ./check-plugins.sh            report only; exit 1 if any plugin is outdated, 2 on errors
#   ./check-plugins.sh --update   also write the safe updates into plugins.txt: within the same major version, and
#                                 for 0.x only patch releases (in 0.x a minor release may break the settings).
#                                 Other updates are reported as MANUAL and left alone; exit 0 unless errors.
# With --update the changed plugins are listed in $UPDATES_FILE (one "name old -> new" per line) when it is set.
set -eu
cd "$(dirname "$0")"
update=0
case "${1:-}" in
  --update) update=1 ;;
  '') ;;
  *) echo "usage: $0 [--update]" >&2; exit 2 ;;
esac
outdated=0
manual=0
errors=0
tmp="${TMPDIR:-/tmp}/plugins.$$"
# read from a file, not a pipe: the counters must survive the loop
grep -vE '^[[:space:]]*(#|$)' plugins.txt > "$tmp"
cp plugins.txt "$tmp.new"
trap 'rm -f "$tmp" "$tmp.new" "$tmp.sed"' EXIT
[ -n "${UPDATES_FILE:-}" ] && : > "$UPDATES_FILE"

# major / minor / patch of vX.Y.Z
part() { printf '%s\n' "$1" | sed 's/^v//' | cut -d. -f"$2"; }

# newest tag allowed by the update rule for $1 (current tag) among the tags on stdin
newest_allowed() {
  maj=$(part "$1" 1) min=$(part "$1" 2)
  while read -r t; do
    [ "$(part "$t" 1)" = "$maj" ] || continue
    [ "$maj" = 0 ] && [ "$(part "$t" 2)" != "$min" ] && continue
    printf '%s\n' "$t"
  done | sort -t. -k1.2,1n -k2,2n -k3,3n | tail -n 1
}

while read -r name module tag; do
  case "$module" in
    github.com/*/*) ;;
    *) echo "ERROR $name: unexpected module '$module'"; errors=$((errors + 1)); continue ;;
  esac
  case "$tag" in
    v[0-9]*.[0-9]*.[0-9]*) ;;
    *) echo "ERROR $name: tag '$tag' is not vX.Y.Z"; errors=$((errors + 1)); continue ;;
  esac
  if ! tags=$(git ls-remote --tags --refs "https://$module.git" 2>/dev/null); then
    echo "ERROR $name: cannot list tags of $module"; errors=$((errors + 1)); continue
  fi
  releases=$(printf '%s\n' "$tags" | sed -n 's#.*refs/tags/\(v[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)$#\1#p' \
    | sort -t. -k1.2,1n -k2,2n -k3,3n)
  latest=$(printf '%s\n' "$releases" | tail -n 1)
  if [ -z "$latest" ]; then
    echo "ERROR $name: no vX.Y.Z tags in $module"; errors=$((errors + 1)); continue
  fi
  if [ "$latest" = "$tag" ]; then
    echo "ok       $name $tag"; continue
  fi
  outdated=$((outdated + 1))
  allowed=$(printf '%s\n' "$releases" | newest_allowed "$tag")
  if [ "$update" = 1 ] && [ -n "$allowed" ] && [ "$allowed" != "$tag" ]; then
    # the tag column only, on the line of this plugin
    sed "s#^\(${name}[[:space:]][[:space:]]*${module}[[:space:]][[:space:]]*\)${tag}\$#\1${allowed}#" "$tmp.new" > "$tmp.sed"
    mv "$tmp.sed" "$tmp.new"
    echo "UPDATED  $name $tag -> $allowed (https://$module/releases/tag/$allowed)"
    [ -n "${UPDATES_FILE:-}" ] && echo "$name $tag -> $allowed" >> "$UPDATES_FILE"
    tag=$allowed
  fi
  if [ "$latest" != "$tag" ]; then
    if [ "$update" = 1 ]; then
      echo "MANUAL   $name $tag -> $latest (not a safe update: read https://$module/releases/tag/$latest)"
      [ -n "${GITHUB_ACTIONS:-}" ] && echo "::warning title=plugin $name needs a manual update::$tag -> $latest"
      manual=$((manual + 1))
    else
      echo "OUTDATED $name $tag -> $latest (https://$module/releases/tag/$latest)"
      [ -n "${GITHUB_ACTIONS:-}" ] && echo "::warning title=plugin $name outdated::$tag -> $latest"
    fi
  fi
done < "$tmp"
[ "$update" = 1 ] && ! cmp -s "$tmp.new" plugins.txt && cp "$tmp.new" plugins.txt
[ "$errors" -gt 0 ] && exit 2
[ "$update" = 0 ] && [ "$outdated" -gt 0 ] && exit 1
: "$manual"
exit 0
