#!/usr/bin/env bash
# Fills the "Current work" table in README.md with the public repos I
# committed to most recently. Ranked by my latest commit rather than last
# push, so Renovate pushes don't count.
set -euo pipefail

USER_LOGIN="${USER_LOGIN:-RelativeSure}"
OWNERS="${OWNERS:-RelativeSure KubeArchitect}"
LIMIT="${LIMIT:-3}"
# Repos listed by hand elsewhere in the README.
EXCLUDE="${EXCLUDE:-KubeArchitect/circleci-megalinter-orb KubeArchitect/build-docker-images}"
README="${README:-README.md}"

rows=$(
  for owner in $OWNERS; do
    # Skip dot-repos like .github and .trunk; they're config, not projects.
    gh repo list "$owner" --limit 200 --no-archived --source --visibility public \
      --json nameWithOwner,description,url \
      -q '.[] | select(.nameWithOwner | test("/\\.") | not)
              | [.nameWithOwner, (.description // ""), .url] | join("\u001f")'
  done | while IFS=$'\x1f' read -r repo desc url; do
    if [[ " $USER_LOGIN/$USER_LOGIN $EXCLUDE " == *" $repo "* ]]; then continue; fi
    date=$(gh api "repos/$repo/commits?author=$USER_LOGIN&per_page=1" \
      -q '.[0].commit.author.date // empty' 2>/dev/null || true)
    if [ -n "$date" ]; then
      printf '%s\x1f%s\x1f%s\x1f%s\n' "$date" "$repo" "$desc" "$url"
    fi
  done | sort -r | head -n "$LIMIT"
)

if [ -z "$rows" ]; then
  echo "No repos found, leaving README alone" >&2
  exit 0
fi

table=$(
  echo "| Project | What it is | Last commit | Stars |"
  echo "| --- | --- | --- | --- |"
  while IFS=$'\x1f' read -r date repo desc url; do
    name=${repo#*/}
    # First sentence only, and keep pipes from breaking the table.
    desc=$(printf '%s' "$desc" | sed -E 's/([.!?]) .*/\1/; s/\|/\\|/g')
    if [ -z "$desc" ]; then desc="–"; fi
    stars="![](https://img.shields.io/github/stars/$repo?style=flat-square&label=%E2%98%85)"
    echo "| [$name]($url) | $desc | ${date:0:10} | $stars |"
  done <<<"$rows"
)

TABLE="$table" awk '
  /<!-- CURRENT-WORK:START -->/ { print; print ENVIRON["TABLE"]; skip=1; next }
  /<!-- CURRENT-WORK:END -->/   { skip=0 }
  !skip
' "$README" >"$README.tmp"
mv "$README.tmp" "$README"
