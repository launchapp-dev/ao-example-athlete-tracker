# Athlete Performance Tracker — Build Plan

## Overview

Athlete performance monitoring pipeline — ingest biometric and training data, analyze workload
trends, score injury risk using decision contracts, generate load management recommendations,
track recovery compliance, and produce weekly performance reports for coaching staff.

Demonstrates AO managing physical-world sports science operations with scheduled workflows,
command phases for data ingestion/calculations, decision contracts for injury risk classification,
and a multi-agent pipeline spanning data analysis through coaching communication.

## Agents

| Agent | Model | Role |
|---|---|---|
| **data-collector** | claude-haiku-4-5 | Fast ingestion — validates biometric readings, flags anomalous sensor data, normalizes units |
| **workload-analyst** | claude-sonnet-4-6 | Analyzes training load trends — acute:chronic workload ratio, monotony, strain, uses sequential thinking |
| **injury-risk-scorer** | claude-opus-4-6 | Senior sports scientist — evaluates injury risk from workload + biometric data, issues risk verdict |
| **load-manager** | claude-sonnet-4-6 | Generates individualized load management plans — training modifications, recovery protocols |
| **performance-reporter** | claude-haiku-4-5 | Compiles weekly performance summaries — metrics tables, trend charts data, coaching action items |

## Phase Pipeline

```
ingest-biometrics (command)
    ↓
validate-data (agent: data-collector)
    ↓
calculate-metrics (command)
    ↓
analyze-workload (agent: workload-analyst)
    ↓
score-injury-risk (agent: injury-risk-scorer)
    ├─ low/moderate → generate-recommendations (agent: load-manager)
    │                      ↓
    │                  compile-report (command)
    ├─ high → generate-recommendations (agent: load-manager)
    │              ↓
    │          compile-report (command)
    └─ critical → generate-recommendations (rework target if recommendations insufficient)
                       ↓
                   compile-report (command)
```

## Phase Details

### 1. `ingest-biometrics` (command)
- Script: `scripts/ingest-biometrics.sh`
- Reads raw data files from `data/incoming/` (GPS, heart rate, sleep, wellness questionnaires)
- Consolidates into `data/biometrics-raw.json` — one entry per athlete per session
- Simulates sensor data for demo purposes

### 2. `validate-data` (agent: data-collector)
- Reads `data/biometrics-raw.json`
- Validates each reading: heart rate within physiological range (30–220 bpm), GPS distance plausible, sleep hours 0–24, RPE 1–10
- Flags anomalous readings (e.g., HR spike to 250 = sensor error)
- Normalizes units (all distances to meters, all durations to minutes)
- Outputs: `data/biometrics-validated.json` — clean athlete data with quality flags
- Output contract: structured JSON with validation counts

### 3. `calculate-metrics` (command)
- Script: `scripts/calculate-metrics.sh`
- Computes derived training load metrics from validated biometrics:
  - Session RPE (sRPE) = RPE × session duration
  - Acute load (7-day rolling sum of sRPE)
  - Chronic load (28-day rolling average of sRPE)
  - Acute:Chronic Workload Ratio (ACWR) = acute / chronic
  - Training monotony = mean daily load / std deviation
  - Training strain = weekly load × monotony
  - Sleep quality score (composite of duration + quality rating)
  - Wellness delta (today vs 7-day average)
- Reads historical data from `data/history/` for rolling calculations
- Outputs: `data/metrics-calculated.json`

### 4. `analyze-workload` (agent: workload-analyst)
- Reads `data/metrics-calculated.json` and `data/history/` for trend context
- Uses sequential-thinking to evaluate each athlete's workload trajectory
- Identifies concerning patterns: rapid load spikes, high monotony, declining wellness
- Compares current ACWR against safe zone (0.8–1.3) per sport science literature
- Flags athletes with ACWR > 1.5 ("danger zone") or < 0.8 ("detraining")
- Outputs: `data/workload-analysis.json` — per-athlete analysis with risk indicators

### 5. `score-injury-risk` (agent: injury-risk-scorer)
- Reads `data/workload-analysis.json`, `data/biometrics-validated.json`, `config/athletes.yaml`
- Uses sequential-thinking for comprehensive multi-factor risk assessment
- Factors: ACWR, monotony, strain, sleep quality, wellness trends, injury history, age, sport demands
- Decision contract with 4 verdicts:
  - `low` — athlete in safe training zone, no intervention needed
  - `moderate` — some risk indicators present, monitor closely
  - `high` — multiple risk factors elevated, modify training load
  - `critical` — immediate intervention required, restrict from full training
- Outputs: `data/risk-assessment.json` — per-athlete risk scores with detailed reasoning

### 6. `generate-recommendations` (agent: load-manager)
- Reads `data/risk-assessment.json`, `config/athletes.yaml`, `config/training-protocols.yaml`
- For each athlete, generates specific load management recommendations:
  - Training load targets for next week (% of current)
  - Session type restrictions (e.g., no high-intensity for high-risk athletes)
  - Recovery protocol assignments (active recovery, rest day, physio referral)
  - Return-to-play progression for injured/recovering athletes
- Outputs: `data/load-recommendations.json` — individualized training prescriptions

### 7. `compile-report` (command)
- Script: `scripts/compile-report.sh`
- Aggregates all pipeline outputs into coaching-ready report
- Per-athlete summary: current load, risk level, recommendations, trend arrows
- Team-level dashboard: risk distribution, average load, wellness trends
- Outputs: `reports/weekly-report-{YYYY-MM-DD}.md`

## Workflows

