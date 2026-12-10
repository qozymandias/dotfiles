#!/usr/bin/env bash
set -euo pipefail

readonly DOTFILES="$HOME/dev/dotfiles"
readonly COMPONENTS="prereqs terminal deps links nvim theme work"
readonly NVIM_TARBALL_VERSION="v0.12.4"

export NPM_CONFIG_PREFIX="$HOME/.npm-global"
export PATH="$HOME/.npm-global/bin:$PATH"

usage() {
    cat <<EOF
Usage: ./install.sh [--all | --only <list>] [--theme light|dark]

Without --all or --only, asks about each component in turn.

Components: ${COMPONENTS// /, }

  --all            install every component
  --only <list>    comma-separated components to install, skipping the rest
  --theme <mode>   light (default) or dark; selects the theme component
  -h, --help       show this help
EOF
}

die() {
    echo "install.sh: $*" >&2
    exit 1
}

step() { printf '\n==> %s\n' "$*"; }

note() { printf '    %s\n' "$*"; }

has() { command -v "$1" >/dev/null 2>&1; }

is_macos() { [[ "$(uname)" == "Darwin" ]]; }

is_wsl() { grep -qi microsoft /proc/version 2>/dev/null; }

require_brew() { has brew || die "Homebrew is missing; run the prereqs component first"; }

load_brew() {
    local brew
    for brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        if [[ -x "$brew" ]]; then
            eval "$("$brew" shellenv)"
            return 0
        fi
    done
}

ask_yes_no() {
    local prompt="$1" default="$2" hint answer
    if [[ "$default" == y ]]; then hint="Y/n"; else hint="y/N"; fi
    while true; do
        read -r -p "$prompt [$hint] " answer </dev/tty || die "no answer read; aborting"
        case "${answer:-$default}" in
            y | Y | yes) return 0 ;;
            n | N | no) return 1 ;;
        esac
    done
}

ask_theme() {
    local answer
    while true; do
        read -r -p "Theme, light or dark? [light] " answer </dev/tty || die "no answer read; aborting"
        case "${answer:-light}" in
            light | dark)
                THEME="${answer:-light}"
                return 0
                ;;
        esac
    done
}

move_aside() {
    local backup
    backup="$1.bak.$(date +%s)"
    [[ ! -e "$backup" && ! -L "$backup" ]] || die "$backup already exists; rerun in a second"
    mv "$1" "$backup"
    note "moved existing $1 to $backup"
}

