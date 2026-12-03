#!/usr/bin/env bash
# Request probe: sends bot-style list inputs (param[]=x, GET and POST) to one page per page type and
# reports every answer >= 500. Exit 1 if any. Run against STAGING after a WordPress or plugin update, or after
# a change to query vars or request handling (theme repo rsg-core/inc/request-guard.php, 3 Dec 2026).
#   theme/checks/request-probe.sh https://jfx92wmcr3-staging.onrocket.site
# ~760 requests, 2 at a time (more trips the host's rate limit: 429, retried once), ~6 min. Fatals land in
# ~/rsg-logs/php-errors-staging.log on Rocket.net. Paths below are examples per page type: if one stops
# existing (404 everywhere), swap in another of the same type. PATHS="/a/ /b/" runs a subset. Never against live: each 5xx is a live fatal
# and keeps the rsg-php check DOWN for an hour.
set -uo pipefail
B="${1:?usage: $0 BASE_URL}"; B="${B%/}"; ts=$(date +%s)
case "$B" in *runningshoesguru.com*) echo "refusing: live site (use staging)"; exit 2;; esac
PATHS="${PATHS:-/ /reviews/road/asics-gel-cumulus-28-review/ /reviews/trail/brooks-cascadia-19-review/ /reviews/gps/garmin-forerunner-165/ /comparison/brooks-glycerin-23-vs-asics-nimbus-28/ /top/puma-running-shoes/ /top/ /2025/12/nike-structure-plus-first-look-zoomx-finally-comes-to-stability/ /2023-amazon-prime-day-deals-usa/ /best-running-shoes-wizard/ /reviews/ /reviews/nike/ /reviews/nike/road/ /author/anshoo/ /account /?s=pegasus}"
PARAMS="name both brands shoes_type s s_rev search pagename page paged p cat tag author_name year monthnum day page_id post_type rsg-cw dfs compare alt newsletter_thankyou gender usage cushioning_type stability rockplate water_resistance carbon_plate usage_these_shoes_for wizard_form_submitted sw_trail feed preview attachment"
REQS=$(mktemp); OUT=$(mktemp); trap 'rm -f "$REQS" "$OUT"' EXIT
{ for p in $PATHS; do sep='?'; case "$p" in *\?*) sep='&';; esac
    for k in $PARAMS; do printf 'GET|%s|%s|\n' "$B$p${sep}${k}%5B%5D=x&cb=$ts" "$p ${k}[]"; done
    for k in name s brands shoes_type both search year day; do printf 'POST|%s|%s|%s\n' "$B$p?cb=$ts" "$p ${k}[] (POST)" "${k}[]=x"; done
  done
  printf 'POST|%s|%s|%s\n' "$B/contact-us/?cb=$ts" "/contact-us/ email[] (POST)" "submitted=1&contactName=x&email[]=x&rsgcomments=x"
  printf 'POST|%s|%s|%s\n' "$B/wp-admin/admin-ajax.php" "admin-ajax rsg_vote_comment comment_id[] (POST)" "action=rsg_vote_comment&comment_id[]=x"
} > "$REQS"
one() { IFS='|' read -r m u label body <<< "$1"
  for try in 1 2; do
    if [ "$m" = POST ]; then c=$(curl -s -o /dev/null -m 40 -w '%{http_code}' -X POST --data "$body" "$u"); else c=$(curl -s -o /dev/null -m 40 -w '%{http_code}' "$u"); fi
    [ "$c" = 429 ] && [ $try = 1 ] && { sleep 5; continue; }; break
  done; echo "$c $label"; }
export -f one
xargs -d '\n' -P 2 -I{} bash -c 'one "$@"' _ {} < "$REQS" > "$OUT"
echo "== $(wc -l < "$OUT") requests:"; cut -d' ' -f1 "$OUT" | sort | uniq -c
bad=$(grep -E '^(5[0-9][0-9]|000) ' "$OUT" | sort); [ -n "$bad" ] && { echo "== 5xx / no answer:"; echo "$bad"; exit 1; }
echo "== no 5xx"; exit 0
