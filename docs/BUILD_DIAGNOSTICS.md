# Build and diagnostics

## One-command build

Run from the repository root on Linux with the OpenOrbis 0.5.4 PS4 toolchain installed:

```bash
OO_PS4_TOOLCHAIN=/absolute/path/to/OpenOrbis/PS4Toolchain \\
  CC=clang-18 CXX=clang++-18 LD=ld.lld-18 \\
  bash ps4/build-diagnose.sh
```

The script runs, in order:

1. Required-input and tool preflight checks.
2. Python syntax validation for the GP4 generator.
3. HTTP-body regression tests.
4. Host build.
5. Service integration tests.
6. Clean PS4 ELF/FSELF/package build.
7. `.pkg` existence and SHA-256 verification.

It records the full console output in `build/diagnostics-<UTC timestamp>/build.log`. On failure it also writes `diagnostics.txt`, including the failed phase, exit code, tool availability, required input checks, matching compiler/linker errors, and generated output inventory. The script preserves the original failing exit code.

## GitHub Actions

The PS4 workflow runs the same script and uploads `PShare-Plus-build-diagnostics` even when the build fails. The package artifact is uploaded only after a successful build. Download the diagnostics artifact from the failed Actions run and inspect `diagnostics.txt` first, then `build.log` for full context.

## Scope of build verification

A successful package build verifies compilation and package construction only. It does not establish that GoldHEN 2.4b18.12 on firmware 13.52 supports runtime behavior, independent background execution, live gameplay capture, or external streaming. Those require tests on the actual console and a separately validated capture/streaming implementation.
