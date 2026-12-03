#!/usr/bin/env bash
# scripts/ci/changed.sh 시험 — 임시 로컬 저장소. 네트워크·토큰 없음.
#   bash scripts/ci/changed_test.sh
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
changed="$here/changed.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com
export GIT_CONFIG_GLOBAL=/dev/null
git init -q -b main "$tmp/work"
cd "$tmp/work"
mkdir backend
echo code >backend/app.py
git add -A
git commit -qm base
BASE=$(git rev-parse HEAD)

pass=0 fail=0
expect() {  # 이름, 기대 mode, changed.sh 인자...
  local name="$1" want="mode=$2" got; shift 2
  got="$(bash "$changed" "$@" 2>/dev/null)"
  if [ "$got" = "$want" ]; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    echo "실패: $name ($got 기대 $want)"
  fi
}
case_files() {  # 이름, 기대 mode, 바꿀 파일...
  local name="$1" want="$2" f; shift 2
  git checkout -q --detach "$BASE"
  for f in "$@"; do mkdir -p "$(dirname "$f")"; echo change >>"$f"; done
  git add -A
  git commit -qm "$name"
  expect "$name" "$want" "$BASE" HEAD
}

case_files '문서만' docs README.md GLOSSARY.md docs/adr/0001.md docs/diagram.png '한글 문서.md'
case_files '문서+코드' full README.md backend/app.py
case_files '이미지·시험이 보는 md(backend)' full backend/tests/fixture.md
case_files 'workflow 파일' full .github/workflows/pr-check.yml
case_files '.github 의 md' full .github/pull_request_template.md
case_files '그 밖의 파일' full .env.example

git checkout -q --detach "$BASE"
git mv backend/app.py app.md
git commit -qm rename
expect '코드를 md 로 옮김' full "$BASE" HEAD
expect '바뀐 파일 없음' full "$BASE" "$BASE"
expect '모르는 sha' full 0000000000000000000000000000000000000000 HEAD
expect '인자 없음' full

# 기준 브랜치가 앞서 가도 갈라진 뒤의 변경만 본다.
git checkout -q --detach "$BASE"
echo doc >NOTE.md; git add -A; git commit -qm doc; DOC=$(git rev-parse HEAD)
git checkout -q main
echo more >>backend/app.py; git commit -qam ahead
expect '앞서 간 기준' docs main "$DOC"

echo "changed.sh 시험: 통과 $pass, 실패 $fail"
[ "$fail" = 0 ]
