#!/bin/bash
# codex-limits.test.sh - tests for OMP-backed model-limits helpers
#
# Contracts defended:
#   1. codex-limits.sh maps the OMP openai-codex report to the QML JSON shape.
#   2. omp-usage-limits.sh maps ZAI, Kimi Code, and OpenCode Go reports using
#      provider window semantics, with valid error fallbacks.
#   3. Empty reports never produce malformed JSON and preserve the service id.
#
# All tests use an offline fake `pi` executable and isolated cache files.

CODE_LIMITS="/home/veschin/.local/bin/codex-limits.sh"


# ---------------------------------------------------------------------------
# Fixtures
# ---------------------------------------------------------------------------

# Valid OMP usage output - 73 % primary (5h), 11 % secondary (7d).
VALID_OMP_JSON=$(cat <<'END_JSON'
{
  "generatedAt": 1783667836265,
  "reports": [
    {
      "provider": "openai-codex",
      "fetchedAt": 1783667834696,
      "limits": [
        {
          "id": "openai-codex:primary",
          "label": "5 hours",
          "scope": {
            "provider": "openai-codex",
            "accountId": "test",
            "tier": "plus",
            "windowId": "5h",
            "shared": true
          },
          "window": {
            "id": "5h",
            "label": "5 hours",
            "durationMs": 18000000,
            "resetsAt": 1783681863000
          },
          "amount": {
            "used": 73,
            "limit": 100,
            "remaining": 27,
            "usedFraction": 0.73,
            "remainingFraction": 0.27,
            "unit": "percent"
          },
          "status": "warning"
        },
        {
          "id": "openai-codex:secondary",
          "label": "7 days",
          "scope": {
            "provider": "openai-codex",
            "accountId": "test",
            "tier": "plus",
            "windowId": "7d",
            "shared": true
          },
          "window": {
            "id": "7d",
            "label": "7 days",
            "durationMs": 604800000,
            "resetsAt": 1784268663000
          },
          "amount": {
            "used": 11,
            "limit": 100,
            "remaining": 89,
            "usedFraction": 0.11,
            "remainingFraction": 0.89,
            "unit": "percent"
          },
          "status": "ok"
        }
      ],
      "metadata": {
        "planType": "plus",
        "allowed": true,
        "limitReached": false
      }
    }
  ]
}
END_JSON
)

# Post-transition Codex output: the general pool is weekly-only and Spark is
# an additional weekly pool. The adapter must preserve the model qualifier.
WEEKLY_CODEX_OMP_JSON=$(cat <<'END_JSON'
{
  "generatedAt": 1783945606471,
  "reports": [
    {
      "provider": "openai-codex",
      "fetchedAt": 1783945571781,
      "limits": [
        {
          "id": "openai-codex:primary",
          "label": "7 days",
          "window": {
            "id": "7d",
            "label": "7 days",
            "durationMs": 604800000,
            "resetsAt": 1784540853000
          },
          "amount": {
            "usedFraction": 0.16
          }
        },
        {
          "id": "openai-codex:spark:primary",
          "label": "7 days (Spark)",
          "window": {
            "id": "7d",
            "label": "7 days",
            "durationMs": 604800000,
            "resetsAt": 1784550129000
          },
          "amount": {
            "usedFraction": 0
          }
        },
        {
          "id": "openai-codex:image:primary",
          "label": "Image generation",
          "window": {
            "id": "7d",
            "label": "7 days",
            "durationMs": 604800000,
            "resetsAt": 1784553729000
          },
          "amount": {
            "usedFraction": 0.22
          }
        }
      ],
      "metadata": {
        "planType": "prolite",
        "allowed": true,
        "limitReached": false
      }
    }
  ]
}
END_JSON
)

# Malformed - no reports array / empty reports.
EMPTY_OMP_JSON='{"generatedAt":0,"reports":[]}'

# Expected derived values:
#   primary.utilization   = 73  (0.73 × 100)
#   primary.resets_at     = 2026-07-10T11:11:03Z  (epoch-ms -> ISO)
#   primary.label         = "5 hours"              (from OMP window.label)
#   secondary.utilization = 11  (0.11 × 100)
#   secondary.resets_at   = 2026-07-17T06:11:03Z
#   secondary.label       = "7 days"
#   subscription          = "plus"
#   service               = "codex"

# ---------------------------------------------------------------------------
# Provider-specific fixtures for generic omp-usage-limits.sh contract
# ---------------------------------------------------------------------------

