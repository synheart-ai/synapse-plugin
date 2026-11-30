# Synapse plugin (Claude Code + Codex)

Connects your coding agent to [Synapse](https://synheart.ai) org-memory over MCP and
adds a usage skill. Requires a Synapse organization account.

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

```bash
claude mcp list   # plugin:synapse:synapse -> connected
codex mcp list    # synapse -> OAuth, enabled
```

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
