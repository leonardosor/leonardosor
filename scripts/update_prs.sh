#!/usr/bin/env bash
# Rebuild the "Recent pull requests" block in README.md from GitHub search.
set -euo pipefail

USER_LOGIN="${USER_LOGIN:-leonardosor}"
SINCE="${SINCE:-2025-01-01}"
SHOW="${SHOW:-8}"   # PRs visible before the "show more" fold

# Drop PRs closed without merging; render one line per PR (gh's built-in jq).
lines=$(gh search prs --author "$USER_LOGIN" --created ">=$SINCE" --visibility public --limit 200 \
  --sort created --order desc \
  --json title,url,state,createdAt,repository --jq '
  map(select(.state != "closed"))
  | .[]
  | (if .state == "merged" then "🟣 Merged" else "🟢 Open" end) as $s
  | (.title | gsub("<"; "&lt;") | gsub("\\["; "(") | gsub("\\]"; ")")) as $t
  | "- \($s) · [\($t)](\(.url)) in **\(.repository.nameWithOwner)** · \(.createdAt[:10])"
')

total=$(grep -c . <<<"$lines" || true)
visible=$(head -n "$SHOW" <<<"$lines")
rest=$(tail -n +"$((SHOW + 1))" <<<"$lines")

block="$visible"
if [ -n "$rest" ]; then
  block+=$'\n\n<details><summary>Show '"$((total - SHOW))"$' more</summary>\n\n'"$rest"$'\n\n</details>'
fi
block+=$'\n\n<sub>'"$total"' pull requests since '"${SINCE:0:4}"' · auto-updated daily</sub>'

BLOCK="$block" "${PYTHON:-python3}" - <<'PY'
import os, re
path = "README.md"
src = open(path, encoding="utf-8").read()
new = re.sub(r"(<!-- PRS:START -->).*?(<!-- PRS:END -->)",
             lambda m: f"{m.group(1)}\n{os.environ['BLOCK']}\n{m.group(2)}",
             src, flags=re.S)
open(path, "w", encoding="utf-8", newline="\n").write(new)
PY
