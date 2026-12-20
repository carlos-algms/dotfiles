#!/usr/bin/env bash
# Pick what to link and what to install, on macOS and Linux. Every item is optional.
# Installs and links only. Update with brew upgrade, see AGENTS.md "Updates".
# Keep it bash 3.2 compatible: a new Mac runs it with /bin/bash before brew exists.
# No -e: one failed item must not stop the others. The summary lists the failures.
set -uo pipefail

DOTFILES="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

source "$DOTFILES/shell/common/00_os.sh"
source "$DOTFILES/shell/common/01_logging.sh"

if [ -n "$IS_WIN" ]; then
    e_error "Windows is not supported here. Run shell/install.sh"
    exit 1
fi

if [ "$(id -u)" = 0 ]; then
    e_error "Run as your own user, not root. Homebrew refuses to run as root"
    exit 1
fi

if [ -n "$IS_MAC" ]; then
    OS_NAME=mac
    OS_LABEL=macOS
else
    OS_NAME=linux
    OS_LABEL=Linux
fi

USER_NAME="${USER:-$(id -un)}"
export PNPM_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/pnpm"
# pnpm 11 puts global commands in $PNPM_HOME/bin and refuses global installs without it in PATH
export PATH="$HOME/.local/bin:$PNPM_HOME/bin:$PNPM_HOME:$PATH"

# One row per item: action|group|item|os|default|kind|arg
# os: any, mac or linux. default: on or off, when its group is picked.
# kind: brew, cask, link (arg = repo path:home path), pnpm (arg = package:command),
# fn (arg = function to run; an optional done_<function> reports it as done).
# Installs run in this order, then links.
CATALOG='
install|base|bash|any|on|brew|bash
install|base|bat|any|on|brew|bat
install|base|coreutils|any|on|brew|coreutils
install|base|gh|any|on|brew|gh
install|base|git|any|on|brew|git
install|base|htop|any|on|brew|htop
install|base|jq|any|on|brew|jq
install|base|yq|any|on|brew|yq
install|base|pkg-config|any|on|brew|pkgconf
install|base|rsync|any|on|brew|rsync
install|base|tree|any|on|brew|tree
install|base|watch|any|on|brew|watch
install|base|wget2|any|on|brew|wget2
install|base|xz|any|on|brew|xz
install|base|unzip|linux|on|brew|unzip
install|productivity|fd|any|on|brew|fd
install|productivity|ripgrep|any|on|brew|ripgrep
install|productivity|fzf|any|on|brew|fzf
install|productivity|eza|any|on|brew|eza
install|productivity|zoxide|any|on|brew|zoxide
install|productivity|yazi|any|on|brew|yazi
install|productivity|neovim|any|on|brew|neovim
install|productivity|luajit|any|on|brew|luajit
install|node|fnm|any|on|brew|fnm
install|node|node-lts|any|on|fn|install_node_lts
install|node|pnpm|any|on|brew|pnpm
install|zsh|zsh|linux|on|brew|zsh
install|zsh|oh-my-zsh|any|on|fn|install_oh_my_zsh
install|zsh|login-shell|linux|on|fn|install_login_shell
install|terminal|kitty|any|on|cask|kitty
install|terminal|font-hack-nerd-font|any|on|cask|font-hack-nerd-font
install|mac-apps|monitorcontrol|mac|on|cask|monitorcontrol
install|mac-apps|the-unarchiver|mac|on|cask|the-unarchiver
install|kanata|kanata|any|on|brew|kanata
install|kanata|input-access|linux|on|fn|install_kanata_input_access
install|kanata|karabiner-driver|mac|on|fn|install_karabiner_driver
install|ai-tools|pi|any|on|fn|install_pi
install|ai-tools|pi-acp|any|on|pnpm|pi-acp:pi-acp
install|ai-tools|defuddle|any|on|pnpm|defuddle:defuddle
install|ai-tools|open-code-review|any|on|pnpm|@alibaba-group/open-code-review:ocr
install|ai-tools|crit|any|on|brew|crit
install|ai-tools|crit-pi-skills|any|on|fn|install_crit_pi_skills
install|ai-tools|agent-browser|any|on|fn|install_agent_browser
link|zsh|custom.zsh|any|on|link|shell/zsh/custom.zsh:~/.oh-my-zsh/custom/custom.zsh
link|zsh|themes|any|on|fn|link_zsh_themes
link|eza|theme.yml|any|on|link|shell/eza-theme.yml:~/.config/eza/theme.yml
link|kitty|kitty.conf|any|on|link|kitty/kitty.conf:~/.config/kitty/kitty.conf
link|kitty|ssh.conf|any|on|link|kitty/kitty-ssh.conf:~/.config/kitty/ssh.conf
link|nvim|nvim|any|on|link|neovim/nvim:~/.config/nvim
link|herdr|config.toml|any|on|link|herdr/config.toml:~/.config/herdr/config.toml
link|kanata|kanata.kbd|any|on|link|kanata/kanata.kbd:~/.config/kanata/kanata.kbd
link|kanata|kanata.service|linux|on|fn|link_kanata_service
link|kanata|macos-daemon|mac|on|fn|link_kanata_macos_daemon
link|ai-shared|skills|any|on|link|AI-configs/skills:~/.agents/skills
link|ai-shared|agents|any|on|link|AI-configs/agents:~/.agents/agents
link|claude|settings.json|any|on|link|AI-configs/claude/claude-settings.json:~/.claude/settings.json
link|claude|statusline.sh|any|on|link|AI-configs/claude/claude-statusline.sh:~/.claude/statusline.sh
link|claude|hooks|any|on|link|AI-configs/claude/hooks:~/.claude/hooks
link|claude|output-styles|any|on|link|AI-configs/claude/output-styles:~/.claude/output-styles
link|claude|mods|any|on|link|AI-configs/claude/mods:~/.claude/mods
link|claude|skills|any|on|link|AI-configs/skills:~/.claude/skills
link|claude|agents|any|on|link|AI-configs/agents:~/.claude/agents
link|claude|CLAUDE.md|any|on|link|AI-configs/base-ai-instructions.md:~/.claude/CLAUDE.md
link|codex|AGENTS.md|any|on|link|AI-configs/base-ai-instructions.md:~/.codex/AGENTS.md
link|codex|config.toml|any|on|link|AI-configs/codex/config.toml:~/.codex/config.toml
link|codex|hooks.json|any|on|link|AI-configs/codex/hooks.json:~/.codex/hooks.json
link|codex|herdr-agent-state.sh|any|on|link|AI-configs/codex/herdr-agent-state.sh:~/.codex/herdr-agent-state.sh
link|pi|AGENTS.md|any|on|link|AI-configs/base-ai-instructions.md:~/.pi/agent/AGENTS.md
link|pi|APPEND_SYSTEM.md|any|on|link|AI-configs/claude/output-styles/terse.md:~/.pi/agent/APPEND_SYSTEM.md
link|pi|settings.json|any|on|link|AI-configs/pi/agent/settings.json:~/.pi/agent/settings.json
link|pi|mcp.json|any|on|link|AI-configs/pi/agent/mcp.json:~/.pi/agent/mcp.json
link|pi|models.json|any|on|link|AI-configs/pi/agent/models.json:~/.pi/agent/models.json
link|pi|keybindings.json|any|on|link|AI-configs/pi/agent/keybindings.json:~/.pi/agent/keybindings.json
link|pi|extensions|any|on|link|AI-configs/pi/extensions:~/.pi/agent/extensions
link|pi|web-search-ai-summary|any|on|link|AI-configs/pi/extensions/web_search/run.ts:~/.local/bin/web-search-ai-summary
link|pi|auth.json|any|off|fn|link_pi_auth
link|pi|web-search-auth.json|any|off|fn|link_web_search_auth
link|opencode|opencode|any|on|link|AI-configs/opencode:~/.config/opencode
link|agy|AGENTS.md|any|on|link|AI-configs/base-ai-instructions.md:~/.gemini/AGENTS.md
link|cursor|agents-md.mdc|any|on|link|AI-configs/base-ai-instructions.md:~/.cursor/rules/agents-md.mdc
link|cursor|hooks.json|any|on|link|AI-configs/cursor/hooks.json:~/.cursor/hooks.json
link|cursor|herdr-agent-state.sh|any|on|link|AI-configs/cursor/herdr-agent-state.sh:~/.cursor/herdr-agent-state.sh
link|ocr|rule.json|any|on|link|AI-configs/opencodereview/rule.json:~/.opencodereview/rule.json
'

