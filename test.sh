#!/bin/bash
# Feeds sample Claude Code JSON to statusline.sh and compares the output.
cd "$(dirname "$0")" || exit 1
export TZ=UTC LC_ALL=C

failures=0
esc=$'\033'
reset='</>'

# check <description> <json> <expected>
# In the expected text, colors are written as <green>, <yellow>, <red>, <dim> and </>.
check() {
  local actual status
  actual=$(printf '%s' "$2" | ./statusline.sh 2>&1)
  status=$?
  actual=${actual//"${esc}[32m"/<green>}
  actual=${actual//"${esc}[33m"/<yellow>}
  actual=${actual//"${esc}[31m"/<red>}
  actual=${actual//"${esc}[2m"/<dim>}
  actual=${actual//"${esc}[0m"/$reset}
  if [[ $status -eq 0 && $actual == "$3" ]]; then
    echo "ok - $1"
  else
    echo "FAIL - $1 (exit $status)"
    echo "  expected: $3"
    echo "  actual:   $actual"
    failures=$((failures + 1))
  fi
}

waiting='<dim>usage: waiting for first response</>'

check 'full status line' \
  '{"workspace":{"current_dir":"/home/me/ship-skill"},"model":{"display_name":"Opus"},
    "context_window":{"used_percentage":42,"context_window_size":1000000},
    "rate_limits":{"five_hour":{"used_percentage":24,"resets_at":1767278160},
                   "seven_day":{"used_percentage":81,"resets_at":1767743760}}}' \
  'ship-skill · Opus · <green>42%</>/1M · 5h <green>24%</> <dim>(resets 14:36)</> · 7d <red>81%</> <dim>(resets Tue 23:56)</>'

check 'empty input object' '{}' "$waiting"
check 'null context window' '{"cwd":"/tmp/app","context_window":null}' "app · $waiting"
check 'null context percentage counts as zero' \
  '{"context_window":{"used_percentage":null,"context_window_size":200000}}' "<green>0%</>/200k · $waiting"
check 'context without a size' '{"context_window":{"used_percentage":5}}' "<green>5%</> · $waiting"
check 'fractional million context size' \
  '{"context_window":{"used_percentage":5,"context_window_size":1500000}}' "<green>5%</>/1.5M · $waiting"

check 'workspace directory wins over cwd' \
  '{"workspace":{"current_dir":"/a/one"},"cwd":"/a/two"}' "one · $waiting"
check 'root directory' '{"cwd":"/"}' "/ · $waiting"
check 'trailing slashes' '{"cwd":"/a/app//"}' "app · $waiting"
check 'spaces in directory' '{"cwd":"/a/my app"}' "my app · $waiting"

check 'green below 50' '{"rate_limits":{"five_hour":{"used_percentage":49}}}' '5h <green>49%</>'
check 'yellow from 50' '{"rate_limits":{"five_hour":{"used_percentage":50}}}' '5h <yellow>50%</>'
check 'yellow below 80' '{"rate_limits":{"five_hour":{"used_percentage":79}}}' '5h <yellow>79%</>'
check 'red from 80' '{"rate_limits":{"five_hour":{"used_percentage":80}}}' '5h <red>80%</>'
check 'percentages are rounded' '{"rate_limits":{"seven_day":{"used_percentage":12.6}}}' '7d <green>13%</>'
check 'null usage is skipped' \
  '{"rate_limits":{"five_hour":{"used_percentage":null},"seven_day":{"used_percentage":10}}}' '7d <green>10%</>'

if [[ $failures -gt 0 ]]; then
  echo "$failures failed"
  exit 1
fi
echo 'all passed'
