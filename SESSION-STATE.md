# SESSION-STATE.md — Write-Ahead Log

This file is your agent's RAM. Chat history is ephemeral; this persists.

## How It Works

Every time something important happens — a decision, a correction, a new fact — **write it here first, then respond.** This ensures state survives context window resets and session compaction.

## Current Active Tasks

### 1. [ACTIVE] Example Project — Feature Implementation
- **Status**: Design phase complete, implementation started
- **Key decisions**: Using React + Bun, API-first architecture
- **Files**: `src/api/server.ts`, `src/components/Dashboard.tsx`
- **Next**: Implement auth middleware → connect to DB → deploy

### 2. [PAUSED] Another Project — On Hold
- **Paused reason**: Waiting for API keys from partner
- **Status**: 80% complete, blocked on external dependency
- **Next**: Resume when keys arrive

### 3. [WAITING:Human] Design Review
- **Status**: Submitted 3 options, awaiting selection
- **Next**: Implement chosen option

## Completed Pipelines
- ✅ Example: Initial setup + CI/CD + deployment

## Infrastructure Notes
- Build server: `your-server` (SSH alias)
- Deployment: Vercel (auto-deploy from main branch)

---

### Tags

| Tag | Meaning |
|-----|---------|
| `[ACTIVE]` | Currently being worked on |
| `[PAUSED]` | Stopped, can resume |
| `[WAITING:Human]` | Blocked on human input |
| `[DONE]` | Completed |
