#!/usr/bin/env bash
set -euo pipefail

readonly DOTFILES="$HOME/dev/dotfiles"
readonly COMPONENTS="prereqs terminal deps links nvim identity theme work"
readonly GIT_LOCAL="$HOME/.gitconfig.local"
readonly SHELL_LOCAL="$HOME/.config/dotfiles.local.sh"
readonly COPILOT_IDENTITY="$HOME/.copilot/instructions/dotfiles-identity.instructions.md"
readonly NVIM_VERSION="v0.13.0"
readonly NVIM_DIR="$HOME/dev/nvim/nvim"
readonly ALACRITTY_VERSION="v0.17.0"
readonly ALACRITTY_APP="/Applications/Alacritty.app"

export NPM_CONFIG_PREFIX="$HOME/.npm-global"
export PATH="$HOME/.npm-global/bin:$PATH"
export HOMEBREW_NO_INSTALL_UPGRADE=1

usage() {
    cat <<EOF
Usage: ./install.sh [--all | --only <list>] [--theme light|dark] [--git-name <name>] [--git-email <email>]
                   [--aws-profile <profile>] [--upgrade] [--yes] [--dry-run]
       ./install.sh --restore [--yes] [--dry-run]

Without --all or --only, asks about each component in turn, and whether to upgrade.

Components: ${COMPONENTS// /, }

  --all            install every component
  --only <list>    comma-separated components to install, skipping the rest
  --theme <mode>   light (default) or dark; selects the theme component
  --git-name <name>, --git-email <email>
                   git user.name and user.email, written to ~/.gitconfig.local; the name also signs Copilot PR
                   comments (~/.copilot/instructions/dotfiles-identity.instructions.md); select the identity component
  --aws-profile <profile>
                   default profile for aws_login, written to ~/.config/dotfiles.local.sh; selects identity
  --upgrade        upgrade every installed Homebrew (or apt) package before installing
  --restore        move the newest <path>.bak.<timestamp> of each managed path back
  --yes            replace or restore the listed paths without asking
  --dry-run        print the paths it would replace and the commands it would run, change nothing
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

run() {
    if ((DRY_RUN)); then
        printf '    would run:'
        printf ' %q' "$@"
        printf '\n'
    else
        "$@"
    fi
}

require_brew() { has brew || ((DRY_RUN)) || die "Homebrew is missing; run the prereqs component first"; }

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

ask_value() {
    local prompt="$1" default="$2" answer
    read -r -p "$prompt [$default] " answer </dev/tty || die "no answer read; aborting"
    echo "${answer:-$default}"
}

local_git_value() { git config --file "$GIT_LOCAL" --get "$1" 2>/dev/null || true; }

local_aws_profile() {
    [[ -f "$SHELL_LOCAL" ]] || return 0
    sed -n -e "s/^export AWS_LOGIN_PROFILE='\([^']*\)'\$/\1/p" \
        -e "s/^export AWS_LOGIN_PROFILE=\([A-Za-z0-9_./@+=:,-]*\)\$/\1/p" "$SHELL_LOCAL" | tail -n 1
}

move_aside() {
    local backup
    backup="$1.bak.$(date +%s)"
    [[ ! -e "$backup" && ! -L "$backup" ]] || die "$backup already exists; rerun in a second"
    note "moving existing $1 to $backup"
    run mv "$1" "$backup"
}

is_repo_link() { [[ -L "$1" && "$(readlink "$1")" == "$DOTFILES"/* ]]; }

is_mode_file() { [[ ! -L "$1" && -f "$1" && "$(cat "$1")" =~ ^(light|dark)$ ]]; }

is_installer_owned() {
    is_repo_link "$1" || { [[ "$1" == "$HOME/.config/theme-mode" ]] && is_mode_file "$1"; }
}

is_non_dir() { [[ (-e "$1" || -L "$1") && ! -d "$1" ]]; }

clear_path() {
    if is_installer_owned "$1"; then
        run rm "$1"
    elif [[ -e "$1" || -L "$1" ]]; then
        move_aside "$1"
    fi
}

make_dir() {
    if is_non_dir "$1"; then move_aside "$1"; fi
    run mkdir -p "$1"
}

link() {
    local src="$DOTFILES/$1" dst="$2"
    if [[ "$dst" -ef "$src" ]]; then return 0; fi
    run mkdir -p "$(dirname "$dst")"
    clear_path "$dst"
    run ln -s "$src" "$dst"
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
    if [[ -n "$src" && "$dst" -ef "$src" ]] || is_installer_owned "$dst"; then return 0; fi
    if [[ -L "$dst" ]]; then
        echo "  $dst (symlink to $(readlink "$dst"))"
    elif [[ -e "$dst" ]]; then
        echo "  $dst"
    fi
}

installed_nvim_version() { "$NVIM_DIR/bin/nvim" --version 2>/dev/null | sed -n 1p || true; }

describe_nvim_replacement() {
    local version
    if [[ ! -e "$NVIM_DIR" && ! -L "$NVIM_DIR" ]]; then return 0; fi
    version="$(installed_nvim_version)"
    if [[ "$version" != "NVIM $NVIM_VERSION" ]]; then
        echo "  $NVIM_DIR (${version:-not a working nvim}; $NVIM_VERSION is pinned)"
    fi
}

installed_alacritty_version() {
    /usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$ALACRITTY_APP/Contents/Info.plist" \
        2>/dev/null || true
}

describe_alacritty_replacement() {
    local version
    if [[ ! -e "$ALACRITTY_APP" && ! -L "$ALACRITTY_APP" ]]; then return 0; fi
    version="$(installed_alacritty_version)"
    if [[ "$version" != "${ALACRITTY_VERSION#v}" ]]; then
        echo "  $ALACRITTY_APP (${version:-unknown version}; $ALACRITTY_VERSION is pinned)"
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
    if [[ " $1 " == *" terminal "* ]] && is_macos; then describe_alacritty_replacement; fi
    if [[ " $1 " == *" nvim "* ]]; then describe_nvim_replacement; fi
    if [[ " $1 " == *" deps "* || " $1 " == *" nvim "* ]] && is_non_dir "$NPM_CONFIG_PREFIX"; then
        echo "  $NPM_CONFIG_PREFIX (not a directory)"
    fi
    if [[ " $1 " == *" theme "* ]]; then
        if [[ "$THEME" == light ]]; then describe_replacement "$HOME/.config/alacritty/theme.toml"; fi
        describe_replacement "$HOME/.config/theme-mode"
    fi
}

confirm() {
    if ((DRY_RUN || ASSUME_YES)); then return 0; fi
    { : </dev/tty; } 2>/dev/null || die "no terminal to confirm on; rerun from a terminal or pass --yes"
    ask_yes_no "Continue?" n || die "aborted; nothing changed"
}

confirm_replacements() {
    local replacements
    replacements="$(replacements_for "$1" | sort -u)"
    if [[ -z "$replacements" ]]; then return 0; fi
    printf '\nThese existing paths will be moved to <path>.bak.<timestamp> and replaced:\n%s\n\n' "$replacements"
    confirm
}

managed_paths() {
    local component src dst
    for component in $COMPONENTS; do
        while read -r src dst; do
            echo "$HOME/$dst"
        done < <(links_for "$component")
    done
    echo "$HOME/.config/alacritty/theme.toml"
    echo "$HOME/.config/theme-mode"
    echo "$NVIM_DIR"
    echo "$NPM_CONFIG_PREFIX"
    if is_macos; then echo "$ALACRITTY_APP"; fi
}

latest_backup() {
    local candidate stamp best="" best_stamp=0
    for candidate in "$1".bak.*; do
        stamp="${candidate#"$1".bak.}"
        if [[ "$stamp" =~ ^[0-9]+$ ]] && ((stamp > best_stamp)); then
            best="$candidate"
            best_stamp="$stamp"
        fi
    done
    echo "$best"
}

restore_backups() {
    local path backup plan=""
    while read -r path; do
        if [[ -n "$(latest_backup "$path")" ]]; then plan="$plan$path"$'\n'; fi
    done < <(managed_paths | sort -u)
    [[ -n "$plan" ]] || die "no backups to restore"
    printf '\nThese backups will be moved back:\n'
    while read -r path; do
        backup="$(latest_backup "$path")"
        if [[ -e "$path" || -L "$path" ]] && ! is_installer_owned "$path"; then
            echo "  $backup -> $path (the current one is moved aside first)"
        else
            echo "  $backup -> $path"
        fi
    done < <(printf '%s' "$plan")
    printf '\n'
    confirm
    while read -r path; do
        backup="$(latest_backup "$path")"
        clear_path "$path"
        run mkdir -p "$(dirname "$path")"
        note "restoring $backup"
        run mv "$backup" "$path"
    done < <(printf '%s' "$plan")
}

install_node_linux() {
    if has node && (($(node -p 'process.versions.node.split(".")[0]') >= 22)); then return 0; fi
    run curl -fsSL https://deb.nodesource.com/setup_22.x -o /tmp/nodesource_setup.sh
    run sudo -E bash /tmp/nodesource_setup.sh
    run sudo apt install -y nodejs
}

download_nvim() {
    local tarball="$1" tmp
    tmp="$(mktemp -d)"
    curl -fsSL "https://github.com/neovim/neovim/releases/download/$NVIM_VERSION/$tarball.tar.gz" | tar xz -C "$tmp"
    mkdir -p "$(dirname "$NVIM_DIR")"
    mv "$tmp/$tarball" "$NVIM_DIR"
    rm -rf "$tmp"
}

install_nvim_tarball() {
    local os=linux arch
    if is_macos; then os=macos; fi
    case "$(uname -m)" in
        x86_64) arch=x86_64 ;;
        aarch64 | arm64) arch=arm64 ;;
        *) die "no nvim release tarball for $(uname -m)" ;;
    esac
    if [[ "$(installed_nvim_version)" == "NVIM $NVIM_VERSION" ]]; then
        note "keeping NVIM $NVIM_VERSION in $NVIM_DIR"
        return 0
    fi
    clear_path "$NVIM_DIR"
    run download_nvim "nvim-$os-$arch"
}

repair_nvim_dirs() {
    local dir
    for dir in "${XDG_DATA_HOME:-$HOME/.local/share}/nvim" "${XDG_STATE_HOME:-$HOME/.local/state}/nvim" \
        "${XDG_CACHE_HOME:-$HOME/.cache}/nvim"; do
        run mkdir -p "$dir" 2>/dev/null || die "cannot create $dir; check who owns the folders above it"
        run chmod -R u+rwX "$dir" 2>/dev/null ||
            die "$dir holds files you do not own; run: sudo chown -R \"\$USER\" \"$dir\", then rerun"
    done
}

install_alacritty_app() {
    local tmp
    tmp="$(mktemp -d)"
    curl -fsSL -o "$tmp/Alacritty.dmg" \
        "https://github.com/alacritty/alacritty/releases/download/$ALACRITTY_VERSION/Alacritty-$ALACRITTY_VERSION.dmg"
    hdiutil attach -quiet -nobrowse -readonly -mountpoint "$tmp/mnt" "$tmp/Alacritty.dmg"
    cp -R "$tmp/mnt/Alacritty.app" "$ALACRITTY_APP" || {
        rm -rf "$ALACRITTY_APP"
        hdiutil detach -quiet "$tmp/mnt"
        return 1
    }
    hdiutil detach -quiet "$tmp/mnt"
    rm -rf "$tmp"
}

install_homebrew() { /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; }

install_moon_linux() { curl -fsSL https://moonrepo.dev/install/moon.sh | MOON_CLI_NO_MODIFY_PATH=1 bash; }

write_theme_mode() { echo "$THEME" >"$HOME/.config/theme-mode"; }

write_copilot_identity() {
    mkdir -p "$(dirname "$COPILOT_IDENTITY")"
    printf '# Identity\n\nMy name, for attribution in comments posted on my behalf: %s\n' "$GIT_NAME" \
        >"$COPILOT_IDENTITY"
}

write_local_var() {
    local tmp
    mkdir -p "$(dirname "$SHELL_LOCAL")"
    tmp="$(mktemp "$SHELL_LOCAL.XXXXXX")"
    if [[ -f "$SHELL_LOCAL" ]]; then grep -v "^export $1=" "$SHELL_LOCAL" >"$tmp" || (($? == 1)); fi
    printf "export %s='%s'\n" "$1" "$2" >>"$tmp"
    chmod 600 "$tmp"
    mv "$tmp" "$SHELL_LOCAL"
}

install_prereqs() {
    step "Prerequisites: Command Line Tools, Homebrew, SSH key"
    if is_macos; then
        if ! xcode-select -p >/dev/null 2>&1; then
            run xcode-select --install || true
            ((DRY_RUN)) || die "finish the Command Line Tools install, then rerun ./install.sh"
        fi
        if ! has brew; then
            run install_homebrew
            load_brew
        fi
    fi
    if [[ ! -f "$HOME/.ssh/id" ]]; then
        run mkdir -p "$HOME/.ssh"
        clear_path "$HOME/.ssh/id.pub"
        run ssh-keygen -t ed25519 -f "$HOME/.ssh/id"
        note "add ~/.ssh/id.pub to GitHub (and Shipyard for work)"
    fi
}

install_terminal() {
    step "Terminal: Alacritty, FiraCode Nerd Font, tmux, TPM plugins"
    if is_macos; then
        require_brew
        if [[ "$(installed_alacritty_version)" == "${ALACRITTY_VERSION#v}" ]]; then
            note "keeping Alacritty $ALACRITTY_VERSION in $ALACRITTY_APP"
        else
            clear_path "$ALACRITTY_APP"
            run install_alacritty_app
        fi
        run brew install --cask font-fira-code-nerd-font
        run brew install tmux
    else
        run sudo apt update
        run sudo apt install -y tmux zsh git
        note "install Alacritty and FiraCode Nerd Font yourself (on WSL, on Windows); see README step 2"
    fi
    link_component terminal
    if [[ ! -d "$HOME/.tmux/plugins/tpm" ]]; then
        run git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
    fi
    if ((DRY_RUN)) || tmux info >/dev/null 2>&1; then
        run tmux set-environment -g TMUX_PLUGIN_MANAGER_PATH "$HOME/.tmux/plugins/"
    fi
    run "$HOME/.tmux/plugins/tpm/bin/install_plugins"
    if ((DRY_RUN)) || tmux info >/dev/null 2>&1; then run tmux source-file "$HOME/.tmux.conf"; fi
}

install_deps() {
    step "General dependencies"
    make_dir "$NPM_CONFIG_PREFIX"
    if is_macos; then
        require_brew
        run brew install git python node npm ripgrep pkg-config openssl cmake llvm ninja shellcheck jq git-lfs \
            shfmt fd bash-completion@2 binutils starship htop gh
    else
        run sudo apt update
        run sudo apt install -y curl git python3 python3-pip python3-venv ripgrep pkg-config libssl-dev cmake \
            libclang-dev ninja-build shellcheck jq shfmt git-lfs bash-completion htop
        install_node_linux
    fi
    if [[ ! -d "$HOME/.fzf" ]]; then
        run git clone --depth 1 https://github.com/junegunn/fzf.git "$HOME/.fzf"
    fi
    local fzf_args=(--key-bindings --completion --no-update-rc --no-fish --no-nushell)
    if [[ -e "$HOME/.fzf.bash" || -L "$HOME/.fzf.bash" ]]; then fzf_args+=(--no-bash); fi
    if [[ -e "$HOME/.fzf.zsh" || -L "$HOME/.fzf.zsh" ]]; then fzf_args+=(--no-zsh); fi
    run "$HOME/.fzf/install" "${fzf_args[@]}"
    run npm install -g typescript prettier doctoc
}

install_links() {
    step "Symlinking dotfiles"
    link_component links
}

install_nvim() {
    step "Neovim $NVIM_VERSION"
    run mkdir -p "$HOME/.cache/nvim"
    make_dir "$NPM_CONFIG_PREFIX"
    if is_macos; then
        require_brew
        run brew install git node python ripgrep fd shellcheck shfmt stylua black tree-sitter tree-sitter-cli \
            lazygit
        run brew install --cask font-fira-code-nerd-font
    else
        run sudo apt update
        run sudo apt install -y build-essential git curl unzip python3 python3-venv ripgrep fd-find shellcheck \
            shfmt black
        install_node_linux
        run npm install -g tree-sitter-cli @johnnymorganz/stylua-bin
        note "install lazygit yourself for <leader>gg: https://github.com/jesseduffield/lazygit"
    fi
    install_nvim_tarball
    run npm install -g neovim prettier
    link_component nvim
    if [[ ! -d "$HOME/.venvs/pynvim" ]]; then run python3 -m venv "$HOME/.venvs/pynvim"; fi
    run "$HOME/.venvs/pynvim/bin/pip" install --quiet pynvim
    repair_nvim_dirs
    note "installing plugins, LSP servers and treesitter parsers"
    run "$NVIM_DIR/bin/nvim" --headless --cmd "luafile $DOTFILES/.config/nvim/scripts/bootstrap.lua"
    if [[ ! "$HOME/.zshrc" -ef "$DOTFILES/.zshrc" ]]; then
        note "without the links component, add to your shell rc:"
        note "  export NPM_CONFIG_PREFIX=\"\$HOME/.npm-global\" PATH=\"$NVIM_DIR/bin:\$HOME/.npm-global/bin:\$PATH\""
    fi
}

install_identity() {
    step "Identity: $GIT_NAME <$GIT_EMAIL>"
    run git config --file "$GIT_LOCAL" user.name "$GIT_NAME"
    run git config --file "$GIT_LOCAL" user.email "$GIT_EMAIL"
    if [[ -n "$LOGIN_PROFILE" ]]; then run write_local_var AWS_LOGIN_PROFILE "$LOGIN_PROFILE"; fi
    if [[ -f "$SHELL_LOCAL" ]]; then run chmod 600 "$SHELL_LOCAL"; fi
    run write_copilot_identity
    if [[ ! "$HOME/.gitconfig" -ef "$DOTFILES/.gitconfig" ]]; then
        note "without the links component, add to ~/.gitconfig:"
        note "  [include] path = ~/.gitconfig.local"
    fi
    note "put secrets such as GITLAB_TOKEN in $SHELL_LOCAL; the shell rc files source it"
}

resolve_identity() {
    if [[ "$1" == ask ]]; then
        if [[ -z "$GIT_NAME" ]]; then GIT_NAME="$(ask_value "git user.name" "$(local_git_value user.name)")"; fi
        if [[ -z "$GIT_EMAIL" ]]; then GIT_EMAIL="$(ask_value "git user.email" "$(local_git_value user.email)")"; fi
        if [[ -z "$LOGIN_PROFILE" ]]; then
            LOGIN_PROFILE="$(ask_value "AWS profile for aws_login (blank to skip)" "$(local_aws_profile)")"
        fi
    fi
    GIT_NAME="${GIT_NAME:-$(local_git_value user.name)}"
    GIT_EMAIL="${GIT_EMAIL:-$(local_git_value user.email)}"
    [[ -n "$GIT_NAME" && -n "$GIT_EMAIL" ]] || die "identity needs a git name and email; pass --git-name and --git-email"
    [[ "$LOGIN_PROFILE" != *"'"* ]] || die "the AWS profile cannot contain a single quote"
}

install_theme() {
    step "Theme: $THEME"
    run mkdir -p "$HOME/.config/alacritty"
    if [[ "$THEME" == dark ]]; then
        link_component theme
    else
        clear_path "$HOME/.config/alacritty/theme.toml"
    fi
    clear_path "$HOME/.config/theme-mode"
    run write_theme_mode
    if is_wsl; then
        note "copy alacritty/solarized-$THEME.toml to %USERPROFILE%\\.config\\alacritty\\theme.toml on Windows"
    fi
    note "restart Alacritty and nvim to pick it up"
}

install_work() {
    step "Work tools: moon, AWS CLI, Granted"
    if is_macos; then
        require_brew
        run brew install moon awscli
        if ! brew list --formula granted >/dev/null 2>&1; then run brew install granted; fi
    else
        run install_moon_linux
        note "add ~/.moon/bin to PATH in your shell rc"
        note "install the AWS CLI and Granted yourself"
    fi
    note "repos, the Shipyard registry and ClickHouse stay manual; see README Work-related"
}

upgrade_packages() {
    step "Upgrading installed packages"
    if is_macos; then
        if ! has brew; then
            note "no Homebrew yet; nothing to upgrade"
            return 0
        fi
        run brew update
        run brew upgrade
    else
        run sudo apt update
        run sudo apt upgrade -y
    fi
}

main() {
    local selected="" mode=ask component restore=0 upgrade=0 identity_flag=0
    THEME=""
    GIT_NAME=""
    GIT_EMAIL=""
    LOGIN_PROFILE=""
    DRY_RUN=0
    ASSUME_YES=0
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
            --git-name | --git-email | --aws-profile)
                (($# >= 2)) && [[ -n "$2" ]] || die "$1 needs a value"
                case "$1" in
                    --git-name) GIT_NAME="$2" ;;
                    --git-email) GIT_EMAIL="$2" ;;
                    --aws-profile) LOGIN_PROFILE="$2" ;;
                esac
                identity_flag=1
                shift
                ;;
            --upgrade) upgrade=1 ;;
            --restore) restore=1 ;;
            --yes) ASSUME_YES=1 ;;
            --dry-run) DRY_RUN=1 ;;
            -h | --help)
                usage
                return 0
                ;;
            *) die "unknown argument '$1'; see --help" ;;
        esac
        shift
    done
    if ((restore)) && [[ "$mode" == given || -n "$THEME" ]] || ((restore && (upgrade || identity_flag))); then
        die "--restore only combines with --yes and --dry-run"
    fi

    for component in $selected; do
        [[ " $COMPONENTS " == *" $component "* ]] || die "unknown component '$component'; see --help"
    done

    local script_dir
    script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    [[ "$script_dir" -ef "$DOTFILES" ]] ||
        die "clone this repo to $DOTFILES; alacritty.toml imports its palette from there"
    is_macos || has apt || die "supports macOS (Homebrew) and Debian-based Linux (apt) only"

    if ((restore)); then
        restore_backups
        if ((DRY_RUN)); then step "Dry run done; nothing changed"; else step "Done"; fi
        return 0
    fi

    if [[ "$mode" == ask ]]; then
        { : </dev/tty; } 2>/dev/null || die "no terminal to prompt on; use --all or --only"
        for component in $COMPONENTS; do
            if [[ "$component" == theme && -n "$THEME" ]] || { [[ "$component" == identity ]] && ((identity_flag)); }; then
                selected="$selected $component"
            elif ask_yes_no "Install $component?" "$([[ "$component" == work ]] && echo n || echo y)"; then
                selected="$selected $component"
            fi
        done
        if [[ " $selected " == *" theme "* && -z "$THEME" ]]; then ask_theme; fi
        if ((upgrade == 0)) && ask_yes_no "Upgrade every installed package (brew or apt upgrade)?" n; then
            upgrade=1
        fi
    else
        if [[ -n "$THEME" && " $selected " != *" theme "* ]]; then selected="$selected theme"; fi
        if ((identity_flag)) && [[ " $selected " != *" identity "* ]]; then selected="$selected identity"; fi
    fi
    THEME="${THEME:-light}"
    if [[ " $selected " == *" identity "* ]]; then resolve_identity "$mode"; fi

    confirm_replacements "$selected"
    load_brew
    if ((upgrade)); then upgrade_packages; fi
    for component in $COMPONENTS; do
        if [[ " $selected " == *" $component "* ]]; then "install_$component"; fi
    done
    if ((DRY_RUN)); then step "Dry run done; nothing changed"; else step "Done"; fi
}

main "$@"