# dependent item: items it needs. Keys are action/group/item
DEPS='
install/node/node-lts:install/node/fnm
install/kanata/karabiner-driver:install/kanata/kanata
install/zsh/oh-my-zsh:install/zsh/zsh
install/zsh/login-shell:install/zsh/zsh
install/ai-tools/pi:install/node/node-lts
install/ai-tools/pi-acp:install/node/pnpm install/node/node-lts
install/ai-tools/defuddle:install/node/pnpm install/node/node-lts
install/ai-tools/open-code-review:install/node/pnpm install/node/node-lts
install/ai-tools/crit-pi-skills:install/ai-tools/crit
install/ai-tools/agent-browser:install/node/pnpm install/node/node-lts
link/zsh/custom.zsh:install/zsh/oh-my-zsh
link/zsh/themes:install/zsh/oh-my-zsh
link/nvim/nvim:install/productivity/ripgrep
link/kanata/macos-daemon:install/kanata/karabiner-driver link/kanata/kanata.kbd
'

C_KEY=()
C_ACT=()
C_GRP=()
C_ITEM=()
C_OS=()
C_DEF=()
C_KIND=()
C_ARG=()
C_PICK=()
N=0
while IFS='|' read -r act grp item os def kind arg; do
    [ -n "$act" ] || continue
    C_KEY[N]="$act/$grp/$item"
    C_ACT[N]="$act"
    C_GRP[N]="$grp"
    C_ITEM[N]="$item"
    C_OS[N]="$os"
    C_DEF[N]="$def"
    C_KIND[N]="$kind"
    C_ARG[N]="$arg"
    C_PICK[N]=0
    N=$((N + 1))
done <<EOF
$CATALOG
EOF

DONE=()
SKIPPED=()
FAILED=()
VISITED=" "
GUM=""
GUM_DIR=""
BREW_FORMULAE=" "
BREW_CASKS=" "

cleanup() {
    if [ -n "$GUM_DIR" ]; then
        rm -rf "$GUM_DIR"
    fi
}
trap cleanup EXIT

quit() {
    e_arrow "Quit. Nothing more was changed."
    exit 0
}

ask() { # question -> 0 on yes
    local answer
    read -r -p "$1 (y/n) " answer </dev/tty || return 1
    case "$answer" in
    y | Y | yes) return 0 ;;
    esac
    return 1
}

join_by() { # separator items...
    local sep="$1" out="" item
    shift
    for item in "$@"; do
        out="${out:+$out$sep}$item"
    done
    echo "$out"
}

home_path() {
    echo "${1/#\~/$HOME}"
}

index_of() { # key -> index
    local i
    for ((i = 0; i < N; i++)); do
        if [ "${C_KEY[$i]}" = "$1" ]; then
            echo "$i"
            return 0
        fi
    done
    return 1
}

applies() { # index
    [ "${C_OS[$1]}" = any ] || [ "${C_OS[$1]}" = "$OS_NAME" ]
}

# ---------------------------------------------------------------- brew gate

find_brew() {
    local b
    if command -v brew >/dev/null 2>&1; then
        return 0
    fi
    for b in /opt/homebrew/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
        if [ -x "$b" ]; then
            eval "$("$b" shellenv)"
            return 0
        fi
    done
    return 1
}

