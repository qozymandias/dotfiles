# ~/.zprofile
# Note: zsh sources .zshrc itself for interactive shells (after this file), so only non-interactive login shells
# (e.g. `zsh -lc`) need it here; sourcing it unconditionally ran it twice.
if [[ ! -o interactive && -f "$HOME/.zshrc" ]]; then
    source "$HOME/.zshrc"
fi

[ -f "$HOME/.cargo/env" ] && source "$HOME/.cargo/env"

alias assume=". assume"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
