# Rsync: exact archival mirror that preserves metadata and resumes interrupted transfers.
# --no-inc-recursive: scan whole tree first so progress2 has a real total (more startup RAM)
# --archive: -rlptgoD; recurse + preserve symlinks/perms/times/group/owner/devices (excludes -H/-S)
# --hard-links: recreate hardlink sharing instead of copying the data multiple times
# --sparse: punch holes for zero runs so disk images/VMs don't expand to full size
# --partial: keep partial files on interrupt so reruns resume instead of restarting
# --modify-window=1: treat mtimes within 1s as equal (FAT/SMB coarse timestamps)
# --info=progress2,name: aggregate total progress bar (ETA) + name of each file as it transfers
# --human-readable: sizes as K/M/G instead of raw bytes
alias Rsync="command rsync \
    --no-inc-recursive \
    --archive \
    --hard-links \
    --sparse \
    --partial \
    --modify-window=1 \
    --info=progress2,name \
    --human-readable"

alias path-show='echo $PATH | tr ":" "\n"'

excludes=(
  .git
  node_modules
  .vscode
  vendor
  .next
  build
  dist
  coverage
  storybook-static
  .turbo
  generated
)

if command -v fd >/dev/null 2>&1; then
  alias ff="fd --type f --hidden $(printf -- '--exclude %s ' "${excludes[@]}") --color=always -p "

  alias fdir="fd -t d -H $(printf -- '--exclude %s ' "${excludes[@]}")"
else
  # `command` skips aliases and functions, and works in bash and zsh
  alias ff="command find . $(printf -- '! -path \"**/%s/**\" ' "${excludes[@]}") -type f -name "

  alias fdir="command find . \( $(printf -- '-path \"**/%s\" -o ' "${excludes[@]}") \) -prune -o -type d -print"
fi

alias cdf='P="$(fdir | fzf)"; test -d "$P" && cd "$P" || echo "No directory selected."'

alias ack='ack --context=2 \
    --smart-case \
    --ignore-dir={.vscode,node_modules,vendor,.next,build,dist,coverage,storybook-static,.turbo,generated,lib} \
    --ignore-file=ext:{tsbuildinfo} \
    --ignore-file=match:"/test|spec|junit-results|json-results/\.d\.ts" '

alias yf="yarn --frozen-lockfile "
alias yff="yf --force "
alias clear-node-modules="find . -type d -name .worktrees -prune -o -type d -name node_modules -prune -print | awk '{print length(\$0), \$0}' | sort -rn | cut -d' ' -f2- | xargs -L 1 -I % sh -c 'echo %; rm -rf %'"

if ! alias tree &>/dev/null; then
  alias tree="tree -C --dirsfirst -I 'node_modules|build|public|dist|vendor|.next|.turbo'"
fi

## adding watch so it can use other aliases
alias watch="watch "

if command -v nvim >/dev/null 2>&1; then
  alias v="nvim "
elif command -v vim >/dev/null 2>&1; then
  alias v="vim "
elif command -v vi >/dev/null 2>&1; then
  alias v="vi "
fi

if command -v kitten >/dev/null 2>&1; then
  alias s="kitten ssh --kitten forward_remote_control=yes "
fi

# Disabled, it confuses agents, as they use native cat flags
# if command -v bat >/dev/null 2>&1; then
#   alias cat="bat "
#   _manpager_cmd="bat -l man -p"
if command -v batcat >/dev/null 2>&1; then
  alias bat="batcat "
  _manpager_cmd="batcat -l man -p"
fi

if [ -n "$_manpager_cmd" ]; then
  if [ -n "$IS_MAC" ]; then
    export MANPAGER="col -bx | $_manpager_cmd"
  else
    export MANPAGER="$_manpager_cmd"
  fi
fi

# Fix for the fuzzy cd auto completion
# https://github.com/ajeetdsouza/zoxide/issues/513#issuecomment-2040488941
if command -v zoxide >/dev/null 2>&1 && [ "$IS_AI_TERMINAL" != "1" ]; then
  if [ -n "$ZSH_VERSION" ]; then
    eval "$(zoxide init zsh)"
  else
    eval "$(zoxide init bash)"
  fi

  alias cd="z "
fi
