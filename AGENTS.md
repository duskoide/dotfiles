# Dotfiles Repository

Personal Linux dotfiles managed entirely by Nix Home Manager. Everything lives under `home-manager/`:

```text
home-manager/
  flake.nix, home.nix, shell.nix   # Nix modules
  config/<app>/<config files>      # raw app configs, linked into place by home.nix
```

`home-manager/` is the source of truth for packages, environment variables, shell configuration, theming, default apps, and the checked-in application configurations linked into `~/.config`. See `HOME_MANAGER.md` for the longer setup and rollback guide.

## Repository Layout

- `home-manager/flake.nix`, `home.nix`, `shell.nix` — Nix flake and modules; see [Flake Architecture](#flake-architecture).
- `home-manager/config/blesh/` — ble.sh user settings (`init.sh`), linked to `~/.config/blesh/init.sh`; gives bash syntax highlighting, autosuggestions and the right prompt.
- `home-manager/config/fresh/` — Fresh editor `config.json` and `init.ts`.
- `home-manager/config/kitty/` — Kitty terminal configuration, including color and theme files.
- `home-manager/config/niri/` — Niri compositor `config.kdl`, modular `noctalia/*.kdl` includes, scripts, and wallpapers.
- `home-manager/config/noctalia-plugins/` — local Noctalia v5 plugins: Project Tasks and Sleep Guard, plus `install.py` to register/enable both and add their bar widgets. Run the installer once per machine with Noctalia running; Home Manager only links the source collection. Task data and active inhibitors stay outside Git.
- `home-manager/config/noctalia-greeter/` — Noctalia greeter config (`greeter.toml`). System-level greetd config installed as root to `/var/lib/noctalia-greeter/greeter.toml`; not linked by Home Manager.
- `home-manager/config/nvim/` — Neovim configuration based on LazyVim (has its own `.gitignore`).
- `home-manager/config/rofi/` — Rofi utility menus and themes used by clipboard, emoji, wallpaper, and screenshot scripts.
- `home-manager/config/starship/` — `starship.toml`, the bash prompt config, linked to `~/.config/starship.toml`.
- `home-manager/config/shell/` — `functions.sh`, shell functions (`sudonix`, `gpush`, `ss`, `winboot`, `pi`) sourced by bash. Fish has its own ports in `config/fish/functions.fish`; keep the two in step. Keep it portable: no zsh-only or bash-only builtins. Aliases are *not* here — they live in a `commonAliases` let-binding in `shell.nix` so both shells read one list.
- `home-manager/config/fish/` — `functions.fish`, fish ports of the shell helpers, linked to `~/.config/fish/conf.d/functions.fish`.

Root-level files are `AGENTS.md`, `HOME_MANAGER.md`, `bootstrap.sh`, `nix-only.sh`, and `.gitignore`.

Pi configuration is not stored in this repository. It is managed externally (for example, from `~/pi-config`) and should not be added to the repository layout unless that management arrangement changes.

## Flake Architecture

The flake is defined in `home-manager/flake.nix` and has four inputs:

- `nixpkgs` from `nixos-unstable`.
- `home-manager` from `nix-community/home-manager`, following the flake's `nixpkgs`.
- `luciole` from `noctalia-dev/luciole` (file manager), deliberately *not* following `nixpkgs` so the Noctalia Cachix cache keeps hitting. Its `homeModules.default` is imported by `mkHome`, which enables `programs.luciole`.
- `superfile` from `yorukot/superfile`, also following the flake's `nixpkgs`.

It provides two configurations, both built by the same `mkHome` helper:

- `homeConfigurations.pn` — standalone Home Manager for generic Linux systems. It imports `home.nix` and `shell.nix` with `targets.genericLinux.enable = true`.
- `homeConfigurations.pn-nolinks` — the same, without linking `home-manager/config/*` into `~` (used by `nix-only.sh`).

## Home Manager and Config Links

Packages, session variables, programs, and links are declared in `home-manager/home.nix`. The `link` helper wraps `config.lib.file.mkOutOfStoreSymlink` with the `home-manager/config` prefix, so links point to the live checkout rather than an immutable Nix-store copy. Editing these files in the repository does not require a rebuild.

Home Manager links these repository paths (relative to `home-manager/config/`):

- `~/.config/fresh/config.json` → `fresh/config.json`
- `~/.config/fresh/init.ts` → `fresh/init.ts`
- `~/.config/blesh/init.sh` → `blesh/init.sh`
- `~/.config/starship.toml` → `starship/starship.toml`
- `~/.config/kitty` → `kitty`
- `~/.config/noctalia-plugins` → `noctalia-plugins`
- `~/.config/niri` → `niri`
- `~/.config/nvim` → `nvim`
- `~/.config/rofi` → `rofi` (utility menus)
- `~/.config/shell/functions.sh` → `shell/functions.sh` (bash)
- `~/.config/fish/conf.d/functions.fish` → `fish/functions.fish`
- `~/.config/shell/secrets.sh` → `shell/secrets.sh` (ignored by Git)

When adding a new app config, put it in `home-manager/config/<app>/` and add a `link "<app>"` entry in `home.nix`.

`secrets.sh` is intentionally private and ignored by Git; create it locally on a new machine (plain `export NAME=value` lines, read by fish through babelfish and by bash directly).

## Package Management

Add or remove packages in `home-manager/home.nix`, then run `home-manager switch`. The declared package groups are:

- **Development toolchains:** Node.js, OpenJDK 25, Rustup, Bun, and UV.
- **CLI utilities:** ripgrep, fd, jq, gum, eza, bat, glow, stylua, shellcheck, and shfmt.
- **Terminal applications:** btop, fastfetch, lazygit, `fresh-editor`, Neovim, GitHub CLI, Zellij, Rofi, and Superfile.
- **GUI and fonts:** Obsidian, Iosevka, Iosevka Nerd Font (CJK fonts come from the host).

Rust toolchains are installed and selected through `rustup`; `~/.cargo/bin` is added to the session PATH. NPM globals use the writable `~/.npm-global` prefix, which is also added to PATH.

Home Manager also configures Git, fzf, zoxide, direnv, and Home Manager itself. Direnv, fzf and zoxide are integrated with fish and bash.

## XDG MIME Defaults

`home-manager/home.nix` enables `xdg.mimeApps` and sets Firefox (host RPM, `org.mozilla.firefox.desktop`) as the default handler for HTTP/HTTPS, browser, HTML, XML, and related web MIME types. Papers (host package, `org.gnome.Papers.desktop`) is the default PDF handler and Luciole (`dev.noctalia.luciole.desktop`) the default file manager and archive handler (`inode/directory`, zip/tar/7z/rar/gz/xz/zstd). Claude CLI, Qoder, and Archi handlers are preserved. Desktop IDs must match an installed `.desktop` file; a missing ID makes each launcher fall back differently (gio picks Firefox, cache-based lookups pick Chromium).

## Keyring / Secret Service

AerynOS's PAM stack never hands the login password to gnome-keyring: there is no `pam_gnome_keyring` line under `/usr/share/defaults/pam.d/` and no `/etc/pam.d` at all, so the D-Bus-activated daemon starts without a session token and the login keyring stays locked. libsecret clients then prompt for the keyring password on every login. Nothing on this box uses the Secret Service right now: niri hard-depends on the gnome-keyring package, but no client asks it for secrets, so the unlocked keyring is defensive.

Home Manager does not touch PAM. Instead `home.nix` ships `~/.local/bin/gnome-keyring-unlocked` plus a user-level `org.freedesktop.secrets` D-Bus service file pointing at it; the wrapper starts the daemon with `--unlock` and feeds the keyring password from `~/.config/gnome-keyring/pass` (`0600`, never in the repo or the nix store, generated once). Two rules matter: keep the `exec` out of a pipeline in that wrapper (a piped `exec` only replaces the subshell, so the script falls through and starts a second, locked daemon), and keep the user-level service file so the daemon is never started by the host's copy. The pre-change keyring is backed up in `~/.local/share/keyrings.bak-empty-pw/`.

## File Manager and Theming

- **File manager**: Luciole (flake input, see above) provides the file manager, the `org.freedesktop.FileManager1` service and the FileChooser portal backend through user D-Bus service files, with `xdg-desktop-portal/portals.conf` set to `luciole;gtk`. Nautilus stays installed: `xdg-desktop-portal-gnome` declares a hard `binary(nautilus)` dependency and `niri` requires that portal, so `moss remove nautilus` cascades to 88 packages (portal-gnome, niri, gtk-4, libadwaita, gvfs, gnome-keyring, udisks). It is shadowed by a `NoDisplay` user desktop file, so it is neither launched nor registered for `inode/directory`. Luciole still uses the host gvfs daemons over D-Bus.
- **GTK** (`gtk` module): adw-gtk3-dark, breeze-dark icons, Noto Sans 10, written to `settings.ini` and dconf. `gtk.css` and light/dark mode are owned by Noctalia's templates; do not set `gtk.gtk3.extraCss` or `gtk.gtk4.theme`.
- **Qt/KDE** (`qt.kde.settings`): `kwriteconfig6` sets icon theme, widget style, and fonts in `~/.config/kdeglobals` key by key; Noctalia sets `ColorScheme`. Nix Qt apps must be wrapped with their own `QT_PLUGIN_PATH` + `QT_QPA_PLATFORMTHEME=kde`. Never put Nix Qt plugins in the global `QT_PLUGIN_PATH`: system Qt apps would load them and crash.

## Shell

### Fish

Fish is the interactive shell: kitty runs `~/.nix-profile/bin/fish`. The account login shell stays bash (`/etc/passwd` lists `/usr/bin/bash`) because session startup reads POSIX profiles, so there is no `chsh` step in the bootstrap scripts. `programs.fish` in `home-manager/shell.nix` provides:

- Aliases from `commonAliases` (the same list bash uses). `status` is a reserved word in fish, so it is dropped there and replaced by `gst`.
- Autosuggestions, syntax highlighting and completions built into fish; no plugins.
- Prompt from `programs.starship` using the shared `starship.toml`.
- Session variables and PATH from `hm-session-vars.sh`, translated automatically by Home Manager (babelfish).
- Private API keys from `config/shell/secrets.sh`, translated with babelfish at startup.
- ssh-agent autostart and the optional Kiro shell integration.
- Functions from `config/fish/functions.fish` (`sudonix`, `gpush`, `ss`, `winboot`, `pi`).
- **Token Harbor** is never loaded into the shell. `pi` runs a bash subprocess that sources `~/.tokenharbor/env.sh`, so `ANTHROPIC_*` / `OPENAI_*` exist only for pi and never touch Claude Code's own auth.

### Bash

Bash is the login shell and scripting fallback (`/etc/passwd` lists `/usr/bin/bash`); interactive terminals use fish. `programs.bash` in `shell.nix` generates `~/.bashrc`, `~/.bash_profile`, and `~/.profile`; its environment comes from `hm-session-vars.sh`, like Zsh.

- **Prompt** — `programs.starship` plus `~/.config/starship.toml`, linked from `home-manager/config/starship/starship.toml`. The info line carries `$username$hostname$directory$git_branch$git_status`, then `$fill` pushes the language runtimes (`nodejs`, `bun`, `python`, `rust`, `java`) to the right edge of that same line; `$character` sits on the second (input) line. `$fill` is used instead of `right_format` for the runtimes because ble.sh can only draw starship's right prompt on the cursor line. `right_format` therefore holds only transient info (`$status$cmd_duration$jobs$direnv$nix_shell`). Symbols follow the `plain-text-symbols` preset (no nerd-font glyphs); colours are starship's stock ANSI styles (cyan directory, purple branch, red git status, green/yellow language versions), so the theme tracks the terminal's 16 colours instead of hardcoded hex.
- **Line editing** — `pkgs.blesh` sources `share/blesh/ble.sh --attach=none` at the top of `.bashrc` and `ble-attach` at the end; user settings live in `home-manager/config/blesh/init.sh` (linked to `~/.config/blesh/init.sh`). ble.sh supplies syntax highlighting, autosuggestions and Emacs keybindings (the zsh-syntax-highlighting / zsh-autosuggestions equivalents) and is the only thing that makes bash render starship's right prompt. It must be sourced before starship's init, which detects `BLE_VERSION` to wire up `bleopt prompt_rps1`.
- fzf, zoxide, direnv and bash-completion integrations come from their `programs.*` modules, with `enableBashIntegration` set (fish integration is on by default).
- **Fish parity** — Emacs keymap (no vi mode), case-insensitive completion, history shared across sessions, `autocd`/`cdspell`/`nocaseglob` shell options, and the same startup snippet (`commonInit` in `shell.nix`: ssh-agent) plus `~/.zsh/secrets.zsh`. There is no fzf-tab equivalent; ble.sh's completion menu is the closest.
- **Aliases and functions** — the same set as fish: `programs.bash.shellAliases` is `commonAliases` from the `shell.nix` `let` block (one definition shared with `programs.fish`; only `src` differs), and `~/.config/shell/functions.sh` is sourced from `.bashrc`. `pi()` lives there too: it sources `~/.tokenharbor/env.sh` in a subshell, so the Token Harbor gateway variables (`ANTHROPIC_*`, `OPENAI_*`) exist only for pi and never in the interactive shell or Claude Code.

## Setup and Bootstrap

On a fresh Linux machine with `curl` and `git` available, run:

```bash
bash <(curl -sL https://raw.githubusercontent.com/duskoide/dotfiles/main/bootstrap.sh)
```

`bootstrap.sh`:

1. Loads an existing Nix profile when present.
2. Installs single-user Nix if needed.
3. Enables the `nix-command` and `flakes` features.
4. Installs Home Manager if needed.
5. Clones or fast-forwards `~/dotfiles`.
6. Links `~/.config/home-manager` to `~/dotfiles/home-manager`.
7. Runs `home-manager switch --flake ~/.config/home-manager#pn`.

After bootstrap, open a new shell, fill in the ignored `home-manager/config/shell/secrets.sh`, select a Rust toolchain with `rustup default stable`, and authenticate GitHub if Git credential helpers are needed.

For a standalone Home Manager update:

```bash
home-manager switch --flake ~/.config/home-manager#pn
```

Previous Home Manager generations can be rolled back with:

```bash
home-manager switch --flake ~/.config/home-manager --rollback
```
