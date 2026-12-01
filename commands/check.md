---
description: Check this machine's Synapse setup (MCP server, guard hooks, intent check, telemetry) and say what to fix
allowed-tools: Bash(synheart synapse setup --check --json), Bash(command -v synheart), Bash(claude mcp list)
---

Check this machine's Synapse setup and report it to the user.

1. Run `command -v synheart`. If the synheart CLI is not installed, say that the plugin
   already connects the `synapse` MCP server, and that the CLI adds the rest (the intent
   check, the history-search nudge, token telemetry): install it from
   https://docs.synheart.ai/setup/install-cli, then run `synheart login` and `synheart synapse setup` in a
   terminal. Then skip to step 4.
2. Run `synheart synapse setup --check --json` and read `steps`. Each step has `status`
   (`done`, `missing`, `skipped` or `failed`), a `detail` and, when not done, a `fix`.
3. Report one line per step: done, or what is missing and the exact `fix` command. The
   user runs fixes in their own terminal; the CLI refuses setup commands from an agent's
   shell, so do not run them.
4. This command comes from the Synapse plugin, which already configures the Synapse MCP
   server, and `claude mcp list` does not show plugin servers. Run `claude mcp list`: any
   other server whose URL is `https://api.synheart.ai/synapse/v1/mcp` duplicates the
   plugin's and gives the agent every Synapse tool twice. Say so, with the fix
   `claude mcp remove <its name> --scope user`. A server on another URL (a dev or staging
   Synapse) is not a duplicate.

End with one line: ready, or the number of steps left. No other commentary.