### `daily-monitoring` (default)
Full pipeline: ingest → validate → calculate → analyze → score risk → recommendations → report.
Decision routing: injury-risk-scorer verdict determines urgency level in recommendations.
On `critical` verdict, generates recommendations and loops back to risk scorer to verify
recommendations are sufficient (max 2 rework attempts).

### `quick-check`
Lightweight assessment: takes already-validated data, recalculates metrics, and produces
a risk score. Skips full recommendations and report. Useful for mid-week spot checks.
Phases: calculate-metrics → analyze-workload → score-injury-risk

## Schedules

| Schedule | Cron | Workflow | Description |
|---|---|---|---|
| `daily-monitoring` | `0 6 * * 1-6` | daily-monitoring | Daily 6 AM — process overnight biometric data, assess readiness for today's training |
| `weekly-report` | `0 7 * * 1` | daily-monitoring | Monday 7 AM — comprehensive weekly report for coaching meeting |

## MCP Servers

- **filesystem** — read/write biometric data, configs, reports
- **sequential-thinking** — workload analyst and injury risk scorer use structured reasoning

## Directory Structure

```
athlete-tracker/
├── .ao/workflows/
│   ├── agents.yaml
│   ├── phases.yaml
│   ├── workflows.yaml
│   ├── schedules.yaml
│   └── mcp-servers.yaml
├── config/
│   ├── athletes.yaml            # Athlete roster: name, sport, position, age, injury history
│   └── training-protocols.yaml  # Recovery protocols, load targets by risk level
├── data/
│   ├── incoming/                # Raw sensor data drop zone (simulated)
│   ├── history/                 # Historical metrics for rolling calculations
│   └── .gitkeep
├── reports/                     # Weekly performance reports (generated)
│   └── .gitkeep
├── scripts/
│   ├── ingest-biometrics.sh     # Simulate/load biometric sensor data
│   ├── calculate-metrics.sh     # Compute sRPE, ACWR, monotony, strain
│   └── compile-report.sh        # Compile coaching-ready performance report
├── CLAUDE.md
└── README.md
```

## Key Design Decisions

- **Haiku for commodity work**: Data validation and report compilation are high-volume,
  low-complexity tasks — Haiku handles them fast and cheap.
- **Opus for injury risk scoring**: The most expensive model makes the critical safety
  decision. A missed high-risk assessment can lead to preventable injuries. Worth the cost.
- **Command phases for calculations**: Metric computation (ACWR, monotony, strain) is
  deterministic math — bash scripts are faster, cheaper, and more reliable than agents.
- **Rework on critical risk**: If the risk scorer flags an athlete as critical, the
  recommendations phase must produce adequate intervention. The risk scorer verifies
  the recommendations are sufficient before the pipeline completes.
- **Real sports science metrics**: Uses established metrics from the sports science
  literature (Banister, Gabbett) — ACWR, sRPE, monotony, strain. Not made-up scores.
- **Simulated biometrics**: `ingest-biometrics.sh` generates realistic sensor data.
  Replace with real GPS/HR/sleep tracker integrations for production use.

## Sample Data Shapes

### Biometric Reading (data/biometrics-raw.json)
```json
{
  "athlete_id": "ATH-001",
  "athlete_name": "Jordan Rivera",
  "session_date": "2026-03-29",
  "session_type": "team-training",
  "duration_min": 90,
  "rpe": 7,
  "heart_rate": {
    "avg_bpm": 152,
    "max_bpm": 186,
    "resting_bpm": 52
  },
  "gps": {
    "total_distance_m": 8450,
    "high_speed_running_m": 620,
    "sprint_distance_m": 180,
    "max_velocity_kmh": 31.2
  },
  "sleep": {
    "duration_hrs": 7.2,
    "quality_rating": 3
  },
  "wellness": {
    "fatigue": 3,
    "soreness": 4,
    "stress": 2,
    "mood": 4,
    "overall": 3.25
  }
}
```

### Calculated Metrics (data/metrics-calculated.json)
```json
{
  "athlete_id": "ATH-001",
  "athlete_name": "Jordan Rivera",
  "calculation_date": "2026-03-29",
  "session_rpe": 630,
  "acute_load_7d": 3150,
  "chronic_load_28d": 2800,
  "acwr": 1.125,
  "acwr_zone": "optimal",
  "monotony": 1.8,
  "strain": 5670,
  "sleep_quality_score": 72,
  "wellness_delta": -0.5,
  "wellness_trend": "declining"
}
```

### Risk Assessment (data/risk-assessment.json)
```json
{
  "athlete_id": "ATH-001",
  "athlete_name": "Jordan Rivera",
  "risk_level": "moderate",
  "risk_score": 0.45,
  "factors": {
    "acwr_risk": "low",
    "monotony_risk": "moderate",
    "wellness_risk": "moderate",
    "sleep_risk": "low",
    "injury_history_risk": "low"
  },
  "reasoning": "ACWR in optimal zone but monotony elevated (1.8 > 1.5 threshold) and wellness trending down over 3 days. No acute injury concern but fatigue accumulation warrants attention.",
  "recommended_action": "reduce_intensity"
}
```

### Load Recommendation (data/load-recommendations.json)
```json
{
  "athlete_id": "ATH-001",
  "athlete_name": "Jordan Rivera",
  "risk_level": "moderate",
  "next_week_load_target_pct": 85,
  "session_restrictions": ["no double sessions", "cap high-intensity at 20 min"],
  "recovery_protocol": "active-recovery-standard",
  "notes": "Reduce total load by 15% next week. Monitor wellness scores daily. If wellness drops below 2.5 average, escalate to high risk protocol.",
  "follow_up": "reassess Friday"
}
```