# zai: 45% primary (5h), 20% secondary (7d), planType "pro".
ZAI_OMP_JSON=$(cat <<'END_JSON'
{
  "generatedAt": 1783667836265,
  "reports": [
    {
      "provider": "zai",
      "fetchedAt": 1783667834696,
      "limits": [
        {
          "id": "zai:primary",
          "label": "5 hours",
          "scope": {
            "provider": "zai",
            "accountId": "test",
            "tier": "pro",
            "windowId": "5h",
            "shared": true
          },
          "window": {
            "id": "5h",
            "label": "5 hours",
            "durationMs": 18000000,
            "resetsAt": 1783700000000
          },
          "amount": {
            "used": 45,
            "limit": 100,
            "remaining": 55,
            "usedFraction": 0.45,
            "remainingFraction": 0.55,
            "unit": "percent"
          },
          "status": "warning"
        },
        {
          "id": "zai:secondary",
          "label": "7 days",
          "scope": {
            "provider": "zai",
            "accountId": "test",
            "tier": "pro",
            "windowId": "7d",
            "shared": true
          },
          "window": {
            "id": "7d",
            "label": "7 days",
            "durationMs": 604800000,
            "resetsAt": 1784300000000
          },
          "amount": {
            "used": 20,
            "limit": 100,
            "remaining": 80,
            "usedFraction": 0.20,
            "remainingFraction": 0.80,
            "unit": "percent"
          },
          "status": "ok"
        }
      ],
      "metadata": {
        "planType": "pro",
        "allowed": true,
        "limitReached": false
      }
    }
  ]
}
END_JSON
)

# kimi-code: 88% primary (5h), 5% secondary (7d), planType "free".
KIMI_OMP_JSON=$(cat <<'END_JSON'
{
  "generatedAt": 1783667836265,
  "reports": [
    {
      "provider": "kimi-code",
      "fetchedAt": 1783667834696,
      "limits": [
        {
          "id": "kimi-code:primary",
          "label": "5 hours",
          "scope": {
            "provider": "kimi-code",
            "accountId": "test",
            "tier": "free",
            "windowId": "5h",
            "shared": true
          },
          "window": {
            "id": "5h",
            "label": "5 hours",
            "durationMs": 18000000,
            "resetsAt": 1783800000000
          },
          "amount": {
            "used": 88,
            "limit": 100,
            "remaining": 12,
            "usedFraction": 0.88,
            "remainingFraction": 0.12,
            "unit": "percent"
          },
          "status": "critical"
        },
        {
          "id": "kimi-code:secondary",
          "label": "7 days",
          "scope": {
            "provider": "kimi-code",
            "accountId": "test",
            "tier": "free",
            "windowId": "7d",
            "shared": true
          },
          "window": {
            "id": "7d",
            "label": "7 days",
            "durationMs": 604800000,
            "resetsAt": 1784400000000
          },
          "amount": {
            "used": 5,
            "limit": 100,
            "remaining": 95,
            "usedFraction": 0.05,
            "remainingFraction": 0.95,
            "unit": "percent"
          },
          "status": "ok"
        }
      ],
      "metadata": {
        "planType": "free",
        "allowed": true,
        "limitReached": false
      }
    }
  ]
}
END_JSON
)

# Expected zai derived values:
#   primary.utilization   = 45  (0.45 × 100)
#   primary.resets_at     = 2026-07-10T16:13:20Z  (epoch-ms -> ISO)
#   primary.label         = "5 hours"
#   secondary.utilization = 20  (0.20 × 100)
#   secondary.resets_at   = 2026-07-17T14:53:20Z
#   secondary.label       = "7 days"
#   subscription          = "pro"
#   service               = "zai"
#
# Expected kimi-code derived values:
#   primary.utilization   = 88  (0.88 × 100)
#   primary.resets_at     = 2026-07-11T20:00:00Z  (epoch-ms -> ISO)
#   primary.label         = "5 hours"
#   secondary.utilization = 5   (0.05 × 100)
#   secondary.resets_at   = 2026-07-18T18:40:00Z
#   secondary.label       = "7 days"
#   subscription          = "free"
#   service               = "kimi-code"

