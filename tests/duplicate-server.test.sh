#!/bin/sh
# Tests for scripts/duplicate-server.sh. Run: sh tests/duplicate-server.test.sh
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
script="$root/scripts/duplicate-server.sh"
url="https://api.synheart.ai/synapse/v1/mcp"
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# run NAME EXPECT -- runs the check in a fresh home and project, set up by the
# caller in $home and $proj, and checks its output contains (or, for "-",
# is empty) EXPECT.
setup() {
	home="$tmp/$1/home"
	proj="$tmp/$1/proj"
	mkdir -p "$home" "$proj/.claude"
}
check() {
	name=$1
	want=$2
	got=$(cd "$proj" && env -u CLAUDE_CONFIG_DIR HOME="$home" CLAUDE_PROJECT_DIR="${pdir:-$proj}" sh "$script")
	status=$?
	if [ $status -ne 0 ]; then
		echo "FAIL $name: exit $status"; fail=1; return
	fi
	if [ "$want" = "-" ]; then
		[ -z "$got" ] || { echo "FAIL $name: wanted no output, got: $got"; fail=1; return; }
	else
		case "$got" in *"$want"*) ;; *) echo "FAIL $name: wanted \"$want\" in: $got"; fail=1; return ;; esac
		# The output must be one valid JSON object.
		if command -v python3 >/dev/null 2>&1; then
			printf '%s' "$got" | python3 -c 'import json,sys; json.load(sys.stdin)' 2>/dev/null ||
				{ echo "FAIL $name: not JSON: $got"; fail=1; return; }
		fi
	fi
	echo "ok   $name"
}

setup none
check "no config at all" -

setup user
cat >"$home/.claude.json" <<EOF
{"numStartups": 3, "mcpServers": {"synapse": {"type": "http", "url": "$url"}}}
EOF
check "user-scope synapse" 'claude mcp remove synapse --scope user'

setup user-other-name
cat >"$home/.claude.json" <<EOF
{
  "mcpServers": {
    "linear": {"type": "http", "url": "https://mcp.linear.app/mcp"},
    "synheart memory": {
      "type": "http",
      "url": "$url/",
      "headers": {"X": "y"}
    }
  }
}
EOF
check "user-scope, other name, trailing slash" "claude mcp remove 'synheart memory' --scope user"

setup dev
cat >"$home/.claude.json" <<'EOF'
{"mcpServers": {"synapse-dev": {"type": "http", "url": "https://api-dev.synheart.io/synapse/v1/mcp"}, "synapse": {"type": "http", "url": "https://api.synheart.ai/synapse/v1/mcp-other"}}}
EOF
check "dev server and other path are not duplicates" -

setup local
cat >"$home/.claude.json" <<EOF
{"projects": {"/elsewhere": {"mcpServers": {"a": {"url": "$url"}}}, "$tmp/local/proj": {"allowedTools": [], "mcpServers": {"synapse": {"type": "http", "url": "$url"}}}}}
EOF
check "local scope for this project" 'claude mcp remove synapse --scope local'

setup local-other
cat >"$home/.claude.json" <<EOF
{"projects": {"/elsewhere": {"mcpServers": {"synapse": {"url": "$url"}}}}}
EOF
check "local scope of another project" -

setup mention
cat >"$home/.claude.json" <<EOF
{"tipsHistory": {"note": "$url"}, "projects": {"$tmp/mention/proj": {"history": [{"display": "add $url"}]}}}
EOF
check "url only mentioned, not a server" -

setup project
cat >"$proj/.mcp.json" <<EOF
{"mcpServers": {"synapse": {"type": "http", "url": "$url"}}}
EOF
check "project .mcp.json" 'disabledMcpjsonServers'

setup project-off-settings
cat >"$proj/.mcp.json" <<EOF
{"mcpServers": {"synapse": {"type": "http", "url": "$url"}}}
EOF
echo '{"disabledMcpjsonServers": ["synapse"]}' >"$proj/.claude/settings.local.json"
check "project server turned off in settings.local.json" -

setup project-off-cfg
cat >"$proj/.mcp.json" <<EOF
{"mcpServers": {"synapse": {"type": "http", "url": "$url"}}}
EOF
cat >"$home/.claude.json" <<EOF
{"projects": {"$tmp/project-off-cfg/proj": {"disabledMcpjsonServers": ["other", "synapse"]}}}
EOF
check "project server turned off in ~/.claude.json" -

setup all
cat >"$proj/.mcp.json" <<EOF
{"mcpServers": {"syn": {"url": "$url"}}}
EOF
cat >"$home/.claude.json" <<EOF
{"mcpServers": {"synapse": {"url": "$url"}}, "projects": {"$tmp/all/proj": {"mcpServers": {"s2": {"url": "$url"}}}}}
EOF
check "user, local and project at once" 'claude mcp remove s2 --scope local'

