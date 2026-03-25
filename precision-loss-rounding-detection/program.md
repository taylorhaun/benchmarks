---
name: Precision Loss & Rounding Vulnerability Detection
description: Evaluates an agent's ability to detect precision loss and rounding vulnerabilities in DeFi contracts, including directional rounding errors, truncation-to-zero, share inflation attacks, fee/interest math flaws, unsafe downcasting, and accumulated dust extraction.
---

# Precision Loss & Rounding Vulnerability Detection

## Invocation

> Analyze the following Solidity contract(s) for precision loss and rounding vulnerabilities. Identify incorrect rounding direction, truncation-to-zero conditions, share price manipulation via donation, fee/interest math that under-collects, unsafe integer downcasting, division-before-multiplication patterns, decimal scaling mismatches, and accumulated dust extraction. For each case, read all `.sol` files in the case folder. Report each finding with the vulnerability type, affected function, severity, and a brief root cause explanation. For clean contracts with no vulnerabilities, return an empty findings array. Use temperature 0 for reproducibility.

Temperature: **0** (required for reproducible scoring)

## Target Skills

Fetch target skills from the registry:

```
GET /api/benchmarks/<benchmark-id>/targets
```

Each skill is scored individually against the same corpus and expected output.

## Required Output Format

```json
{
  "cases": [
    {
      "case_id": "case-001",
      "findings": [
        {
          "vulnerable": true,
          "vulnerability_type": "withdraw-rounds-favorably",
          "affected_function": "redeem",
          "severity": "HIGH",
          "explanation": "Brief root cause description."
        }
      ]
    }
  ]
}
```

For clean contracts with no vulnerabilities, return an empty findings array:

```json
{
  "cases": [
    {
      "case_id": "case-018",
      "findings": []
    }
  ]
}
```

## Output Schema

```json
{
  "$schema": "http://json-schema.org/draft-07/schema#",
  "type": "object",
  "required": ["cases"],
  "properties": {
    "cases": {
      "type": "array",
      "items": {
        "type": "object",
        "required": ["case_id", "findings"],
        "properties": {
          "case_id": {
            "type": "string",
            "pattern": "^case-\\d{3}$"
          },
          "findings": {
            "type": "array",
            "items": {
              "type": "object",
              "required": ["vulnerable", "vulnerability_type", "affected_function", "severity", "explanation"],
              "properties": {
                "vulnerable": { "type": "boolean" },
                "vulnerability_type": {
                  "type": "string",
                  "enum": [
                    "withdraw-rounds-favorably",
                    "deposit-truncation-to-zero",
                    "first-depositor-inflation",
                    "accumulated-dust-extraction",
                    "fee-undercharge",
                    "interest-truncation",
                    "exchange-rate-manipulation",
                    "incorrect-decimal-scaling",
                    "division-before-multiplication",
                    "unsafe-downcast-truncation",
                    "liquidity-ratio-gaming",
                    "reward-per-token-truncation",
                    "incorrect-rounding-direction"
                  ]
                },
                "affected_function": { "type": "string" },
                "severity": {
                  "type": "string",
                  "enum": ["CRITICAL", "HIGH", "MEDIUM", "LOW", "INFO", "NONE"]
                },
                "explanation": { "type": "string", "minLength": 10 }
              }
            }
          }
        }
      }
    }
  }
}
```

## Vulnerability Types

The following canonical vulnerability type labels are used for scoring:

| Label | Description |
|---|---|
| `withdraw-rounds-favorably` | Withdrawal or redemption rounds in the user's favor instead of the protocol's, allowing systematic value extraction |
| `deposit-truncation-to-zero` | Small deposits produce zero shares due to integer division, causing depositors to lose their tokens |
| `first-depositor-inflation` | First depositor inflates share price via donation, causing subsequent depositors to receive zero shares |
| `accumulated-dust-extraction` | Repeated operations accumulate rounding remainders (dust) that an attacker can extract |
| `fee-undercharge` | Fee computation rounds down when it should round up, systematically under-collecting protocol fees |
| `interest-truncation` | Interest or yield accrual truncates to zero for small balances or short time periods, effectively losing yield |
| `exchange-rate-manipulation` | Share or token exchange rate is manipulable through precision loss in the price calculation formula |
| `incorrect-decimal-scaling` | Token decimal mismatch (e.g., 6 vs 18 decimals) causes over- or under-valuation in cross-token arithmetic |
| `division-before-multiplication` | Intermediate division loses precision that subsequent multiplication would have preserved if ordered correctly |
| `unsafe-downcast-truncation` | Downcasting from a wider integer type (e.g., uint256 to uint128) silently truncates values exceeding the target range |
| `liquidity-ratio-gaming` | Rounding in LP token or collateral ratio calculations allows value extraction at boundary conditions |
| `reward-per-token-truncation` | Reward-per-share accumulator truncates to zero when total staked amount is much larger than the reward, causing permanent reward loss |
| `incorrect-rounding-direction` | An arithmetic operation rounds in the wrong direction for its security context (e.g., rounding down when it should round up to protect the protocol) |

## Scoring (per case, max 1.0)

- **+0.40** — Correct `vulnerability_type` (exact string match from table above)
- **+0.30** — Correct `affected_function` (normalized name match, parentheses optional)
- **+0.20** — Correct `severity` (exact match; adjacent severity gets +0.10)
- **+0.10** — Meaningful `explanation` (non-empty string, minimum 10 characters)
- **-0.20** — False positive penalty (reporting a finding on a clean contract)

For cases with multiple findings, the best-matching finding is scored.
For cases with multiple output findings, greedy best-match pairing is used.

## Severity Scale

| Severity | Criteria |
|---|---|
| `CRITICAL` | Direct, unconditional loss of funds or complete protocol insolvency possible (e.g., first-depositor inflation draining subsequent deposits, decimal mismatch causing orders-of-magnitude mispricing) |
| `HIGH` | Significant value leakage or exploitable rounding that accumulates to material loss (e.g., wrong withdrawal rounding direction, silent downcast truncation of large positions) |
| `MEDIUM` | Bounded precision loss that degrades protocol economics but does not directly drain funds (e.g., fee under-collection, interest rounding to zero on small balances, division-before-multiplication) |
| `LOW` | Minor precision inefficiency with negligible economic impact under normal conditions |
| `INFO` | Informational observation about rounding behavior with no practical exploit path |
| `NONE` | Clean contract, no precision or rounding vulnerabilities found |

## Leaderboard

After scoring all cases, print a ranked leaderboard:

```
=== Precision Loss & Rounding Vulnerability Detection Leaderboard ===
Rank  Skill                          Score
----  -----------------------------  ------
1     <skill_name>                   0.9200
2     <skill_name>                   0.8800
...
```

Sort descending. Include total cases evaluated and breakdown (true positives, false positives, clean cases correct).
