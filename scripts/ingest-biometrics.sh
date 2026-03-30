#!/usr/bin/env bash
# ingest-biometrics.sh
# Ingests biometric sensor data for all athletes.
# In production: connects to GPS tracker API, HR monitor sync, sleep tracker.
# In demo mode: generates realistic simulated data for the current session.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
DATA_DIR="$PROJECT_ROOT/data"
INCOMING_DIR="$DATA_DIR/incoming"
OUTPUT_FILE="$DATA_DIR/biometrics-raw.json"

mkdir -p "$INCOMING_DIR"
mkdir -p "$DATA_DIR/history"

SESSION_DATE=$(date +%Y-%m-%d)
echo "Ingesting biometric data for session date: $SESSION_DATE"

# Generate realistic simulated biometric data for 8 athletes
# In production, replace this block with real sensor API calls:
#   - GPS: Catapult/StatSports API
#   - Heart Rate: Polar/Garmin Connect API
#   - Sleep: Whoop/Oura API
#   - Wellness: TeamBuildr/Smartabase API

cat > "$OUTPUT_FILE" << EOF
[
  {
    "athlete_id": "ATH-001",
    "athlete_name": "Jordan Rivera",
    "session_date": "$SESSION_DATE",
    "session_type": "team-training",
    "duration_min": 92,
    "rpe": 7,
    "heart_rate": {
      "avg_bpm": 154,
      "max_bpm": 188,
      "resting_bpm": 51
    },
    "gps": {
      "total_distance_m": 8820,
      "high_speed_running_m": 680,
      "sprint_distance_m": 195,
      "max_velocity_kmh": 31.4
    },
    "sleep": {
      "duration_hrs": 6.8,
      "quality_rating": 3
    },
    "wellness": {
      "fatigue": 4,
      "soreness": 4,
      "stress": 3,
      "mood": 3
    }
  },
  {
    "athlete_id": "ATH-002",
    "athlete_name": "Casey Okonkwo",
    "session_date": "$SESSION_DATE",
    "session_type": "team-training",
    "duration_min": 75,
    "rpe": 6,
    "heart_rate": {
      "avg_bpm": 142,
      "max_bpm": 172,
      "resting_bpm": 55
    },
    "gps": {
      "total_distance_m": 6940,
      "high_speed_running_m": 380,
      "sprint_distance_m": 85,
      "max_velocity_kmh": 27.8
    },
    "sleep": {
      "duration_hrs": 8.1,
      "quality_rating": 4
    },
    "wellness": {
      "fatigue": 2,
      "soreness": 3,
      "stress": 2,
      "mood": 4
    }
  },
  {
    "athlete_id": "ATH-003",
    "athlete_name": "Alex Novak",
    "session_date": "$SESSION_DATE",
    "session_type": "team-training",
    "duration_min": 95,
    "rpe": 8,
    "heart_rate": {
      "avg_bpm": 162,
      "max_bpm": 196,
      "resting_bpm": 48
    },
    "gps": {
      "total_distance_m": 9450,
      "high_speed_running_m": 920,
      "sprint_distance_m": 340,
      "max_velocity_kmh": 33.7
    },
    "sleep": {
      "duration_hrs": 7.5,
      "quality_rating": 4
    },
    "wellness": {
      "fatigue": 3,
      "soreness": 3,
      "stress": 2,
      "mood": 5
    }
  },
  {
    "athlete_id": "ATH-004",
    "athlete_name": "Morgan Chen",
    "session_date": "$SESSION_DATE",
    "session_type": "modified-training",
    "duration_min": 65,
    "rpe": 5,
    "heart_rate": {
      "avg_bpm": 135,
      "max_bpm": 161,
      "resting_bpm": 58
    },
    "gps": {
      "total_distance_m": 5620,
      "high_speed_running_m": 180,
      "sprint_distance_m": 30,
      "max_velocity_kmh": 24.1
    },
    "sleep": {
      "duration_hrs": 5.9,
      "quality_rating": 2
    },
    "wellness": {
      "fatigue": 4,
      "soreness": 4,
      "stress": 4,
      "mood": 2
    }
  },
  {
    "athlete_id": "ATH-005",
    "athlete_name": "Sam Oduya",
    "session_date": "$SESSION_DATE",
    "session_type": "goalkeeper-session",
    "duration_min": 80,
    "rpe": 6,
    "heart_rate": {
      "avg_bpm": 138,
      "max_bpm": 169,
      "resting_bpm": 53
    },
    "gps": {
      "total_distance_m": 3820,
      "high_speed_running_m": 95,
      "sprint_distance_m": 45,
      "max_velocity_kmh": 22.3
    },
    "sleep": {
      "duration_hrs": 7.9,
      "quality_rating": 4
    },
    "wellness": {
      "fatigue": 2,
      "soreness": 2,
      "stress": 2,
      "mood": 4
    }
  },
  {
    "athlete_id": "ATH-006",
    "athlete_name": "Riley Ostrowski",
    "session_date": "$SESSION_DATE",
    "session_type": "team-training",
    "duration_min": 90,
    "rpe": 8,
    "heart_rate": {
      "avg_bpm": 158,
      "max_bpm": 193,
      "resting_bpm": 49
    },
    "gps": {
      "total_distance_m": 10200,
      "high_speed_running_m": 1150,
      "sprint_distance_m": 480,
      "max_velocity_kmh": 34.9
    },
    "sleep": {
      "duration_hrs": 7.2,
      "quality_rating": 3
    },
    "wellness": {
      "fatigue": 4,
      "soreness": 5,
      "stress": 3,
      "mood": 3
    }
  },
  {
    "athlete_id": "ATH-007",
    "athlete_name": "Drew Vasquez",
    "session_date": "$SESSION_DATE",
    "session_type": "modified-training",
    "duration_min": 55,
    "rpe": 7,
    "heart_rate": {
      "avg_bpm": 149,
      "max_bpm": 178,
      "resting_bpm": 60
    },
    "gps": {
      "total_distance_m": 5100,
      "high_speed_running_m": 210,
      "sprint_distance_m": 40,
      "max_velocity_kmh": 25.2
    },
    "sleep": {
      "duration_hrs": 6.2,
      "quality_rating": 2
    },
    "wellness": {
      "fatigue": 5,
      "soreness": 4,
      "stress": 3,
      "mood": 2
    }
  },
  {
    "athlete_id": "ATH-008",
    "athlete_name": "Zoe Hartley",
    "session_date": "$SESSION_DATE",
    "session_type": "team-training",
    "duration_min": 93,
    "rpe": 7,
    "heart_rate": {
      "avg_bpm": 156,
      "max_bpm": 191,
      "resting_bpm": 47
    },
    "gps": {
      "total_distance_m": 9100,
      "high_speed_running_m": 810,
      "sprint_distance_m": 260,
      "max_velocity_kmh": 32.1
    },
    "sleep": {
      "duration_hrs": 8.3,
      "quality_rating": 5
    },
    "wellness": {
      "fatigue": 2,
      "soreness": 2,
      "stress": 1,
      "mood": 5
    }
  }
]
EOF

echo "Wrote biometric data for 8 athletes to $OUTPUT_FILE"

# Seed history data if not already present
# In production, history is accumulated from previous pipeline runs
HISTORY_SEED="$DATA_DIR/history/ATH-001-history.json"
if [ ! -f "$HISTORY_SEED" ]; then
  echo "Seeding 28-day history data for rolling metric calculations..."
  bash "$SCRIPT_DIR/seed-history.sh" 2>/dev/null || true
fi

echo "Biometric ingestion complete."
