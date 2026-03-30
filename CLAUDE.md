# Athlete Performance Tracker — Agent Context

## What This Project Does

This is an automated athlete performance monitoring pipeline. It runs daily to:
1. Ingest biometric and training data from sensors (GPS, HR monitors, sleep trackers, wellness forms)
2. Validate and normalize the raw data
3. Calculate training load metrics (sRPE, ACWR, monotony, strain)
4. Analyze workload patterns for injury risk indicators
5. Score each athlete's injury risk (low / moderate / high / critical)
6. Generate individualized load management recommendations
7. Compile weekly performance reports for coaching staff

## Key Files

| Path | Purpose |
|---|---|
| `config/athletes.yaml` | Athlete roster — profiles, sports, injury history |
| `config/training-protocols.yaml` | Recovery protocol library — IDs, specs, clearance criteria |
| `data/biometrics-raw.json` | Raw sensor data (written by ingest-biometrics.sh) |
| `data/biometrics-validated.json` | Cleaned data (written by data-collector agent) |
| `data/metrics-calculated.json` | Training load metrics (written by calculate-metrics.sh) |
| `data/workload-analysis.json` | Workload narrative analysis (written by workload-analyst agent) |
| `data/risk-assessment.json` | Risk verdicts per athlete (written by injury-risk-scorer agent) |
| `data/load-recommendations.json` | Training prescriptions (written by load-manager agent) |
| `data/history/` | 28-day historical session data for rolling metric calculations |
| `reports/` | Generated weekly performance reports (markdown) |
| `scripts/ingest-biometrics.sh` | Simulates/loads raw biometric sensor data |
| `scripts/calculate-metrics.sh` | Computes ACWR, monotony, strain (Python via bash) |
| `scripts/compile-report.sh` | Pre-flight check before report generation |
| `scripts/seed-history.sh` | One-time bootstrap of 28-day history data |

## Sports Science Domain Context

**Acute:Chronic Workload Ratio (ACWR)**
- Acute load: 7-day rolling sum of session RPE (sRPE)
- Chronic load: 28-day average expressed as weekly equivalent
- Safe zone: 0.8–1.3
- Danger zone: > 1.5 (high injury risk per Gabbett 2016)

**Session RPE (sRPE)** = RPE (1–10) × session duration (minutes)
A 90-minute session at RPE 7 = sRPE of 630

**Training Monotony** = mean daily load / standard deviation
High monotony (> 2.0) means low variation in training stimulus, increasing overuse injury risk

**Training Strain** = weekly load × monotony
Combines volume and monotony into a single accumulated fatigue score

## Athlete ID Reference

| ID | Name | Sport | Position | Key Notes |
|---|---|---|---|---|
| ATH-001 | Jordan Rivera | Soccer | CM | Hamstring history — watch ACWR |
| ATH-002 | Casey Okonkwo | Soccer | CB | Post-ACL — conservative load cap |
| ATH-003 | Alex Novak | Soccer | ST | Young, tolerates load but watch monotony |
| ATH-004 | Morgan Chen | Soccer | LB | Veteran, back issues, age 31 |
| ATH-005 | Sam Oduya | Soccer | GK | Post-shoulder surgery — GPS less relevant |
| ATH-006 | Riley Ostrowski | Soccer | RW | Sprint specialist — monitor sprint volume |
| ATH-007 | Drew Vasquez | Soccer | DM | Multiple severe injuries, age 33 — very conservative |
| ATH-008 | Zoe Hartley | Soccer | AM | Young, healthy — progressive overload appropriate |

## Recovery Protocol ID Reference

Protocol IDs used in `recovery_protocol` field of load-recommendations.json:
- `active-recovery-light`
- `active-recovery-standard`
- `rest-day`
- `ice-bath-protocol`
- `physio-referral-routine`
- `physio-referral-urgent`
- `return-to-play-stage-1`
- `return-to-play-stage-2`
- `return-to-play-stage-3`

## Data Flow

```
scripts/ingest-biometrics.sh
    → data/biometrics-raw.json
        → data-collector agent (validate-data phase)
            → data/biometrics-validated.json
                → scripts/calculate-metrics.sh
                    → data/metrics-calculated.json
                        → workload-analyst agent
                            → data/workload-analysis.json
                                → injury-risk-scorer agent
                                    → data/risk-assessment.json
                                        → load-manager agent
                                            → data/load-recommendations.json
                                                → scripts/compile-report.sh (pre-flight)
                                                    → performance-reporter agent
                                                        → reports/weekly-report-YYYY-MM-DD.md
```

## Workflow Decision Routing

`score-injury-risk` issues a verdict (low/moderate/high/critical) — all verdicts route to `generate-recommendations`.

`verify-critical-recommendations` verifies recommendations for critical athletes:
- verdict `high` → proceed to `generate-report`
- verdict `critical` → loop back to `generate-recommendations` (max 2 attempts)

## Running the Pipeline

```bash
# Full daily monitoring pipeline
ao workflow run daily-monitoring

# Quick mid-week risk check (skip ingestion/report)
ao workflow run quick-check

# Monday weekly summary
ao workflow run weekly-summary

# Start daemon (picks up scheduled runs automatically)
ao daemon start
```

Schedules:
- Mon–Sat 6:00 AM: `daily-monitoring`
- Mon 7:00 AM: `weekly-summary` (comprehensive coaching report)
