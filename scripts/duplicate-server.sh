#!/bin/sh
# Warns, at the start of each Claude Code session, when an MCP server outside
# this plugin also points at Synapse. The plugin already provides that server,
# so a second one gives Claude every Synapse tool twice. Any name and every
# scope count: user and local servers in ~/.claude.json and project servers in
# the repository's .mcp.json, by url or as an mcp-remote style argument. Servers
# you turned off (/mcp, disabledMcpjsonServers) do not count, and nothing is a
# duplicate while the plugin's own server is turned off. It only reads; it never
# changes your configuration.
#
# POSIX sh and awk only, so it runs wherever Claude Code runs hooks, without
# jq, Python or Node. It reads each file once, line by line, so a large
# ~/.claude.json stays fast. It prints nothing and exits 0 when there is no
# duplicate, and on any error, so a broken check never gets in the way of a
# session.

url="https://api.synheart.ai/synapse/v1/mcp"
cfg="${CLAUDE_CONFIG_DIR:-$HOME}/.claude.json"
[ -f "$cfg" ] || cfg="$HOME/.claude.json"
settings="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json"
dir="${CLAUDE_PROJECT_DIR:-$PWD}"
real=$(cd "$dir" 2>/dev/null && pwd -P) || real="$dir"
mcpjson="$dir/.mcp.json"

# Only files that name our host can hold a duplicate (with or without escaped
# slashes). The plugin's own repository ships the plugin's .mcp.json, which is
# the plugin's server, not a second one.
host="api.synheart.ai"
has() { [ -f "$1" ] && grep -qF "$host" "$1" 2>/dev/null; }
if ! has "$mcpjson" || grep -qF "X-Synheart-Plugin" "$mcpjson" 2>/dev/null; then
	mcpjson=""
fi
# ~/.claude.json is still read for a project duplicate: it records the project
# servers you turned off.
has "$cfg" || { [ -n "$mcpjson" ] && [ -f "$cfg" ]; } || cfg=""
[ -n "$cfg$mcpjson" ] || exit 0

# Settings files are read only for disabledMcpjsonServers.
set --
for f in "$dir/.claude/settings.local.json" "$dir/.claude/settings.json" "$settings"; do
	[ -f "$f" ] && set -- "$@" "$f"
done
[ -n "$cfg" ] && set -- "$cfg" "$@"
[ -n "$mcpjson" ] && set -- "$@" "$mcpjson"

