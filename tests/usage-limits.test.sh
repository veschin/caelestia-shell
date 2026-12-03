#!/bin/bash
# usage-limits.test.sh - offline tests for the AI usage-limit helpers in
# assets/ that feed modules/bar/popouts/AIPopout.qml:
#   omp-usage-limits.sh  omp report mapping, the direct zai/opencode-go quota
#                        endpoints, and the last-known-good cache with expiry
#   deepseek-limits.sh   DeepSeek balance
#
# Every test runs in a sandboxed HOME with fake `pi` and `curl` on PATH, so no
# network, real key or real cache is touched.

ASSETS="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../assets" && pwd)"
LIMITS="${ASSETS}/omp-usage-limits.sh"
DEEPSEEK="${ASSETS}/deepseek-limits.sh"

PASS=0
FAIL=0

assert_eq() {
    local label="${1}" expected="${2}" actual="${3}"
    if [[ "${expected}" == "${actual}" ]]; then
        echo "  PASS  ${label}"
        PASS=$((PASS + 1))
    else
        echo "  FAIL  ${label}"
        echo "        expected: ${expected}"
        echo "        actual:   ${actual}"
        FAIL=$((FAIL + 1))
    fi
}

# assert_jq <label> <expected> <json text> <jq filter>
assert_jq() {
    local actual
    actual=$(printf '%s' "${3}" | jq -r "${4}")
    assert_eq "${1}" "${2}" "${actual}"
}

# assert_file <label> <expected> <json file> <jq filter>
assert_file() {
    local actual
    actual=$(jq -r "${4}" "${3}")
    assert_eq "${1}" "${2}" "${actual}"
}

# json_file <json text>: a temp file holding that JSON
json_file() {
    local file
    file=$(mktemp)
    printf '%s\n' "${1}" >"${file}"
    echo "${file}"
}

# ---------------------------------------------------------------------------
# Fixtures: upstream payload shapes
# ---------------------------------------------------------------------------

# openai-codex: 73 % 5-hour window, 11 % 7-day window, plan "plus".
VALID_OMP_JSON=$(
    cat <<'END_JSON'
{
  "reports": [
    {
      "provider": "openai-codex",
      "limits": [
        {"id": "openai-codex:primary", "label": "5 hours",
         "window": {"id": "5h", "resetsAt": 1783681863000},
         "amount": {"used": 73, "limit": 100, "usedFraction": 0.73, "unit": "percent"}},
        {"id": "openai-codex:secondary", "label": "7 days",
         "window": {"id": "7d", "resetsAt": 1784268663000},
         "amount": {"used": 11, "limit": 100, "usedFraction": 0.11, "unit": "percent"}}
      ],
      "metadata": {"planType": "plus"}
    }
  ]
}
END_JSON
)

# Post-transition Codex output: weekly-only pools with model qualifiers.
WEEKLY_CODEX_OMP_JSON=$(
    cat <<'END_JSON'
{
  "reports": [
    {
      "provider": "openai-codex",
      "limits": [
        {"id": "openai-codex:primary", "label": "7 days",
         "window": {"id": "7d", "resetsAt": 1784540853000}, "amount": {"usedFraction": 0.16}},
        {"id": "openai-codex:spark:primary", "label": "7 days (Spark)",
         "window": {"id": "7d", "resetsAt": 1784550129000}, "amount": {"usedFraction": 0}},
        {"id": "openai-codex:image:primary", "label": "Image generation",
         "window": {"id": "7d", "resetsAt": 1784553729000}, "amount": {"usedFraction": 0.22}}
      ],
      "metadata": {"planType": "prolite"}
    }
  ]
}
END_JSON
)

# omp with no report for the provider: what 19.4.1 returns for zai.
EMPTY_OMP_JSON='{"reports":[]}'

# GET https://api.z.ai/api/monitor/usage/quota/limit
ZAI_QUOTA_JSON='{"code":200,"data":{"limits":[
  {"type":"TIME_LIMIT","unit":5,"number":1,"percentage":0,"nextResetTime":1798906242998,
   "usageDetails":[{"modelCode":"search-prime"},{"modelCode":"web-reader"},{"modelCode":"zread"}]},
  {"type":"TOKENS_LIMIT","unit":3,"number":5,"percentage":1,"nextResetTime":1796294710703},
  {"type":"TOKENS_LIMIT","unit":6,"number":1,"percentage":20,"nextResetTime":1796832642984}],
  "level":"max"},"success":true}'

