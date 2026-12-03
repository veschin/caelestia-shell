#!/bin/bash
# Writes one provider's usage limits to ~/.cache/<service>-limits.json in the
# shape modules/bar/popouts/AIPopout.qml reads:
#   {limits: [{label, utilization, resets_at}], subscription, service}
# or {error, service} when nothing is known.
#
# omp >= 19.4.1 reports no usage for a provider whose request key comes from
# models.yml (UsageService.#collectUsageRequests skips it), so zai and
# opencode-go are read from their public quota endpoints with the key omp
# resolves for inference.
PROVIDER="${1:-}"

if [[ -z "${PROVIDER}" ]]; then
    jq -cn '{error: "provider is required", service: "omp"}'
    exit 0
fi

SERVICE="${PROVIDER}"
[[ "${PROVIDER}" != "openai-codex" ]] || SERVICE="codex"
CACHE_FILE="${HOME}/.cache/${SERVICE}-limits.json"
PI_BIN="${PI_BIN:-pi}"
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
        out=$(jq -cn --arg error "${message}" --arg service "${SERVICE}" '{error: $error, service: $service}')
        printf '%s\n' "${out}" | tee "${CACHE_FILE}"
    fi
}

# Z.AI quota payload -> omp report shape (mirrors pi-ai usage/zai.ts).
# Windows are listed shortest first: unit 3 hours, 4 days, 6 weeks, 5 months.
zai_report() {
    local key payload
    key=$(timeout 15s "${PI_BIN}" token zai 2>/dev/null) || return 1
    [[ -n "${key}" ]] || return 1
    payload=$(timeout 15s "${CURL_BIN}" -fsS --max-time 15 "https://api.z.ai/api/monitor/usage/quota/limit" \
        -H "Authorization: ${key}" -H "Content-Type: application/json" -H "User-Agent: omp/caelestia" 2>/dev/null) || return 1
    printf '%s' "${payload}" | jq -c '
        def frac: (.percentage // 0) | if . < 0 then 0 elif . > 100 then 100 else . end | ./100;
        def window:
            ((.number // 0) | if . > 0 then . else 1 end) as $n |
            if .unit == 3 then "\($n) Hour\(if $n == 1 then "" else "s" end)"
            elif .unit == 4 then "\($n) Day\(if $n == 1 then "" else "s" end)"
            elif .unit == 5 then (if $n == 1 then "Monthly" else "\($n) Months" end)
            elif .unit == 6 then "Weekly"
            else "Quota"
            end;
        def zread:
            [.usageDetails[]?.modelCode]
            | index("search-prime") != null and index("web-reader") != null and index("zread") != null;
        def limit($label; $exact):
            {label: $label,
             window: {resetsAt: (.nextResetTime // 0)},
             amount: {usedFraction: (if $exact and (.currentValue // null) != null and (.usage // 0) > 0
                                     then .currentValue / .usage
                                     else frac end)}};
        if .success != true then null else
            (.data.limits
                | sort_by(if .unit == 3 then 0 elif .unit == 4 then 1 elif .unit == 6 then 2 elif .unit == 5 then 3 else 4 end)
                | map(
                    if .type == "TOKENS_LIMIT" then limit("ZAI \(window) Token Quota"; false)
                    elif .type == "CREDIT_LIMIT" then limit("ZAI \(window) Credit Quota"; true)
                    elif .type == "TIME_LIMIT" then
                        (if zread then limit("ZAI Zread Quota"; false) else limit("ZAI Request Quota"; false) end)
                    else empty end)) as $limits
            | if ($limits | length) == 0 then null
              else {metadata: {planType: (.data.level // "")}, limits: $limits} end
        end'
}

# OpenCode Go usage payload -> omp report shape (mirrors pi-ai usage/opencode-go.ts).
# All-or-nothing like upstream: a missing window means no report.
opencode_go_report() {
    local key payload
    key=$(timeout 15s "${PI_BIN}" token opencode-go 2>/dev/null) || return 1
    [[ -n "${key}" ]] || return 1
    payload=$(timeout 15s "${CURL_BIN}" -fsS --max-time 15 "https://opencode.ai/zen/go/v1/usage" \
        -H "accept: application/json" -H "authorization: Bearer ${key}" \
        -H "User-Agent: omp/caelestia" -H "x-opencode-session: caelestia-shell" 2>/dev/null) || return 1
    printf '%s' "${payload}" | jq -c '
        def limit($key; $id; $windowId; $label):
            .usage[$key] as $w
            | select(($w | type) == "object" and ($w.percent | type) == "number"
                     and $w.percent >= 0 and $w.percent <= 100
                     and ($w.status == "ok" or $w.status == "rate-limited"))
            | {id: $id, label: "\($label) limit",
               window: {id: $windowId, label: $label,
                        resetsAt: ($w.resetsAt | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601 * 1000)},
               amount: {usedFraction: ($w.percent / 100), unit: "percent"}};
        [limit("rolling"; "rolling-5h"; "5h"; "5 Hour"),
         limit("weekly"; "weekly"; "7d"; "Weekly"),
         limit("monthly"; "monthly"; "monthly"; "Monthly")]
        | if length == 3 then {metadata: {planType: "OpenCode Go"}, limits: .} else null end'
}

direct_report() {
    case "${PROVIDER}" in
    zai) zai_report ;;
    opencode-go) opencode_go_report ;;
    *) ;;
    esac
}

# omp report for this provider, or nothing. REASON says why it is missing.
REPORT=""
REASON="omp usage failed"
if [[ -n "${OMP_USAGE_JSON:-}" ]]; then
    RESPONSE="${OMP_USAGE_JSON}"
else
    RESPONSE=$(timeout 15s "${PI_BIN}" usage --json --redact --provider "${PROVIDER}" 2>/dev/null) || RESPONSE=""
fi
if [[ -n "${RESPONSE}" ]]; then
    REASON="invalid omp usage response"
    if printf '%s' "${RESPONSE}" | jq -e '.reports | type == "array"' >/dev/null 2>&1; then
        REASON=$(printf '%s' "${RESPONSE}" | jq -r --arg provider "${PROVIDER}" '
            if (.disabledCredentials // []) | any(.provider == $provider) then "auth disabled (re-login)"
            else "no usage report"
            end' 2>/dev/null)
        REPORT=$(printf '%s' "${RESPONSE}" | jq -c --arg provider "${PROVIDER}" '
            [.reports[] | select(.provider == $provider)][0] // empty
        ' 2>/dev/null)
    fi
fi
if [[ -z "${REPORT}" || "${REPORT}" == "null" ]]; then
    REPORT=$(direct_report)
fi
if [[ -z "${REPORT}" || "${REPORT}" == "null" ]]; then
    fallback "${REASON:-no usage report}"
    exit 0
fi

OUT=$(jq -n \
    --arg service "${SERVICE}" \
    --argjson report "${REPORT}" '
    def percent:
        if (.amount.usedFraction // null) != null then .amount.usedFraction * 100
        elif .amount.unit == "percent" and (.amount.used // null) != null then .amount.used
        elif (.amount.used // null) != null and (.amount.limit // 0) > 0 then
            (.amount.used / .amount.limit) * 100
        else -1
        end;
    def reset:
        if (.window.resetsAt // 0) > 0 then
            (.window.resetsAt / 1000 | floor | todateiso8601)
        else ""
        end;
    def display_label($fallback):
        if (.label // "") != "" then .label
        elif (.window.label // "") != "" then .window.label
        else $fallback
        end;
    {
        limits: (($report.limits // []) | map({
            utilization: (. | percent),
            resets_at: (. | reset),
            label: (. | display_label("limit"))
        })),
        subscription: ($report.metadata.planType // $report.metadata.subscription // ""),
        service: $service
    }
' 2>/dev/null)
if [[ -z "${OUT}" ]]; then
    fallback "invalid usage report"
    exit 0
fi
printf '%s\n' "${OUT}" | tee "${CACHE_FILE}"
