#!/bin/bash
set -u
grep() { LC_ALL=C command grep "$@"; }
sed() { LC_ALL=C command sed "$@"; }
input=$(cat)
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 2
[ -f 위키/목차.md ] && [ -f 위키/나의-업무.md ] || exit 0

deny() { printf '%s\n' "$1" >&2; exit 2; }
field() {
  printf '%s' "$input" | tr '\n' ' ' | grep -oE "\"$1\" *: *\"([^\"\\\\]|\\\\.)*\"" | head -1 |
    sed -E "s/^\"$1\" *: *\"//; s/\"\$//"
}
slashes() { printf '%s' "$1" | sed 's/\\\\/\//g'; }

path=$(slashes "$(field file_path)$(field notebook_path)")
if [ -n "$path" ]; then
  rest="/$path"
  while [ "$rest" != "${rest#*/자료/}" ]; do
    rest=${rest#*/자료/}
    [ -e "자료/$rest" ] && deny "자료에 이미 있는 원본이라 고치거나 덮어쓸 수 없습니다. 새 판이면 날짜를 붙인 새 이름으로 넣고, 고칠 일이면 이어서-할-일에 사본을 만드세요."
  done
  exit 0
fi

command=$(field command)
[ -n "$command" ] || exit 0
inside=no
where=$(slashes "$(field cwd)")
home=$(printf '%s' "${CLAUDE_PROJECT_DIR:-}" | tr '\\' /)
case "${where#"$home"}/" in */자료/*) inside=yes ;; esac
case "$command" in *자료*) ;; *) [ "$inside" = yes ] || exit 0 ;; esac

plain=$(printf '%s' "$command" | sed -E 's/[0-9&]?> *(\/dev\/null|&[0-9]|\$null)//g')
word='(^|[^A-Za-z0-9_-])'
end='([^A-Za-z0-9_-]|$)'
why="자료의 원본을 바꾸거나 지울 수 있는 명령이라 막았습니다. 새 파일은 cp -n 으로 넣으세요. 자료와 상관없는 일이면 명령을 나눠 실행하세요."
printf '%s' "$plain" | grep -qiE "$word(rm|mv|del|erase|rd|rmdir|ren|ri|mi|rni|truncate|shred|unlink|dd|tee|rsync|install|remove-item|move-item|rename-item|clear-content|set-content|add-content|out-file|copy-item|copy|xcopy|robocopy)$end|-delete$end|sed +(-[A-Za-z]* +)*(-[A-Za-z]*i|--in-place)|perl +-[A-Za-z]*i|git +(clean|checkout|restore|reset|stash)" && deny "$why"
printf '%s' "$plain" | grep -q '>' && { [ "$inside" = yes ] || printf '%s' "$plain" | grep -qE '>[^|;&]*자료'; } && deny "$why"
if printf '%s' "$plain" | grep -qE "${word}cp$end"; then
  printf '%s' "$plain" | grep -qE "${word}cp +(-[A-Za-z]+ +)*-[A-Za-z]*n" || deny "$why"
  printf '%s' "$plain" | grep -qE "${word}cp +(-[^ ]+ +)*(-[A-Za-z]*f|--force|--remove-destination)" && deny "$why"
  [ "$(printf '%s' "$plain" | grep -oE "${word}cp$end" | wc -l)" -eq "$(printf '%s' "$plain" | grep -oE "${word}cp +(-[A-Za-z]+ +)*-[A-Za-z]*n" | wc -l)" ] || deny "$why"
fi
exit 0