# GET https://opencode.ai/zen/go/v1/usage
OPENCODE_USAGE_JSON='{"usage":{
  "rolling":{"status":"ok","percent":0,"resetsAt":"2026-12-03T10:51:16.766Z"},
  "weekly":{"status":"ok","percent":40,"resetsAt":"2026-12-07T00:00:00.000Z"},
  "monthly":{"status":"ok","percent":20,"resetsAt":"2027-01-01T07:04:46.000Z"}}}'

DEEPSEEK_DEPLETED_JSON='{"is_available":false,"balance_infos":[{"currency":"USD","total_balance":"-0.00"}]}'
DEEPSEEK_POSITIVE_JSON='{"is_available":true,"balance_infos":[{"currency":"USD","total_balance":"5.25"}]}'

ZAI_CACHE_JSON='{"limits":[{"label":"ZAI Weekly Token Quota","utilization":20,"resets_at":"2026-12-09T16:10:42Z"}],"subscription":"max","service":"zai"}'
DEEPSEEK_CACHE_JSON="{\"limits\":[{\"label\":\"Balance\",\"utilization\":0,\"resets_at\":\"\",\"text\":\"\$5.25\"}],\"service\":\"deepseek\"}"

# ---------------------------------------------------------------------------
# Tests
# ---------------------------------------------------------------------------

# Contract: an omp report maps to limits with window labels, ISO resets and plan.
test_codex_from_omp() {
    echo "=== Test: omp report -> codex limits ==="
    export OMP_FIXTURE
    OMP_FIXTURE="$(json_file "${VALID_OMP_JSON}")"

    local out
    out=$(bash "${LIMITS}" openai-codex)

    assert_jq "limit count" "2" "${out}" '.limits | length'
    assert_jq "5h label" "5 hours" "${out}" '.limits[0].label'
    assert_jq "5h utilization" "73" "${out}" '.limits[0].utilization'
    assert_jq "5h reset" "2026-07-10T11:11:03Z" "${out}" '.limits[0].resets_at'
    assert_jq "7d label" "7 days" "${out}" '.limits[1].label'
    assert_jq "7d utilization" "11" "${out}" '.limits[1].utilization'
    assert_jq "7d reset" "2026-07-17T06:11:03Z" "${out}" '.limits[1].resets_at'
    assert_jq "subscription" "plus" "${out}" '.subscription'
    assert_jq "service" "codex" "${out}" '.service'
    assert_file "cache file written" "codex" "${HOME}/.cache/codex-limits.json" '.service'
}

# Contract: every Codex pool keeps its model qualifier.
test_codex_weekly_pools() {
    echo "=== Test: weekly Codex pools keep their labels ==="
    export OMP_FIXTURE
    OMP_FIXTURE="$(json_file "${WEEKLY_CODEX_OMP_JSON}")"

    local out
    out=$(bash "${LIMITS}" openai-codex)

    assert_jq "limit count" "3" "${out}" '.limits | length'
    assert_jq "weekly label" "7 days" "${out}" '.limits[0].label'
    assert_jq "weekly utilization" "16" "${out}" '.limits[0].utilization'
    assert_jq "Spark label" "7 days (Spark)" "${out}" '.limits[1].label'
    assert_jq "Spark utilization" "0" "${out}" '.limits[1].utilization'
    assert_jq "image label" "Image generation" "${out}" '.limits[2].label'
    assert_jq "image utilization" "22" "${out}" '.limits[2].utilization'
    assert_jq "subscription" "prolite" "${out}" '.subscription'
}

# Contract: a missing report is an error, persisted so a stale file cannot linger.
test_no_report_is_an_error() {
    echo "=== Test: missing omp report -> persisted error ==="
    export OMP_FIXTURE
    OMP_FIXTURE="$(json_file "${EMPTY_OMP_JSON}")"

    local out
    out=$(bash "${LIMITS}" alibaba-token-plan)

    assert_jq "error" "no usage report" "${out}" '.error'
    assert_jq "service" "alibaba-token-plan" "${out}" '.service'
    assert_file "error persisted" "no usage report" "${HOME}/.cache/alibaba-token-plan-limits.json" '.error'
}

# Contract: omp itself failing is reported as such.
test_omp_failure() {
    echo "=== Test: omp failure -> error ==="
    local out
    out=$(bash "${LIMITS}" openai-codex)

    assert_jq "error" "omp usage failed" "${out}" '.error'
    assert_jq "service" "codex" "${out}" '.service'
}

