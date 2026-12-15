#!/usr/bin/env bash
# 무료 데모(index.html)를 공개 저장소에 푸시하고 GitHub Pages를 켠다.
# 전제: 저장소가 이미 존재해야 한다(연결된 GitHub App 토큰은 저장소 생성 권한이 없음).
#   사용자가 https://github.com/new 에서 resume-checker-demo 를 Public으로 만들어야 함.
set -euo pipefail
REPO="${1:-yh720/resume-checker-demo}"
cd "$(dirname "$0")"

echo "== 1) 원격 확인"
gh repo view "$REPO" --json name,visibility,url --jq '.name, .visibility, .url'

echo "== 2) push"
git branch -M main
if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "https://github.com/${REPO}.git"
else
  git remote add origin "https://github.com/${REPO}.git"
fi
git push -u origin main

echo "== 3) Pages 활성화 (main / root)"
gh api -X POST "repos/${REPO}/pages" \
  -f 'source[branch]=main' -f 'source[path]=/' 2>/dev/null \
  || echo "(이미 켜져 있거나 실패 — 상태를 확인합니다)"
gh api "repos/${REPO}/pages" --jq '.html_url, .status' || true

echo "== 4) HTTP 200 확인 (최대 3분)"
for i in $(seq 1 18); do
  code=$(curl -s -o /dev/null -w '%{http_code}' "https://${REPO%%/*}.github.io/${REPO##*/}/" || true)
  echo "  try $i: HTTP $code"
  [ "$code" = "200" ] && break
  sleep 10
done
curl -s "https://${REPO%%/*}.github.io/${REPO##*/}/" | head -5
