#!/bin/bash
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
export CLAUDE_PROJECT_DIR="$work/내 업무" WORK_BRAIN_TODAY=2026-06-15
mkdir -p "$CLAUDE_PROJECT_DIR"; cd "$CLAUDE_PROJECT_DIR" || exit 1
fail=0
run() { out=$(printf '%s' "${2:-{\}}" | bash "$here/scripts/check.sh" "$1" 2>&1); code=$?; }
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: $2 / $3"; fail=1; fi; }
has() { grep -qF -- "$2" "$3" && r=yes || r=no; is "$1" "$r" "$4"; }
wiki=위키/나의-업무.md
run write; is "다른 폴더에서는 아무것도 하지 않음" "$code$out" "0"
bash "$here/scripts/setup.sh" > /dev/null
run write; is "빈 양식은 통과" "$code" 0
echo 원본 > "자료/가 나.md"
run stop; is "맞춰 보지 않은 자료가 있으면 끝내지 못함" "$code" 2
echo '- 가 나.md' >> 위키/목차.md
run stop; is "목차에 적으면 끝남" "$code" 0
line() { printf '# 나의 업무\n\n## 할 일\n\n%s\n' "$1" > "$wiki"; run write; }
line '- 맞음 [자료: 가 나.md | 확인 2026-06-01 | 다시 볼 날 2026-09-01]'; is "바른 문장 통과" "$code" 0
line '- 둘 [자료: 가 나.md | 확인 2026-06-01 | 다시 볼 날 2026-09-01] [본인 확인 2026-06-01 | 다시 볼 날 2026-07-01]'; is "근거 둘 통과" "$code" 0
line '- 모름 [확인 필요]'; is "확인 필요 통과" "$code" 0
line '- 근거 없음'; is "근거 없으면 거절" "$code" 2
line '근거 없는 문단'; is "문단도 거절" "$code" 2
line '- 날짜 없음 [자료: 가 나.md]'; is "날짜 없으면 거절" "$code" 2
line '- 없는 파일 [자료: 없음.md | 확인 2026-06-01 | 다시 볼 날 2026-09-01]'; is "없는 근거 파일 거절" "$code" 2
line '- 먼 날짜 [본인 확인 2026-06-01 | 다시 볼 날 2027-06-01]'; is "먼 날짜 거절" "$code" 2
line '- 앞선 확인 [본인 확인 2026-07-01 | 다시 볼 날 2026-07-20]'; is "앞날의 확인 거절" "$code" 2
line "$(printf '%s\n%s' '- 지남 [본인 확인 2026-05-01 | 다시 볼 날 2026-06-01]' '- 남음 [본인 확인 2026-06-01 | 다시 볼 날 2026-06-15]')"
run prompt
has "지난 문장은 위키에서 빠짐" "- 지남" "$wiki" no
has "지난 문장은 다시-확인에 남음" "- 지남" 위키/다시-확인.md yes
has "당일 문장은 남음" "- 남음" "$wiki" yes
has "제목은 남음" "## 할 일" "$wiki" yes
run prompt; is "다시 돌려도 같음" "$(grep -c -- '- 지남' 위키/다시-확인.md)$out" 1
line '- 근거 없음'
run stop; is "틀린 문장이 있으면 끝내지 못함" "$code" 2
run stop '{"stop_hook_active": true}'; is "두 번째에는 끝남" "$code" 0
has "틀린 문장은 위키에서 빠짐" "- 근거 없음" "$wiki" no
has "틀린 문장은 다시-확인에 남음" "- 근거 없음" 위키/다시-확인.md yes
printf '# 나의 업무\r\n\r\n- 맞음 [본인 확인 2026-06-01 | 다시 볼 날 2026-07-01]\r\n' > "$wiki"
run write; is "Windows 줄바꿈 통과" "$code" 0
echo 내것 > 진행기록.md; bash "$here/scripts/setup.sh" > /dev/null
has "다시 준비해도 쓰던 파일은 그대로" 내것 진행기록.md yes
exit $fail
