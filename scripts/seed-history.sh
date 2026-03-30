#!/usr/bin/env bash
# seed-history.sh
# Generates 28 days of historical biometric data for each athlete.
# Used on first run to bootstrap rolling metric calculations (ACWR, monotony).
# In production, this history accumulates from real pipeline runs.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
HISTORY_DIR="$PROJECT_ROOT/data/history"

mkdir -p "$HISTORY_DIR"

echo "Seeding 28-day history for rolling metric calculations..."

python3 << 'PYTHON_EOF'
import json
import os
import random
import math
from datetime import datetime, timedelta

HISTORY_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "data", "history"
)
os.makedirs(HISTORY_DIR, exist_ok=True)

# Baseline profiles per athlete — their typical weekly load (sRPE per session)
ATHLETE_PROFILES = {
    "ATH-001": {"base_rpe": 6.5, "base_duration": 85, "sessions_per_week": 5, "wellness_base": 3.2},
    "ATH-002": {"base_rpe": 6.0, "base_duration": 75, "sessions_per_week": 4, "wellness_base": 3.5},
    "ATH-003": {"base_rpe": 7.0, "base_duration": 90, "sessions_per_week": 5, "wellness_base": 3.8},
    "ATH-004": {"base_rpe": 5.5, "base_duration": 70, "sessions_per_week": 4, "wellness_base": 3.0},
    "ATH-005": {"base_rpe": 6.0, "base_duration": 80, "sessions_per_week": 5, "wellness_base": 3.6},
    "ATH-006": {"base_rpe": 7.5, "base_duration": 88, "sessions_per_week": 5, "wellness_base": 3.4},
    "ATH-007": {"base_rpe": 6.0, "base_duration": 60, "sessions_per_week": 4, "wellness_base": 2.8},
    "ATH-008": {"base_rpe": 6.8, "base_duration": 88, "sessions_per_week": 5, "wellness_base": 4.0},
}

today = datetime.now()

for athlete_id, profile in ATHLETE_PROFILES.items():
    sessions = []
    # Simulate increasing load over last 28 days (ATH-007 and ATH-004 get a spike)
    for days_ago in range(28, 0, -1):
        session_date = today - timedelta(days=days_ago)
        # Skip some days (rest days / non-training days)
        sessions_per_week = profile["sessions_per_week"]
        day_of_week = session_date.weekday()  # 0=Mon, 6=Sun
        is_training_day = day_of_week < sessions_per_week

        if not is_training_day:
            continue

        # Progressive overload trend with some noise
        load_multiplier = 1.0 + (days_ago < 14) * 0.1  # last 2 weeks slightly higher

        # ATH-007 and ATH-004: simulate a load spike in last 7 days
        if athlete_id in ("ATH-007",) and days_ago <= 7:
            load_multiplier = 1.6
        if athlete_id in ("ATH-004",) and days_ago <= 5:
            load_multiplier = 1.3

        rpe = min(10, profile["base_rpe"] * (1 + random.uniform(-0.15, 0.2)))
        duration = profile["base_duration"] * load_multiplier * (1 + random.uniform(-0.1, 0.1))
        session_rpe = int(rpe * duration)

        # Wellness: ATH-004 and ATH-007 show declining wellness
        wellness_noise = random.uniform(-0.3, 0.3)
        if athlete_id in ("ATH-007", "ATH-004") and days_ago <= 7:
            wellness_noise -= 0.5
        wellness_overall = max(1.0, min(5.0, profile["wellness_base"] + wellness_noise))

        sessions.append({
            "date": session_date.strftime("%Y-%m-%d"),
            "session_rpe": session_rpe,
            "rpe": round(rpe, 1),
            "duration_min": int(duration),
            "wellness_overall": round(wellness_overall, 2)
        })

    history_data = {
        "athlete_id": athlete_id,
        "sessions": sessions,
        "generated_at": today.strftime("%Y-%m-%d")
    }

    out_file = os.path.join(HISTORY_DIR, f"{athlete_id}-history.json")
    with open(out_file, "w") as f:
        json.dump(history_data, f, indent=2)

    print(f"  {athlete_id}: {len(sessions)} historical sessions seeded")

print(f"\nHistory seeded to {HISTORY_DIR}/")
PYTHON_EOF

echo "History seeding complete."
