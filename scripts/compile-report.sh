#!/usr/bin/env bash
# compile-report.sh
# Aggregates pipeline outputs and triggers the performance-reporter agent.
# The actual report generation is done by the generate-report agent phase.
# This script validates all required inputs exist before the agent runs.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
DATA_DIR="$PROJECT_ROOT/data"
REPORTS_DIR="$PROJECT_ROOT/reports"
REPORT_DATE=$(date +%Y-%m-%d)

mkdir -p "$REPORTS_DIR"

echo "=== Compile Report: Pre-flight Check ==="
echo "Report date: $REPORT_DATE"

# Verify all required pipeline outputs are present
REQUIRED_FILES=(
  "$DATA_DIR/biometrics-validated.json"
  "$DATA_DIR/metrics-calculated.json"
  "$DATA_DIR/workload-analysis.json"
  "$DATA_DIR/risk-assessment.json"
  "$DATA_DIR/load-recommendations.json"
)

MISSING=0
for FILE in "${REQUIRED_FILES[@]}"; do
  if [ ! -f "$FILE" ]; then
    echo "MISSING: $FILE"
    MISSING=$((MISSING + 1))
  else
    echo "  ✓ $(basename "$FILE")"
  fi
done

if [ "$MISSING" -gt 0 ]; then
  echo "ERROR: $MISSING required pipeline output(s) missing. Cannot compile report." >&2
  exit 1
fi

echo ""
echo "All pipeline outputs present. Generating report summary..."

# Quick stats for logging
python3 << 'PYTHON_EOF'
import json, os

DATA_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data")

risk_file = os.path.join(DATA_DIR, "risk-assessment.json")
recs_file = os.path.join(DATA_DIR, "load-recommendations.json")

with open(risk_file) as f:
    risk_data = json.load(f)

with open(recs_file) as f:
    recs_data = json.load(f)

risk_counts = {"critical": 0, "high": 0, "moderate": 0, "low": 0}
for a in risk_data:
    level = a.get("risk_level", "low")
    risk_counts[level] = risk_counts.get(level, 0) + 1

print(f"Risk distribution: {risk_counts}")
print(f"Athletes with recommendations: {len(recs_data)}")

critical_athletes = [a["athlete_name"] for a in risk_data if a.get("risk_level") == "critical"]
high_athletes = [a["athlete_name"] for a in risk_data if a.get("risk_level") == "high"]

if critical_athletes:
    print(f"CRITICAL: {', '.join(critical_athletes)}")
if high_athletes:
    print(f"HIGH: {', '.join(high_athletes)}")

PYTHON_EOF

echo ""
echo "Pre-flight complete. Report agent will write to: $REPORTS_DIR/weekly-report-$REPORT_DATE.md"