install_linux_build_tools() {
    if ! command -v sudo >/dev/null 2>&1; then
        e_error "sudo is missing. Install the Homebrew build tools as root: https://docs.brew.sh/Homebrew-on-Linux#requirements"
        return 1
    fi

    if command -v apt-get >/dev/null 2>&1; then
        e_header "Homebrew needs these build tools first:"
        echo "  sudo apt-get update"
        echo "  sudo apt-get install -y build-essential procps curl file git"
        ask "Run these commands?" || return 1
        sudo apt-get update && sudo apt-get install -y build-essential procps curl file git
    elif command -v dnf >/dev/null 2>&1; then
        e_header "Homebrew needs these build tools first:"
        echo "  sudo dnf group install -y development-tools"
        echo "  sudo dnf install -y procps-ng curl file"
        ask "Run these commands?" || return 1
        sudo dnf group install -y development-tools && sudo dnf install -y procps-ng curl file
    else
        e_error "Unknown package manager. Install the Homebrew build tools by hand: https://docs.brew.sh/Homebrew-on-Linux#requirements"
        return 1
    fi
}

brew_gate() {
    if find_brew; then
        return 0
    fi

    e_header "Homebrew is not installed. Nothing else runs without it."
    if ! ask "Install Homebrew now?"; then
        e_arrow "Homebrew not installed. Nothing was changed."
        exit 0
    fi

    if [ -n "$IS_LINUX" ] && ! install_linux_build_tools; then
        e_error "Build tools not installed. Homebrew was not installed."
        exit 1
    fi

    # NONINTERACTIVE skips the installer's own RETURN prompt. It then runs sudo -n, so cache sudo first
    if ! sudo -v; then
        e_error "Homebrew needs sudo. Homebrew was not installed."
        exit 1
    fi
    if ! NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; then
        e_error "Homebrew install failed"
        exit 1
    fi

    if ! find_brew; then
        e_error "Open a new shell and run bootstrap.sh again"
        exit 1
    fi

    # Later steps must never depend on Apple's old git and bash 3.2
    if [ -n "$IS_MAC" ]; then
        brew install --yes git bash
    fi
}

# ---------------------------------------------------------------- picker

sha256_check() { # reads "hash  file" lines from stdin
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum -c - >/dev/null
    else
        shasum -a 256 -c - >/dev/null
    fi
}

# gum is the menu tool. Use an installed one, else run the release binary from a temp dir
setup_gum() {
    local os arch tag base asset

    if command -v gum >/dev/null 2>&1; then
        GUM=gum
        return 0
    fi

    case "$OS_NAME" in
    mac) os=Darwin ;;
    *) os=Linux ;;
    esac

    case "$(uname -m)" in
    arm64 | aarch64) arch=arm64 ;;
    x86_64) arch=x86_64 ;;
    *)
        e_error "Unsupported CPU: $(uname -m)"
        return 1
        ;;
    esac

    tag="$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/charmbracelet/gum/releases/latest)" || return 1
    tag="${tag##*/}"
    asset="gum_${tag#v}_${os}_${arch}.tar.gz"
    base="https://github.com/charmbracelet/gum/releases/download/$tag"

    GUM_DIR="$(mktemp -d)"
    curl -fsSL "$base/$asset" -o "$GUM_DIR/$asset" || return 1
    curl -fsSL "$base/checksums.txt" -o "$GUM_DIR/checksums.txt" || return 1

    if ! (cd "$GUM_DIR" && grep " $asset\$" checksums.txt | sha256_check); then
        e_error "gum checksum does not match"
        return 1
    fi

    tar -xzf "$GUM_DIR/$asset" -C "$GUM_DIR" || return 1
    GUM="$(find "$GUM_DIR" -type f -name gum | head -n 1)"
    [ -x "$GUM" ]
}

# Multi-select list. Prints the picked labels, one per line. Returns 130 on cancel
choose() { # header selected-labels(comma separated) labels...
    local header="$1" selected="$2" out rc
    shift 2
    # One row per item: the default height of 10 pages longer lists
    local args=(choose --no-limit --height "$#" --header "$header")
    if [ -n "$selected" ]; then
        args+=(--selected "$selected")
    fi
    out="$("$GUM" "${args[@]}" "$@" </dev/tty)"
    rc=$?
    if [ $rc -eq 130 ]; then
        return 130
    fi
    printf '%s\n' "$out"
}

is_picked_label() { # picked-lines label
    printf '%s\n' "$1" | grep -qxF -- "$2"
}

# ---------------------------------------------------------------- state

refresh_brew_lists() {
    BREW_FORMULAE=" $(brew list -1 --formula 2>/dev/null | tr '\n' ' ') "
    BREW_CASKS=" $(brew list -1 --cask 2>/dev/null | tr '\n' ' ') "
}

is_done() { # index
    local arg="${C_ARG[$1]}"
    case "${C_KIND[$1]}" in
    link) [ "$(readlink "$(home_path "${arg#*:}")" 2>/dev/null)" = "$DOTFILES/${arg%%:*}" ] ;;
    brew) case "$BREW_FORMULAE" in *" $arg "*) return 0 ;; *) return 1 ;; esac ;;
    cask) case "$BREW_CASKS" in *" $arg "*) return 0 ;; *) return 1 ;; esac ;;
    pnpm) command -v "${arg#*:}" >/dev/null 2>&1 ;;
    fn) declare -F "done_$arg" >/dev/null && "done_$arg" ;;
    *) return 1 ;;
    esac
}

groups_of() { # action -> its groups in catalog order
    local i seen=" "
    for ((i = 0; i < N; i++)); do
        [ "${C_ACT[$i]}" = "$1" ] || continue
        case "$seen" in *" ${C_GRP[$i]} "*) continue ;; esac
        seen="$seen${C_GRP[$i]} "
        echo "${C_GRP[$i]}"
    done
}

group_applies() { # action group
    local i
    for ((i = 0; i < N; i++)); do
        if [ "${C_ACT[$i]}" = "$1" ] && [ "${C_GRP[$i]}" = "$2" ] && applies "$i"; then
            return 0
        fi
    done
    return 1
}

