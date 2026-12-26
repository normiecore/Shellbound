#!/bin/bash
# After a failed signing, prints what Apple's servers answered, from the logs Xcode leaves in its own folder. macOS only.
# Only error codes and reasons: the logs also hold tokens and names, and what a workflow prints is public.
set -uo pipefail
find "${TMPDIR:-/tmp}" -maxdepth 3 -name "*.xcdistributionlogs" 2> /dev/null | while read -r logs; do
  echo "== $(basename "$logs"): $(ls "$logs" | tr '\n' ' ')"
  grep -rhoE '"(code|title|detail|status|resultCode|resultString)" ?[:=] ?"?[^",}]{1,250}|HTTP/[0-9.]+ [0-9]{3}|[Ss]tatus ?[Cc]ode"?[:= ]+[0-9]{3}|https://[a-z.]*apple.com/[A-Za-z0-9/_.-]{1,80}' "$logs" |
    grep -vE 'Distribution: |Development: |@' | sort | uniq -c | sort -rn | head -60
done
