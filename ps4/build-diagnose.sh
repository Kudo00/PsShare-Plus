#!/usr/bin/env bash
# PShare Plus one-command build + diagnostics. SPDX-License-Identifier: GPL-3.0-or-later
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
LOG_DIR="${PSHARE_LOG_DIR:-$ROOT/build/diagnostics-$STAMP}"
mkdir -p "$LOG_DIR"
LOG="$LOG_DIR/build.log"
REPORT="$LOG_DIR/diagnostics.txt"
PHASE=initialization
START="$(date +%s)"

exec > >(tee -a "$LOG") 2>&1
on_exit() {
  rc="$1"
  if [ "$rc" -eq 0 ]; then return 0; fi
  set +e
  {
    echo "PShare Plus build diagnostics"
    echo "UTC: $(date -u -Is)"
    echo "Phase: $PHASE"
    echo "Exit code: $rc"
    echo "Host: $(uname -a 2>&1 || true)"
    echo "Kernel: $(uname -r 2>&1 || true)"
    echo "Compiler: ${CXX:-clang++}"
    echo "OpenOrbis: ${OO_PS4_TOOLCHAIN:-unset}"
    echo "Elapsed seconds: $(( $(date +%s) - START ))"
    echo
    echo "Tool availability:"
    for tool in make python3 sha256sum clang clang++ "${LD:-ld.lld}"; do
      printf '%-12s %s\n' "$tool" "$(command -v "$tool" 2>/dev/null || echo MISSING)"
    done
    echo
    echo "Expected inputs:"
    for path in ps4/main.cpp ps4/sce_sys assets ps4/Makefile ps4/make_gp4.py; do
      if [ -e "$path" ]; then echo "OK      $path"; else echo "MISSING $path"; fi
    done
    echo
    echo "Recent build errors/warnings:"
    grep -Ein 'error:|fatal error:|undefined reference|cannot find|No such file|FAILED|warning:' "$LOG" | tail -100 || true
    echo
    echo "Build output files:"
    find build dist -maxdepth 4 -type f -printf '%p (%s bytes)\n' 2>/dev/null | sort | tail -200 || true
  } > "$REPORT"
  echo
  echo "BUILD FAILED in phase: $PHASE (exit $rc)"
  echo "Diagnostic report: $REPORT"
  echo "Full log: $LOG"
  exit "$rc"
}
trap 'on_exit $?' EXIT

run_phase() { PHASE="$1"; shift; echo; echo "========== $PHASE =========="; "$@"; }

PHASE=preflight
{
  echo "PShare Plus diagnostic build"
  echo "Root: $ROOT"
  echo "Started: $(date -u -Is)"
  echo "Host: $(uname -a)"
  echo "OO_PS4_TOOLCHAIN=${OO_PS4_TOOLCHAIN:-unset}"
} 
for required in ps4/main.cpp ps4/sce_sys assets ps4/Makefile ps4/make_gp4.py; do
  test -e "$required" || { echo "Missing required project input: $required" >&2; false; }
done
command -v make >/dev/null
command -v python3 >/dev/null

run_phase "Python syntax validation" python3 -m py_compile ps4/make_gp4.py
run_phase "HTTP body regression tests" bash ps4/test-body.sh
run_phase "Host build" bash ps4/build-host.sh
run_phase "Service integration tests" python3 ps4/tests/service_integration.py

PHASE="PS4 package build"
: "${OO_PS4_TOOLCHAIN:?OO_PS4_TOOLCHAIN must point to the extracted OpenOrbis PS4 toolchain}"
command -v "${LD:-ld.lld}" >/dev/null || { echo "Required linker not found: ${LD:-ld.lld}" >&2; false; }
test -f "$OO_PS4_TOOLCHAIN/link.x"
test -x "$OO_PS4_TOOLCHAIN/bin/linux/create-fself"
test -x "$OO_PS4_TOOLCHAIN/bin/linux/PkgTool.Core"
make -f ps4/Makefile clean
make -f ps4/Makefile \
  CC="${CC:-clang}" CXX="${CXX:-clang++}" LD="${LD:-ld.lld}" \
  OO_PS4_TOOLCHAIN="$OO_PS4_TOOLCHAIN" pkg

PHASE=artifact verification
mkdir -p dist
shopt -s nullglob
pkgs=(dist/*.pkg)
((${#pkgs[@]} > 0)) || { echo "No .pkg produced in dist/" >&2; false; }
for pkg in "${pkgs[@]}"; do
  test -s "$pkg"
  sha256sum "$pkg"
done > dist/SHA256SUMS
{
  echo "PShare Plus build: SUCCESS"
  echo "UTC: $(date -u -Is)"
  echo "Elapsed seconds: $(( $(date +%s) - START ))"
  echo "Package files:"
  for pkg in "${pkgs[@]}"; do ls -lh "$pkg"; done
  echo "SHA256SUMS:"
  cat dist/SHA256SUMS
} | tee "$REPORT"
echo "Diagnostics and log saved under: $LOG_DIR"
