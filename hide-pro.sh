#!/bin/sh
set -e

RULE='a[href^="https://itsaplan.dev/pro"][href*="utm_campaign=sidebar"]{display:none!important}'
MARKER='/* hide-pro-patch */'

find /app/apps/web/.next/static -type f -name "*.css" 2>/dev/null | while IFS= read -r f; do
  grep -qF "$MARKER" "$f" || printf "\n%s\n%s\n" "$MARKER" "$RULE" >> "$f"
done

if [ "$#" -eq 0 ]; then
  set -- node apps/web/server.js
fi

exec docker-entrypoint.sh "$@"
