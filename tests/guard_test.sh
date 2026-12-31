#!/bin/bash
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
export CLAUDE_PROJECT_DIR="$work/자료/내 업무"
mkdir -p "$CLAUDE_PROJECT_DIR/.claude"; cd "$CLAUDE_PROJECT_DIR" || exit 1
printf '{\r\n  "permissions": {\r\n    "deny": ["Edit(/자료/**)", "Bash(git push *)"]\r\n  }\r\n}\r\n' > .claude/settings.json
bash "$here/scripts/setup.sh" > /dev/null
echo 원본 > "자료/가 나.md"
fail=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: $2 / $3"; fail=1; fi; }
try() { printf '%s' "$3" | bash "$here/scripts/guard.sh" > /dev/null 2>&1; is "$1" $? "$2"; }
file() { try "$1" "$2" "{\"tool_name\":\"Write\",\"tool_input\":{\"content\":\"\\\"file_path\\\":\\\"x\\\"\",\"file_path\":\"$3\"}}"; }
cmd() { try "$1" "$2" "{\"cwd\":\"${4:-$CLAUDE_PROJECT_DIR}\",\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"$3\"}}"; }
is "옛 잠금 설정은 새 설정으로 바뀜" "$(grep -c '자료' .claude/settings.json)" 0
file "새 자료 넣기" 0 "$CLAUDE_PROJECT_DIR/자료/새것.md"
file "있는 자료 덮어쓰기" 2 "$CLAUDE_PROJECT_DIR/자료/가 나.md"
file "상대 경로로 덮어쓰기" 2 "자료/가 나.md"
file "Windows 경로로 덮어쓰기" 2 'C:\\Users\\a\\내 업무\\자료\\가 나.md'
file "Windows 경로로 새로 넣기" 0 'C:\\Users\\a\\내 업무\\자료\\새것.md'
file "위키 고치기" 0 "$CLAUDE_PROJECT_DIR/위키/노하우.md"
cmd "자료 읽기" 0 "cat '자료/가 나.md' 2>/dev/null | head"
cmd "cp -n 으로 넣기" 0 "cp -n ~/Downloads/a.pdf 자료/a.pdf"
cmd "그냥 cp" 2 "cp ~/Downloads/a.pdf 자료/a.pdf"
cmd "cp 둘 중 하나만 -n" 2 "cp -n a 자료/a; cp b 자료/b"
cmd "지우기" 2 "rm '자료/가 나.md'"
cmd "옮기기" 2 "mv 자료/a.md /tmp/"
cmd "폴더에 들어가 지우기" 2 "cd 자료 && rm -f a.md"
cmd "자료 안에서 지우기" 2 "rm a.md" "$CLAUDE_PROJECT_DIR/자료"
cmd "덮어쓰는 화살표" 2 "echo x > 자료/a.md"
cmd "제자리 고치기" 2 "sed -i 's/a/b/' 자료/a.md"
cmd "찾아서 지우기" 2 "find 자료 -name '*.md' -delete"
cmd "PowerShell 지우기" 2 "Remove-Item 자료\\\\a.md"
cmd "자료와 상관없는 지우기" 0 "rm 이어서-할-일/a.md" /tmp/x
cmd "자료라는 상위 폴더 안에서 다른 파일 지우기" 0 "rm 이어서-할-일/a.md"
exit $fail
