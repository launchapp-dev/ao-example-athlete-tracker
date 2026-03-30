#!/usr/bin/env bash
# calculate-metrics.sh
# Computes derived training load metrics from validated biometric data.
# Uses established sports science formulas (Banister, Gabbett ACWR framework).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
DATA_DIR="$PROJECT_ROOT/data"
VALIDATED_FILE="$DATA_DIR/biometrics-validated.json"
OUTPUT_FILE="$DATA_DIR/metrics-calculated.json"
HISTORY_DIR="$DATA_DIR/history"

if [ ! -f "$VALIDATED_FILE" ]; then
  echo "ERROR: $VALIDATED_FILE not found. Run validate-data phase first." >&2
  exit 1
fi

echo "Calculating training load metrics from validated biometrics..."

# Python is used for the arithmetic — more readable than bash math
python3 << 'PYTHON_EOF'
import json
import os
import math
from datetime import datetime, timedelta

DATA_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data")
VALIDATED_FILE = os.path.join(DATA_DIR, "biometrics-validated.json")
OUTPUT_FILE = os.path.join(DATA_DIR, "metrics-calculated.json")
HISTORY_DIR = os.path.join(DATA_DIR, "history")

with open(VALIDATED_FILE) as f:
    athletes = json.load(f)

results = []

for athlete in athletes:
    athlete_id = athlete["athlete_id"]
    duration = athlete.get("duration_min", 0)
    rpe = athlete.get("rpe", 0)

    # Session RPE (sRPE) = RPE × duration in minutes
    session_rpe = rpe * duration

    # Load 28-day history for rolling calculations
    history_file = os.path.join(HISTORY_DIR, f"{athlete_id}-history.json")
    history_loads = []
    if os.path.exists(history_file):
        with open(history_file) as f:
            history = json.load(f)
            history_loads = [entry.get("session_rpe", 0) for entry in history.get("sessions", [])]

    # Ensure we have at least some history (pad with estimated baseline if sparse)
    all_loads = history_loads + [session_rpe]

    # Acute load: 7-day rolling sum
    acute_loads = all_loads[-7:] if len(all_loads) >= 7 else all_loads
    acute_load_7d = sum(acute_loads)

    # Chronic load: 28-day average × 7 (to compare with acute)
    chronic_loads = all_loads[-28:] if len(all_loads) >= 28 else all_loads
    chronic_load_daily_avg = sum(chronic_loads) / len(chronic_loads) if chronic_loads else session_rpe
    chronic_load_28d = chronic_load_daily_avg * 7  # express as weekly equivalent

    # Acute:Chronic Workload Ratio
    if chronic_load_28d > 0:
        acwr = round(acute_load_7d / chronic_load_28d, 3)
    else:
        acwr = 1.0

    # ACWR zone classification
    if acwr < 0.8:
        acwr_zone = "detraining"
    elif acwr <= 1.3:
        acwr_zone = "optimal"
    elif acwr <= 1.5:
        acwr_zone = "caution"
    else:
        acwr_zone = "danger"

    # Training monotony = mean daily load / std deviation (last 7 days)
    if len(acute_loads) > 1:
        mean_load = sum(acute_loads) / len(acute_loads)
        variance = sum((x - mean_load) ** 2 for x in acute_loads) / len(acute_loads)
        std_dev = math.sqrt(variance)
        monotony = round(mean_load / std_dev, 2) if std_dev > 0 else 1.0
    else:
        monotony = 1.0

    # Training strain = weekly load × monotony
    strain = round(acute_load_7d * monotony, 0)

    # Sleep quality score (composite: duration score + quality rating score)
    sleep = athlete.get("sleep", {})
    sleep_hrs = sleep.get("duration_hrs", 7)
    sleep_quality = sleep.get("quality_rating", 3)
    # Optimal sleep: 7–9 hours = 100 score
    if 7.0 <= sleep_hrs <= 9.0:
        duration_score = 100
    elif sleep_hrs < 7.0:
        duration_score = max(0, int(60 + (sleep_hrs - 4) * 13.3))
    else:
        duration_score = max(0, int(100 - (sleep_hrs - 9) * 15))
    quality_score = sleep_quality * 20  # 1–5 scale → 0–100
    sleep_quality_score = int((duration_score * 0.6) + (quality_score * 0.4))

    # Wellness delta: compare today vs 7-day history average
    wellness = athlete.get("wellness", {})
    wellness_overall = wellness.get("overall", (
        wellness.get("fatigue", 3) +
        wellness.get("soreness", 3) +
        wellness.get("stress", 3) +
        wellness.get("mood", 3)
    ) / 4)

    # Get historical wellness average from history
    wellness_history = []
    if os.path.exists(history_file):
        with open(history_file) as f:
            history = json.load(f)
            wellness_history = [
                entry.get("wellness_overall", 3.0)
                for entry in history.get("sessions", [])[-7:]
            ]

    if wellness_history:
        wellness_7d_avg = sum(wellness_history) / len(wellness_history)
        wellness_delta = round(wellness_overall - wellness_7d_avg, 2)
    else:
        wellness_delta = 0.0

    if wellness_delta < -0.3:
        wellness_trend = "declining"
    elif wellness_delta > 0.3:
        wellness_trend = "improving"
    else:
        wellness_trend = "stable"

    results.append({
        "athlete_id": athlete_id,
        "athlete_name": athlete.get("athlete_name", ""),
        "calculation_date": athlete.get("session_date", datetime.now().strftime("%Y-%m-%d")),
        "session_rpe": session_rpe,
        "acute_load_7d": acute_load_7d,
        "chronic_load_28d": round(chronic_load_28d, 0),
        "acwr": acwr,
        "acwr_zone": acwr_zone,
        "monotony": monotony,
        "strain": strain,
        "sleep_quality_score": sleep_quality_score,
        "wellness_overall": round(wellness_overall, 2),
        "wellness_delta": wellness_delta,
        "wellness_trend": wellness_trend
    })

with open(OUTPUT_FILE, "w") as f:
    json.dump(results, f, indent=2)

print(f"Calculated metrics for {len(results)} athletes → {OUTPUT_FILE}")
for r in results:
    print(f"  {r['athlete_id']} ({r['athlete_name']}): ACWR={r['acwr']} [{r['acwr_zone']}], monotony={r['monotony']}, sleep={r['sleep_quality_score']}/100, wellness={r['wellness_trend']}")

PYTHON_EOF

echo "Metric calculation complete."
