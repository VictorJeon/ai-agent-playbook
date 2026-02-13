#!/usr/bin/env bash
# claude-realtime.sh — Collaborative multi-turn Claude Code on a remote server
#
# Architecture:
#   1. Send spec to remote server via SCP
#   2. Claude Code runs in collaborative (headed) mode — it stops at natural checkpoints
#   3. You provide feedback via file injection
#   4. Repeat until done or max rounds reached
#
# Usage:
#   claude-realtime.sh "Your spec here" ~/project --remote --bg
#   claude-realtime.sh "Your spec here" ~/project --remote --bg --max-rounds 20
#
# Feedback (from another terminal):
#   echo "Your feedback" > /tmp/claude-realtime/{job_id}/feedback
#   echo "DONE" > /tmp/claude-realtime/{job_id}/feedback    # Accept & finish
#   echo "ABORT" > /tmp/claude-realtime/{job_id}/feedback   # Cancel

set -euo pipefail

# ============================================================
# Configuration — CUSTOMIZE THESE
# ============================================================
REMOTE_HOST="${CLAUDE_REMOTE_HOST:-your-build-server}"  # SSH alias or hostname
REMOTE_DIR="${CLAUDE_REMOTE_DIR:-/tmp/claude-realtime}"
LOCAL_DIR="${CLAUDE_LOCAL_DIR:-/tmp/claude-realtime}"
MAX_ROUNDS="${MAX_ROUNDS:-10}"
NOTIFY_CMD="${NOTIFY_CMD:-echo}"  # Command to notify you (e.g., your messaging script)

# ============================================================
# Parse arguments
# ============================================================
SPEC="$1"
PROJECT_DIR="${2:-.}"
REMOTE=false
BACKGROUND=false

shift 2 || true
while [[ $# -gt 0 ]]; do
    case "$1" in
        --remote) REMOTE=true ;;
        --bg) BACKGROUND=true ;;
        --max-rounds) MAX_ROUNDS="$2"; shift ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
    shift
done

# ============================================================
# Generate job ID
# ============================================================
JOB_ID="rt-$(date +%Y%m%d-%H%M%S)"
JOB_DIR="$LOCAL_DIR/$JOB_ID"
mkdir -p "$JOB_DIR"

echo "$SPEC" > "$JOB_DIR/spec.md"
echo "Job: $JOB_ID"
echo "Spec saved to: $JOB_DIR/spec.md"

# ============================================================
# Main execution loop
# ============================================================
run_session() {
    local round=1

    while [[ $round -le $MAX_ROUNDS ]]; do
        echo "[Round $round/$MAX_ROUNDS] Starting Claude Code..."

        if $REMOTE; then
            # Copy spec to remote server
            ssh "$REMOTE_HOST" "mkdir -p $REMOTE_DIR/$JOB_ID"
            scp "$JOB_DIR/spec.md" "$REMOTE_HOST:$REMOTE_DIR/$JOB_ID/"

            # Run Claude Code on remote server
            # NOTE: Adjust the claude command to match your installation
            ssh "$REMOTE_HOST" "cd $PROJECT_DIR && claude --spec $REMOTE_DIR/$JOB_ID/spec.md" \
                > "$JOB_DIR/round-${round}-output.log" 2>&1 || true

            # Fetch results
            scp "$REMOTE_HOST:$REMOTE_DIR/$JOB_ID/result.md" "$JOB_DIR/round-${round}-result.md" 2>/dev/null || true
        else
            # Local execution
            cd "$PROJECT_DIR"
            claude --spec "$JOB_DIR/spec.md" \
                > "$JOB_DIR/round-${round}-output.log" 2>&1 || true
        fi

        echo "[Round $round] Claude Code finished. Waiting for feedback..."
        $NOTIFY_CMD "Claude Code round $round complete. Review: $JOB_DIR"

        # Wait for feedback file
        while [[ ! -f "$JOB_DIR/feedback" ]]; do
            sleep 5
        done

        FEEDBACK=$(cat "$JOB_DIR/feedback")
        rm "$JOB_DIR/feedback"

        if [[ "$FEEDBACK" == "DONE" ]]; then
            echo "[Round $round] Accepted. Job complete."
            $NOTIFY_CMD "Job $JOB_ID completed successfully after $round rounds."
            return 0
        elif [[ "$FEEDBACK" == "ABORT" ]]; then
            echo "[Round $round] Aborted by user."
            $NOTIFY_CMD "Job $JOB_ID aborted."
            return 1
        else
            # Append feedback to spec for next round
            echo -e "\n\n## Feedback (Round $round)\n\n$FEEDBACK" >> "$JOB_DIR/spec.md"
            echo "[Round $round] Feedback received. Starting next round..."
        fi

        round=$((round + 1))
    done

    echo "Max rounds ($MAX_ROUNDS) reached."
    $NOTIFY_CMD "Job $JOB_ID hit max rounds ($MAX_ROUNDS)."
}

# ============================================================
# Run in background or foreground
# ============================================================
if $BACKGROUND; then
    run_session &
    echo "Running in background. PID: $!"
    echo "Monitor: tail -f $JOB_DIR/round-*-output.log"
    echo "Feedback: echo 'your feedback' > $JOB_DIR/feedback"
else
    run_session
fi
