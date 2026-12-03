#!/usr/bin/env bash
# PR 검사가 무엇을 돌릴지 — 바뀐 파일이 전부 문서면 mode=docs, 아니면 mode=full(#64). 「문서」의 정의는 여기 한 곳.
#   scripts/ci/changed.sh <기준 sha> <끝 sha>     # 기준에서 갈라진 뒤(base...head) 바뀐 파일
#
# 문서:     *.md, docs/**
# 문서 아님: backend/**(이미지에 COPY되고 시험이 돈다)·.github/** 아래는 md 라도 full.
#           시험·빌드가 그 밖의 md 를 읽게 되면 아래 case 의 full 줄에 더한다.
# 판정할 수 없으면(sha 없음·git 실패·빈 목록) full.
set -uo pipefail

mode() {
  local files path
  [ -n "${1:-}" ] && [ -n "${2:-}" ] || { echo full; return; }
  # --no-renames: 코드를 md 로 옮긴 것도 옛 경로가 목록에 남는다.
  files="$(git -c core.quotePath=false diff --name-only --no-renames "$1...$2")" || { echo full; return; }
  [ -n "$files" ] || { echo full; return; }
  while IFS= read -r path; do
    case "$path" in
      backend/* | .github/*) echo full; return ;;
      *.md | docs/*) ;;
      *) echo full; return ;;
    esac
  done <<<"$files"
  echo docs
}

echo "mode=$(mode "$@")"
