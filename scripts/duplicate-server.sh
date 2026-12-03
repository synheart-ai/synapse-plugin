#!/bin/sh
# Warns, at the start of each Claude Code session, when an MCP server outside
# this plugin also points at Synapse. The plugin already provides that server,
# so a second one gives Claude every Synapse tool twice. Any name and every
# scope count: user and local servers in ~/.claude.json, project servers in the
# repository's .mcp.json unless you turned them off (disabledMcpjsonServers).
# It only reads; it never changes your configuration.
#
# POSIX sh and awk only, so it runs wherever Claude Code runs hooks, without
# jq, Python or Node. It prints nothing and exits 0 when there is no duplicate,
# and on any error, so a broken check never gets in the way of a session.

url="https://api.synheart.ai/synapse/v1/mcp"
cfg="${CLAUDE_CONFIG_DIR:-$HOME}/.claude.json"
[ -f "$cfg" ] || cfg="$HOME/.claude.json"
settings="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json"
dir="${CLAUDE_PROJECT_DIR:-$PWD}"
mcpjson="$dir/.mcp.json"

# Lines "<scope> <name>" for each server whose url is ours.
found=$(
	for f in "$cfg" "$mcpjson"; do
		[ -f "$f" ] && grep -qF "$url" "$f" 2>/dev/null || continue
		kind=user
		[ "$f" = "$mcpjson" ] && kind=project
		# For a project server, first read where you may have turned it off.
		set --
		if [ "$kind" = project ]; then
			for o in "$cfg" "$dir/.claude/settings.local.json" "$dir/.claude/settings.json" "$settings"; do
				[ -f "$o" ] && set -- "$@" "$o"
			done
		fi
		# Paths go through the environment: awk -v would read a Windows
		# path's backslashes as escapes.
		SYN_DIR="$dir" SYN_TARGET="$f" SYN_CFG="$cfg" awk -v kind="$kind" -v want="$url" '
		BEGIN { dir = path(ENVIRON["SYN_DIR"]); target = ENVIRON["SYN_TARGET"]; cfg = ENVIRON["SYN_CFG"] }
		function unesc(v) { gsub(/\\\\/, "\\", v); gsub(/\\\//, "/", v); return v }
		# One spelling for a project path: forward slashes, no trailing slash,
		# a lower-case Windows drive letter.
		function path(v) {
			gsub(/\\/, "/", v); sub(/\/$/, "", v)
			if (v ~ /^[A-Za-z]:/) v = tolower(substr(v, 1, 1)) substr(v, 2)
			return v
		}
		function emit(v) {
			# Files before the target only say which project servers are off.
			if (wf != target) {
				if (wf == cfg && d == 4 && key[1] == "projects" && path(unesc(key[2])) == dir && key[3] == "disabledMcpjsonServers")
					disabled[v] = 1
				else if (wf != cfg && d == 2 && key[1] == "disabledMcpjsonServers")
					disabled[v] = 1
				return
			}
			if (key[d] != "url") return
			v = unesc(v); sub(/\/$/, "", v)
			if (v != want) return
			if (d == 3 && key[1] == "mcpServers") out[kind, key[2]] = 1
			else if (kind == "user" && d == 5 && key[1] == "projects" && path(unesc(key[2])) == dir && key[3] == "mcpServers") out["local", key[4]] = 1
		}
		# A small JSON walker: key[k] is the key (or array index) at depth k.
		function walk(s,   n, i, j, c, ch, str) {
			n = length(s); d = 0; i = 1
			while (i <= n) {
				c = substr(s, i, 1)
				if (c == "\"") {
					j = i + 1; str = ""
					while (j <= n) {
						ch = substr(s, j, 1)
						if (ch == "\\") { str = str substr(s, j, 2); j += 2; continue }
						if (ch == "\"") break
						str = str ch; j++
					}
					i = j + 1
					if (d > 0 && typ[d] == "o" && expkey[d]) { key[d] = str; expkey[d] = 0 }
					else emit(str)
					continue
				}
				if (c == "{") { d++; typ[d] = "o"; expkey[d] = 1; key[d] = "" }
				else if (c == "[") { d++; typ[d] = "a"; idx[d] = 0; key[d] = 0 }
				else if (c == "}" || c == "]") d--
				else if (c == ",") { if (typ[d] == "o") expkey[d] = 1; else key[d] = ++idx[d] }
				i++
			}
		}
		FNR == 1 && NR > 1 { wf = last; walk(buf); buf = "" }
		{ buf = buf $0 "\n"; last = FILENAME }
		END {
			wf = last; walk(buf)
			for (k in out) {
				split(k, p, SUBSEP)
				if (p[1] == "project" && (p[2] in disabled)) continue
				print p[1], p[2]
			}
		}' "$@" "$f" 2>/dev/null
	done | sort -u
) || exit 0
[ -n "$found" ] || exit 0

# Quote a name for the shell when it needs it.
q() { case "$1" in *[!A-Za-z0-9_.-]*) printf "'%s'" "$1" ;; *) printf '%s' "$1" ;; esac; }

msg="Synapse is set up twice: this plugin provides it, and so does"
fixes=""
n=0
while read -r scope name; do
	[ -n "$name" ] || continue
	n=$((n + 1))
	[ "$n" -gt 1 ] && msg="$msg, and"
	case "$scope" in
	user)
		msg="$msg the \\\"$name\\\" server in your user config"
		fixes="$fixes claude mcp remove $(q "$name") --scope user;"
		;;
	local)
		msg="$msg the \\\"$name\\\" server in your local config for this project"
		fixes="$fixes claude mcp remove $(q "$name") --scope local;"
		;;
	project)
		msg="$msg the \\\"$name\\\" server in this repository's .mcp.json"
		fixes="$fixes add \\\"$name\\\" to disabledMcpjsonServers in .claude/settings.local.json (turns it off for you only);"
		;;
	esac
done <<EOF
$found
EOF
fixes=${fixes%;}
msg="$msg, so Claude sees every Synapse tool twice. Remove the extra:$fixes. Then restart Claude Code."

printf '{"systemMessage":"%s","hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s Use the Synapse plugin tools and not the duplicate."}}\n' "$msg" "$msg"
exit 0
