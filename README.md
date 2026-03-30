# Athlete Performance Tracker

Automated athlete monitoring pipeline — ingest biometric data, calculate training load metrics, score injury risk with decision contracts, generate individualized load recommendations, and deliver weekly performance reports to coaching staff.

## Workflow Diagram

```
                    ┌─────────────────────────────────────────┐
                    │         daily-monitoring workflow        │
                    └─────────────────────────────────────────┘

  [ingest-biometrics]        command      bash scripts/ingest-biometrics.sh
           │                              Simulates GPS, HR, sleep, wellness data
           ▼
  [validate-data]            agent        data-collector (haiku-4-5)
           │                              Validates physiological ranges, normalizes units
           ▼
  [calculate-metrics]        command      bash scripts/calculate-metrics.sh
           │                              Computes sRPE, ACWR, monotony, strain
           ▼
  [analyze-workload]         agent        workload-analyst (sonnet-4-6)
           │                              ACWR zones, monotony trends, risk indicators
           ▼                              Uses sequential-thinking MCP
  [score-injury-risk]        agent        injury-risk-scorer (opus-4-6)
           │                              Multi-factor risk assessment
           │                              Decision contract: low/moderate/high/critical
           │                              All verdicts ──────────────────────────┐
           ▼                                                                     │
  [generate-recommendations] agent        load-manager (sonnet-4-6)             │
           │                              Per-athlete load prescriptions        │
           ▼                              Recovery protocol assignments         │
  [verify-critical-recs]     agent        injury-risk-scorer (opus-4-6)         │
           │                              Verifies critical-risk plans adequate  │
           ├── verdict: high  ────────────────────────────────────────┐         │
           └── verdict: critical  ───────────────────────────────────►┘         │
                (max 2 rework attempts)   loops back to recommendations          │
           ▼                                                                     │
  [generate-report]          agent        performance-reporter (haiku-4-5) ◄────┘
                                          Weekly coaching report (markdown)
```

## Quick Start

```bash
cd examples/athlete-tracker

# Start the daemon (picks up scheduled runs automatically)
ao daemon start

# Or run a specific workflow manually
ao workflow run daily-monitoring

# Quick mid-week risk check (no report generation)
ao workflow run quick-check

# Watch live pipeline progress
ao daemon stream --pretty
```

## Agents

| Agent | Model | Role |
|---|---|---|
| **data-collector** | claude-haiku-4-5 | Validates biometric sensor data, flags anomalies, normalizes units |
| **workload-analyst** | claude-sonnet-4-6 | Analyzes ACWR, monotony, strain trends; identifies risk indicators using sequential thinking |
| **injury-risk-scorer** | claude-opus-4-6 | Senior sports scientist — comprehensive multi-factor risk assessment; issues low/moderate/high/critical verdicts |
| **load-manager** | claude-sonnet-4-6 | Generates individualized training prescriptions and recovery protocol assignments |
| **performance-reporter** | claude-haiku-4-5 | Compiles coaching-ready weekly performance reports with action items |

## AO Features Demonstrated

| Feature | Where Used |
|---|---|
| **Scheduled workflows** | Mon–Sat 6AM daily monitoring, Mon 7AM weekly summary |
| **Command phases** | Biometric ingestion, metric calculation, report pre-flight |
| **Decision contracts** | `score-injury-risk` → 4-way verdict routing (low/moderate/high/critical) |
| **Rework loops** | Critical athlete recommendations verified and looped if inadequate |
| **Multi-agent pipeline** | 5 agents with distinct models and specializations |
| **Output contracts** | Structured JSON output validation at each pipeline stage |
| **Phase routing** | All risk verdicts converge to recommendations; critical loops back |
| **Mixed models** | Haiku (commodity), Sonnet (analysis), Opus (high-stakes decisions) |
| **Sequential thinking** | Workload analyst and risk scorer use structured reasoning chains |

## Requirements

**Runtime**
- AO daemon (`ao daemon start`)
- Python 3.8+ (for metric calculations in bash scripts)
- Node.js 18+ (for MCP servers via npx)

**MCP Servers** (auto-installed via npx)
- `@modelcontextprotocol/server-filesystem` — reads/writes data files and reports
- `@modelcontextprotocol/server-sequential-thinking` — structured reasoning for workload analysis and risk scoring

**API Keys**
- Anthropic API key (required for all agents)
- No external sport data API keys needed — demo uses simulated data

**For Production Use** (replace simulated data in `scripts/ingest-biometrics.sh`):
- Catapult/StatSports API credentials (GPS tracking)
- Polar/Garmin Connect API credentials (heart rate monitors)
- Whoop/Oura API credentials (sleep tracking)
- TeamBuildr/Smartabase API credentials (wellness questionnaires)

## Project Structure

```
athlete-tracker/
├── .ao/workflows/
│   ├── agents.yaml              # 5 agent profiles with detailed system prompts
│   ├── phases.yaml              # 8 phases: 3 command, 5 agent
│   ├── workflows.yaml           # 3 workflows: daily-monitoring, quick-check, weekly-summary
│   ├── schedules.yaml           # 2 cron schedules
│   └── mcp-servers.yaml        # filesystem + sequential-thinking
├── config/
│   ├── athletes.yaml            # 8-player roster with injury history
│   └── training-protocols.yaml  # Recovery protocol library (9 protocols)
├── data/
│   ├── incoming/               # Raw sensor data drop zone
│   ├── history/                # 28-day session history (ACWR calculations)
│   ├── biometrics-raw.json     # Generated by ingest-biometrics.sh
│   ├── biometrics-validated.json
│   ├── metrics-calculated.json
│   ├── workload-analysis.json
│   ├── risk-assessment.json
│   └── load-recommendations.json
├── reports/
│   └── weekly-report-YYYY-MM-DD.md  # Generated coaching reports
├── scripts/
│   ├── ingest-biometrics.sh    # Simulates sensor data ingestion
│   ├── calculate-metrics.sh    # Computes sRPE, ACWR, monotony, strain
│   ├── compile-report.sh       # Pre-flight check before report generation
│   └── seed-history.sh         # One-time bootstrap of 28-day history
├── CLAUDE.md                   # Agent context and domain reference
└── README.md
```

## Sports Science Background

This pipeline implements established training load monitoring methodology:

- **sRPE** (Session RPE): `RPE × duration_minutes` — validated subjective load metric (Foster 1998)
- **ACWR** (Acute:Chronic Workload Ratio): `7-day load / 28-day average` — injury risk predictor (Gabbett 2016)
  - Safe zone: 0.8–1.3 | Caution: 1.3–1.5 | Danger: > 1.5
- **Monotony**: `mean_daily_load / std_deviation` — high monotony (> 2.0) = overuse risk (Foster 1998)
- **Strain**: `weekly_load × monotony` — accumulated fatigue indicator

## Sample Run Output

```
$ ao workflow run daily-monitoring

→ [ingest-biometrics]  Wrote biometric data for 8 athletes
→ [validate-data]      8 athletes processed, 2 anomalies flagged
→ [calculate-metrics]  ATH-007 ACWR=1.62 [danger], ATH-004 ACWR=1.41 [caution]
→ [analyze-workload]   ATH-007: overloaded, ATH-004: caution zone
→ [score-injury-risk]  ATH-007: critical (ACWR 1.62 + poor wellness + injury history)
                       ATH-004: high (ACWR 1.41 + poor sleep + declining wellness)
→ [generate-recommendations]  Plans generated for all 8 athletes
→ [verify-critical-recs]      ATH-007 plan adequate → verdict: high
→ [generate-report]    Report: reports/weekly-report-2026-03-30.md
```