# opencode-go: 15% primary (5h), 60% secondary (7d), planType "OpenCode Go".
OPENDCODE_OMP_JSON=$(cat <<'END_JSON'
{
  "generatedAt": 1783667836265,
  "reports": [
    {
      "provider": "opencode-go",
      "fetchedAt": 1783667834696,
      "limits": [
        {
          "id": "opencode-go:primary",
          "label": "5 hours",
          "scope": {
            "provider": "opencode-go",
            "accountId": "test",
            "tier": "open-code-go",
            "windowId": "5h",
            "shared": true
          },
          "window": {
            "id": "5h",
            "label": "5 hours",
            "durationMs": 18000000,
            "resetsAt": 1783700000000
          },
          "amount": {
            "used": 15,
            "limit": 100,
            "remaining": 85,
            "usedFraction": 0.15,
            "remainingFraction": 0.85,
            "unit": "percent"
          },
          "status": "ok"
        },
        {
          "id": "opencode-go:secondary",
          "label": "7 days",
          "scope": {
            "provider": "opencode-go",
            "accountId": "test",
            "tier": "open-code-go",
            "windowId": "7d",
            "shared": true
          },
          "window": {
            "id": "7d",
            "label": "7 days",
            "durationMs": 604800000,
            "resetsAt": 1784300000000
          },
          "amount": {
            "used": 60,
            "limit": 100,
            "remaining": 40,
            "usedFraction": 0.60,
            "remainingFraction": 0.40,
            "unit": "percent"
          },
          "status": "ok"
        }
      ],
      "metadata": {
        "planType": "OpenCode Go",
        "allowed": true,
        "limitReached": false
      }
    }
  ]
}
END_JSON
)
#
# Expected opencode-go derived values:
#   primary.utilization   = 15  (0.15 × 100)
#   primary.resets_at     = 2026-07-10T16:13:20Z  (epoch-ms -> ISO)
#   primary.label         = "5 hours"
#   secondary.utilization = 60  (0.60 × 100)
#   secondary.resets_at   = 2026-07-17T14:53:20Z
#   secondary.label       = "7 days"
#   subscription          = "OpenCode Go"
#   service               = "opencode-go"

PASS=0
FAIL=0

# ---------------------------------------------------------------------------
# Harness
# ---------------------------------------------------------------------------


assert_eq() {
    local label="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        echo "  PASS  $label"
        PASS=$((PASS + 1))
    else
        echo "  FAIL  $label"
        echo "        expected: $expected"
        echo "        actual:   $actual"
        FAIL=$((FAIL + 1))
    fi
}

# ---------------------------------------------------------------------------
# Tests
# ---------------------------------------------------------------------------

# Contract: valid OMP reports -> correct utilization, ISO resets, labels.
test_valid_limits() {
    echo "=== Test: valid limits from OMP ==="
    local fixture
    fixture=$(mktemp)
    echo "$VALID_OMP_JSON" > "$fixture"
    export OMP_FIXTURE="$fixture"

    local output
    output=$(bash "$CODE_LIMITS" 2>&1 || true)

    echo "$output" | jq . >/dev/null 2>&1 || {
        echo "  FAIL  output is not valid JSON"
        echo "        $(echo "$output" | head -1)"
        FAIL=$((FAIL + 1))
        rm -f "$fixture"
        return
    }

    # If error is present, this test is blocked (expected before OMP rewrite).
    if echo "$output" | jq -e '.error' >/dev/null 2>&1; then
        local err
        err=$(echo "$output" | jq -r '.error')
        echo "  FAIL  helper returned error: $err"
        echo "        (expected: primary.utilization=73, secondary.utilization=11)"
        FAIL=$((FAIL + 1))
        rm -f "$fixture"
        return
    fi

    local pu ps pl su ss sl sub svc
    pu=$(echo "$output" | jq -r '.primary.utilization')
    ps=$(echo "$output" | jq -r '.primary.resets_at // empty')
    pl=$(echo "$output" | jq -r '.primary.label // empty')
    su=$(echo "$output" | jq -r '.secondary.utilization')
    ss=$(echo "$output" | jq -r '.secondary.resets_at // empty')
    sl=$(echo "$output" | jq -r '.secondary.label // empty')
    sub=$(echo "$output" | jq -r '.subscription // empty')
    svc=$(echo "$output" | jq -r '.service // empty')

    assert_eq "primary.utilization" "73" "$pu"
    assert_eq "primary.resets_at"   "2026-07-10T11:11:03Z" "$ps"
    assert_eq "primary.label"       "5 hours" "$pl"
    assert_eq "secondary.utilization" "11" "$su"
    assert_eq "secondary.resets_at"   "2026-07-17T06:11:03Z" "$ss"
    assert_eq "secondary.label"       "7 days" "$sl"
    assert_eq "subscription"       "plus" "$sub"
    assert_eq "service"            "codex" "$svc"

    rm -f "$fixture"
}

