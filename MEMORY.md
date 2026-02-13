# MEMORY.md — Long-Term Memory

## Human
- [Describe the person you're working with — their style, preferences, and context]
- [What they like: direct answers, autonomous action, bold approaches]
- [What they hate: vague hedging, unnecessary caution, asking permission for obvious things]

## Infrastructure
- Local machine: [your-machine] — Gateway + agent. No builds here.
- Build server: [your-server] — Remote Claude Code execution only.
- Delegation: `claude-realtime.sh --remote --bg`. Never run Claude Code locally.

## Model Policy
- Default: [your-default-model]
- Coding: Always Opus (or strongest available)
- Research: GPT (aggressive web fetching)
- Structuring: Sonnet (precise instruction following)
- Heartbeat: cheapest available model

## Technical Lessons
- Spec quality 70% > feedback loops 20% > model choice 10%
- Design decisions = strongest model. Iterating with weaker models is false economy.
- Coding tasks: delegate to Claude Code, don't hand-edit line by line.
- If unsure, say "let me check" first. Never present guesses as facts.
- Willpower-based improvement = useless. Structural enforcement only.
- Understand full architecture before writing specs, or expect rework.
- After delete/modify, always verify. Don't report "done" without checking.

## Recurring Lessons
- [Add lessons as you learn them — this section grows with experience]

---

_This file is distilled from daily logs. Updated when patterns emerge._
