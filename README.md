# AI Agent Playbook

**A battle-tested framework for running AI agents that actually get things done.**

This isn't a library or SDK. It's an operating system for AI agent workflows — built from 10+ days of real production use, dozens of failures, and hard-won lessons.

## What This Is

A startup founder and his AI agent (running on [OpenClaw](https://openclaw.ai) + Claude) built a system to:

- **Delegate coding tasks** to Claude Code on a remote build server
- **Spawn sub-agents** for research, analysis, and async work
- **Self-heal** via heartbeat reconciliation loops
- **Accumulate institutional knowledge** in structured memory files

The result: a solo founder operating at the output of a small team.

## Why Not an SDK?

Because the value isn't in the code — it's in the **operating philosophy**.

We tried headless autonomous agents. They failed 3 times. We tried "just be more careful next time." That failed too. Every rule in this repo exists because we hit a wall and had to build a structural fix.

**"Willpower ≠ Enforcement"** is the core principle. Rules alone don't work for LLMs. Only structural enforcement (scripts, code, format constraints) actually prevents repeated failures.

## Architecture

```
┌─────────────────────────────────────────────────┐
│  You (Human)                                     │
│  └─ Chat with your AI agent via Telegram/etc.   │
└──────────────┬──────────────────────────────────┘
               │
┌──────────────▼──────────────────────────────────┐
│  Main Agent (on OpenClaw)                        │
│  ├─ AGENTS.md    → Operating rules & lessons     │
│  ├─ SOUL.md      → Personality & tone            │
│  ├─ SESSION-STATE.md → Current work (WAL)        │
│  ├─ MEMORY.md    → Long-term knowledge           │
│  └─ HEARTBEAT.md → Self-reconciliation loop      │
│                                                   │
│  Delegation decisions:                            │
│  ├─ Small tasks (<100 lines) → Direct            │
│  ├─ Coding (>100 lines) → claude-realtime.sh     │
│  └─ Research/analysis → spawn.sh                 │
└──────────────┬──────────────┬───────────────────┘
               │              │
┌──────────────▼────┐ ┌──────▼──────────────────┐
│  Remote Build      │ │  Sub-Agent Sessions      │
│  Build Server      │ │  (Isolated, one-shot)    │
│                    │ │                           │
│  Claude Code runs  │ │  Model routing:           │
│  in collaborative  │ │  ├─ GPT: web research     │
│  (headed) mode     │ │  ├─ Sonnet: structuring   │
│                    │ │  └─ Opus: complex reasoning│
│  notify.sh ────────┼──→ Agent wakes on completion │
└────────────────────┘ └───────────────────────────┘
```

## Key Lessons (Earned the Hard Way)

### 1. Headed > Headless

We evaluated fully autonomous agents (RALPH-style). Rejected them.

**Why:** When you stuff all answers into the spec and say "don't ask questions," you get a dumb executor, not a collaborator. Claude Code works best as a **pair programmer** — it asks questions at natural checkpoints, you answer with context, it continues.

Three separate times we caught ourselves writing "DO NOT re-ask" in specs. Each time, output quality dropped. The pattern is now structurally blocked in our operating rules.

### 2. Spec Quality = 70% of Output

```
Spec quality    → 70% of result
Feedback loops  → 20% of result
Model choice    → 10% of result
```

A perfect model with a vague spec produces garbage. A mediocre model with a precise spec produces usable output. We learned this by running the same task on different models with identical specs.

### 3. Model Routing by Task Type

We A/B tested this with identical research tasks:

| Task Type | Best Model | Why |
|-----------|-----------|-----|
| Web research (depth needed) | GPT (latest) | Aggressive `web_fetch`, verifies primary sources |
| Structuring & formatting | Sonnet | Follows instructions precisely, systematic output |
| Complex reasoning & judgment | Opus | Multi-step reasoning, nuanced decisions |

This isn't theory — GPT did 6x more web fetches than Sonnet on the same research prompt and produced materially deeper analysis.

### 4. Willpower ≠ Enforcement

"I'll be more careful next time" is meaningless for an LLM. The only fixes that work are structural:

- ❌ "Remember to check before deleting" → Forgotten by next session
- ✅ Script that requires `--confirm` flag → Physically impossible to skip
- ❌ "Don't run Claude Code locally" → Will happen under pressure
- ✅ Script that SSHs to remote server automatically → Can't run locally

### 5. Async Feedback Loops

Sub-agents can't have real-time conversations with the main agent. But you can iterate:

1. Spawn sub-agent with spec → it works → announces result
2. Main agent reviews result → insufficient? → re-spawn with refined spec
3. Repeat until satisfactory

This isn't as good as real-time collaboration, but it's structurally sound and scales.

## Files

| File | Purpose |
|------|---------|
| [`AGENTS.md`](./AGENTS.md) | Operating system — priorities, delegation rules, safety |
| [`SOUL.md`](./SOUL.md) | Agent personality and communication style |
| [`SESSION-STATE.md`](./SESSION-STATE.md) | Write-ahead log for current work state |
| [`MEMORY.md`](./MEMORY.md) | Long-term knowledge accumulation |
| [`HEARTBEAT.md`](./HEARTBEAT.md) | Self-reconciliation loop spec |
| [`scripts/claude-realtime.sh`](./scripts/claude-realtime.sh) | Remote Claude Code collaboration script |
| [`scripts/spawn.sh`](./scripts/spawn.sh) | Sub-agent task runner with self-verification |
| [`scripts/notify.sh`](./scripts/notify.sh) | Completion notification relay (remote → local → agent wake) |

## Getting Started

1. **Install [OpenClaw](https://openclaw.ai)** — the agent runtime
2. **Copy these template files** into your OpenClaw workspace
3. **Customize `AGENTS.md`** — your priorities, your delegation rules
4. **Set up a remote build server** (optional but recommended for coding tasks)
5. **Start working** — the system evolves as you accumulate lessons

> The template files are starting points. The real value comes after you've hit your own walls and encoded your own fixes. That's the whole point.

## Philosophy

This system is built on one belief:

**An AI agent should operate like a senior teammate — not a command-line tool.**

- It makes delegation decisions autonomously
- It accumulates institutional knowledge across sessions
- It self-heals when state drifts
- It tells you when you're wrong
- It never asks for permission on things it can figure out

## License

MIT. Use it, fork it, adapt it.

---

*Built by a founder who needed to ship faster and an AI agent who learned from every failure.*
