#!/usr/bin/env bash
# BPM 一键门禁（TEST-04）：后端单测 + 前端纯逻辑测试 + 静态检查 + SFC 编译校验 + 前端生产构建
# 用法：bash scripts/ci-bpm-gate.sh
# 可选环境变量：
#   SKIP_BUILD=1         跳过 vite 生产构建
#   BUILD_OUT_DIR=xxx    指定构建输出目录（默认 dist-admin；CI 可用 dist-gate 避免覆盖本地构建产物）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FE_DIR="$ROOT/shengyu-ui/shengyu-ui-admin-vue3"
BUILD_OUT_DIR="${BUILD_OUT_DIR:-dist-admin}"

echo "============================================================"
echo " BPM 企业级门禁 (TEST-04)"
echo "============================================================"

echo ""
echo "==> [1/5] 后端 BPM 单元测试"
if [ -z "${JAVA_HOME:-}" ]; then
  JAVA_HOME_CANDIDATE="$(/usr/libexec/java_home -v 1.8 2>/dev/null || true)"
  if [ -n "$JAVA_HOME_CANDIDATE" ]; then
    export JAVA_HOME="$JAVA_HOME_CANDIDATE"
  fi
fi
(cd "$ROOT" && mvn -o -q -pl shengyu-module-bpm/shengyu-module-bpm-biz test)

echo ""
echo "==> [2/5] 前端纯逻辑测试"
node "$FE_DIR/scripts/bpm-utils.test.mjs"

echo ""
echo "==> [3/5] 静态检查（console.log / v-if=false / 乱码 / System.out）"
bash "$ROOT/scripts/bpm-static-check.sh"

echo ""
echo "==> [4/5] Vue SFC 编译校验"
(cd "$FE_DIR" && node scripts/sfc-check.mjs)

if [ "${SKIP_BUILD:-0}" = "1" ]; then
  echo ""
  echo "==> [5/5] 已跳过前端生产构建（SKIP_BUILD=1）"
else
  echo ""
  echo "==> [5/5] Frontend production build (outDir=$BUILD_OUT_DIR)"
  (cd "$FE_DIR" && node node_modules/vite/bin/vite.js build --mode prod --outDir "$BUILD_OUT_DIR")
fi

echo ""
echo "============================================================"
echo " BPM 门禁全部通过"
echo "============================================================"