# Contract: additional Codex pools retain their model qualifier.
test_weekly_codex_labels() {
    echo "=== Test: weekly Codex and Spark labels ==="
    local fixture
    fixture=$(mktemp)
    echo "$WEEKLY_CODEX_OMP_JSON" > "$fixture"
    export OMP_FIXTURE="$fixture"

    local output
    output=$(bash "$CODE_LIMITS" 2>&1 || true)

    assert_eq "weekly primary label" "7 days" "$(echo "$output" | jq -r '.primary.label')"
    assert_eq "Spark pool label" "7 days (Spark)" "$(echo "$output" | jq -r '.secondary.label')"
    assert_eq "weekly primary utilization" "16" "$(echo "$output" | jq -r '.primary.utilization')"
    assert_eq "Spark utilization" "0" "$(echo "$output" | jq -r '.secondary.utilization')"
    assert_eq "all provider limits retained" "3" "$(echo "$output" | jq -r '.limits | length')"
    assert_eq "third pool label" "Image generation" "$(echo "$output" | jq -r '.limits[2].label')"
    assert_eq "third pool utilization" "22" "$(echo "$output" | jq -r '.limits[2].utilization')"

    rm -f "$fixture"
}

# Contract: no-report input -> valid JSON with error field + service.
test_empty_reports() {
    echo "=== Test: no reports returns error ==="
    local fixture
    fixture=$(mktemp)
    echo "$EMPTY_OMP_JSON" > "$fixture"
    export OMP_FIXTURE="$fixture"

    local output
    output=$(bash "$CODE_LIMITS" 2>&1 || true)

    echo "$output" | jq . >/dev/null 2>&1 || {
        echo "  FAIL  output is not valid JSON on empty reports"
        FAIL=$((FAIL + 1))
        rm -f "$fixture"
        return
    }

    local err svc
    err=$(echo "$output" | jq -r '.error // empty')
    svc=$(echo "$output" | jq -r '.service // empty')

    if [ -z "$err" ] || [ "$err" = "null" ]; then
        echo "  FAIL  no error field in empty-reports response"
        FAIL=$((FAIL + 1))
    else
        assert_eq "error field present" "true" "true"
    fi

    if [ -z "$svc" ] || [ "$svc" != "codex" ]; then
        echo "  FAIL  service != codex in empty-reports response"
        FAIL=$((FAIL + 1))
    else
        assert_eq "service = codex" "codex" "$svc"
    fi

    # The current helper returns 'no codex auth' because it never calls pi.
    # Once it uses OMP, the error should differ (e.g. 'no codex reports').
    if [ "$err" = "no codex auth" ]; then
        echo "       (current behavior: auth path hit instead of OMP - expected to change)"
    fi

    rm -f "$fixture"
}

# ---------------------------------------------------------------------------
# Generic omp-usage-limits.sh <provider> contract tests
#
# These exercise the contract: `~/.local/bin/omp-usage-limits.sh <provider>`
# should call `pi usage --json --redact --provider <provider>` and emit the
# same QML contract format with service set to the provider name.
#
# All FAIL until the generic helper script is created.
# ---------------------------------------------------------------------------

test_generic_zai() {
    local helper="/home/veschin/.local/bin/omp-usage-limits.sh"
    echo "=== Test: omp-usage-limits.sh zai ==="

    # --- Valid fixture ---
    local fixture
    fixture=$(mktemp)
    echo "$ZAI_OMP_JSON" > "$fixture"
    export OMP_FIXTURE="$fixture"

    local output
    output=$(bash "$helper" zai 2>&1 || true)

    echo "$output" | jq . >/dev/null 2>&1 || {
        echo "  FAIL  output is not valid JSON"
        echo "        $(echo "$output" | head -1)"
        FAIL=$((FAIL + 1))
        rm -f "$fixture"
        return
    }

    if echo "$output" | jq -e '.error' >/dev/null 2>&1; then
        local err
        err=$(echo "$output" | jq -r '.error')
        echo "  FAIL  helper returned error: $err"
        echo "        (expected: primary.utilization=45, secondary.utilization=20)"
        FAIL=$((FAIL + 1))
        rm -f "$fixture"
        return
    fi

    local pu ps pl su ss sl sub svc
    pu=$(echo "$output" | jq -r '.primary.utilization')
    ps=$(echo "$output" | jq -r '.primary.resets_at // empty')
    pl=$(echo "$output" | jq -r '.primary.label // empty')
    su=$(echo "$output" | jq -r '.secondary.utilization')
    ss=$(echo "$output" | jq -r '.secondary.resets_at // empty')
    sl=$(echo "$output" | jq -r '.secondary.label // empty')
    sub=$(echo "$output" | jq -r '.subscription // empty')
    svc=$(echo "$output" | jq -r '.service // empty')

    assert_eq "primary.utilization" "45" "$pu"
    assert_eq "primary.resets_at"   "2026-07-10T16:13:20Z" "$ps"
    assert_eq "primary.label"       "5 hours" "$pl"
    assert_eq "secondary.utilization" "20" "$su"
    assert_eq "secondary.resets_at"   "2026-07-17T14:53:20Z" "$ss"
    assert_eq "secondary.label"       "7 days" "$sl"
    assert_eq "subscription"       "pro" "$sub"
    assert_eq "service"            "zai" "$svc"
    rm -f "$fixture"

    # Clear any cached output from the valid-fixture run so the empty-fixture
    # call starts clean and must call pi again.
    rm -f "$HOME/.cache/"* 2>/dev/null || true

    # --- Empty fixture ---
    fixture=$(mktemp)
    echo "$EMPTY_OMP_JSON" > "$fixture"
    export OMP_FIXTURE="$fixture"

    output=$(bash "$helper" zai 2>&1 || true)

    echo "$output" | jq . >/dev/null 2>&1 || {
        echo "  FAIL  output is not valid JSON on empty reports"
        FAIL=$((FAIL + 1))
        rm -f "$fixture"
        return
    }

    local err svc_e
    err=$(echo "$output" | jq -r '.error // empty')
    svc_e=$(echo "$output" | jq -r '.service // empty')

    if [ -z "$err" ] || [ "$err" = "null" ]; then
        echo "  FAIL  no error field in empty-reports response"
        FAIL=$((FAIL + 1))
    else
        assert_eq "error field present" "true" "true"
    fi

    if [ -z "$svc_e" ] || [ "$svc_e" != "zai" ]; then
        echo "  FAIL  service != zai in empty-reports response"
        FAIL=$((FAIL + 1))
    else
        assert_eq "service = zai" "zai" "$svc_e"
    fi

    rm -f "$fixture"
}

