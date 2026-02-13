#!/usr/bin/env bash
# spawn.sh — Sub-agent task runner with self-verification
#
# Spawns isolated agent sessions for async work (research, analysis, data processing).
# Results are announced back to the main session.
#
# Usage:
#   spawn.sh run "Analyze competitor pricing" --verify "Must include 5+ competitors with prices"
#   spawn.sh run "Research market size" --model gpt --timeout 15m
#   spawn.sh status              # Check running jobs
#   spawn.sh result              # Get latest result
#   spawn.sh list                # List all jobs
#   spawn.sh log                 # View event log

set -euo pipefail

# ============================================================
# Configuration — CUSTOMIZE THESE
# ============================================================
JOBS_DIR="${SPAWN_JOBS_DIR:-/tmp/spawn-jobs}"
DEFAULT_MODEL="${SPAWN_DEFAULT_MODEL:-sonnet}"
DEFAULT_TIMEOUT="${SPAWN_DEFAULT_TIMEOUT:-15m}"
OPENCLAW_CMD="${OPENCLAW_CMD:-openclaw}"

# ============================================================
# Commands
# ============================================================
ACTION="${1:-help}"
shift || true

case "$ACTION" in
    run)
        TASK="$1"; shift || true
        MODEL="$DEFAULT_MODEL"
        TIMEOUT="$DEFAULT_TIMEOUT"
        VERIFY=""

        while [[ $# -gt 0 ]]; do
            case "$1" in
                --model) MODEL="$2"; shift 2 ;;
                --timeout) TIMEOUT="$2"; shift 2 ;;
                --verify) VERIFY="$2"; shift 2 ;;
                *) echo "Unknown option: $1"; exit 1 ;;
            esac
        done

        JOB_ID="spawn-$(date +%Y%m%d-%H%M%S)-$$"
        JOB_DIR="$JOBS_DIR/$JOB_ID"
        mkdir -p "$JOB_DIR"

        # Build the full task prompt
        FULL_TASK="$TASK"
        if [[ -n "$VERIFY" ]]; then
            FULL_TASK="$FULL_TASK

---
## Self-Verification (REQUIRED)
Before completing, verify against these criteria:
$VERIFY

End your response with exactly one of:
- ✅ VERIFY_PASS — All criteria met
- ❌ VERIFY_FAIL — Criteria not met (explain why)"
        fi

        # Save job metadata
        cat > "$JOB_DIR/meta.json" << EOF
{
    "id": "$JOB_ID",
    "task": $(echo "$TASK" | jq -Rs .),
    "model": "$MODEL",
    "timeout": "$TIMEOUT",
    "verify": $(echo "$VERIFY" | jq -Rs .),
    "created": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
    "status": "running"
}
EOF

        echo "Spawning: $JOB_ID"
        echo "Model: $MODEL"
        echo "Task: $TASK"
        [[ -n "$VERIFY" ]] && echo "Verify: $VERIFY"

        # Launch via OpenClaw cron (isolated session)
        # NOTE: Adapt this to your agent runtime's spawn mechanism
        $OPENCLAW_CMD cron add \
            --name "$JOB_ID" \
            --session isolated \
            --payload-kind agentTurn \
            --payload-message "$FULL_TASK" \
            --payload-model "$MODEL" \
            --schedule-kind at \
            --schedule-at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
            --delivery-mode announce \
            2>&1 | tee "$JOB_DIR/launch.log"

        echo ""
        echo "Job launched. Monitor: spawn.sh status"
        echo "Results: spawn.sh result"
        ;;

    status)
        echo "=== Spawn Jobs ==="
        if [[ -d "$JOBS_DIR" ]]; then
            for job_dir in "$JOBS_DIR"/spawn-*; do
                [[ -f "$job_dir/meta.json" ]] || continue
                id=$(jq -r .id "$job_dir/meta.json")
                status=$(jq -r .status "$job_dir/meta.json")
                task=$(jq -r '.task[:60]' "$job_dir/meta.json")
                echo "  $id [$status] $task"
            done
        else
            echo "  No jobs found."
        fi
        ;;

    result)
        # Show the most recent job's result
        LATEST=$(ls -td "$JOBS_DIR"/spawn-* 2>/dev/null | head -1)
        if [[ -n "$LATEST" && -f "$LATEST/meta.json" ]]; then
            echo "=== Latest: $(jq -r .id "$LATEST/meta.json") ==="
            jq . "$LATEST/meta.json"
        else
            echo "No results found."
        fi
        ;;

    list)
        if [[ -d "$JOBS_DIR" ]]; then
            ls -lt "$JOBS_DIR"/spawn-*/meta.json 2>/dev/null | head -20
        else
            echo "No jobs found."
        fi
        ;;

    log)
        if [[ -d "$JOBS_DIR" ]]; then
            for job_dir in "$JOBS_DIR"/spawn-*; do
                [[ -f "$job_dir/launch.log" ]] && cat "$job_dir/launch.log"
            done | tail -50
        fi
        ;;

    help|*)
        cat << 'EOF'
spawn.sh — Sub-agent task runner

Commands:
  run "task" [options]    Spawn a new sub-agent task
    --model MODEL         Model to use (default: sonnet)
    --timeout TIMEOUT     Max runtime (default: 15m)
    --verify "criteria"   Self-verification criteria

  status                  Show job statuses
  result                  Show latest result
  list                    List all jobs
  log                     View event logs

Examples:
  spawn.sh run "Research top 10 competitors in food delivery" --model gpt --verify "Must include revenue data"
  spawn.sh run "Summarize this PDF and extract key metrics" --timeout 10m
  spawn.sh status
EOF
        ;;
esac
