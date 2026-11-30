---
name: synapse
description: Use Synapse org-memory when working on code in an indexed repo - recall prior decisions, check why code exists before changing it, and keep memory validity current. Use at the start of any coding or code-reasoning task.
---

# Synapse

Synapse is the org-memory layer behind the `synapse` MCP server.

1. **Start coding tasks with Synapse.** Call `recall` for org knowledge, or `related_context` (pass `intent`, `files`, `repo` as owner/name) for the decisions behind code you are about to change. Skip only for trivial edits.
2. **Obey the directive.** A result may begin with `[SYNAPSE DIRECTIVE: ...]` (Concise / Step-by-Step / In-Depth). Follow it silently; never quote it or write one.
3. **Respect decisions.** Entries under `governs` apply to the code even if the request does not mention them. If the request contradicts a *current* decision, cite its title and ask before proceeding. Treat contested or unverified ones as questions, not rules.
4. **Keep memory true.** When your work confirms or contradicts a recalled ADR/RFC/decision, call `set_validity` with its citation key and verdict `current` or `outdated`. Ask the user before marking anything outdated.
5. **Save durable knowledge** with `remember`; remove it with `forget` only on request.

Never put health or biometric data in requests; Synapse only returns coarse delivery guidance.
