#!/bin/bash
# Refreshes every limit file modules/bar/popouts/AIPopout.qml reads. One
# `omp usage` call serves the providers omp reports; zai, opencode-go and
# deepseek query their own endpoints inside their scripts.
SCRIPT_DIR="$(dirname -- "${BASH_SOURCE[0]}")"
PI_BIN="${PI_BIN:-pi}"

RESPONSE=$(timeout 15s "${PI_BIN}" usage --json --redact 2>/dev/null) || RESPONSE=""

for provider in openai-codex zai opencode-go alibaba-token-plan; do
    OMP_USAGE_JSON="${RESPONSE}" PI_BIN="${PI_BIN}" bash "${SCRIPT_DIR}/omp-usage-limits.sh" "${provider}" >/dev/null &
done
bash "${SCRIPT_DIR}/deepseek-limits.sh" >/dev/null &
wait
