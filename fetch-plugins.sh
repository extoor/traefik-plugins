#!/bin/sh
# Downloads plugin sources listed in plugins.txt into ./plugins-local/src/<module>
# (the layout Traefik expects for experimental.localPlugins).
set -eu
cd "$(dirname "$0")"
rm -rf plugins-local
grep -vE '^\s*(#|$)' plugins.txt | while read -r name module tag; do
  dest="plugins-local/src/$module"
  echo "==> $name $module@$tag"
  git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$tag" "https://$module.git" "$dest"
  rm -rf "$dest/.git"
done
du -sh plugins-local/src/*/*/* 2>/dev/null
