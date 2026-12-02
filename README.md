# Synapse plugin (Claude Code + Codex)

Connects your coding agent to [Synapse](https://synapse.work) org-memory over MCP and
adds a usage skill. Requires a Synapse organization account.

Full guide: [Connect your agents](https://docs.synheart.ai/synapse/connect-agents) ·
[Getting the most out of Synapse](https://docs.synheart.ai/synapse/best-practices) ·
[Privacy policy](https://synapse.work/privacy-policy)

## Claude Code

```bash
/plugin marketplace add synheart-ai/synapse-plugin
/plugin install synapse@synheart
/mcp    # authenticate "synapse" (OAuth, browser)
```

## Codex

```bash
codex plugin marketplace add synheart-ai/synapse-plugin
codex plugin add synapse@synheart
codex mcp login synapse
```

## Verify

In Claude Code, run `/mcp`: the plugin's `synapse` server shows there, and you sign in
from it. (`claude mcp list` in a terminal does not show plugin servers.) `/synapse:check`
checks the rest of the setup.

```bash
codex mcp list    # synapse -> OAuth, enabled
```

## Commands (Claude Code)

| Command | What it does |
|---|---|
| `/synapse:check` | Checks this machine's setup (MCP server, guard hooks, intent check, telemetry) with `synheart synapse setup --check` and says what to fix. |
| `/synapse:progress [days]` | Reports adoption, intent checks, agent interventions, delivery and token efficiency over the last 30 days (or `days`), with how to read each number. |

Codex gets the skill only; its plugins have no commands.

## Getting the most out of it

The skill tells your agent to ask Synapse first for org questions (with its own focused
query), to check `related_context` before editing, and to record with `set_validity`
whether a recalled decision still holds. For setup, daily habits and how to read results
over time, see [Getting the most out of Synapse](https://docs.synheart.ai/synapse/best-practices).

## Notes

- No token is stored in the plugin. Auth is OAuth through the MCP client. Do not paste a
  refresh token: they rotate on use, and replay revokes the credential.
- The per-prompt intent check is opt-in and not bundled: run `synheart synapse setup`.
- Layout: `.claude-plugin/` and `.codex-plugin/` are the two manifests; they share
  `.mcp.json` and `skills/`. `.claude-plugin/marketplace.json` and
  `.agents/plugins/marketplace.json` make this repo its own marketplace.

## Releasing

Bump `version` in both `plugin.json` files, merge to `main`. Users update with
`/plugin marketplace update synheart` or `codex plugin marketplace upgrade synheart`.

## License and privacy

MIT, see [LICENSE](LICENSE). Privacy policy: https://synapse.work/privacy-policy

The plugin itself stores nothing and sends nothing. It only configures your agent to
connect to the Synapse MCP server; what that server receives is covered by the policy above.

Public directory check: `claude plugin validate . --profile directory`.
