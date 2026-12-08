# Home-Manager Setup Guide

Terminal environment is managed by Nix home-manager. The flake lives in `~/dotfiles/home-manager/`
and is symlinked to `~/.config/home-manager` so there's a single repo to clone.
Every app config also lives under `~/dotfiles/home-manager/config/<app>/` and is linked into place by Home Manager.

## Architecture

Three files split responsibilities:

- **`flake.nix`** — inputs (nixpkgs, home-manager, superfile) and flake outputs
- **`home.nix`** — global packages, session env/PATH, config symlinks, git/fzf/zoxide/direnv programs
- **`shell.nix`** — fish and bash configuration: aliases, options, history, init hooks
- **`config/`** — raw app configs (nvim, kitty, niri, rofi, fresh, fish functions, shell helpers, noctalia-greeter)

The flake targets `x86_64-linux` with `stateVersion = "24.11"` and enables `targets.genericLinux` for Fedora compatibility.

## What's Managed

### Packages (global, always in PATH)
Dev toolchains: nodejs, openjdk25, rustup, bun
CLI tools: ripgrep, fd, jq, gum, eza, bat, glow, stylua, shellcheck, shfmt
Terminal apps: btop, fastfetch, lazygit, fresh-editor, neovim, github-cli, zellij, rofi, superfile

Rust toolchains (rustc/cargo/rustfmt/clippy) come from `rustup` rather than nixpkgs, so `~/.cargo/bin` is on PATH and toolchain switching works as usual. Run `rustup default stable` once on a fresh machine.

Install/add/remove by editing `home.packages` in `home.nix` then running `home-manager switch`. The app launcher is Noctalia's built-in panel (a host/moss package, not nix): Mod+D runs noctalia msg panel-toggle launcher. Rofi remains for the emoji, wallpaper, and screenshot utility menus.

### Fish
`programs.fish` is the interactive shell (kitty launches it); the login shell stays bash. Autosuggestions, highlighting and completions are built in. Aliases are shared with bash from `commonAliases` in `shell.nix`, with `status` replaced by `gst` (reserved word in fish). Functions live in `config/fish/functions.fish`; private API keys in `config/shell/secrets.sh` (linked to `~/.config/shell/secrets.sh`, translated with babelfish) — never stored in the nix store.

### Bash
`programs.bash` generates `~/.bashrc`, `~/.bash_profile` and `~/.profile`. Bash is a fallback shell; environment comes from `hm-session-vars.sh` like zsh.

### Config Symlinks (editable in dotfiles)
These point back into `~/dotfiles/home-manager/config` via `mkOutOfStoreSymlink` — edit there, no rebuild needed:

- `~/.config/nvim` → `config/nvim` (LazyVim)
- `~/.config/kitty`, `niri`, `rofi` → `config/kitty`, `config/niri`, `config/rofi` (utility menus)
- `~/.config/fresh/config.json`, `init.ts` → `config/fresh/`
- `~/.config/shell/functions.sh` → `config/shell/functions.sh` (bash)
- `~/.config/fish/conf.d/functions.fish` → `config/fish/functions.fish`
- `~/.config/shell/secrets.sh` → `config/shell/secrets.sh`

Pi config is managed externally by `~/pi-config`.

### File manager and theming
Luciole (flake input) is the default file manager, the `org.freedesktop.FileManager1` provider and the file chooser portal backend. Nautilus stays installed (hard dependency of `xdg-desktop-portal-gnome`/niri) but is hidden by a `NoDisplay` user desktop file. The keyring unlocks itself at first use: `~/.local/bin/gnome-keyring-unlocked` starts gnome-keyring with `--unlock` using the password in `~/.config/gnome-keyring/pass` (`0600`), because this system's PAM stack never unlocks it (see AGENTS.md). GTK uses adw-gtk3-dark, breeze-dark icons, and Noto Sans via the `gtk` module. Qt/KDE keys are set in `kdeglobals` via `qt.kde.settings`. Noctalia owns the colors (`gtk.css`, KDE `ColorScheme`) and dark/light mode. See AGENTS.md for the rules.

## Direnv Integration

`direnv` is enabled with fish and bash hook integration. Global tools (node, bun, npm) remain available everywhere via the nix profile.

Inside a project directory, add `.envrc` to layer local tools:

```
direnv allow
PATH_add ./node_modules/.bin
```

When you leave the directory, direnv unloads automatically. For per-project toolchains, use a nix dev shell (`nix develop` with a `flake.nix`) or `direnv` `use flake` instead of a separate version manager.

## Git Configuration

Managed via `programs.git` — writes to `~/.config/git/config` with your user info and GitHub/Gist credential helpers via `gh`.

## New Machine Setup

One command on a fresh machine:

```bash
bash <(curl -sL https://raw.githubusercontent.com/duskoide/dotfiles/main/bootstrap.sh)
```

This installs Nix, enables flakes, installs home-manager, clones this repo,
symlinks `~/.config/home-manager` → `~/dotfiles/home-manager`, and runs `home-manager switch`.

After it finishes:
1. Open a new shell (or `src`)
2. Fill in secrets: `nvim ~/dotfiles/home-manager/config/shell/secrets.sh`

## Rollback

```
home-manager switch --flake ~/.config/home-manager --rollback
```

Previous generations are retained automatically.

## What's Left Outside

- **Desktop/GUI binaries**: niri, sddm, pipewire, etc. stay on the host distro (dnf/flatpak); their user configs are managed here.
- **`config/noctalia-greeter/greeter.toml`**: system-level greetd config; install it to `/var/lib/noctalia-greeter/greeter.toml` as root (Home Manager cannot write there).
- **`~/.pi`**: managed by `~/pi-config`.

## File Locations

| File | Purpose |
|------|---------|
| `flake.nix` | Flake definition, inputs, module imports |
| `home.nix` | Packages, env vars, symlinks, program modules |
| `shell.nix` | Fish/Bash aliases, options, init content |
| `config/shell/functions.sh` | Bash shell functions (gpush, multi-distro `ss`, etc.); fish ports in `config/fish/functions.fish` |
| `config/shell/secrets.sh` | API keys (gitignored) |
| `config/<app>/` | Raw configs for nvim, kitty, niri, rofi, fresh, noctalia-greeter |

## Local Noctalia plugins (v5)

Both **Project Tasks** and **Sleep Guard** are tracked under
`home-manager/config/noctalia-plugins/`. Home Manager links
`~/.config/noctalia-plugins` to this live source collection. Noctalia itself and
its live settings remain host-managed. To reproduce the setup on a new machine,
run this once with Noctalia running (also works before a Home Manager switch):

```bash
python3 ~/dotfiles/home-manager/config/noctalia-plugins/install.py --check
python3 ~/dotfiles/home-manager/config/noctalia-plugins/install.py
```

The installer registers the path source, enables both plugins, and adds their
bar widgets while preserving existing settings and making a backup.
Enabling Sleep Guard adds the button; actual sleep blocking remains OFF until
clicked and does not persist across reboot. Display blanking is unaffected.

Task data/backups remain in Noctalia’s state directory, outside Git. Sleep Guard
uses a transient user systemd unit; it does not edit system-wide lid policy.
See the [collection README](home-manager/config/noctalia-plugins/README.md) for
usage, tests, safety limitations, and recovery commands.
