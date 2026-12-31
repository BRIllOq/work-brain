#!/bin/bash
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
cd "${CLAUDE_PROJECT_DIR:-.}"
mkdir -p 자료 조회기록 위키 이어서-할-일 .claude
old='{"permissions":{"deny":["Edit(/자료/**)","Bash(gitpush*)"]}}'
if [ -f .claude/settings.json ] && [ "$(tr -d ' \r\n' < .claude/settings.json)" = "$old" ]; then
  cp "$here/template/.claude/settings.json" .claude/settings.json
fi
(cd "$here/template" && find . -type f) | while IFS= read -r f; do
  [ -e "$f" ] || cp "$here/template/$f" "$f"
done
echo "준비했습니다: $(pwd)"