is_repo_link() { [[ -L "$1" && "$(readlink "$1")" == "$DOTFILES"/* ]]; }

is_mode_file() { [[ ! -L "$1" && -f "$1" && "$(cat "$1")" =~ ^(light|dark)$ ]]; }

clear_path() {
    if is_repo_link "$1"; then
        rm "$1"
    elif [[ -e "$1" || -L "$1" ]]; then
        move_aside "$1"
    fi
}

link() {
    local src="$DOTFILES/$1" dst="$2"
    if [[ "$dst" -ef "$src" ]]; then return 0; fi
    mkdir -p "$(dirname "$dst")"
    clear_path "$dst"
    ln -s "$src" "$dst"
}

links_for() {
    local f
    case "$1" in
        terminal)
            echo "alacritty.toml .config/alacritty/alacritty.toml"
            echo ".tmux.conf .tmux.conf"
            ;;
        links)
            for f in .bashrc .bash_profile .bash_aliases .bash_functions \
                .zshrc .zprofile .zsh_aliases .zsh_functions \
                .tmux.conf .gitconfig .gitconfig-cargo; do
                echo "$f $f"
            done
            echo ".config/nvim .config/nvim"
            echo ".config/starship.toml .config/starship.toml"
            echo "alacritty.toml .config/alacritty/alacritty.toml"
            echo ".ssh/config .ssh/config"
            echo ".claude/settings.json .claude/settings.json"
            echo ".codex/config.toml .codex/config.toml"
            echo ".copilot/copilot-instructions.md .copilot/copilot-instructions.md"
            ;;
        nvim) echo ".config/nvim .config/nvim" ;;
        theme)
            if [[ "$THEME" == dark ]]; then
                echo "alacritty/solarized-dark.toml .config/alacritty/theme.toml"
            fi
            ;;
    esac
}

link_component() {
    local src dst
    while read -r src dst; do
        link "$src" "$HOME/$dst"
    done < <(links_for "$1")
}

describe_replacement() {
    local dst="$1" src="${2:-}"
    if [[ -n "$src" && "$dst" -ef "$src" ]] || is_repo_link "$dst"; then return 0; fi
    if [[ -L "$dst" ]]; then
        echo "  $dst (symlink to $(readlink "$dst"))"
    elif [[ -e "$dst" ]]; then
        echo "  $dst"
    fi
}

replacements_for() {
    local component src dst
    for component in $1; do
        while read -r src dst; do
            describe_replacement "$HOME/$dst" "$DOTFILES/$src"
        done < <(links_for "$component")
    done
    if [[ " $1 " == *" prereqs "* && ! -f "$HOME/.ssh/id" ]]; then describe_replacement "$HOME/.ssh/id.pub"; fi
    if [[ " $1 " == *" theme "* ]]; then
        if [[ "$THEME" == light ]]; then describe_replacement "$HOME/.config/alacritty/theme.toml"; fi
        if ! is_mode_file "$HOME/.config/theme-mode"; then describe_replacement "$HOME/.config/theme-mode"; fi
    fi
}

confirm_replacements() {
    local replacements
    replacements="$(replacements_for "$1" | sort -u)"
    if [[ -z "$replacements" ]]; then return 0; fi
    printf '\nThese existing paths will be moved to <path>.bak.<timestamp> and replaced:\n%s\n\n' "$replacements"
    { : </dev/tty; } 2>/dev/null || die "no terminal to confirm on; rerun from a terminal"
    ask_yes_no "Continue?" n || die "aborted; nothing changed"
}

install_node_linux() {
    if has node && (($(node -p 'process.versions.node.split(".")[0]') >= 22)); then return 0; fi
    curl -fsSL https://deb.nodesource.com/setup_22.x -o /tmp/nodesource_setup.sh
    sudo -E bash /tmp/nodesource_setup.sh
    sudo apt install -y nodejs
}

install_nvim_tarball() {
    local arch tarball dir="$HOME/dev/nvim"
    case "$(uname -m)" in
        x86_64) arch=x86_64 ;;
        aarch64 | arm64) arch=arm64 ;;
        *) die "no nvim release tarball for $(uname -m)" ;;
    esac
    tarball="nvim-linux-$arch"
    if [[ -x "$dir/nvim/bin/nvim" ]]; then
        "$dir/nvim/bin/nvim" --clean --headless "+if !has('nvim-0.12.2') | cquit | endif" +qall ||
            die "$dir/nvim is older than 0.12.2; move it aside and rerun"
        note "keeping $("$dir/nvim/bin/nvim" --version | sed -n 1p) in $dir/nvim"
        return 0
    fi
    mkdir -p "$dir"
    curl -fsSL "https://github.com/neovim/neovim/releases/download/$NVIM_TARBALL_VERSION/$tarball.tar.gz" |
        tar xz -C "$dir"
    mv "$dir/$tarball" "$dir/nvim"
}

install_prereqs() {
    step "Prerequisites: Command Line Tools, Homebrew, SSH key"
    if is_macos; then
        if ! xcode-select -p >/dev/null 2>&1; then
            xcode-select --install || true
            die "finish the Command Line Tools install, then rerun ./install.sh"
        fi
        if ! has brew; then
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
            load_brew
        fi
    fi
    if [[ ! -f "$HOME/.ssh/id" ]]; then
        mkdir -p "$HOME/.ssh"
        clear_path "$HOME/.ssh/id.pub"
        ssh-keygen -t ed25519 -f "$HOME/.ssh/id"
        note "add ~/.ssh/id.pub to GitHub (and Shipyard for work)"
    fi
}

install_terminal() {
    step "Terminal: Alacritty, FiraCode Nerd Font, tmux, TPM plugins"
    if is_macos; then
        require_brew
        if [[ -d /Applications/Alacritty.app ]]; then
            note "keeping existing /Applications/Alacritty.app"
        else
            brew install --cask alacritty
        fi
        brew install --cask font-fira-code-nerd-font
        brew install tmux
    else
        sudo apt update
        sudo apt install -y tmux zsh git
        note "install Alacritty and FiraCode Nerd Font yourself (on WSL, on Windows); see README step 2"
    fi
    link_component terminal
    if [[ ! -d "$HOME/.tmux/plugins/tpm" ]]; then
        git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
    fi
    if tmux info >/dev/null 2>&1; then
        tmux set-environment -g TMUX_PLUGIN_MANAGER_PATH "$HOME/.tmux/plugins/"
    fi
    "$HOME/.tmux/plugins/tpm/bin/install_plugins"
    if tmux info >/dev/null 2>&1; then tmux source-file "$HOME/.tmux.conf"; fi
}

install_deps() {
    step "General dependencies"
    mkdir -p "$HOME/.npm-global"
    if is_macos; then
        require_brew
        brew update
        brew upgrade
        brew install git python node npm ripgrep pkg-config openssl cmake llvm ninja shellcheck jq git-lfs \
            shfmt fd bash-completion@2 binutils starship htop gh
    else
        sudo apt update
        sudo apt upgrade -y
        sudo apt install -y curl git python3 python3-pip python3-venv ripgrep pkg-config libssl-dev cmake \
            libclang-dev ninja-build shellcheck jq shfmt git-lfs bash-completion htop
        install_node_linux
    fi
    if [[ ! -d "$HOME/.fzf" ]]; then
        git clone --depth 1 https://github.com/junegunn/fzf.git "$HOME/.fzf"
    fi
    local fzf_args=(--key-bindings --completion --no-update-rc --no-fish --no-nushell)
    if [[ -e "$HOME/.fzf.bash" || -L "$HOME/.fzf.bash" ]]; then fzf_args+=(--no-bash); fi
    if [[ -e "$HOME/.fzf.zsh" || -L "$HOME/.fzf.zsh" ]]; then fzf_args+=(--no-zsh); fi
    "$HOME/.fzf/install" "${fzf_args[@]}"
    npm install -g typescript prettier doctoc
}

install_links() {
    step "Symlinking dotfiles"
    link_component links
}

install_nvim() {
    step "Neovim"
    mkdir -p "$HOME/.cache/nvim" "$HOME/.npm-global"
    if is_macos; then
        require_brew
        brew install git node python ripgrep fd shellcheck shfmt stylua black tree-sitter tree-sitter-cli \
            lazygit neovim
        brew install --cask font-fira-code-nerd-font
    else
        sudo apt update
        sudo apt install -y build-essential git curl unzip python3 python3-venv ripgrep fd-find shellcheck \
            shfmt black
        install_node_linux
        npm install -g tree-sitter-cli @johnnymorganz/stylua-bin
        install_nvim_tarball
        note "install lazygit yourself for <leader>gg: https://github.com/jesseduffield/lazygit"
    fi
    npm install -g neovim prettier
    link_component nvim
    if [[ ! -d "$HOME/.venvs/pynvim" ]]; then python3 -m venv "$HOME/.venvs/pynvim"; fi
    "$HOME/.venvs/pynvim/bin/pip" install --quiet pynvim
    if [[ ! "$HOME/.zshrc" -ef "$DOTFILES/.zshrc" ]]; then
        local nvim_bin="$HOME/dev/nvim/nvim/bin"
        if is_macos; then nvim_bin="$(brew --prefix)/bin"; fi
        note "without the links component, add to your shell rc:"
        note "  export NPM_CONFIG_PREFIX=\"\$HOME/.npm-global\" PATH=\"$nvim_bin:\$HOME/.npm-global/bin:\$PATH\""
    fi
    note "start nvim and dismiss the first Press ENTER prompt so Mason installs the LSP servers"
}

install_theme() {
    step "Theme: $THEME"
    local alacritty_theme="$HOME/.config/alacritty/theme.toml"
    mkdir -p "$HOME/.config/alacritty"
    if [[ "$THEME" == dark ]]; then
        link_component theme
    else
        clear_path "$alacritty_theme"
    fi
    if ! is_mode_file "$HOME/.config/theme-mode"; then clear_path "$HOME/.config/theme-mode"; fi
    echo "$THEME" >"$HOME/.config/theme-mode"
    if is_wsl; then
        note "copy alacritty/solarized-$THEME.toml to %USERPROFILE%\\.config\\alacritty\\theme.toml on Windows"
    fi
    note "restart Alacritty and nvim to pick it up"
}

install_work() {
    step "Work tools: moon, AWS CLI, Granted"
    if is_macos; then
        require_brew
        brew install moon awscli
        if ! brew list --formula granted >/dev/null 2>&1; then brew install granted; fi
    else
        curl -fsSL https://moonrepo.dev/install/moon.sh | MOON_CLI_NO_MODIFY_PATH=1 bash
        note "add ~/.moon/bin to PATH in your shell rc"
        note "install the AWS CLI and Granted yourself"
    fi
    note "repos, the Shipyard registry and ClickHouse stay manual; see README Work-related"
}

main() {
    local selected="" mode=ask component
    THEME=""
    while (($#)); do
        case "$1" in
            --all)
                mode=given
                selected="$COMPONENTS"
                ;;
            --only)
                (($# >= 2)) || die "--only needs a list"
                mode=given
                selected="${2//,/ }"
                shift
                ;;
            --theme)
                (($# >= 2)) || die "--theme needs light or dark"
                [[ "$2" == light || "$2" == dark ]] || die "--theme must be light or dark, got '$2'"
                THEME="$2"
                shift
                ;;
            -h | --help)
                usage
                return 0
                ;;
            *) die "unknown argument '$1'; see --help" ;;
        esac
        shift
    done

    for component in $selected; do
        [[ " $COMPONENTS " == *" $component "* ]] || die "unknown component '$component'; see --help"
    done

    local script_dir
    script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    [[ "$script_dir" -ef "$DOTFILES" ]] ||
        die "clone this repo to $DOTFILES; alacritty.toml imports its palette from there"
    is_macos || has apt || die "supports macOS (Homebrew) and Debian-based Linux (apt) only"

    if [[ "$mode" == ask ]]; then
        { : </dev/tty; } 2>/dev/null || die "no terminal to prompt on; use --all or --only"
        for component in $COMPONENTS; do
            if [[ "$component" == theme && -n "$THEME" ]]; then
                selected="$selected theme"
            elif ask_yes_no "Install $component?" "$([[ "$component" == work ]] && echo n || echo y)"; then
                selected="$selected $component"
            fi
        done
        if [[ " $selected " == *" theme "* && -z "$THEME" ]]; then ask_theme; fi
    elif [[ -n "$THEME" && " $selected " != *" theme "* ]]; then
        selected="$selected theme"
    fi
    THEME="${THEME:-light}"

    confirm_replacements "$selected"
    load_brew
    for component in $COMPONENTS; do
        if [[ " $selected " == *" $component "* ]]; then "install_$component"; fi
    done
    step "Done"
}

main "$@"
