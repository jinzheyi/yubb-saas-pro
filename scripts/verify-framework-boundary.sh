#!/usr/bin/env bash

# Fails when the future shengyu-core source regains a compile-time dependency
# on a product module. Intended for local use and CI before the repository split.
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
framework_root="${project_root}/shengyu-framework"
pattern='com\.shengyu\.module\.|shengyu-module-(system|platform|infra)-(api|biz)|shengyu-server'

matches=""
if command -v rg >/dev/null 2>&1; then
  matches="$(rg -n --glob '*.java' --glob 'pom.xml' "${pattern}" "${framework_root}" || true)"
else
  matches="$(grep -rnE --include='*.java' --include='pom.xml' "${pattern}" "${framework_root}" 2>/dev/null || true)"
fi

if [[ -n "${matches}" ]]; then
  echo "ERROR: framework-to-business dependency boundary violated:" >&2
  echo "${matches}" >&2
  exit 1
fi

echo "Framework boundary verified: no business module source or Maven references found."
