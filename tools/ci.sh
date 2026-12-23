#!/usr/bin/env bash
# Usage: tools/ci.sh wait            -> waits for the newest run of the iOS workflow and prints its result
#        tools/ci.sh logs <run id>   -> downloads and prints the failing lines of test.log/build.log
set -e
REPO=msh94q-png/tahaddani
TOKEN=$(printf 'protocol=https\nhost=github.com\n\n' | git credential fill 2>/dev/null | sed -n 's/^password=//p')
api() { curl -s -H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" "$@"; }
pyget() { py -c "import json,sys;d=json.load(sys.stdin);$1"; }
case "$1" in
  wait)
    sleep 15
    while true; do
      R=$(api "https://api.github.com/repos/$REPO/actions/runs?per_page=1")
      ST=$(echo "$R" | pyget "r=d['workflow_runs'][0];print(r['id'],r['status'],r['conclusion'],r['name'],r['head_sha'][:7])")
      echo "$ST"
      case "$ST" in *" completed "*) break;; esac
      sleep 45
    done ;;
  logs)
    D=$(mktemp -d)
    ART=$(api "https://api.github.com/repos/$REPO/actions/runs/$2/artifacts" | pyget "print(next(a['archive_download_url'] for a in d['artifacts'] if a['name'] in ('logs','release-logs')))")
    curl -sL -H "Authorization: Bearer $TOKEN" -o "$D/l.zip" "$ART"
    cd "$D" && unzip -qo l.zip && grep -hE "error:|warning: unre|FAIL|failed|Executed|BUILD|ARCHIVE|EXPORT|Upload" *.log | head -60 ;;
esac