# Contract: zai is read from the quota endpoint when omp has no report for it.
test_zai_direct() {
    echo "=== Test: zai quota endpoint ==="
    export OMP_FIXTURE OMP_TOKEN CURL_FIXTURE
    OMP_FIXTURE="$(json_file "${EMPTY_OMP_JSON}")"
    OMP_TOKEN="fake-zai-key"
    CURL_FIXTURE="$(json_file "${ZAI_QUOTA_JSON}")"

    local out
    out=$(bash "${LIMITS}" zai)

    assert_jq "limit count" "3" "${out}" '.limits | length'
    assert_jq "5h first" "ZAI 5 Hours Token Quota" "${out}" '.limits[0].label'
    assert_jq "5h utilization" "1" "${out}" '.limits[0].utilization'
    assert_jq "5h reset" "2026-12-03T10:45:10Z" "${out}" '.limits[0].resets_at'
    assert_jq "weekly label" "ZAI Weekly Token Quota" "${out}" '.limits[1].label'
    assert_jq "weekly utilization" "20" "${out}" '.limits[1].utilization'
    assert_jq "zread label" "ZAI Zread Quota" "${out}" '.limits[2].label'
    assert_jq "subscription" "max" "${out}" '.subscription'
    assert_jq "service" "zai" "${out}" '.service'
}

# Contract: OpenCode Go is read from the usage endpoint when omp has no report.
test_opencode_go_direct() {
    echo "=== Test: OpenCode Go usage endpoint ==="
    export OMP_FIXTURE OMP_TOKEN CURL_FIXTURE
    OMP_FIXTURE="$(json_file "${EMPTY_OMP_JSON}")"
    OMP_TOKEN="fake-oc-token"
    CURL_FIXTURE="$(json_file "${OPENCODE_USAGE_JSON}")"

    local out
    out=$(bash "${LIMITS}" opencode-go)

    assert_jq "limit count" "3" "${out}" '.limits | length'
    assert_jq "5h label" "5 Hour limit" "${out}" '.limits[0].label'
    assert_jq "5h reset" "2026-12-03T10:51:16Z" "${out}" '.limits[0].resets_at'
    assert_jq "weekly label" "Weekly limit" "${out}" '.limits[1].label'
    assert_jq "weekly utilization" "40" "${out}" '.limits[1].utilization'
    assert_jq "monthly utilization" "20" "${out}" '.limits[2].utilization'
    assert_jq "subscription" "OpenCode Go" "${out}" '.subscription'
    assert_jq "service" "opencode-go" "${out}" '.service'
}

# Contract: OpenCode Go is all-or-nothing; a partial payload is no report.
test_opencode_go_partial_payload() {
    echo "=== Test: OpenCode Go partial payload -> error ==="
    export OMP_FIXTURE OMP_TOKEN CURL_FIXTURE
    OMP_FIXTURE="$(json_file "${EMPTY_OMP_JSON}")"
    OMP_TOKEN="fake-oc-token"
    CURL_FIXTURE=$(mktemp)
    echo '{"usage":{"weekly":{"status":"ok","percent":40,"resetsAt":"2026-12-07T00:00:00.000Z"}}}' >"${CURL_FIXTURE}"

    local out
    out=$(bash "${LIMITS}" opencode-go)

    assert_jq "error" "no usage report" "${out}" '.error'
    assert_jq "service" "opencode-go" "${out}" '.service'
}

# Contract: a fresh last-known-good cache survives a failed refresh untouched.
test_fresh_cache_survives_failure() {
    echo "=== Test: fresh cache survives a failed refresh ==="
    export OMP_FIXTURE
    OMP_FIXTURE="$(json_file "${EMPTY_OMP_JSON}")"
    echo "${ZAI_CACHE_JSON}" >"${HOME}/.cache/zai-limits.json"

    local out
    out=$(bash "${LIMITS}" zai)

    assert_jq "cache served" "20" "${out}" '.limits[0].utilization'
    assert_jq "no error" "null" "${out}" '.error'
    assert_file "cache file untouched" "false" "${HOME}/.cache/zai-limits.json" 'has("error")'
}

