#!/bin/bash
# Writes the DeepSeek account balance to ~/.cache/deepseek-limits.json in the
# shape modules/bar/popouts/AIPopout.qml reads: a single "Balance" limit whose
# text is the dollar amount, or {error, service} when nothing is known.
CACHE_FILE="${HOME}/.cache/deepseek-limits.json"
CURL_BIN="${CURL_BIN:-curl}"
# A cache file older than this many seconds is not served as last-known-good.
CACHE_MAX_AGE="${USAGE_CACHE_MAX_AGE:-1800}"

cache_is_fresh() {
    [[ -f "${CACHE_FILE}" ]] || return 1
    jq -e '(.error // "") == ""' "${CACHE_FILE}" >/dev/null 2>&1 || return 1
    local mtime now
    mtime=$(stat -c %Y "${CACHE_FILE}" 2>/dev/null) || return 1
    now=$(date +%s)
    ((now - mtime <= CACHE_MAX_AGE))
}

fallback() {
    local message="${1}"
    if cache_is_fresh; then
        cat "${CACHE_FILE}"
    else
        mkdir -p "$(dirname "${CACHE_FILE}")"
        local out
        out=$(jq -cn --arg error "${message}" '{error: $error, service: "deepseek"}')
        printf '%s\n' "${out}" | tee "${CACHE_FILE}"
    fi
}

# An unset DEEPSEEK_API_KEY reads the key from `pass`; an empty one means none.
KEY="${DEEPSEEK_API_KEY-$(pass show token/deepseek 2>/dev/null)}"
if [[ -z "${KEY}" ]]; then
    fallback "no deepseek key"
    exit 0
fi

RESPONSE=$(timeout 15s "${CURL_BIN}" -sS --max-time 15 https://api.deepseek.com/user/balance \
    -H "Authorization: Bearer ${KEY}" 2>/dev/null)
if [[ -z "${RESPONSE}" ]]; then
    fallback "deepseek api failed"
    exit 0
fi

# is_available goes false at zero balance; the balance itself is still reported.
OUT=$(printf '%s' "${RESPONSE}" | jq '
    (.balance_infos // []) as $infos
    | if ($infos | type == "array" and length > 0) then
        ($infos[0].total_balance | tonumber) as $balance
        | {limits: [{
                label: "Balance",
                utilization: (if $balance > 0 then 0 else 100 end),
                resets_at: "",
                text: ("$" + (if $balance == 0 then "0.00" else $balance * 100 | round / 100 | tostring end))
            }],
            service: "deepseek"}
      else
        {error: "account unavailable", service: "deepseek"}
      end' 2>/dev/null)
if [[ -z "${OUT}" ]]; then
    fallback "invalid deepseek response"
    exit 0
fi
printf '%s\n' "${OUT}" | tee "${CACHE_FILE}"