group_has_pick() { # action group
    local i
    for ((i = 0; i < N; i++)); do
        if [ "${C_ACT[$i]}" = "$1" ] && [ "${C_GRP[$i]}" = "$2" ] && [ "${C_PICK[$i]}" = 1 ]; then
            return 0
        fi
    done
    return 1
}

unpick() { # action [group]
    local i
    for ((i = 0; i < N; i++)); do
        if [ "${C_ACT[$i]}" = "$1" ] && { [ $# -lt 2 ] || [ "${C_GRP[$i]}" = "$2" ]; }; then
            C_PICK[i]=0
        fi
    done
}

action_has_pick() { # action
    local i
    for ((i = 0; i < N; i++)); do
        if [ "${C_ACT[$i]}" = "$1" ] && [ "${C_PICK[$i]}" = 1 ]; then
            return 0
        fi
    done
    return 1
}

# ---------------------------------------------------------------- menus

pick_items() { # action group
    local action="$1" group="$2" i label picked first=0 header
    local idxs=() labels=() selected=() na=()

    case "$VISITED" in
    *" $action/$group "*) ;;
    *)
        first=1
        VISITED="$VISITED$action/$group "
        ;;
    esac

    for ((i = 0; i < N; i++)); do
        [ "${C_ACT[$i]}" = "$action" ] && [ "${C_GRP[$i]}" = "$group" ] || continue
        if ! applies "$i"; then
            na+=("${C_ITEM[$i]}")
            C_PICK[i]=0
            continue
        fi
        label="${C_ITEM[$i]}"
        if is_done "$i"; then
            label="$label (done)"
            [ $first = 1 ] && C_PICK[i]=0
        elif [ $first = 1 ]; then
            [ "${C_DEF[$i]}" = on ] && C_PICK[i]=1
        fi
        idxs+=("$i")
        labels+=("$label")
        [ "${C_PICK[$i]}" = 1 ] && selected+=("$label")
    done

    header="$action > $group: pick items"
    if [ ${#na[@]} -gt 0 ]; then
        header="$header
Not available on $OS_LABEL: $(join_by ', ' "${na[@]}")"
    fi

    picked="$(choose "$header" "$(join_by , ${selected[@]+"${selected[@]}"})" "${labels[@]}")" || return 130

    for ((i = 0; i < ${#idxs[@]}; i++)); do
        if is_picked_label "$picked" "${labels[$i]}"; then
            C_PICK[${idxs[$i]}]=1
        else
            C_PICK[${idxs[$i]}]=0
        fi
    done
}

pick_action() { # action
    local action="$1" g picked header
    local groups=() selected=() na=()

    while read -r g; do
        if group_applies "$action" "$g"; then
            groups+=("$g")
            group_has_pick "$action" "$g" && selected+=("$g")
        else
            na+=("$g")
            unpick "$action" "$g"
        fi
    done < <(groups_of "$action")

    header="$action: pick groups"
    if [ ${#na[@]} -gt 0 ]; then
        header="$header
Not available on $OS_LABEL: $(join_by ', ' "${na[@]}")"
    fi

    picked="$(choose "$header" "$(join_by , ${selected[@]+"${selected[@]}"})" "${groups[@]}")" || return 130

    for g in "${groups[@]}"; do
        if is_picked_label "$picked" "$g"; then
            pick_items "$action" "$g" || return 130
        else
            unpick "$action" "$g"
        fi
    done
}

# Ask once per group for the picked items' missing dependencies
resolve_deps() {
    local pass line dependent deps dep di i changed names
    local mg=() mg_missing=() mg_dependents=() k found

    for pass in 1 2 3; do
        changed=0
        mg=()
        mg_missing=()
        mg_dependents=()

        while read -r line; do
            [ -n "$line" ] || continue
            dependent="${line%%:*}"
            deps="${line#*:}"
            di="$(index_of "$dependent")" || continue
            [ "${C_PICK[$di]}" = 1 ] || continue

            for dep in $deps; do
                i="$(index_of "$dep")" || continue
                applies "$i" || continue
                [ "${C_PICK[$i]}" = 1 ] && continue
                is_done "$i" && continue

                found=-1
                for ((k = 0; k < ${#mg[@]}; k++)); do
                    if [ "${mg[$k]}" = "${C_ACT[$di]}/${C_GRP[$di]}" ]; then
                        found=$k
                    fi
                done
                if [ $found = -1 ]; then
                    found=${#mg[@]}
                    mg[found]="${C_ACT[$di]}/${C_GRP[$di]}"
                    mg_missing[found]=" "
                    mg_dependents[found]=" "
                fi
                case "${mg_missing[$found]}" in *" $i "*) ;; *) mg_missing[found]="${mg_missing[$found]}$i " ;; esac
                case "${mg_dependents[$found]}" in *" $di "*) ;; *) mg_dependents[found]="${mg_dependents[$found]}$di " ;; esac
            done
        done <<EOF
$DEPS
EOF

        for ((k = 0; k < ${#mg[@]}; k++)); do
            names=()
            for i in ${mg_missing[$k]}; do
                names+=("${C_ITEM[$i]}")
            done
            if ask "${mg[$k]} needs $(join_by ', ' "${names[@]}"). Install them too?"; then
                for i in ${mg_missing[$k]}; do
                    C_PICK[i]=1
                done
                changed=1
            else
                for di in ${mg_dependents[$k]}; do
                    C_PICK[di]=0
                    SKIPPED+=("${C_ITEM[$di]}: needs $(join_by ', ' "${names[@]}") (declined)")
                done
            fi
        done

        [ $changed = 0 ] && break
    done
}

show_plan() {
    local i brew=() casks=() other=() links=()
    for ((i = 0; i < N; i++)); do
        [ "${C_PICK[$i]}" = 1 ] || continue
        if [ "${C_ACT[$i]}" = link ]; then
            links+=("${C_GRP[$i]}/${C_ITEM[$i]}")
            continue
        fi
        case "${C_KIND[$i]}" in
        brew) brew+=("${C_ARG[$i]}") ;;
        cask) casks+=("${C_ARG[$i]}") ;;
        *) other+=("${C_ITEM[$i]}") ;;
        esac
    done

    if [ $((${#brew[@]} + ${#casks[@]} + ${#other[@]} + ${#links[@]})) -eq 0 ]; then
        return 1
    fi

    e_header "Will run:"
    [ ${#brew[@]} -gt 0 ] && echo "  install: brew install ${brew[*]}"
    [ ${#casks[@]} -gt 0 ] && echo "  install: brew install --cask ${casks[*]}"
    [ ${#other[@]} -gt 0 ] && echo "  install: $(join_by ', ' "${other[@]}")"
    [ ${#links[@]} -gt 0 ] && echo "  link:    $(join_by ', ' "${links[@]}")"
    echo
    return 0
}

# ---------------------------------------------------------------- items

link_one() { # source (repo-relative or absolute) home-path
    local src dest parent backup
    case "$1" in
    /*) src="$1" ;;
    *) src="$DOTFILES/$1" ;;
    esac
    dest="$(home_path "$2")"

    if [ ! -e "$src" ]; then
        e_error "Missing source: $src"
        return 1
    fi

    if [ "$(readlink "$dest" 2>/dev/null)" = "$src" ]; then
        return 0
    fi

    parent="$(dirname "$dest")"
    mkdir -p "$parent" || return 1

    # A parent dir that is a link into this repo would put the new link inside the repo
    case "$(cd "$parent" && pwd -P)/" in
    "$DOTFILES"/*)
        e_error "$dest would be created inside this repo, through a linked dir. Not linking"
        return 1
        ;;
    esac

    if [ -e "$dest" ] || [ -L "$dest" ]; then
        backup="$dest-$(date +%Y%m%d-%H%M%S)"
        e_arrow "Backing up $dest to $backup"
        mv "$dest" "$backup" || return 1
    fi

    ln -s "$src" "$dest"
}

use_node() {
    if command -v node >/dev/null 2>&1; then
        return 0
    fi
    command -v fnm >/dev/null 2>&1 || return 1
    eval "$(fnm env --shell bash)" || return 1
    fnm use default >/dev/null 2>&1 || fnm use lts-latest >/dev/null 2>&1
}

install_node_lts() {
    # The first install also sets the default alias
    fnm install --lts && use_node
}

done_install_node_lts() {
    command -v fnm >/dev/null 2>&1 && fnm list 2>/dev/null | grep -q 'v[0-9]'
}

install_oh_my_zsh() {
    # --unattended: no prompts, no zsh start, no chsh (login-shell owns that).
    # It replaces ~/.zshrc with its template, the old file becomes ~/.zshrc.pre-oh-my-zsh
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
}

done_install_oh_my_zsh() {
    [ -d "$HOME/.oh-my-zsh" ]
}

zsh_path() {
    if [ -x "$(brew --prefix)/bin/zsh" ]; then
        echo "$(brew --prefix)/bin/zsh"
    else
        command -v zsh
    fi
}

HANDOFF_MARK="# dotfiles: start zsh from bash"

install_login_shell() {
    local zsh_bin
    zsh_bin="$(zsh_path)" || {
        e_error "zsh not found"
        return 1
    }

    # Fedora atomic (Bazzite): zsh as login shell breaks sshd, keep bash and hand over
    if [ -e /run/ostree-booted ]; then
        ask "Start zsh from ~/.bashrc and keep bash as the login shell?" || return 2
        cat >>"$HOME/.bashrc" <<EOF

$HANDOFF_MARK. Not a login shell: Bazzite's sshd cannot start a shell under /home
if [[ \$- == *i* && -z \${BASH_EXECUTION_STRING:-} && -x $zsh_bin ]]; then
    exec $zsh_bin -l
fi
EOF
        return 0
    fi

    ask "Set zsh as the login shell with chsh?" || return 2
    if ! grep -qxF "$zsh_bin" /etc/shells; then
        echo "$zsh_bin" | sudo tee -a /etc/shells >/dev/null || return 1
    fi
    sudo chsh -s "$zsh_bin" "$USER_NAME"
}

done_install_login_shell() {
    if [ -e /run/ostree-booted ]; then
        grep -qF "$HANDOFF_MARK" "$HOME/.bashrc" 2>/dev/null
    else
        [ "$(getent passwd "$USER_NAME" | cut -d: -f7)" = "$(zsh_path)" ]
    fi
}

# kitty's Linux cask installs only the binaries. Desktop file and icon come from its cask dir
install_kitty_desktop() {
    local app share="$HOME/.local/share" prefix f
    prefix="$(brew --prefix)"
    app="$(ls -d "$(brew --caskroom)"/kitty/*/ 2>/dev/null | tail -n 1)"
    if [ -z "$app" ] || [ ! -d "${app}share/applications" ]; then
        e_error "kitty desktop files not found in $(brew --caskroom)/kitty"
        return 1
    fi

    mkdir -p "$share/applications" "$share/icons/hicolor/256x256/apps" || return 1
    cp "${app}share/icons/hicolor/256x256/apps/kitty.png" "$share/icons/hicolor/256x256/apps/" || return 1
    for f in kitty.desktop kitty-open.desktop; do
        [ -f "${app}share/applications/$f" ] || continue
        sed -e "s|^Exec=kitty|Exec=$prefix/bin/kitty|" -e "s|^TryExec=kitty|TryExec=$prefix/bin/kitty|" \
            "${app}share/applications/$f" >"$share/applications/$f" || return 1
    done
}

kanata_macos_bin() {
    local prefix bin
    prefix="$(brew --prefix 2>/dev/null)" || return 1
    bin="$prefix/opt/kanata/bin/kanata"
    [ -x "$bin" ] || bin="$prefix/bin/kanata"
    [ -x "$bin" ] || return 1
    echo "$bin"
}

kanata_macos_driver_version() {
    local bin version major minor
    bin="$(kanata_macos_bin)" || return 1
    version="$("$bin" --version 2>/dev/null | awk '{print $2}')"
    major="${version%%.*}"
    minor="${version#*.}"
    minor="${minor%%.*}"
    case "$major" in '' | *[!0-9]*) return 1 ;; esac
    case "$minor" in '' | *[!0-9]*) minor=0 ;; esac
    # Karabiner driver v8.0.0 uses protocol 7; kanata before 1.13.0 needs v6.2.0's protocol 5
    if [ "$major" -gt 1 ] || { [ "$major" -eq 1 ] && [ "$minor" -ge 13 ]; }; then
        echo "8.0.0"
    else
        echo "6.2.0"
    fi
}

install_karabiner_driver() {
    local version pkg url tmp manager installed daemon_plist
    version="$(kanata_macos_driver_version)" || {
        e_error "Could not determine the kanata version"
        return 1
    }
    pkg="Karabiner-DriverKit-VirtualHIDDevice-${version}.pkg"
    url="https://github.com/pqrs-org/Karabiner-DriverKit-VirtualHIDDevice/releases/download/v${version}/${pkg}"
    manager="/Applications/.Karabiner-VirtualHIDDevice-Manager.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Manager"
    daemon_plist="/Library/LaunchDaemons/org.pqrs.Karabiner-VirtualHIDDevice-Daemon.plist"
    installed="$(pkgutil --pkg-info org.pqrs.Karabiner-DriverKit-VirtualHIDDevice 2>/dev/null | awk '/^version:/ {print $2}')"

    if [ "$installed" != "$version" ]; then
        tmp="$(mktemp -d)" || return 1
        if ! curl -fsSL --retry 3 -o "$tmp/$pkg" "$url"; then
            rm -rf "$tmp"
            e_error "Failed to download $pkg"
            return 1
        fi
        if ! sudo installer -pkg "$tmp/$pkg" -target /; then
            rm -rf "$tmp"
            return 1
        fi
        rm -rf "$tmp"
    fi

    if [ ! -x "$manager" ]; then
        e_error "Missing $manager"
        return 1
    fi
    sudo "$manager" forceActivate || return 1

    tmp="$(mktemp)" || return 1
    cat >"$tmp" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>org.pqrs.Karabiner-VirtualHIDDevice-Daemon</string>
    <key>ProgramArguments</key>
    <array>
        <string>/Library/Application Support/org.pqrs/Karabiner-DriverKit-VirtualHIDDevice/Applications/Karabiner-VirtualHIDDevice-Daemon.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Daemon</string>
    </array>
    <key>UserName</key>
    <string>root</string>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>/var/log/karabiner-vhid-daemon.log</string>
    <key>StandardErrorPath</key>
    <string>/var/log/karabiner-vhid-daemon.log</string>
</dict>
</plist>
EOF
    if ! plutil -lint "$tmp" >/dev/null; then
        rm -f "$tmp"
        return 1
    fi
    if ! sudo cp "$tmp" "$daemon_plist"; then
        rm -f "$tmp"
        return 1
    fi
    rm -f "$tmp"
    sudo chown root:wheel "$daemon_plist" || return 1
    sudo chmod 644 "$daemon_plist" || return 1
    sudo launchctl bootout system/org.pqrs.Karabiner-VirtualHIDDevice-Daemon 2>/dev/null || true
    sudo launchctl bootstrap system "$daemon_plist" || return 1

    e_arrow "Approve org.pqrs.Karabiner-DriverKit-VirtualHIDDevice in System Settings > General > Login Items & Extensions > Driver Extensions"
}

done_install_karabiner_driver() {
    local version installed
    version="$(kanata_macos_driver_version)" || return 1
    installed="$(pkgutil --pkg-info org.pqrs.Karabiner-DriverKit-VirtualHIDDevice 2>/dev/null | awk '/^version:/ {print $2}')"
    [ "$installed" = "$version" ] || return 1
    systemextensionsctl list 2>/dev/null | grep -q 'org.pqrs.Karabiner-DriverKit-VirtualHIDDevice.*activated enabled' || return 1
    launchctl print system/org.pqrs.Karabiner-VirtualHIDDevice-Daemon >/dev/null 2>&1
}

kanata_macos_privacy_label() {
    local version major minor
    version="$(sw_vers -productVersion 2>/dev/null)"
    major="${version%%.*}"
    minor="${version#*.}"
    minor="${minor%%.*}"
    case "$major" in '' | *[!0-9]*) major=0 ;; esac
    case "$minor" in '' | *[!0-9]*) minor=0 ;; esac
    if [ "$major" -lt 27 ]; then
        echo "Accessibility"
    elif [ "$major" -eq 27 ] && [ "$minor" -lt 3 ]; then
        echo "Device Control and Data Access"
    else
        echo "System & App Protection Override"
    fi
}

link_kanata_macos_daemon() {
    local plist="/Library/LaunchDaemons/dev.kanata.kanata.plist"
    local tmp prefix log bin label
    prefix="$(brew --prefix)" || return 1
    tmp="$(mktemp)" || return 1
    cat >"$tmp" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>dev.kanata.kanata</string>
    <key>ProgramArguments</key>
    <array>
        <string>$prefix/opt/kanata/bin/kanata</string>
        <string>--no-wait</string>
        <string>--cfg</string>
        <string>$HOME/.config/kanata/kanata.kbd</string>
    </array>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>$prefix/bin:$prefix/sbin:/usr/bin:/bin:/usr/sbin:/sbin</string>
    </dict>
    <key>WorkingDirectory</key>
    <string>$HOME</string>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>/dev/null</string>
    <key>StandardErrorPath</key>
    <string>$prefix/var/log/kanata.log</string>
</dict>
</plist>
EOF
    if ! plutil -lint "$tmp" >/dev/null; then
        rm -f "$tmp"
        return 1
    fi
    sudo brew services stop kanata >/dev/null 2>&1 || true
    if ! sudo cp "$tmp" "$plist"; then
        rm -f "$tmp"
        return 1
    fi
    rm -f "$tmp"
    sudo chown root:wheel "$plist" || return 1
    sudo chmod 644 "$plist" || return 1
    sudo launchctl bootout system/dev.kanata.kanata 2>/dev/null || true
    log="$prefix/var/log/kanata.log"
    sudo mkdir -p "$prefix/var/log" || return 1
    sudo tee "$log" </dev/null >/dev/null || return 1
    sudo launchctl bootstrap system "$plist" || return 1

    bin="$(kanata_macos_bin)"
    label="$(kanata_macos_privacy_label)"
    e_arrow "Grant $bin Input Monitoring and $label permission in System Settings > Privacy & Security"
    e_arrow "Then restart: sudo launchctl kickstart -k system/dev.kanata.kanata"
}

done_link_kanata_macos_daemon() {
    [ -f /Library/LaunchDaemons/dev.kanata.kanata.plist ] &&
        launchctl print system/dev.kanata.kanata >/dev/null 2>&1 &&
        ! launchctl print system/sh.brew.kanata >/dev/null 2>&1
}

install_kanata_input_access() {
    local gid

    if ! getent group input >/dev/null; then
        e_arrow "No input group (no udev, e.g. a container). Skipped"
        return 2
    fi

    if ! getent group input | grep -qw "$USER_NAME"; then
        e_header "Adding $USER_NAME to the input group"
        sudo usermod -aG input "$USER_NAME" || return 1

        # Fedora atomic keeps system groups in /usr/lib/group, so usermod only
        # updates /etc/gshadow and the membership never lands. Override /etc/group.
        if ! getent group input | grep -qw "$USER_NAME"; then
            gid="$(getent group input | cut -d: -f3)"
            e_arrow "usermod did not take, writing an /etc/group override"
            if grep -q '^input:' /etc/group; then
                sudo sed -i "s/^input:[^:]*:[^:]*:.*/input:x:${gid}:${USER_NAME}/" /etc/group || return 1
            else
                echo "input:x:${gid}:${USER_NAME}" | sudo tee -a /etc/group >/dev/null || return 1
            fi
        fi

        e_arrow "Reboot or run loginctl terminate-user $USER_NAME, then: systemctl --user start kanata"
    fi

    if [ ! -w /dev/uinput ]; then
        if ! command -v udevadm >/dev/null 2>&1; then
            e_arrow "udevadm not found (no udev, e.g. a container). Skipped /dev/uinput access"
            return 2
        fi
        # Bazzite and other systemd distros grant this through the uaccess udev tag
        if ! getent group uinput >/dev/null; then
            sudo groupadd --system uinput || return 1
        fi
        sudo usermod -aG uinput "$USER_NAME" || return 1
        sudo tee /etc/udev/rules.d/99-kanata-uinput.rules >/dev/null <<'EOF'
KERNEL=="uinput", MODE="0660", GROUP="uinput", OPTIONS+="static_node=uinput"
EOF
        sudo udevadm control --reload-rules && sudo udevadm trigger
    fi
}

done_install_kanata_input_access() {
    getent group input | grep -qw "$USER_NAME" && [ -w /dev/uinput ]
}

link_kanata_service() {
    link_one kanata/kanata.service "~/.config/systemd/user/kanata.service" || return 1
    if ! command -v systemctl >/dev/null 2>&1; then
        e_arrow "systemctl not found (no systemd, e.g. a container). Linked, not enabled"
        return 2
    fi
    systemctl --user daemon-reload && systemctl --user enable kanata.service
}

done_link_kanata_service() {
    [ "$(readlink "$HOME/.config/systemd/user/kanata.service")" = "$DOTFILES/kanata/kanata.service" ] &&
        systemctl --user is-enabled -q kanata.service 2>/dev/null
}

# Per file, not a dir link: custom/themes holds omz's tracked example.zsh-theme
link_zsh_themes() {
    local theme rc=0
    for theme in "$DOTFILES"/shell/zsh/themes/*.zsh-theme; do
        link_one "shell/zsh/themes/${theme##*/}" "~/.oh-my-zsh/custom/themes/${theme##*/}" || rc=1
    done
    return $rc
}

done_link_zsh_themes() {
    local theme
    for theme in "$DOTFILES"/shell/zsh/themes/*.zsh-theme; do
        [ "$(readlink "$HOME/.oh-my-zsh/custom/themes/${theme##*/}")" = "$theme" ] || return 1
    done
}

link_private_file() { # label home-path
    local path
    read -r -p "Path to your stored $1 (empty skips): " path </dev/tty
    [ -n "$path" ] || return 2
    path="$(home_path "$path")"
    if [ ! -f "$path" ]; then
        e_error "Not a file: $path"
        return 1
    fi
    link_one "$path" "$2"
}

link_pi_auth() {
    link_private_file "pi auth.json" "~/.pi/agent/auth.json"
}

done_link_pi_auth() {
    [ -L "$HOME/.pi/agent/auth.json" ]
}

link_web_search_auth() {
    link_private_file "web_search auth.json" "${XDG_CONFIG_HOME:-~/.config}/pi-web-search-extension/auth.json"
}

done_link_web_search_auth() {
    [ -L "${XDG_CONFIG_HOME:-$HOME/.config}/pi-web-search-extension/auth.json" ]
}

# Runs a command without a controlling terminal, so installers that read /dev/tty take their defaults
no_tty() {
    if command -v setsid >/dev/null 2>&1; then
        setsid -w "$@" </dev/null
    else # macOS has no setsid
        perl -MPOSIX -e 'if (my $pid = fork) { waitpid($pid, 0); exit($? >> 8) } POSIX::setsid(); exec @ARGV or exit 127' "$@" </dev/null
    fi
}

install_pi() {
    use_node || return 1
    # pi.sh has no --yes flag. Without a terminal it installs with its defaults and asks nothing
    no_tty sh -c "$(curl -fsSL https://pi.dev/install.sh)"
}

done_install_pi() {
    command -v pi >/dev/null 2>&1
}

install_agent_browser() {
    use_node || return 1
    # Its postinstall fetches the native binary, so allow the build scripts
    pnpm add -g agent-browser --allow-build=agent-browser --config.ignore-scripts=false </dev/null &&
        agent-browser install
}

done_install_agent_browser() {
    command -v agent-browser >/dev/null 2>&1
}

install_crit_pi_skills() {
    # Generated crit skills stay out of this repo (see AI-configs/AGENTS.md)
    command -v pi >/dev/null 2>&1 || [ -x "$HOME/.pi/agent/bin/pi" ] || return 2
    (cd "$HOME" && crit install pi)
}

done_install_crit_pi_skills() {
    [ -f "$HOME/.pi/agent/skills/crit/SKILL.md" ]
}

# ---------------------------------------------------------------- run

# Prints the item's DEPS that are still not done, comma separated
missing_deps() { # index
    local line dep i out=()
    while read -r line; do
        [ "${line%%:*}" = "${C_KEY[$1]}" ] || continue
        for dep in ${line#*:}; do
            i="$(index_of "$dep")" || continue
            applies "$i" || continue
            is_done "$i" || out+=("${C_ITEM[$i]}")
        done
    done <<EOF
$DEPS
EOF
    join_by ', ' ${out[@]+"${out[@]}"}
}

record() { # rc label
    case "$1" in
    0) DONE+=("$2") ;;
    2) SKIPPED+=("$2") ;;
    *) FAILED+=("$2") ;;
    esac
}

run_one() { # index
    local arg="${C_ARG[$1]}"
    case "${C_KIND[$1]}" in
    link) link_one "${arg%%:*}" "${arg#*:}" ;;
    # --allow-build: the picked package may run its own build script, without a prompt.
    # stdin from /dev/null: pnpm 12 asks to approve agent skills that packages ship only on a
    # terminal. Approved global skills get linked into ~/.claude/skills, which is this repo
    pnpm) use_node && pnpm add -g --allow-build="${arg%%:*}" "${arg%%:*}" </dev/null ;;
    fn) "$arg" ;;
    esac
}

run_all() {
    local i rc missing brew=() casks=()

    for ((i = 0; i < N; i++)); do
        [ "${C_PICK[$i]}" = 1 ] && [ "${C_ACT[$i]}" = install ] || continue
        case "${C_KIND[$i]}" in
        brew) brew+=("${C_ARG[$i]}") ;;
        cask) casks+=("${C_ARG[$i]}") ;;
        esac
    done

    if [ ${#brew[@]} -gt 0 ]; then
        e_header "brew install ${brew[*]}"
        brew install --yes "${brew[@]}"
    fi
    if [ ${#casks[@]} -gt 0 ]; then
        e_header "brew install --cask ${casks[*]}"
        brew install --yes --cask "${casks[@]}"
    fi

    # brew stops at the first failing package of a batch, so check each one
    refresh_brew_lists
    for ((i = 0; i < N; i++)); do
        [ "${C_PICK[$i]}" = 1 ] && [ "${C_ACT[$i]}" = install ] || continue
        case "${C_KIND[$i]}" in
        brew | cask)
            is_done "$i"
            record $? "install ${C_ITEM[$i]}"
            ;;
        esac
    done

    # Desktop machines always get the launcher entry, headless ones never
    if [ -n "$IS_LINUX" ] && [ -n "${XDG_CURRENT_DESKTOP:-}" ] && is_done "$(index_of install/terminal/kitty)" &&
        [ ! -f "$HOME/.local/share/applications/kitty.desktop" ]; then
        e_header "kitty desktop entry"
        install_kitty_desktop
        record $? "install kitty desktop entry"
    fi

    for ((i = 0; i < N; i++)); do
        [ "${C_PICK[$i]}" = 1 ] || continue
        case "${C_KIND[$i]}" in
        brew | cask) continue ;;
        esac
        # A dependency that failed or was declined skips its dependents
        missing="$(missing_deps "$i")"
        if [ -n "$missing" ]; then
            record 2 "${C_ACT[$i]} ${C_GRP[$i]}/${C_ITEM[$i]}: needs $missing"
            continue
        fi
        e_header "${C_ACT[$i]} ${C_GRP[$i]}/${C_ITEM[$i]}"
        run_one "$i"
        rc=$?
        record $rc "${C_ACT[$i]} ${C_GRP[$i]}/${C_ITEM[$i]}"
    done
}

print_list() { # title items...
    local title="$1" item
    shift
    [ $# -gt 0 ] || return 0
    echo
    echo -e "\033[1m$title\033[0m"
    echo
    for item in "$@"; do
        echo "   - $item"
    done
}

print_summary() {
    print_list "✅ Done" ${DONE[@]+"${DONE[@]}"}
    print_list "⏭️  Skipped" ${SKIPPED[@]+"${SKIPPED[@]}"}
    print_list "❌ Failed" ${FAILED[@]+"${FAILED[@]}"}
    echo
}

main() {
    local picked actions=()

    brew_gate

    if ! setup_gum; then
        e_error "Could not get gum, the menu tool"
        exit 1
    fi

    refresh_brew_lists

    while true; do
        SKIPPED=()
        actions=()
        action_has_pick link && actions+=("Link configs")
        action_has_pick install && actions+=("Install packages")

        picked="$(choose "What do you want to do?" "$(join_by , ${actions[@]+"${actions[@]}"})" "Link configs" "Install packages")" || quit

        if is_picked_label "$picked" "Link configs"; then
            pick_action link || quit
        else
            unpick link
        fi
        if is_picked_label "$picked" "Install packages"; then
            pick_action install || quit
        else
            unpick install
        fi

        resolve_deps

        if ! show_plan; then
            e_arrow "Nothing picked."
            ask "Back to the menu?" && continue
            exit 0
        fi

        ask "Proceed? n goes back to the menu" && break
    done

    run_all
    print_summary
    [ ${#FAILED[@]} -eq 0 ]
}

main "$@"