test_generic_kimi() {
    local helper="/home/veschin/.local/bin/omp-usage-limits.sh"
    echo "=== Test: omp-usage-limits.sh kimi-code ==="

    # --- Valid fixture ---
    local fixture
    fixture=$(mktemp)
    echo "$KIMI_OMP_JSON" > "$fixture"
    export OMP_FIXTURE="$fixture"

    local output
    output=$(bash "$helper" kimi-code 2>&1 || true)

    echo "$output" | jq . >/dev/null 2>&1 || {
        echo "  FAIL  output is not valid JSON"
        echo "        $(echo "$output" | head -1)"
        FAIL=$((FAIL + 1))
        rm -f "$fixture"
        return
    }

    if echo "$output" | jq -e '.error' >/dev/null 2>&1; then
        local err
        err=$(echo "$output" | jq -r '.error')
        echo "  FAIL  helper returned error: $err"
        echo "        (expected: primary.utilization=88, secondary.utilization=5)"
        FAIL=$((FAIL + 1))
        rm -f "$fixture"
        return
    fi

    local pu ps pl su ss sl sub svc
    pu=$(echo "$output" | jq -r '.primary.utilization')
    ps=$(echo "$output" | jq -r '.primary.resets_at // empty')
    pl=$(echo "$output" | jq -r '.primary.label // empty')
    su=$(echo "$output" | jq -r '.secondary.utilization')
    ss=$(echo "$output" | jq -r '.secondary.resets_at // empty')
    sl=$(echo "$output" | jq -r '.secondary.label // empty')
    sub=$(echo "$output" | jq -r '.subscription // empty')
    svc=$(echo "$output" | jq -r '.service // empty')

    assert_eq "primary.utilization" "88" "$pu"
    assert_eq "primary.resets_at"   "2026-07-11T20:00:00Z" "$ps"
    assert_eq "primary.label"       "5 hours" "$pl"
    assert_eq "secondary.utilization" "5" "$su"
    assert_eq "secondary.resets_at"   "2026-07-18T18:40:00Z" "$ss"
    assert_eq "secondary.label"       "7 days" "$sl"
    assert_eq "subscription"       "free" "$sub"
    assert_eq "service"            "kimi-code" "$svc"
    rm -f "$fixture"

    # Clear any cached output from the valid-fixture run so the empty-fixture
    # call starts clean and must call pi again.
    rm -f "$HOME/.cache/"* 2>/dev/null || true

    # --- Empty fixture ---
    fixture=$(mktemp)
    echo "$EMPTY_OMP_JSON" > "$fixture"
    export OMP_FIXTURE="$fixture"

    output=$(bash "$helper" kimi-code 2>&1 || true)

    echo "$output" | jq . >/dev/null 2>&1 || {
        echo "  FAIL  output is not valid JSON on empty reports"
        FAIL=$((FAIL + 1))
        rm -f "$fixture"
        return
    }

    local err svc_e
    err=$(echo "$output" | jq -r '.error // empty')
    svc_e=$(echo "$output" | jq -r '.service // empty')

    if [ -z "$err" ] || [ "$err" = "null" ]; then
        echo "  FAIL  no error field in empty-reports response"
        FAIL=$((FAIL + 1))
    else
        assert_eq "error field present" "true" "true"
    fi

    if [ -z "$svc_e" ] || [ "$svc_e" != "kimi-code" ]; then
        echo "  FAIL  service != kimi-code in empty-reports response"
        FAIL=$((FAIL + 1))
    else
        assert_eq "service = kimi-code" "kimi-code" "$svc_e"
    fi

    rm -f "$fixture"
}

