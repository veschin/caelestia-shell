---
id: handoff
kind: guide
---

# Handoff

## State

- **Branch**: likely `main` or a feature branch (check `git branch --show-current`).
- **HEAD**: `22e81928` (feat: vpn status popup with shield badge and centered grid).
- **Build system**: CMake + Nix. Three modules: `extras`, `plugin`, `shell`.
- **No test suite**: CI runs format (`clang-format`) and lint (`qml-lint-conventions.py`) only.
- **docs/llm/**: Bootstrap complete. 7 specs + index + this handoff + validate.sh.
- **AGENTS.md**: Exists at repo root with llm-docs hooks.

## Negatives

- No automated tests exist. Verification is manual (build + run + visual).
- No `90_lessons.md` -- no real post-mortem incidents identified in git history.
- The LSP errors visible in the editor for `plugin/src/` and `extras/` are
  false positives -- they come from missing Qt include paths in the LSP
  config, not from actual build errors.

## Next

Three concrete options for the next session:

- **Path A -- Refine specs (~30min)**: Read through each spec against the
  actual code. Add code snippets for the most important contracts (e.g.,
  `GlobalConfig` property macro, `DrawerVisibilities` state machine). Verify
  `touches:` paths are accurate.

- **Path B -- Add a domain spec for a specific module (~1h)**: Pick a complex
  module (e.g., `drawers/` or `controlcenter/`) and write a dedicated
  `NN_<module>.md` spec covering its internal structure, state management,
  and integration points.

- **Path C -- Devlog for this session (~15min)**: Write a `devlog/01_bootstrap.md`
  capturing what was surveyed and what decisions were made during bootstrap.

## Read order

1. This file (`handoff.md`)
2. [10_scope.md](10_scope.md) -- understand boundaries
3. [20_architecture.md](20_architecture.md) -- understand layers
4. The specific spec for the area you're working on

## Smoke test

```sh
# Build (from repo root, requires Qt6 + dependencies)
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/
cmake --build build
# Expected: build succeeds with 0 errors.

# Lint and format
python scripts/qml-lint-conventions.py
# Expected: passes (check CI for current status).

# Docs validation
cd docs/llm && ./validate.sh
# Expected: "OK: N links valid across 8 docs"
```

## Agent errors

None this session. First bootstrap of `docs/llm/`.
