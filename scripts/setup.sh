#!/bin/bash
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
cd "${CLAUDE_PROJECT_DIR:-.}"
mkdir -p 자료 조회기록 위키 이어서-할-일 .claude
(cd "$here/template" && find . -type f) | while IFS= read -r f; do
  [ -e "$f" ] || cp "$here/template/$f" "$f"
done
echo "준비했습니다: $(pwd)"
