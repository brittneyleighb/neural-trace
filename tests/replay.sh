#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
script=$PWD/neural-trace.sh
bash_bin=$BASH

# No external tools, AI services or host reports are needed for replay.
run() { PATH=/nonexistent "$bash_bin" "$script" replay "$@"; }

demo=$(run)
[[ $demo == "$(run 4 - -)" ]]
[[ $demo == *'selected=4 baseline=9 remaining=[9 7] (accepted)'* ]]
[[ $demo == *'selected=9 baseline=4 remaining=[7] (silent, used queue)'* ]]
[[ $(run 7 7 99) == *'hint=7 selected=9 baseline=4 remaining=[4] (unavailable, used queue)'* ]]
# An unknown ID at the first tick must preserve both waiting jobs in order.
unknown=$(run 99 7 7)
[[ $unknown == *'tick=0 hint=99 selected=9 baseline=9 remaining=[4 7] (unavailable, used queue)'* ]]
[[ $unknown == *'tick=2 hint=7 selected=4 baseline=7 remaining=[] (unavailable, used queue)'* ]]
if run 4 - >/dev/null 2>&1; then exit 1; fi
if run 4 'bad input' - >/dev/null 2>&1; then exit 1; fi

# Reference by earliest unused position in the original order.
for a in - 9 4 7; do
  for b in - 9 4 7; do
    for c in - 9 4 7; do
      output=$(run "$a" "$b" "$c")
      lines=()
      while IFS= read -r line; do
        lines+=("$line")
      done <<< "$output"
      [[ ${#lines[@]} == 4 ]]
      baseline=(9 4 7)
      used=" "
      tick=0
      for hint in "$a" "$b" "$c"; do
        for candidate in "$hint" 9 4 7; do
          if [[ $candidate != - && $used != *" $candidate "* ]]; then
            break
          fi
        done
        [[ $output == *"tick=$tick hint=$hint selected=$candidate "* ]]
        if [[ $hint == - ]]; then
          reason='silent, used queue'
        elif [[ $hint == "$candidate" ]]; then
          reason=accepted
        else
          reason='unavailable, used queue'
        fi
        used+="$candidate "
        remaining=()
        for id in 9 4 7; do
          if [[ $used != *" $id "* ]]; then
            remaining+=("$id")
          fi
        done
        expected="tick=$tick hint=$hint selected=$candidate baseline=${baseline[tick]} remaining=[${remaining[*]-}] ($reason)"
        if [[ ${lines[tick+1]} != "$expected" ]]; then
          printf 'Hints %s %s %s\nExpected %s\nGot %s\n' "$a" "$b" "$c" "$expected" "${lines[tick+1]}" >&2
          exit 1
        fi
        ((tick+=1))
      done
    done
  done
done
echo "PASS: 64 hint sequences, 192 ordered queues and reasons, demo, unavailable IDs and malformed inputs"