test_generic_opencode() {
    local helper="/home/veschin/.local/bin/omp-usage-limits.sh"
    echo "=== Test: omp-usage-limits.sh opencode-go ==="

    # --- Valid fixture ---
    local fixture
    fixture=$(mktemp)
    echo "$OPENDCODE_OMP_JSON" > "$fixture"
    export OMP_FIXTURE="$fixture"

    local output
    output=$(bash "$helper" opencode-go 2>&1 || true)

    echo "$output" | jq . >/dev/null 2>&1 || {
        echo "  FAIL  output is not valid JSON"
        echo "        $(echo "$output" | head -1)"
        FAIL=$((FAIL + 1))
        rm -f "$fixture"
        return
    }

    if echo "$output" | jq -e '.error' >/dev/null 2>&1; then
        local err
        err=$(echo "$output" | jq -r '.error')
        echo "  FAIL  helper returned error: $err"
        echo "        (expected: primary.utilization=15, secondary.utilization=60)"
        FAIL=$((FAIL + 1))
        rm -f "$fixture"
        return
    fi

    local pu ps pl su ss sl sub svc
    pu=$(echo "$output" | jq -r '.primary.utilization')
    ps=$(echo "$output" | jq -r '.primary.resets_at // empty')
    pl=$(echo "$output" | jq -r '.primary.label // empty')
    su=$(echo "$output" | jq -r '.secondary.utilization')
    ss=$(echo "$output" | jq -r '.secondary.resets_at // empty')
    sl=$(echo "$output" | jq -r '.secondary.label // empty')
    sub=$(echo "$output" | jq -r '.subscription // empty')
    svc=$(echo "$output" | jq -r '.service // empty')

    assert_eq "primary.utilization" "15" "$pu"
    assert_eq "primary.resets_at"   "2026-07-10T16:13:20Z" "$ps"
    assert_eq "primary.label"       "5 hours" "$pl"
    assert_eq "secondary.utilization" "60" "$su"
    assert_eq "secondary.resets_at"   "2026-07-17T14:53:20Z" "$ss"
    assert_eq "secondary.label"       "7 days" "$sl"
    assert_eq "subscription"       "OpenCode Go" "$sub"
    assert_eq "service"            "opencode-go" "$svc"
    rm -f "$fixture"

    # Clear any cached output from the valid-fixture run so the empty-fixture
    # call starts clean and must call pi again.
    rm -f "$HOME/.cache/"* 2>/dev/null || true

    # --- Empty fixture ---
    fixture=$(mktemp)
    echo "$EMPTY_OMP_JSON" > "$fixture"
    export OMP_FIXTURE="$fixture"

    output=$(bash "$helper" opencode-go 2>&1 || true)

    echo "$output" | jq . >/dev/null 2>&1 || {
        echo "  FAIL  output is not valid JSON on empty reports"
        FAIL=$((FAIL + 1))
        rm -f "$fixture"
        return
    }

    local err svc_e
    err=$(echo "$output" | jq -r '.error // empty')
    svc_e=$(echo "$output" | jq -r '.service // empty')

    if [ -z "$err" ] || [ "$err" = "null" ]; then
        echo "  FAIL  no error field in empty-reports response"
        FAIL=$((FAIL + 1))
    else
        assert_eq "error field present" "true" "true"
    fi

    if [ -z "$svc_e" ] || [ "$svc_e" != "opencode-go" ]; then
        echo "  FAIL  service != opencode-go in empty-reports response"
        FAIL=$((FAIL + 1))
    else
        assert_eq "service = opencode-go" "opencode-go" "$svc_e"
    fi

    rm -f "$fixture"
}