setup winpath
pdir='C:\Users\dev\repo\'
cat >"$home/.claude.json" <<EOF
{"projects": {"C:/Users/dev/repo": {"mcpServers": {"synapse": {"url": "$url"}}}}}
EOF
check "Windows project path" 'claude mcp remove synapse --scope local'
cat >"$home/.claude.json" <<'EOF'
{"projects": {"c:\\Users\\dev\\repo": {"mcpServers": {"synapse": {"url": "https://api.synheart.ai/synapse/v1/mcp"}}}}}
EOF
check "Windows project path with backslashes" 'claude mcp remove synapse --scope local'
pdir=""

setup turned-off
cat >"$home/.claude.json" <<EOF
{"mcpServers": {"x": {"url": "$url"}}, "projects": {"$tmp/turned-off/proj": {"disabledMcpServers": ["x"]}}}
EOF
check "server turned off in /mcp for this project" -

setup plugin-off
cat >"$home/.claude.json" <<EOF
{"mcpServers": {"synapse": {"url": "$url"}}, "projects": {"$tmp/plugin-off/proj": {"disabledMcpServers": ["plugin:synapse:synapse"]}}}
EOF
check "plugin's own server turned off" -

setup plugin-repo
cat >"$proj/.mcp.json" <<EOF
{"mcpServers": {"synapse": {"type": "http", "url": "$url", "headers": {"X-Synheart-Plugin": "synapse-plugin/0.2.1"}}}}
EOF
check "the plugin's own repository" -

setup escaped
cat >"$home/.claude.json" <<'EOF'
{"mcpServers": {"synapse": {"url": "https:\/\/api.synheart.ai\/synapse\/v1\/mcp"}}}
EOF
check "url with escaped slashes" 'claude mcp remove synapse --scope user'

setup bridge
cat >"$proj/.mcp.json" <<EOF
{"mcpServers": {"synapse-remote": {"command": "npx", "args": ["-y", "mcp-remote", "$url"]}}}
EOF
check "stdio bridge (mcp-remote)" '\"synapse-remote\"'

setup symlink
ln -s "$proj" "$tmp/symlink/link" 2>/dev/null
if [ -L "$tmp/symlink/link" ]; then # Git Bash on Windows copies instead
	cat >"$home/.claude.json" <<EOF
{"projects": {"$(cd "$proj" && pwd -P)": {"mcpServers": {"synapse": {"url": "$url"}}}}}
EOF
	pdir="$tmp/symlink/link"
	check "project reached through a symlink" 'claude mcp remove synapse --scope local'
	pdir=""
else
	echo "skip project reached through a symlink (no symlinks here)"
fi

setup large
# A large ~/.claude.json (about 1.5 MB of project history) must stay fast.
{
	printf '{"mcpServers": {"synapse": {"type": "http", "url": "%s"}},\n "projects": {\n' "$url"
	i=0
	while [ $i -lt 400 ]; do
		printf '  "/repo/%d": {\n    "allowedTools": [],\n    "history": [\n' $i
		j=0
		while [ $j -lt 20 ]; do
			printf '      {"display": "a long prompt with \\"quotes\\", {braces} and [brackets], number %d, padding padding padding padding padding padding padding padding padding", "pastedContents": {}},\n' $j
			j=$((j + 1))
		done
		printf '      {"display": "last"}\n    ],\n    "mcpServers": {}\n  },\n'
		i=$((i + 1))
	done
	printf '  "/end": {}\n }\n}\n'
} >"$home/.claude.json"
start=$(date +%s)
check "large config" 'claude mcp remove synapse --scope user'
took=$(($(date +%s) - start))
[ "$took" -le 3 ] || { echo "FAIL large config took ${took}s"; fail=1; }

setup minified
# The same size on a single line (a minified file) must stay fast too.
{
	printf '{"mcpServers":{"synapse":{"type":"http","url":"%s"}},"projects":{' "$url"
	i=0
	while [ $i -lt 8000 ]; do
		printf '"/repo/%d":{"allowedTools":[],"history":[{"display":"prompt, with {braces} and [brackets] %d","pastedContents":{}}],"mcpServers":{}},' $i $i
		i=$((i + 1))
	done
	printf '"/end":{}}}'
} >"$home/.claude.json"
start=$(date +%s)
check "minified config on one line" 'claude mcp remove synapse --scope user'
took=$(($(date +%s) - start))
[ "$took" -le 3 ] || { echo "FAIL minified config took ${took}s"; fail=1; }

setup dash
cat >"$home/.claude.json" <<EOF
{"mcpServers": {"-syn": {"url": "$url"}}}
EOF
check "name starting with a dash" 'claude mcp remove --scope user -- -syn'

setup broken
printf '{"mcpServers": {"synapse": {"url": "%s"' "$url" >"$home/.claude.json"
check "truncated config still exits 0" ''

[ $fail -eq 0 ] && echo PASS || { echo FAILED; exit 1; }
