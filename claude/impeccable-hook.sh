#!/bin/sh
#
# Run Impeccable's hook only in a project that has opted in.
#
# Usage: impeccable-hook.sh [skills-directory]
#
# Neither Claude Code nor Codex can limit a user-level hook to certain
# projects, so every Edit, Write and Stop in every project would otherwise start
# the design detector. A root DESIGN.md is the file Impeccable itself keeps a
# project's design system in, so its presence is the opt-in. The hook's input
# arrives on stdin and is passed through untouched.
#
# Each agent has its own Impeccable install: Claude Code's below
# ~/.claude/skills, the default, and Codex's below ~/.agents/skills, which its
# hooks pass. Codex sets no project variable and runs a hook in the session's
# directory, so $PWD is the project there.
#
# claude/install.sh links this file to ~/.claude/impeccable-hook.sh and
# herdr/install.sh, which links Codex's hooks.json, to
# ~/.codex/impeccable-hook.sh: the paths the hooks in claude/settings.json and
# herdr/codex-hooks.json name.

set -eu

impeccable=${1:-$HOME/.claude/skills}/impeccable/scripts/impeccable
project=${CLAUDE_PROJECT_DIR:-$PWD}

[ -f "$project/DESIGN.md" ] || exit 0
[ -x "$impeccable" ] || exit 0

exec "$impeccable" hook
