#!/usr/bin/env bash
# Builds the site into _site/: this repository's own files, and the Crazyflie
# project tour (docs/tour/ of joecgo/crazyflie-behavior) at the commit named in
# crazyflie-project-tour.commit. To publish a new version of the tour, change
# that commit.
set -euo pipefail
cd "$(dirname "$0")"

commit=$(tr -d '[:space:]' < crazyflie-project-tour.commit)
site=_site
tour_source=$(mktemp -d)
trap 'rm -rf "$tour_source"' EXIT

rm -rf "$site"
mkdir -p "$site"

# This repository's files, as committed, except the build's own.
git ls-files -z \
  | grep -zv -e '^\.github/' -e '^build-site\.sh$' -e '^crazyflie-project-tour\.commit$' -e '^\.gitignore$' \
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

echo "Built $site with the tour at $commit"
