#!/usr/bin/env bash
# Builds the site into _site/: this repository's own files, and the Crazyflie
# project tour (docs/tour/ of joecgo/crazyflie-behavior) at the commit named in
# crazyflie-project-tour.commit. To publish a new version of the tour, change
# that commit. The hikes pages (joecgo/hikes) work the same way, with
# hikes.commit, and are built by that repository's own build.py.
set -euo pipefail
cd "$(dirname "$0")"

commit=$(tr -d '[:space:]' < crazyflie-project-tour.commit)
site=_site
hikes_commit=$(tr -d '[:space:]' < hikes.commit)
tour_source=$(mktemp -d)
hikes_source=$(mktemp -d)
trap 'rm -rf "$tour_source" "$hikes_source"' EXIT

rm -rf "$site"
mkdir -p "$site"

# This repository's files, as committed, except the build's own.
git ls-files -z \
  | grep -zv -e '^\.github/' -e '^build-site\.sh$' -e '^crazyflie-project-tour\.commit$' -e '^hikes\.commit$' -e '^\.gitignore$' \
  | xargs -0 -I{} sh -c 'mkdir -p "$1/$(dirname "$2")" && git show "HEAD:$2" > "$1/$2"' _ "$site" {}

# The tour's files, byte for byte as committed at the pinned commit.
git -C "$tour_source" init -q
git -C "$tour_source" fetch -q --depth 1 https://github.com/joecgo/crazyflie-behavior "$commit"
mkdir -p "$site/crazyflie-project-tour"
git -C "$tour_source" ls-tree -r --name-only FETCH_HEAD docs/tour/ | while read -r path; do
  out="$site/crazyflie-project-tour/${path#docs/tour/}"
  mkdir -p "$(dirname "$out")"
  git -C "$tour_source" show "FETCH_HEAD:$path" > "$out"
done

# The hikes pages, built from their repository at the pinned commit.
git -C "$hikes_source" init -q
git -C "$hikes_source" fetch -q --depth 1 https://github.com/joecgo/hikes "$hikes_commit"
git -C "$hikes_source" checkout -q FETCH_HEAD
python3 "$hikes_source/build.py" "$site/hikes" --pages "$site"

echo "Built $site with the tour at $commit and the hikes pages at $hikes_commit"
