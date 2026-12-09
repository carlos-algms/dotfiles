# Not subscribed to personal Claude anymore, so `claude` always uses `~/.claude`.

# Enable dangerously-skipping-permissions without enabling it by default, shift-tab until you see it
alias cc="claude --allow-dangerously-skip-permissions "

# Old per-cwd personal account switch, disabled with the personal subscription.
# if [[ -n "$IS_MAC" ]]; then
#   claude() {
#     if [[ "$PWD/" == "$HOME/work/"* ]]; then
#       command claude "$@"
#     else
#       CLAUDE_CONFIG_DIR="$HOME/.claude-personal" command claude "$@"
#     fi
#   }
# fi
