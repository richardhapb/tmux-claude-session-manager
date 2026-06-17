#!/usr/bin/env bash
# Launch (or re-attach to) a Claude session for a directory, shown in a popup.
# Args: <dir> [origin-window-id]   (both expanded by run-shell in the binding)
set -uo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
. "$DIR/helpers.sh"

path="${1:-$PWD}"
window="${2:-}"

prefix="$(get_tmux_option @claude_session_prefix 'claude-')"
cmd="$(get_tmux_option @claude_command 'claude')"
w="$(get_tmux_option @claude_popup_width '90%')"
h="$(get_tmux_option @claude_popup_height '90%')"

base="${prefix}$(session_hash "$path")"

if [[ "$(tmux display-message -p '#S')" == "$prefix"* ]]; then
  tmux display-message '🫪 Popup window already open'
  exit 0
fi

# Always start a fresh session for this dir rather than re-attaching: if the
# base name is taken, append -1, -2, ... until we find a free one.
session="$base"
i=1
while tmux has-session -t "$session" 2>/dev/null; do
  session="${base}-${i}"
  i=$((i + 1))
done
tmux new-session -d -s "$session" -c "$path" "$cmd"

# When claude exits the session is destroyed; with a global `detach-on-destroy
# off` tmux would otherwise re-attach the popup client to another session,
# mirroring the parent. Force this session to detach (close the popup) instead.
tmux set-option -t "$session" detach-on-destroy on

# Record which window launched it, so the picker can jump back here later.
[ -n "$window" ] && tmux set-option -t "$session" @claude_origin "$window"

tmux display-popup -w "$w" -h "$h" -E "tmux attach-session -t $session"