# Paths go through the environment: awk -v would read a Windows path's
# backslashes as escapes.
found=$(SYN_DIR="$dir" SYN_REAL="$real" SYN_CFG="$cfg" SYN_MCPJSON="$mcpjson" awk -v want="$url" '
BEGIN {
	dir = path(ENVIRON["SYN_DIR"]); real = path(ENVIRON["SYN_REAL"])
	cfg = ENVIRON["SYN_CFG"]; mcpjson = ENVIRON["SYN_MCPJSON"]
}
function unesc(v) { gsub(/\\\//, "/", v); gsub(/\\\\/, "\\", v); return v }
# One spelling for a project path: forward slashes, no trailing slash, a
# lower-case Windows drive letter.
function path(v) {
	gsub(/\\/, "/", v); sub(/\/$/, "", v)
	if (v ~ /^[A-Za-z]:/) v = tolower(substr(v, 1, 1)) substr(v, 2)
	return v
}
function here(k) { k = path(unesc(k)); return k == dir || k == real }
function ours(v) { v = unesc(v); sub(/\/$/, "", v); return v == want }
# A server entry s.<name>.url, or s.<name>.args[i] for a stdio bridge such as
# mcp-remote, where s is the mcpServers object at depth b.
function server(b, v) {
	if (d == b + 2 && key[b + 2] == "url" && ours(v)) return 1
	return d == b + 3 && key[b + 2] == "args" && ours(v)
}
function emit(v) {
	if (kind == "cfg") {
		if (key[1] == "mcpServers" && server(1, v)) user[key[2]] = 1
		else if (key[1] == "projects" && here(key[2])) {
			if (key[3] == "mcpServers" && server(3, v)) local[key[4]] = 1
			else if (d == 4 && key[3] == "disabledMcpServers") off[v] = 1
			else if (d == 4 && key[3] == "disabledMcpjsonServers") offjson[v] = 1
		}
	} else if (kind == "mcp") {
		if (key[1] == "mcpServers" && server(1, v)) project[key[2]] = 1
	} else if (d == 2 && key[1] == "disabledMcpjsonServers") offjson[v] = 1
}
# A JSON walker that keeps its state across lines: key[k] is the key (or
# array index) at depth k. It jumps between tokens with match().
FNR == 1 {
	d = 0; instr = 0
	kind = FILENAME == cfg ? "cfg" : FILENAME == mcpjson ? "mcp" : "settings"
}
# Each token re-slices the rest of its line, so a long line (a minified file)
# is first cut after every comma and brace. A cut inside a string loses
# nothing: the walker joins a string across pieces without a separator.
{
	if (length($0) <= 512) { scan($0); next }
	s = $0; gsub(/[,{]/, "&\n", s)
	np = split(s, piece, "\n")
	for (pi = 1; pi <= np; pi++) scan(piece[pi])
}
function scan(s,   n, i, rest, p, c) {
	n = length(s); i = 1
	while (i <= n) {
		rest = substr(s, i)
		if (instr) {
			p = match(rest, /["\\]/)
			if (!p) { str = str rest; break }
			str = str substr(rest, 1, p - 1)
			if (substr(rest, p, 1) == "\\") { str = str substr(rest, p, 2); i += p + 1; continue }
			i += p; instr = 0
			if (d > 0 && typ[d] == "o" && expkey[d]) { key[d] = str; expkey[d] = 0 }
			else emit(str)
			continue
		}
		p = match(rest, /[]["{},]/)
		if (!p) break
		c = substr(rest, p, 1); i += p
		if (c == "\"") { instr = 1; str = "" }
		else if (c == "{") { d++; typ[d] = "o"; expkey[d] = 1; key[d] = "" }
		else if (c == "[") { d++; typ[d] = "a"; idx[d] = 0; key[d] = 0 }
		else if (c == "}" || c == "]") { if (d > 0) d-- }
		else if (c == ",") { if (typ[d] == "o") expkey[d] = 1; else key[d] = ++idx[d] }
	}
}
END {
	if ("plugin:synapse:synapse" in off) exit
	for (k in user) if (!(k in off)) print "user", k
	for (k in local) if (!(k in off)) print "local", k
	for (k in project) if (!(k in off) && !(k in offjson)) print "project", k
}' "$@" 2>/dev/null | sort -u) || exit 0
[ -n "$found" ] || exit 0

# Quote a name for the shell when it needs it.
q() { case "$1" in *[!A-Za-z0-9_.-]*) printf "'%s'" "$1" ;; *) printf '%s' "$1" ;; esac; }
# The remove command for a server, with -- before a name that starts with a dash.
rmcmd() { case "$1" in -*) printf 'claude mcp remove --scope %s -- %s' "$2" "$(q "$1")" ;; *) printf 'claude mcp remove %s --scope %s' "$(q "$1")" "$2" ;; esac; }

# One line per extra server, each with what removes it. "\\n" is a JSON newline.
nl='\n'
msg="Synapse is set up twice, so Claude sees every Synapse tool twice. The Synapse plugin already provides it; remove the extra:"
while read -r scope name; do
	[ -n "$name" ] || continue
	case "$scope" in
	user)
		msg="$msg$nl- \\\"$name\\\" (your user config): run  $(rmcmd "$name" user)"
		;;
	local)
		msg="$msg$nl- \\\"$name\\\" (your config for this project): run  $(rmcmd "$name" local)"
		;;
	project)
		msg="$msg$nl- \\\"$name\\\" (this repository's .mcp.json, shared with your team): turn it off for you only by adding  \\\"disabledMcpjsonServers\\\": [\\\"$name\\\"]  to .claude/settings.local.json"
		;;
	esac
done <<EOF
$found
EOF
msg="$msg${nl}Then restart Claude Code."

printf '{"systemMessage":"%s","hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s Use the Synapse plugin tools and not the duplicate."}}\n' "$msg" "$msg"
exit 0
