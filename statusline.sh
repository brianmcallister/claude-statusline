#!/bin/bash
# Claude Code status line: project, model, context window, subscription usage (5-hour and 7-day).
# rate_limits is absent until the session's first API response; context may be null early on.
input=$(cat)
dir=$(/usr/bin/jq -r '.workspace.current_dir // .cwd // empty' <<<"$input")

# Project = root of the main git checkout, so worktrees and subdirectories show the repo's name.
# Outside git, or if the shared git dir isn't a plain .git (submodules), fall back accordingly.
project=$dir
if [ -n "$dir" ] && common=$(git -C "$dir" rev-parse --path-format=absolute --git-common-dir 2>/dev/null); then
  if [ "${common##*/}" = .git ]; then
    project=${common%/.git}
  else
    project=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) || project=$dir
  fi
fi

/usr/bin/jq -r --arg project "$project" '
  def dim: "\u001b[2m\(.)\u001b[0m";
  def pct: (if . >= 80 then "\u001b[31m" elif . >= 50 then "\u001b[33m" else "\u001b[32m" end) + "\(round)%\u001b[0m";
  def size: if . >= 1000000 then "\(. / 100000 | round / 10)M" else "\(. / 1000 | round)k" end;
  def window($label; $fmt):
    select(.used_percentage != null)
    | "\($label) \(.used_percentage | pct)"
      + (if .resets_at then " " + ("(resets \(.resets_at | strflocaltime($fmt)))" | dim) else "" end);
  [ ($project | select(. != "") | sub("(?<x>.)/+$"; "\(.x)") | if . == "/" then . else split("/") | last end),
    (.model.display_name // empty),
    (.context_window // empty
      | "\((.used_percentage // 0) | pct)"
        + (if .context_window_size then "/\(.context_window_size | size)" else "" end)) ]
  + ([ (.rate_limits.five_hour // empty | window("5h"; "%H:%M")),
       (.rate_limits.seven_day // empty | window("7d"; "%a %H:%M")) ]
     | if length == 0 then ["usage: waiting for first response" | dim] else . end)
  | join(" · ")
' <<<"$input"