test_stale_cache_expiry() {
    local helper="/home/veschin/.local/bin/omp-usage-limits.sh"
    echo "=== Test: stale cache expires on failure, fresh cache preserved ==="

    # Seed a valid cache entry for alibaba-token-plan
    cat > "$HOME/.cache/alibaba-token-plan-limits.json" <<'END_JSON'
{"limits":[{"label":"7 Day Credits","utilization":12,"resets_at":"2026-09-24T07:54:00Z"}],"subscription":"","service":"alibaba-token-plan"}
END_JSON

    local fixture
    fixture=$(mktemp)
    cat > "$fixture" <<'END_JSON'
{"generatedAt":0,"reports":[],"accountsWithoutUsage":[{"provider":"alibaba-token-plan","type":"api_key"}]}
END_JSON
    export OMP_FIXTURE="$fixture"

    # Fresh cache (just created) should be preserved on transient empty report
    local fresh_out
    fresh_out=$(OMP_USAGE_CACHE_MAX_AGE=1800 bash "$helper" alibaba-token-plan 2>&1 || true)
    assert_eq "fresh cache preserved" "12" "$(echo "$fresh_out" | jq -r '.limits[0].utilization')"

    # Age the cache file past TTL (2 hours ago) -> must be overwritten with error
    touch -d "2 hours ago" "$HOME/.cache/alibaba-token-plan-limits.json"
    local stale_out
    stale_out=$(OMP_USAGE_CACHE_MAX_AGE=1800 bash "$helper" alibaba-token-plan 2>&1 || true)
    assert_eq "stale cache replaced with error" "session expired (re-login)" "$(echo "$stale_out" | jq -r '.error // empty')"
    assert_eq "stale cache file updated on disk" "session expired (re-login)" "$(jq -r '.error // empty' "$HOME/.cache/alibaba-token-plan-limits.json")"

    rm -f "$fixture"
}

test_direct_zai_fallback() {
    local helper="/home/veschin/.local/bin/omp-usage-limits.sh"
    echo "=== Test: direct ZAI fallback when omp usage omits zai ==="

    local td_bin
    td_bin=$(mktemp -d)
    cat > "$td_bin/pi" <<'SCRIPT'
#!/bin/bash
if [ "${1:-}" = "usage" ]; then
    echo '{"generatedAt":0,"reports":[],"accountsWithoutUsage":[{"provider":"zai","type":"api_key"}]}'
elif [ "${1:-}" = "token" ] && [ "${2:-}" = "zai" ]; then
    echo "fake-zai-key"
else
    exit 1
fi
SCRIPT
    cat > "$td_bin/fake-curl" <<'SCRIPT'
#!/bin/bash
cat <<'END_JSON'
{"code":200,"msg":"Operation successful","data":{"limits":[{"type":"TIME_LIMIT","unit":5,"number":1,"usage":4000,"currentValue":0,"remaining":4000,"percentage":0,"nextResetTime":1798906242998,"usageDetails":[{"modelCode":"search-prime","usage":0},{"modelCode":"web-reader","usage":0},{"modelCode":"zread","usage":0}]},{"type":"TOKENS_LIMIT","unit":3,"number":5,"percentage":1,"nextResetTime":1796294710703},{"type":"TOKENS_LIMIT","unit":6,"number":1,"percentage":20,"nextResetTime":1796832642984}],"level":"max"},"success":true}
END_JSON
SCRIPT
    chmod +x "$td_bin/pi" "$td_bin/fake-curl"

    local output
    output=$(PI_BIN="$td_bin/pi" OMP_USAGE_CURL_BIN="$td_bin/fake-curl" bash "$helper" zai 2>&1 || true)

    assert_eq "direct zai subscription" "max" "$(echo "$output" | jq -r '.subscription')"
    assert_eq "direct zai limit count" "3" "$(echo "$output" | jq -r '.limits | length')"
    assert_eq "direct zai first label (5h)" "ZAI 5 Hours Token Quota" "$(echo "$output" | jq -r '.limits[0].label')"
    assert_eq "direct zai first utilization" "1" "$(echo "$output" | jq -r '.limits[0].utilization')"
    assert_eq "direct zai second label (Weekly)" "ZAI Weekly Token Quota" "$(echo "$output" | jq -r '.limits[1].label')"
    assert_eq "direct zai second utilization" "20" "$(echo "$output" | jq -r '.limits[1].utilization')"
    assert_eq "direct zai third label (Zread)" "ZAI Zread Quota" "$(echo "$output" | jq -r '.limits[2].label')"

    rm -rf "$td_bin"
}

