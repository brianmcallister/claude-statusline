#!/bin/bash
# Claude Code status line: directory, model, context window, subscription usage (5-hour and 7-day).
# rate_limits is absent until the session's first API response; context may be null early on.
exec /usr/bin/jq -r '
  def dim: "\u001b[2m\(.)\u001b[0m";
  def pct: (if . >= 80 then "\u001b[31m" elif . >= 50 then "\u001b[33m" else "\u001b[32m" end) + "\(round)%\u001b[0m";
  def size: if . >= 1000000 then "\(. / 100000 | round / 10)M" else "\(. / 1000 | round)k" end;
  def window($label; $fmt):
    select(.used_percentage != null)
    | "\($label) \(.used_percentage | pct)"
      + (if .resets_at then " " + ("(resets \(.resets_at | strflocaltime($fmt)))" | dim) else "" end);
  [ (.workspace.current_dir // .cwd // empty | sub("(?<x>.)/+$"; "\(.x)") | if . == "/" then . else split("/") | last end),
    (.model.display_name // empty),
    (.context_window // empty
      | "\((.used_percentage // 0) | pct)"
        + (if .context_window_size then "/\(.context_window_size | size)" else "" end)) ]
  + ([ (.rate_limits.five_hour // empty | window("5h"; "%H:%M")),
       (.rate_limits.seven_day // empty | window("7d"; "%a %H:%M")) ]
     | if length == 0 then ["usage: waiting for first response" | dim] else . end)
  | join(" · ")
'
