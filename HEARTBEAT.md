# HEARTBEAT.md — Reconciliation Loop

Run this on a schedule (e.g., every 5-15 minutes via cron) to detect drift and stalled work.

## Steps (every heartbeat)

1. Read `SESSION-STATE.md`
2. Compare with actual workspace state (`git status`, running processes)
3. If drift detected → Update `SESSION-STATE.md` to match reality
4. If stalled task detected (>1h no progress):
   a. Alert the human via messaging
   b. Wake the main session to resume work
   → Heartbeat only detects + alerts. Main session does the actual work.
5. If task tracker exists (e.g., `tasks.json`): sync with SESSION-STATE.md
6. If everything is normal → Reply `HEARTBEAT_OK`

## Why This Exists

Without this, the agent's internal state slowly drifts from reality:
- A task marked "active" that actually stalled 2 hours ago
- A file marked "modified" that was already committed
- A process that crashed silently

The heartbeat catches these before they compound into bigger problems.