# Contract: a cache older than USAGE_CACHE_MAX_AGE is replaced by the error,
# so the widget never shows week-old numbers as current.
test_stale_cache_expires() {
    echo "=== Test: stale cache is replaced by the error ==="
    export OMP_FIXTURE
    OMP_FIXTURE="$(json_file "${EMPTY_OMP_JSON}")"
    echo "${ZAI_CACHE_JSON}" >"${HOME}/.cache/zai-limits.json"
    touch -d "2 hours ago" "${HOME}/.cache/zai-limits.json"

    local out
    out=$(bash "${LIMITS}" zai)

    assert_jq "error" "no usage report" "${out}" '.error'
    assert_file "cache replaced" "no usage report" "${HOME}/.cache/zai-limits.json" '.error'
}

# Contract: the DeepSeek balance is shown as dollars, depleted or not.
test_deepseek_balance() {
    echo "=== Test: DeepSeek balance ==="
    export DEEPSEEK_API_KEY CURL_FIXTURE
    DEEPSEEK_API_KEY="fake"

    local out
    CURL_FIXTURE="$(json_file "${DEEPSEEK_DEPLETED_JSON}")"
    out=$(bash "${DEEPSEEK}")
    assert_jq "depleted text" "\$0.00" "${out}" '.limits[0].text'
    assert_jq "depleted gauge" "100" "${out}" '.limits[0].utilization'

    CURL_FIXTURE="$(json_file "${DEEPSEEK_POSITIVE_JSON}")"
    out=$(bash "${DEEPSEEK}")
    assert_jq "positive text" "\$5.25" "${out}" '.limits[0].text'
    assert_jq "positive gauge" "0" "${out}" '.limits[0].utilization'
    assert_jq "service" "deepseek" "${out}" '.service'
}

# Contract: DeepSeek failures fall back to a fresh cache, else to an error.
test_deepseek_failures() {
    echo "=== Test: DeepSeek failures ==="
    export DEEPSEEK_API_KEY
    local out

    DEEPSEEK_API_KEY=""
    out=$(bash "${DEEPSEEK}")
    assert_jq "no key" "no deepseek key" "${out}" '.error'

    echo "${DEEPSEEK_CACHE_JSON}" >"${HOME}/.cache/deepseek-limits.json"
    DEEPSEEK_API_KEY="fake"
    out=$(bash "${DEEPSEEK}")
    assert_jq "api down serves fresh cache" "\$5.25" "${out}" '.limits[0].text'

    touch -d "2 hours ago" "${HOME}/.cache/deepseek-limits.json"
    out=$(bash "${DEEPSEEK}")
    assert_jq "api down expires stale cache" "deepseek api failed" "${out}" '.error'
}

# ---------------------------------------------------------------------------
# Main - each test runs in its own sandboxed HOME
# ---------------------------------------------------------------------------

run_test() {
    local fn="${1}" td
    td=$(mktemp -d)
    cat >"${td}/pi" <<'SCRIPT'
#!/bin/bash
# fake omp: `usage` prints $OMP_FIXTURE, `token` prints $OMP_TOKEN
if [ "${1:-}" = "usage" ] && [ -n "${OMP_FIXTURE:-}" ]; then
    cat "${OMP_FIXTURE}"
elif [ "${1:-}" = "token" ] && [ -n "${OMP_TOKEN:-}" ]; then
    echo "${OMP_TOKEN}"
else
    exit 1
fi
SCRIPT
    cat >"${td}/curl" <<'SCRIPT'
#!/bin/bash
# fake curl: prints $CURL_FIXTURE, or fails like a dead endpoint
if [ -n "${CURL_FIXTURE:-}" ]; then
    cat "${CURL_FIXTURE}"
else
    exit 7
fi
SCRIPT
    chmod +x "${td}/pi" "${td}/curl"
    unset OMP_FIXTURE OMP_TOKEN CURL_FIXTURE OMP_USAGE_JSON DEEPSEEK_API_KEY
    export HOME="${td}/home" PATH="${td}:${PATH}"
    mkdir -p "${HOME}/.cache"
    "${fn}"
    rm -rf "${td}"
}

run_test test_codex_from_omp
run_test test_codex_weekly_pools
run_test test_no_report_is_an_error
run_test test_omp_failure
run_test test_zai_direct
run_test test_opencode_go_direct
run_test test_opencode_go_partial_payload
run_test test_fresh_cache_survives_failure
run_test test_stale_cache_expires
run_test test_deepseek_balance
run_test test_deepseek_failures

echo ""
echo "Results: ${PASS} pass, ${FAIL} fail"
[[ "${FAIL}" -eq 0 ]] || exit 1
