---
description: How the team is doing with Synapse - adoption, intent checks, delivery and token use over a window - and how to read it
argument-hint: "[days, default 30]"
---

Report how the organization is doing with Synapse over the last $ARGUMENTS days (30 if
no number was given), using the Synapse MCP tools. Call each tool once; if one errors or
is not allowed for this user, note it in one line and go on.

1. `insights` with `metric: "access"`: people and sessions using Synapse, Synapse tool calls.
2. `insights` with `metric: "intent_checks"`: checks, interventions, accepted / edited /
   overrode.
3. `insights` with `metric: "agent_interventions"`: how often Synapse changed what an agent
   was about to do, with overrides beside the total.
4. `insights` with `metric: "delivery"`: PR lead time, review time, CI success, PR size.
5. `insights` with `metric: "token_efficiency"`: the ON ÷ OFF ratio with its 95 % interval,
   only if the organization runs the ON/OFF experiment.

Write the report as a short table (measure, value, what it means), then at most three
lines on what to do next. Follow these rules:

- Quote every value with its state. A withheld or unobserved value is not zero; say why it
  is missing (the tool's `state` and `reason`).
- Nothing here proves cause. Say "observed", never "Synapse caused".
- Token efficiency: below 1 means fewer tokens with Synapse. Quote the interval and the
  tool's `wording`; an interval that crosses 1 means no clear difference yet. Fewer tokens
  is not the same as lower cost.
- Few people or few weeks make every number swing: say so when sessions or people are low.
- Low Synapse use with high `gh`/`git log` searching usually means setup is incomplete:
  suggest `/synapse:check`.
- Split overrides by source. Guard-rule overrides that stay high mean a rule is too broad:
  suggest reviewing those rules (Synapse → Rules). Intent-check overrides that stay high
  mean the decisions Synapse cites are out of date: suggest checking them and marking stale
  ones with `set_validity`.
