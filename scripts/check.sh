#!/bin/bash
set -u
mode=$1
input=$(cat)
here=$(cd "$(dirname "$0")/.." && pwd)
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 2
[ -f 위키/목차.md ] && [ -f 위키/나의-업무.md ] || exit 0
today=${WORK_BRAIN_TODAY:-$(date +%F)}
hold=위키/다시-확인.md

scan() {
  LC_ALL=C awk -v today="$today" -v want="$1" '
    function months(day) { return substr(day, 1, 4) * 12 + substr(day, 6, 2) }
    function judge(line,   rest, tag, name, dates, test, due, seen) {
      if (index(line, "[확인 필요]")) return "ok"
      dates = 0
      rest = line
      while (match(rest, /\[[^]]*\]/)) {
        tag = substr(rest, RSTART + 1, RLENGTH - 2)
        rest = substr(rest, RSTART + RLENGTH)
        if (tag !~ /^(자료: |조회: |본인 확인 )/) continue
        if (tag !~ /확인 [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9] \| 다시 볼 날 [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/) return "근거에 날짜가 없음"
        if (tag !~ /^본인 확인 /) {
          name = tag
          sub(/^(자료|조회): /, "", name)
          sub(/ \| 확인 .*$/, "", name)
          test = (tag ~ /^자료: / ? "자료/" : "조회기록/") name
          if ((getline junk < test) < 0) return "근거 파일이 없음: " name
          close(test)
        }
        due = substr(tag, length(tag) - 9)
        seen = tag
        sub(/ \| 다시 볼 날 .*$/, "", seen)
        seen = substr(seen, length(seen) - 9)
        if (seen > today) return "확인 날짜가 오늘보다 뒤임"
        if (months(due) - months(seen) > (tag ~ /^본인 확인 / ? 1 : 3)) return "다시 볼 날이 너무 멂"
        if (due < today) return "expired"
        dates++
      }
      return dates ? "ok" : "근거가 없음"
    }
    { sub(/\r$/, "") }
    /^#/ { head = $0; sub(/^#+ */, "", head) }
    /^#/ || /^[ \t]*$/ { if (want == "keep") print; next }
    {
      state = judge($0)
      if (want == "keep") { if (state == "ok" || (state != "expired" && only == "expired")) print }
      else if (want == "expired" && state == "expired") print "- (" head ") " $0
      else if (want == "bad" && state != "ok" && state != "expired") print FILENAME ": " $0 " <- " state
    }' only="${3:-all}" "$2"
}

pull() {
  local file=$1 what=$2 moved
  moved=$(scan expired "$file")
  [ "$what" = all ] && moved=$(printf '%s\n%s' "$moved" "$(scan bad "$file")" | sed '/^$/d')
  [ -n "$moved" ] || return 0
  printf '\n## %s에 뺀 문장\n\n%s\n' "$today" "$moved" >> "$hold" || exit 2
  scan keep "$file" "$what" > "$file.tmp" && mv "$file.tmp" "$file" || exit 2
  printf '%s\n' "$moved"
}

each() { for f in 위키/나의-업무.md 위키/노하우.md; do [ -f "$f" ] && "$@" "$f" $extra; done; }
unread() {
  find 자료 -type f ! -name '.*' 2>/dev/null | while IFS= read -r f; do
    grep -qF -- "${f#자료/}" 위키/목차.md || printf '%s\n' "${f#자료/}"
  done
}

extra=
case $mode in
  start)
    cat "$here/rules.md"
    ;;
  prompt)
    extra=expired
    moved=$(each pull) || exit 2
    [ -n "$moved" ] && printf '다시 볼 날이 지나 위키에서 뺀 문장입니다. 확인 전에는 사실로 쓰지 마세요.\n%s\n' "$moved"
    new=$(unread)
    [ -n "$new" ] && printf '아직 위키와 맞춰 보지 않은 자료입니다. 먼저 읽고 맞춰 보세요.\n%s\n' "$new"
    ;;
  write)
    bad=$(each scan bad)
    [ -z "$bad" ] && exit 0
    printf '위키에 근거나 날짜가 빠진 문장이 있습니다. 지금 고치세요.\n%s\n' "$bad" >&2
    exit 2
    ;;
  stop)
    bad=$(each scan bad)
    new=$(unread)
    [ -z "$bad$new" ] && exit 0
    if printf '%s' "$input" | grep -q '"stop_hook_active": *true'; then
      extra=all
      each pull > /dev/null || exit 2
      exit 0
    fi
    printf '끝내기 전에 고칠 것이 있습니다.\n%s\n' "$bad" >&2
    [ -n "$new" ] && printf '위키와 맞춰 보고 목차에 적을 자료:\n%s\n' "$new" >&2
    exit 2
    ;;
esac
exit 0
