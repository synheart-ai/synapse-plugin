---
description: How the team is doing with Synapse - adoption, intent checks, guard rules, delivery and token use over a window - and how to read it
argument-hint: "[days, default 30]"
allowed-tools: Bash(jq:*), mcp__plugin_synapse_synapse__insights, mcp__synapse__insights
---

Report how the organization is doing with Synapse over the last $ARGUMENTS days (30 if
no number was given). Call the Synapse `insights` tool once per metric below, with
`window_days` set. If a call errors or is not allowed for this user (team numbers need a
lead or admin), say so in one line and go on.

Read exactly these fields; never guess what a number is.

1. `metric: "access"` → `access`: `developers_using_ai` of `cohort_size`, `ai_sessions`,
   `synapse_tool_calls`. Leave out `adoption_rate` (a different definition) and
   `distinct_synapse_tools`.
2. `metric: "intent_checks"`: checks, engineers, interventions, accepted / edited /
   overrode, and the previous window's interventions if given.
3. `metric: "agent_interventions"`: the guard-rule part (interventions, overridden) and
   the intent-check part, separately.
4. `metric: "delivery"`: the answer is large. If it was saved to a file, read it with one
   `jq` call:
   `jq -c '.delivery.evidence[] | select(.metric_id|IN("pr_lead_time","time_to_first_review","merged_prs_per_week","ci_success_rate","production_deployments")) | {metric_id,component,value,unit,state,reason}' <file>`
   `component` says which statistic a value is (`p50`, `p75`, ...). Report p50 and p75.
5. `metric: "token_efficiency"`: the ON ÷ OFF `ratio` and its interval only when
   `experiment` is set; otherwise say no experiment is running.

Output, nothing else:

**Synapse, last N days** (dates)

| | Value | Read it as |
|---|---|---|
| People using AI | x of y, z sessions, n Synapse calls | |
| Intent checks | checks · interventions · overridden | |
| Guard rules | interventions · % overridden | |
| PR open → merge | p50 · p75 | |
| First review | p50 · p75 | |
| CI success · deploys | | |
| Token efficiency | | |

Then at most three numbered next steps, then one line: "Observed over N days for Y
people; nothing here shows cause."

Rules for "Read it as":

- A value with state `partial`, `suppressed` or `unavailable` gets that state and its
  reason in a few words. Missing is never zero.
- Intent-check overrides that stay high mean the cited decisions are out of date: check
  them and mark stale ones with `set_validity`. Guard-rule overrides that stay high mean a
  rule is too broad: review it in Synapse → Rules. Never mix the two.
- Token efficiency below 1 means fewer tokens with Synapse; quote the interval, and an
  interval that crosses 1 means no clear difference yet. Fewer tokens is not lower cost.
- Few people make every number swing; say so when the cohort is under 10.
- Low Synapse use next to a large cohort usually means setup gaps: suggest `/synapse:check`.
