#!/usr/bin/env bash
# notify.sh — Completion notification relay
#
# Problem: Sub-agents and remote coding sessions finish, but the main agent
# doesn't know until the next heartbeat (could be minutes). This script
# bridges that gap with immediate notification.
#
# Architecture:
#   Remote server (Hetzner) → SSH → Local machine (Mac Mini) → OpenClaw wake
#
# Two variants:
#   1. LOCAL (on the machine running OpenClaw):
#      Sources this file, calls notify "message" to wake the main agent.
#   2. REMOTE (on build server):
#      SSH into local machine, triggers notify, relays response.
#
# Usage (local):
#   source notify.sh
#   notify "Task completed: built REST API"
#
# Usage (remote, e.g. at end of claude-realtime.sh):
#   ssh your-local-machine "~/.openclaw/workspace/scripts/notify.sh 'Task done: API built'"

# === LOCAL VARIANT ===
# Call this on the machine running OpenClaw gateway

notify() {
    local msg="$1"
    local timeout="${2:-120}"

    # Primary: openclaw agent message (triggers agent turn — forces response)
    if command -v openclaw &>/dev/null; then
        openclaw agent -m "$msg" --agent main --timeout "$timeout" > /dev/null 2>&1 && return 0
    fi

    # Fallback: webhook wake event (system event — agent may not act on it)
    curl -s -X POST "http://localhost:18789/hooks/wake" \
        -H "Authorization: Bearer ${OPENCLAW_WAKE_TOKEN}" \
        -H "Content-Type: application/json" \
        -d "{\"text\":\"$msg\",\"mode\":\"now\"}" \
        > /dev/null 2>&1 || true
}

# === REMOTE VARIANT ===
# For build servers: SSH + notify + relay response back
#
# notify_remote() {
#     local status="$1"    # e.g. "SUCCESS", "FAILED"
#     local message="$2"
#     local log_file="$3"  # optional: path to agent output log
#
#     # Extract summary/cost/duration from log if available
#     local summary="" duration="" cost=""
#     if [ -n "$log_file" ] && [ -f "$log_file" ]; then
#         # Parse JSON log for result entry
#         if grep -q '"type":"result"' "$log_file" 2>/dev/null; then
#             local result_line
#             result_line=$(grep '"type":"result"' "$log_file" | tail -1)
#             summary=$(echo "$result_line" | python3 -c "
#                 import sys,json
#                 d=json.load(sys.stdin)
#                 print(d.get('result','')[:500])" 2>/dev/null || true)
#             cost=$(echo "$result_line" | python3 -c "
#                 import sys,json
#                 d=json.load(sys.stdin)
#                 print(f\"\${d.get('total_cost_usd',0):.2f}\")" 2>/dev/null || true)
#         fi
#     fi
#
#     local nova_text="[Claude Remote] $status | $message"
#     [ -n "$cost" ] && nova_text="$nova_text | \$$cost"
#
#     # SSH to local machine, trigger notify (async to avoid blocking)
#     (
#         ssh -o ConnectTimeout=5 -o BatchMode=yes "$LOCAL_HOST" \
#             "source ~/.openclaw/workspace/scripts/notify.sh && notify '$nova_text'"
#     ) &
# }

# Allow direct invocation: ./notify.sh "message"
if [[ "${BASH_SOURCE[0]}" == "${0}" ]] && [ -n "$1" ]; then
    notify "$@"
fi
