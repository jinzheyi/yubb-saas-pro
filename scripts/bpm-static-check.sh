#!/usr/bin/env bash
# BPM 静态检查（TEST-05）：console.log / v-if="false" / 乱码注释 清零
# 用法：bash scripts/bpm-static-check.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FE_DIRS=(
  "$ROOT/shengyu-ui/shengyu-ui-admin-vue3/src/views/bpm"
  "$ROOT/shengyu-ui/shengyu-ui-admin-vue3/src/components/flowComponents"
)
BE_DIRS=(
  "$ROOT/shengyu-module-bpm/shengyu-module-bpm-biz/src/main/java"
)

FAIL=0

echo "==> [1/4] 检查前端 console.log"
if grep -rn "console\.log" "${FE_DIRS[@]}" --include="*.vue" --include="*.ts" --include="*.tsx" --include="*.js" --include="*.jsx" >/tmp/bpm-static-console.log 2>/dev/null; then
  cat /tmp/bpm-static-console.log
  echo "FAIL: 发现 console.log 残留"
  FAIL=1
else
  echo "OK: 无 console.log"
fi

echo "==> [2/4] 检查 v-if=\"false\" 死代码"
if grep -rn 'v-if="false"' "${FE_DIRS[@]}" --include="*.vue" >/tmp/bpm-static-viffalse.log 2>/dev/null; then
  cat /tmp/bpm-static-viffalse.log
  echo "FAIL: 发现 v-if=\"false\" 死代码"
  FAIL=1
else
  echo "OK: 无 v-if=\"false\""
fi

echo "==> [3/4] 检查乱码字符（� / 锟斤拷 / 常见 mojibake）"
if grep -rn $'\uFFFD\|锟斤拷\|Ã¤\|Ã¥\|â€™' "${FE_DIRS[@]}" "${BE_DIRS[@]}" --include="*.vue" --include="*.ts" --include="*.tsx" --include="*.js" --include="*.jsx" --include="*.java" --include="*.xml" >/tmp/bpm-static-mojibake.log 2>/dev/null; then
  cat /tmp/bpm-static-mojibake.log
  echo "FAIL: 发现乱码字符"
  FAIL=1
else
  echo "OK: 无乱码字符"
fi

echo "==> [4/4] 检查后端 System.out / printStackTrace"
if grep -rn "System\.out\.print\|\.printStackTrace(" "${BE_DIRS[@]}" --include="*.java" >/tmp/bpm-static-sysout.log 2>/dev/null; then
  cat /tmp/bpm-static-sysout.log
  echo "FAIL: 发现 System.out / printStackTrace"
  FAIL=1
else
  echo "OK: 无 System.out / printStackTrace"
fi

if [ "$FAIL" -ne 0 ]; then
  echo "静态检查未通过"
  exit 1
fi
echo "静态检查通过"
