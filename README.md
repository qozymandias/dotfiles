```
 _(`-')               (`-')                   _                 (`-')  _  (`-').->
( (OO ).->      .->   ( OO).->      <-.      (_)        <-.     ( OO).-/  ( OO)_
 \    .'_  (`-')----. /    '._   (`-')-----. ,-(`-')  ,--. )   (,------. (_)--\_)
 '`'-..__) ( OO).-.  '|'--...__) (OO|(_\---' | ( OO)  |  (`-')  |  .---' /    _ /
 |  |  ' | ( _) | |  |`--.  .--'  / |  '--.  |  |  )  |  |OO ) (|  '--.  \_..`--.
 |  |  / :  \|  |)|  |   |  |     \_)  .--' (|  |_/  (|  '__ |  |  .--'  .-._)   \
 |  '-'  /   '  '-'  '   |  |      `|  |_)   |  |'->  |     |'  |  `---. \       /
 `------'     `-----'    `--'       `--'     `--'     `-----'   `------'  `-----'
```

# Dev env setup

## Install script

[`install.sh`](./install.sh) runs the setup below, asking which components to install. On macOS it needs the
Command Line Tools for `git` (`xcode-select --install`). The repo must live at `~/dev/dotfiles`; `alacritty.toml`
imports its palette from there.

```bash
git clone https://github.com/qozymandias/dotfiles.git ~/dev/dotfiles
~/dev/dotfiles/install.sh                                  # asks about each component
~/dev/dotfiles/install.sh --only nvim,theme --theme dark   # no component questions
~/dev/dotfiles/install.sh --only identity --git-name 'Your Name' --git-email you@example.com --aws-profile <profile>
~/dev/dotfiles/install.sh --all                            # every component, light theme
~/dev/dotfiles/install.sh --all --dry-run                  # print what it would replace and run, change nothing
~/dev/dotfiles/install.sh --all --upgrade                  # also upgrade every installed brew (or apt) package
~/dev/dotfiles/install.sh --restore                        # move the newest backups back
```

The flags only skip the component and upgrade questions; the replace confirmation below, `sudo`, Homebrew's installer
and `ssh-keygen` (passphrase) still prompt. `--yes` answers the replace (or restore) confirmation, which is required
without a terminal.

| Component  | What it does                                                    | Manual steps           |
| ---------- | --------------------------------------------------------------- | ---------------------- |
| `prereqs`  | Command Line Tools check, Homebrew, `~/.ssh/id` key             | Quick Setup 0, 1       |
| `terminal` | Alacritty v0.17.0, FiraCode Nerd Font, tmux, TPM plugins        | Quick Setup 2, 4 (TPM) |
| `deps`     | General packages, fzf, global npm packages                      | Quick Setup 3          |
| `links`    | Every symlink                                                   | Quick Setup 4          |
| `nvim`     | Neovim v0.13.0, its dependencies, plugins, LSP servers, parsers | Neovim setup 1-4       |
| `identity` | Git name and email, Copilot PR signature, `aws_login` profile   | Identity               |
| `theme`    | Light (default) or dark                                         | Theme                  |
| `work`     | moon, AWS CLI, Granted (asked with default no)                  | Work-related           |

Safe to rerun. Before installing anything it lists every existing path the chosen components will replace and asks
to continue (default no). Each listed path, file or symlink, is moved to `<name>.bak.<timestamp>` first; symlinks
already pointing into the repo and a `~/.config/theme-mode` holding `light` or `dark` are replaced without a
backup. `--restore` lists the newest backup of each managed path, then moves it back (the `~/.ssh/id.pub` backup
stays manual). Alacritty (macOS) and nvim are pinned: an installed version that differs is listed and moved aside
like any other path, then the pinned one is installed. Upgrading packages is opt-in: `--upgrade` (or answering yes
to the upgrade question) runs `brew update` and `brew upgrade` (or `apt update` and `apt upgrade`) before the
components, and leaves the pins alone. Without it, Homebrew runs with `HOMEBREW_NO_INSTALL_UPGRADE` so listed
packages already installed keep their version; installing a missing one can still upgrade its outdated
dependents. The `nvim` component also makes the nvim data, state and cache
folders writable, failing with the `chown` to run when root owns them.
On Linux it uses `apt`, and leaves Alacritty, the font, lazygit, the AWS CLI and Granted to you. Still manual
everywhere: Quick Setup step 6, the Windows side of WSL, and the work repos, registry and ClickHouse.

CI ([`.github/workflows/install.yml`](./.github/workflows/install.yml)) lints the script and runs every component
but `prereqs` on Ubuntu and macOS: dry run, install, a rerun that must replace nothing, then `--restore`.

The steps below are what the script does, for reference or a manual install.

## Quick Setup

- **0.** Command Line Tools (git, clang, SDK) and an SSH key for GitHub (and Shipyard, see Work-related):

  ```bash
  xcode-select --install
  # If clang/SDK are broken (e.g. Homebrew warns the CLT are outdated), reinstall:
  #   sudo rm -rf /Library/Developer/CommandLineTools && sudo xcode-select --install
  # Only if the full Xcode.app is installed:
  sudo xcodebuild -license

  ssh-keygen -t ed25519 -f ~/.ssh/id   # matches IdentityFile in "SSH config file" below; add id.pub to GitHub
  ```

- **1.** Install [Homebrew](https://brew.sh) (macOS; on Linux skip this, `apt` is used directly):

  ```bash
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/opt/homebrew/bin/brew shellenv)"
  ```

  Neither profile runs `brew shellenv`; the linked `.zshrc`/`.bashrc` (step 4) just put `/opt/homebrew/bin` on
  `PATH`. The `eval` covers the current shell.

- **2.** Install [Alacritty](https://alacritty.org/) with the font and multiplexer its config depends on.
  [`alacritty.toml`](./alacritty.toml) uses `FiraCode Nerd Font` and launches `exec tmux new-session -A -s dev`, so
  without tmux every new window closes immediately. The palette is Solarized light by default; for dark, see
  [Theme](#theme-light-or-dark).

  Homebrew disabled the `alacritty` cask on 2026-09-01 (the app is ad-hoc signed, not notarised, so it fails the
  Gatekeeper check). Install the pinned release DMG instead; `curl` does not mark the app as quarantined, so it opens.

  ```bash
  curl -fsSLo /tmp/Alacritty.dmg \
    https://github.com/alacritty/alacritty/releases/download/v0.17.0/Alacritty-v0.17.0.dmg
  hdiutil attach -nobrowse -readonly -mountpoint /tmp/alacritty-dmg /tmp/Alacritty.dmg
  cp -R /tmp/alacritty-dmg/Alacritty.app /Applications/
  hdiutil detach /tmp/alacritty-dmg

  brew install --cask font-fira-code-nerd-font
  brew install tmux

  mkdir -p $HOME/.config/alacritty
  ln -sfn ~/dev/dotfiles/alacritty.toml $HOME/.config/alacritty/alacritty.toml
  ```

  **WSL:** install the [Nerd Font](https://www.nerdfonts.com/font-downloads) on Windows (extract, select all `.ttf`
  or `.otf` files, right-click, install for all users) and copy `alacritty.toml` into the AppData directory that
  `alacritty -v` reports in PowerShell, e.g.:

  ```powershell
  C:\Users\you>alacritty -v

  C:\Users\you>Created log file at "C:\Users\you\AppData\Local\Temp\Alacritty-27204.log"
  [0.000008200s] [INFO ] [alacritty] Welcome to Alacritty
  [0.000705600s] [INFO ] [alacritty] Version 0.15.1 (0c405d5)
  [0.002281900s] [INFO ] [alacritty] Configuration files loaded from:
                                       "C:\\Users\\you\\AppData\\Roaming\\alacritty\\alacritty.toml"
  ```

  Then `sudo apt install tmux` inside WSL.

  The palette import points at `~/dev/dotfiles`, which Windows Alacritty cannot see, so it falls back to Alacritty's
  own colours. Copy `alacritty/solarized-light.toml` (or `solarized-dark.toml`) from the repo to
  `%USERPROFILE%\.config\alacritty\theme.toml` on Windows.

- **3.** Install deps:

  ```bash
  # Must be a directory: it is NPM_CONFIG_PREFIX, so every `npm install -g` fails if it is a file.
  mkdir -p $HOME/.npm-global

  if [[ "$(uname)" == "Darwin" ]]; then
    # git: Apple's /usr/bin/git is a shim that execs Xcode's git, doubling process start-up cost (slow
    # under endpoint security scanning, e.g. Defender). Homebrew's git runs directly.
    brew install git python node npm ripgrep pkg-config openssl cmake llvm ninja shellcheck jq git-lfs \
        shfmt fd bash-completion@2 binutils starship htop gh
  else
    sudo apt update
    sudo apt install python3 python3-pip python3-venv nodejs npm ripgrep pkg-config libssl-dev cmake \
        libclang-dev ninja-build shellcheck jq shfmt git-lfs bash-completion htop -y
  fi

  git clone --depth 1 https://github.com/junegunn/fzf.git ~/.fzf
  ~/.fzf/install

  npm install -g typescript prettier doctoc
  ```

  Neovim's own dependencies are in [Neovim setup](#neovim-setup).

- **4.** Symlink the config files into your home directory so edits in either place track the repo.
  Any existing real file at a target is moved aside to `<name>.bak.<timestamp>` first; existing
  symlinks are replaced.

  ```bash
  DOTFILES=~/dev/dotfiles

  link() {
    local src="$DOTFILES/$1" dst="$2"
    [[ "$dst" -ef "$src" ]] && return
    mkdir -p "$(dirname "$dst")"
    if [[ -e "$dst" && ! -L "$dst" ]]; then
      mv "$dst" "$dst.bak.$(date +%s)" || return 1
    fi
    ln -sfn "$src" "$dst"
  }

  for f in .bashrc .bash_profile .bash_aliases .bash_functions \
           .zshrc .zprofile .zsh_aliases .zsh_functions \
           .tmux.conf .gitconfig .gitconfig-cargo; do
    link "$f" "$HOME/$f"
  done

  link .config/nvim                       "$HOME/.config/nvim"
  link .config/starship.toml              "$HOME/.config/starship.toml"
  link alacritty.toml                     "$HOME/.config/alacritty/alacritty.toml"
  link .ssh/config                        "$HOME/.ssh/config"
  link .claude/settings.json              "$HOME/.claude/settings.json"
  link .copilot/copilot-instructions.md   "$HOME/.copilot/copilot-instructions.md"
  ```

  Check the result with `ls -la ~ ~/.config | grep -- '->'`. Drop any line for a tool you do not use.

  Light mode needs nothing further. For dark mode, run the [Theme](#theme-light-or-dark) commands now.

  > Note: zsh is the main shell; Alacritty and tmux both start `/bin/zsh`. The bash files are still linked as
  > a fallback. The prompt is [Starship](https://starship.rs) (`starship.toml`, installed in step 3); without it
  > `.zshrc` falls back to a plain zsh prompt. Starship colours are `purple`, not `magenta`: an unknown colour name
  > silently drops the whole style, bold included.

  `.tmux.conf` uses [TPM](https://github.com/tmux-plugins/tpm) for the status bar
  ([catppuccin](https://github.com/catppuccin/tmux) theme + cpu/battery widgets). TPM must be
  cloned before tmux starts; the rest install with `prefix + I` inside tmux (prefix is `Ctrl-\`),
  or from the shell:

  ```bash
  git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
  ~/.tmux/plugins/tpm/bin/install_plugins
  tmux source-file ~/.tmux.conf
  ```

  > TPM reads `~/.tmux.conf` directly, so the file has to be linked or copied there (not run via `tmux -f`).

  > If tmux shows the default green status bar, the plugins are not installed: only `tpm/` will
  > exist under `~/.tmux/plugins/`. Run the install step above.

  tmux `mouse` is off so Alacritty owns selection: drag to select, `Cmd+C` to copy (selecting also copies, via
  `save_to_clipboard`). Scroll tmux history with `prefix + [`. A selection can span panes.

- **5.** Set up Neovim: follow [Neovim setup](#neovim-setup). Its link step is already done by step 4.

- **6.** Set the Copilot CLI theme to follow the Alacritty palette. The default `github` theme uses its own fixed
  colours:

  ```
  /theme default
  ```

## Identity

Nothing personal is tracked. Three files outside the repo hold it, written by the `identity` component (or by hand):

- `~/.gitconfig.local`: git `user.name` and `user.email`, included by `.gitconfig`. Machine-specific settings such as
  `maintenance.repo` go here too, never through `git config --global`, which writes through the symlink into the
  repo.
- `~/.config/dotfiles.local.sh`: sourced by `.zshrc` and `.bashrc`, mode 600. Holds `AWS_LOGIN_PROFILE`, the
  default profile for `aws_login`, and is the place for secrets such as `GITLAB_TOKEN`. The installer rewrites only
  its own `export AWS_LOGIN_PROFILE=` line.
- `~/.copilot/instructions/dotfiles-identity.instructions.md`: the git name, which the Copilot instructions use to
  sign PR comments posted on your behalf. Rewritten on every identity run.

By hand:

```bash
git config --file ~/.gitconfig.local user.name 'Your Name'
git config --file ~/.gitconfig.local user.email you@example.com
git config --file ~/.gitconfig.local --add maintenance.repo ~/dev/some-repo
echo "export AWS_LOGIN_PROFILE='Account/Role'" >> ~/.config/dotfiles.local.sh
chmod 600 ~/.config/dotfiles.local.sh
mkdir -p ~/.copilot/instructions
printf '# Identity\n\nMy name, for attribution in comments posted on my behalf: %s\n' 'Your Name' \
    > ~/.copilot/instructions/dotfiles-identity.instructions.md
```

The interactive install asks for each value, defaulting to what these files already hold. With `--all` or `--only`,
missing values are read from the files, and the run fails before installing anything if there is no name or email.

## Theme (light or dark)

Everything is Solarized light by default, with nothing to set up. Dark mode is opt-in per machine, through two
files outside the repo:

- `~/.config/alacritty/theme.toml`: imported after the light palette in `alacritty.toml`, so linking the dark
  palette here overrides it.
- `~/.config/theme-mode`: holds `light` or `dark`; nvim reads it at startup (`lua/config/options.lua`). Missing
  means light; any other content shows an error and falls back to light.

Switch to dark:

```bash
mkdir -p ~/.config/alacritty
ln -sfn ~/dev/dotfiles/alacritty/solarized-dark.toml ~/.config/alacritty/theme.toml
echo dark > ~/.config/theme-mode
```

Back to light:

```bash
rm -f ~/.config/alacritty/theme.toml ~/.config/theme-mode
```

With `.zsh_functions` or `.bash_functions` linked, `theme dark` and `theme light` do the same through the install
script.

On WSL the Alacritty commands do not reach Windows Alacritty. Run the `theme-mode` line (or the `rm` of it) inside
WSL, and copy `solarized-dark.toml` (or back to `solarized-light.toml`, not deleting it) over
`%USERPROFILE%\.config\alacritty\theme.toml` on Windows.

Restart Alacritty and nvim to pick up the change. What follows the mode: the Alacritty palette, the NeoSolarized
colorscheme and lualine in nvim, and anything drawn with the terminal's ANSI colours (the Starship prompt, the
Copilot CLI `default` theme). The tmux status bar (catppuccin `mocha`, transparent background) is the same in both.

## Neovim setup

The nvim config uses [lazy.nvim](https://github.com/folke/lazy.nvim) and targets Neovim **0.12+**.

Layout:

```
~/.config/nvim/
  init.lua
  lua/config/      -- options, keymaps, autocmds, lazy bootstrap
  lua/plugins/     -- one file per plugin spec
  legacy/          -- previous init.vim + lua/* (kept for reference)
```

The previous `~/.vimrc` and `init.vim` remain in `legacy/` and at the repo root for backup. Plugins are installed automatically by lazy.nvim on first launch.

### Plugin highlights

- **Colorscheme:** [qozymandias/NeoSolarized.nvim](https://github.com/qozymandias/NeoSolarized.nvim) (personal fork with custom palette; light or dark, see [Theme](#theme-light-or-dark))
- **Completion:** `saghen/blink.cmp` (cmdline auto-show enabled)
- **LSP:** `nvim-lspconfig` + `mason.nvim` + `mason-lspconfig.nvim` (Rust handled exclusively by `mrcjkb/rustaceanvim`)
- **Treesitter:** `nvim-treesitter` `main` branch (required for nvim 0.12) - parsers compiled via `tree-sitter` CLI
- **File explorer:** `folke/snacks.nvim` `explorer` (sidebar, `<leader>e` to focus, `<leader>fe` to toggle, `<leader>fE` to reveal current)
- **Floating explorer:** `stevearc/oil.nvim` (`<leader>oe`)
- **Picker:** `telescope.nvim` (rounded borders, gd/gi/gr LSP keymaps)
- **Git:** `gitsigns.nvim` + `vim-fugitive`
- **DAP:** `nvim-dap` + `nvim-dap-ui` + `rustaceanvim`
- **UI:** `lualine.nvim`, `bufferline.nvim`, `dropbar.nvim`, `fidget.nvim`, `treesitter-context`

### Steps

These steps stand alone; nothing from Quick Setup is needed. Packages Quick Setup already installed are no-ops.

- **1.** Install the dependencies. On macOS this needs the Command Line Tools (`xcode-select --install`, for
  `git`, `make` and a C compiler) and [Homebrew](https://brew.sh).

  ```bash
  # NVIM_PYTHON_LOG_FILE in .zshrc writes here.
  mkdir -p $HOME/.cache/nvim/

  if [[ "$(uname)" == "Darwin" ]]; then
    brew install git node python ripgrep fd shellcheck shfmt stylua black tree-sitter tree-sitter-cli lazygit
    brew install --cask font-fira-code-nerd-font
  else
    sudo apt update
    sudo apt install build-essential git curl unzip python3 python3-venv ripgrep fd-find shellcheck shfmt \
        black -y
    # Distro nodejs is too old for Mason's servers (Ubuntu 22.04 ships 12); NodeSource's nodejs includes npm.
    curl -fsSL https://deb.nodesource.com/setup_22.x -o /tmp/nodesource_setup.sh
    sudo -E bash /tmp/nodesource_setup.sh
    sudo apt install nodejs -y
  fi

  # Global npm packages go here. The linked .zshrc sets both variables for new shells; without it, add this
  # export line to your shell rc.
  mkdir -p $HOME/.npm-global
  export NPM_CONFIG_PREFIX="$HOME/.npm-global" PATH="$HOME/.npm-global/bin:$PATH"
  npm install -g neovim prettier
  if [[ "$(uname)" != "Darwin" ]]; then
    # tree-sitter CLI (required by nvim-treesitter main branch); stylua's official npm build
    npm install -g tree-sitter-cli @johnnymorganz/stylua-bin
  fi

  python3 -m venv ~/.venvs/pynvim
  # Activation is only needed here, to install into the venv. Nvim finds the venv through
  # g:python3_host_prog in lua/config/options.lua; .zshrc activates it lazily on first python/pip call.
  source ~/.venvs/pynvim/bin/activate
  pip install pynvim
  ```

  What they are for: `make` and the C compiler build `telescope-fzf-native` and the treesitter parsers, `node`/`npm`
  and `unzip` let Mason install servers, `ripgrep`/`fd` back the pickers, and `prettier`, `black`, `shfmt`,
  `stylua` and `shellcheck` are the formatters and linter.

  > Homebrew note: the `tree-sitter` formula only ships the C library; the CLI used by
  > nvim-treesitter `main` is the separate `tree-sitter-cli` formula.

  > [lazygit](https://github.com/jesseduffield/lazygit) is required by the Snacks `<leader>gg` keymap (config in
  > `.config/nvim/lazygit.yml`). On Linux, install it per its README.

  > The terminal must use a [Nerd Font](https://www.nerdfonts.com/font-downloads) for icons. On Linux or WSL,
  > install one yourself (Alacritty's config expects `FiraCode Nerd Font`).

  > Rust: `rust-analyzer` comes from rustup, not Mason (see [Rust specify](#rust-specify)).

- **2.** Install [nvim](https://github.com/neovim/neovim/releases). The install script pins v0.13.0 from the
  release tarball; any version from 0.12.2 (required for treesitter `main`) works.

  **Release tarball** (pinned, what the script does):

  ```bash
  os=linux; [[ "$(uname)" == "Darwin" ]] && os=macos
  arch=x86_64; [[ "$(uname -m)" == arm64 || "$(uname -m)" == aarch64 ]] && arch=arm64
  NVIM_TAR="nvim-$os-$arch"

  mkdir -p $HOME/dev/nvim
  cd $HOME/dev/nvim
  curl -fsSL https://github.com/neovim/neovim/releases/download/v0.13.0/$NVIM_TAR.tar.gz | tar xz
  mv $NVIM_TAR nvim
  ```

  **Homebrew** (unpinned):

  ```bash
  brew install neovim
  ```

  The linked `.zshrc` and `.bashrc` put `$HOME/dev/nvim/nvim/bin` ahead of `/opt/homebrew/bin` on `PATH` for new
  shells, so with both installed the tarball `nvim` runs (check with `which nvim`). Without them, add this to your
  shell rc after a tarball install, and run it in the current shell:

  ```bash
  export PATH="$HOME/dev/nvim/nvim/bin:$PATH"
  ```

- **3.** Link the config (skip if Quick Setup step 4 ran). An existing real `~/.config/nvim` is moved aside first:

  ```bash
  mkdir -p $HOME/.config
  if [[ -e $HOME/.config/nvim && ! -L $HOME/.config/nvim ]]; then
    mv $HOME/.config/nvim $HOME/.config/nvim.bak.$(date +%s)
  fi
  ln -sfn ~/dev/dotfiles/.config/nvim $HOME/.config/nvim
  ```

  nvim is light by default. For dark, write `dark` to `~/.config/theme-mode` (see [Theme](#theme-light-or-dark)).

- **4.** Install the plugins (at the `lazy-lock.json` commits), the LSP servers and the treesitter parsers listed in
  `lua/config/ensure_installed.lua`. It exits non-zero and prints the cause if anything fails:

  ```bash
  nvim --headless --cmd "luafile $HOME/.config/nvim/scripts/bootstrap.lua"
  ```

  Without it, the first interactive `nvim` launch installs them too; Mason starts once the parser messages' "Press
  ENTER" prompt is dismissed. Other headless launches never install servers.

- **5.** Verify everything is healthy:

  ```
  :Lazy
  :Mason
  :checkhealth
  ```

  Or headless, listing only problems:

  ```bash
  nvim --headless "+checkhealth" "+w! /tmp/nvim-health.txt" "+qa!"
  grep -nE "ERROR|WARNING" /tmp/nvim-health.txt
  ```

  Headless runs never fire `UIEnter`, so the Snacks `dashboard`, `vim.ui.input` and `vim.ui.select` errors are
  expected there. Lazy-loaded plugins such as Mason are also skipped; check them with
  `nvim --headless "+Lazy! load mason.nvim" "+checkhealth mason" "+w! /tmp/mason-health.txt" "+qa!"`.

  Safe to ignore on macOS: lazy.nvim `luarocks` (no plugin needs rocks), Snacks `image` tools (disabled),
  `which-key` (not used), Mason's missing Go/Java/PHP/Julia toolchains, and the neominimap `vim.validate`
  deprecation (upstream).

## Work-related

Tools for the work (managed) Mac and repos.

### moon

Task runner used by the work monorepos. Repos pin a version in `.prototools`; Homebrew installs the latest,
so use [proto](https://moonrepo.dev/proto) if an exact match matters.

```bash
if [[ "$(uname)" == "Darwin" ]]; then
  brew install moon
else
  curl -fsSL https://moonrepo.dev/install/moon.sh | bash
fi
```

### AWS CLI and Granted (`assume`)

```bash
brew install awscli
brew list --formula granted >/dev/null 2>&1 || brew install granted
```

`granted` is in homebrew/core. A copy already installed from the old `common-fate/granted` tap conflicts with it (in
either direction), so keep whichever is installed.

Run `assume` once and accept the shell alias it offers (`alias assume=". assume"`), then `exec zsh`. Set up
profiles with `aws configure sso` (Granted reads `~/.aws/config`), then `assume <profile>` and check with
`aws sts get-caller-identity`. See the [Granted docs](https://docs.commonfate.io/granted/getting-started).
When the SSO session expires: `aws sso login --profile <profile>`.

### Repos and private crates

```bash
gh auth login
mkdir -p ~/dev/idp && cd ~/dev/idp
git clone git@github.com:idvhq/idverse-platform.git platform
git clone git@github.com:idvhq/agent-skills.git
```

The platform repo pulls crates from the `ocr-labs` registry on Shipyard over SSH. Add the SSH public key to
Shipyard (check with `ssh -T git@ssh.shipyard.rs`), then add to `~/.cargo/config.toml` (not in dotfiles):

```toml
[registries.ocr-labs]
index = "ssh://git@ssh.shipyard.rs/ocr-labs/crate-index.git"

[net]
git-fetch-with-cli = true   # use the system ssh-agent for the registry index

[registry]
global-credential-providers = ["cargo:token"]   # read the token from credentials.toml
```

The registry token lives in `~/.cargo/credentials.toml` (`cargo login --registry ocr-labs`); never commit it.

### ClickHouse CLI

Install via `clickhousectl` ([docs](https://clickhouse.com/docs/get-started/setup/self-managed/clickhousectl)),
not `brew install --cask clickhouse`: on the managed Mac the cask binary (not Apple-notarised) hung at launch
indefinitely.

```bash
curl https://clickhouse.com/cli | sh
clickhousectl local use latest   # symlinks `clickhouse` into ~/.local/bin
clickhouse client --host <host>.clickhouse.cloud --login
# or authenticate clickhousectl's cloud commands:
clickhousectl cloud auth login
```

### Apps

```bash
brew install --cask firefox slack amethyst
```

### Paperboy

[Paperboy](https://github.com/jhobern/paperboy) is an HTTP client, used instead of Postman. The tenant API
collection and variable files are in [idvhq/idvhq-hurl](https://github.com/idvhq/idvhq-hurl/tree/main).

```bash
cargo install paperboy --locked --features gui
```

Pass secrets in via environment variables, not the var files:

```bash
OAUTH_CLIENT_ID=<YOUR-ID> OAUTH_CLIENT_SECRET=<YOUR-SECRET> paperboy
```

### Managed Mac performance

Microsoft Defender (MDM-managed, tamper-protected) scans every process start, adding ~50-100ms each - this is
what makes git, the shell prompt and builds feel slow. Settings can't be changed locally, even as admin; ask IT
for real-time scan exclusions on `/opt/homebrew/`, `~/dev/`, `~/.cargo/` and `~/.rustup/`.

Mitigations already in place: Homebrew `git` (Apple's `/usr/bin/git` launches twice per call) and
`command_timeout = 2000` in `starship.toml` so slow `git status` doesn't drop the prompt's git info.

## Extras

### Locales fix

```bash
sudo locale-gen en_US.UTF-8
sudo dpkg-reconfigure locales
```

### SSH config file

Update `$HOME/.ssh/config` with identity file config:

```bash
Host *
    AddKeysToAgent yes
    Compression yes
    IdentityFile ~/.ssh/id
```

### Rust specify

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source $HOME/.cargo/env
cargo --version

rustup component add rust-analyzer clippy

# Test runner (`cargo nextest run`)
cargo install cargo-nextest --locked

# UI runner
cargo install trunk --locked

# Set to project specific
rustup override set $(cat rust-toolchain)
```

### Cuda/Nvidia specific

Follow installation instructions [here](https://developer.nvidia.com/cuda-downloads?target_os=Linux&target_arch=x86_64&Distribution=WSL-Ubuntu&target_version=2.0&target_type=deb_local)

### Lsp config docs

Instructions [here](https://github.com/neovim/nvim-lspconfig/blob/master/doc/configs.md)

### Dioxus specific

```bash
cargo install dioxus-cli
```

```bash
sudo apt update
sudo apt install \
    libwebkit2gtk-4.1-dev build-essential libxdo-dev libayatana-appindicator3-dev  librsvg2-dev libglib2.0-dev \
    libgtk-3-dev libgdk-pixbuf2.0-dev libcairo2-dev libpango1.0-dev libatk1.0-dev libgirepository1.0-dev pkg-config \
    libjavascriptcoregtk-4.1-dev libsoup-3.0-dev pkg-config
```

### Leptos specific

The Neovim config already enables proc-macro / `view!` support via rustaceanvim
plus `tree-sitter-rstml` (JSX-style highlighting), `nvim-ts-autotag` (auto
close `</div>`), and `crates.nvim` (inline Cargo.toml versions).

For formatting `view!` macros via `rust-analyzer`:

```bash
cargo install leptosfmt
```

Drop a per-project `rust-analyzer.toml` next to `Cargo.toml`:

```toml
[rustfmt]
overrideCommand = ["leptosfmt", "--stdin", "--rustfmt"]
```

And a `rustfmt.toml` setting the edition:

```toml
edition = "2021"
```

Useful rustaceanvim commands inside a `view!` block: `:RustLsp expandMacro`,
`:RustLsp view hir`, `:RustLsp debuggables`.

### Install Node Version Manager and Upgrade Node

```bash
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
source ~/.bashrc

nvm install 22
nvm use 22

node -v
```

### Bash backup with cron


Run 
```
(crontab -l 2>/dev/null; echo "0 2 * * * $HOME/dev/dotfiles/.backup_bash_history.sh") | crontab -
```

### Scan bash history backups for secrets

Interactively scan the weekly backup logs for likely sensitive data (AWS / GitHub / Slack / Google
keys, JWTs, PEM private key headers, URLs with embedded credentials, bearer tokens, and
`key=value` style assignments such as `password=`, `secret=`, `token=`, `api_key=`). For each match
the script prints the file, line number, matched substring and full line context, then asks whether
to replace the match with `[REDACTED]`.

```
./.scan_bash_history.sh                       # scan default backup dir
./.scan_bash_history.sh /path/to/other/dir    # scan a different dir
```

Answer `y` to redact, `n` (or Enter) to skip, `q` to quit.