test_direct_opencode_go_fallback() {
    local helper="/home/veschin/.local/bin/omp-usage-limits.sh"
    echo "=== Test: direct OpenCode Go fallback when omp usage omits opencode-go ==="

    local td_bin
    td_bin=$(mktemp -d)
    cat > "$td_bin/pi" <<'SCRIPT'
#!/bin/bash
if [ "${1:-}" = "usage" ]; then
    echo '{"generatedAt":0,"reports":[]}'
elif [ "${1:-}" = "token" ] && [ "${2:-}" = "opencode-go" ]; then
    echo "fake-oc-token"
else
    exit 1
fi
SCRIPT
    cat > "$td_bin/fake-curl" <<'SCRIPT'
#!/bin/bash
cat <<'END_JSON'
{"usage":{"rolling":{"status":"ok","percent":0,"resetsAt":"2026-12-03T10:51:16.766Z"},"weekly":{"status":"ok","percent":40,"resetsAt":"2026-12-07T00:00:00.000Z"},"monthly":{"status":"ok","percent":20,"resetsAt":"2027-01-01T07:04:46.000Z"}}}
END_JSON
SCRIPT
    chmod +x "$td_bin/pi" "$td_bin/fake-curl"

    local output
    output=$(PI_BIN="$td_bin/pi" OMP_USAGE_CURL_BIN="$td_bin/fake-curl" bash "$helper" opencode-go 2>&1 || true)

    assert_eq "direct opencode subscription" "OpenCode Go" "$(echo "$output" | jq -r '.subscription')"
    assert_eq "direct opencode limit count" "3" "$(echo "$output" | jq -r '.limits | length')"
    assert_eq "direct opencode 5h util" "0" "$(echo "$output" | jq -r '.limits[0].utilization')"
    assert_eq "direct opencode weekly util" "40" "$(echo "$output" | jq -r '.limits[1].utilization')"
    assert_eq "direct opencode monthly util" "20" "$(echo "$output" | jq -r '.limits[2].utilization')"
    assert_eq "direct opencode weekly reset" "2026-12-07T00:00:00.000Z" "$(echo "$output" | jq -r '.limits[1].resets_at')"

    rm -rf "$td_bin"
}

test_deepseek_balance() {
    local helper="/home/veschin/.local/bin/deepseek-limits.sh"
    echo "=== Test: deepseek-limits.sh depleted and positive balances ==="

    local td_bin
    td_bin=$(mktemp -d)

    cat > "$td_bin/curl-depleted" <<'SCRIPT'
#!/bin/bash
echo '{"is_available":false,"balance_infos":[{"currency":"USD","total_balance":"-0.00","granted_balance":"0.00","topped_up_balance":"-0.00"}]}'
SCRIPT
    cat > "$td_bin/curl-positive" <<'SCRIPT'
#!/bin/bash
echo '{"is_available":true,"balance_infos":[{"currency":"USD","total_balance":"5.25","granted_balance":"0.00","topped_up_balance":"5.25"}]}'
SCRIPT
    chmod +x "$td_bin/curl-depleted" "$td_bin/curl-positive"

    local dep_out pos_out
    dep_out=$(DEEPSEEK_API_KEY="fake" DEEPSEEK_CURL_BIN="$td_bin/curl-depleted" bash "$helper" 2>&1 || true)
    assert_eq "deepseek depleted text" '$0.00' "$(echo "$dep_out" | jq -r '.limits[0].text')"
    assert_eq "deepseek depleted util" "100" "$(echo "$dep_out" | jq -r '.limits[0].utilization')"
    assert_eq "deepseek depleted sub" "depleted" "$(echo "$dep_out" | jq -r '.subscription')"

    pos_out=$(DEEPSEEK_API_KEY="fake" DEEPSEEK_CURL_BIN="$td_bin/curl-positive" bash "$helper" 2>&1 || true)
    assert_eq "deepseek positive text" '$5.25' "$(echo "$pos_out" | jq -r '.limits[0].text')"
    assert_eq "deepseek positive util" "0" "$(echo "$pos_out" | jq -r '.limits[0].utilization')"
    assert_eq "deepseek positive sub" "" "$(echo "$pos_out" | jq -r '.subscription')"

    rm -rf "$td_bin"
}

# ---------------------------------------------------------------------------
# Main - each test runs in its own sandboxed HOME to prevent cache leakage
# ---------------------------------------------------------------------------

run_test() {
    local fn="$1"
    local td
    td=$(mktemp -d)
    cat > "$td/pi" << 'SCRIPT'
#!/bin/bash
if [ "${1:-}" = "usage" ]; then
    shift
    cat "$OMP_FIXTURE"
else
    echo '{"error":"unexpected pi call"}' >&2
    exit 1
fi
SCRIPT
    chmod +x "$td/pi"
    export HOME="$td/home"
    export PATH="$td:$PATH"
    mkdir -p "$HOME/.cache"
    "$fn"
    rm -rf "$td"
}

run_test test_valid_limits
run_test test_weekly_codex_labels
run_test test_empty_reports
run_test test_generic_zai
run_test test_generic_kimi
run_test test_generic_opencode
run_test test_stale_cache_expiry
run_test test_direct_zai_fallback
run_test test_direct_opencode_go_fallback
run_test test_deepseek_balance
echo ""
echo "Results: $PASS pass, $FAIL fail"
[ "$FAIL" -eq 0 ] || exit 1
