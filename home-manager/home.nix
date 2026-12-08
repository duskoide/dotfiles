{ config, lib, pkgs, superfile, linkDotfiles ? true, ... }:

let
  # All app configs live under ~/dotfiles/home-manager/config/<app>.
  cfg = "${config.home.homeDirectory}/dotfiles/home-manager/config";
  # Symlink that points at the live dotfiles checkout instead of the nix
  # store, so files stay editable without a rebuild.
  link = path: config.lib.file.mkOutOfStoreSymlink "${cfg}/${path}";

  # GUI OpenGL/EGL apps need Nixpkgs Mesa/EGL vendor ICD configuration.
  kittyPkg = pkgs.symlinkJoin {
    name = "kitty";
    paths = [ pkgs.kitty ];
    buildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/kitty \
        --set __EGL_VENDOR_LIBRARY_FILENAMES "${pkgs.mesa}/share/glvnd/egl_vendor.d/50_mesa.json" \
        --set LIBGL_DRIVERS_PATH "${pkgs.mesa}/lib/dri"
    '';
  };
in {
  home.username = "pn";
  home.homeDirectory = "/home/pn";
  home.stateVersion = "24.11";

  # Allow unfree packages (e.g. Obsidian). Set a predicate instead if you'd
  # rather whitelist specific packages: allowUnfreePredicate = pkg: ...
  nixpkgs.config.allowUnfree = true;

  # Generic Linux integration: locales, etc.
  targets.genericLinux.enable = true;

  home.packages = with pkgs; [
    kittyPkg

    # dev toolchains
    nodejs_24
    go
    openjdk25
    rustup
    bun
    uv

    # cli utilities
    ripgrep
    fd
    jq
    gum
    eza
    bat
    glow
    stylua
    shellcheck
    shfmt

    # terminal apps
    btop
    fastfetch
    lazygit
    fresh-editor
    neovim
    github-cli

    superfile.packages.${pkgs.system}.default

    # GUI apps
    obsidian

    # Luciole optional helpers: media/PDF thumbnails, custom thumbnailers,
    # encrypted 7z, terminal actions (bat is already above).
    ffmpeg
    poppler-utils
    bubblewrap
    p7zip
    xdg-terminal-exec

    # Fonts
    iosevka-bin
    nerd-fonts.iosevka
  ];

  home.sessionVariables = {
    LIBVIRT_DEFAULT_URI = "qemu:///system";
    EDITOR = "nvim";
    VISUAL = "nvim";
    SUDO_EDITOR = "nvim";
    TERMINAL = "kitty";
    # nix-installed shells need to find xterm-kitty terminfo (kitty.terminfo pkg)
    TERMINFO_DIRS = "${config.home.homeDirectory}/.nix-profile/share/terminfo:/usr/share/terminfo";
    # Firefox is the host RPM (org.mozilla.firefox), not the Flatpak.
    BROWSER = "firefox";
    PLANNOTATOR_BROWSER = "xdg-open";
    NPM_CONFIG_PREFIX = "${config.home.homeDirectory}/.npm-global";
    PAGER = "bat";
    MANPAGER = "sh -c 'col -bx | bat -l man -p'";
    FZF_DEFAULT_OPTS = "--info=inline-right --ansi --layout=reverse --border=rounded "
      + "--color=border:#27a1b9 --color=fg:#c0caf5 --color=gutter:#16161e "
      + "--color=header:#ff9e64 --color=hl+:#2ac3de --color=hl:#2ac3de "
      + "--color=info:#545c7e --color=marker:#ff007c --color=pointer:#ff007c "
      + "--color=prompt:#2ac3de --color=query:#c0caf5:regular "
      + "--color=scrollbar:#27a1b9 --color=separator:#ff9e64 --color=spinner:#ff007c";
    SEARXNG_URL = "http://100.64.0.0:8888";
    GOPATH = "$HOME/go";
  };

  # nix store is immutable; give npm a writable global prefix + PATH
  home.sessionPath = [
    "${config.home.homeDirectory}/.npm-global/bin"
    "${config.home.homeDirectory}/.tokenharbor/bin"
    "${config.home.homeDirectory}/.local/bin"
    "${config.home.homeDirectory}/.cargo/bin"
    "${config.home.homeDirectory}/go/bin"
  ];

  # Repo configs (home-manager/config/*), linked into place by home-manager.
  # Edit in ~/dotfiles/home-manager/config, no rebuild needed.
  # Skipped for the `pn-nolinks` flake output (linkDotfiles = false).
  home.file = lib.mkMerge [
    (lib.mkIf linkDotfiles {
      # Shell functions for bash (sudonix, gpush, ss, winboot, pi) and the fish
      # ports of the same helpers. Aliases live in shell.nix (one list).
      ".config/shell/functions.sh".source = link "shell/functions.sh";
      ".config/fish/conf.d/functions.fish".source = link "fish/functions.fish";
      # Private API keys (gitignored); read by fish via babelfish and by bash.
      ".config/shell/secrets.sh".source = link "shell/secrets.sh";
      # Bash shell setup: prompt + line editor.
      ".config/starship.toml".source = link "starship/starship.toml";
      ".config/blesh/init.sh".source = link "blesh/init.sh";
    })
    # Starts gnome-keyring with its login keyring already unlocked. See the
    # keyring section further down for why this is needed.
    {
      ".local/bin/gnome-keyring-unlocked" = {
        executable = true;
        text = ''
          #!/bin/sh
          # Note: no pipeline here. 'printf ... | exec daemon' would only exec the
          # pipeline subshell and the script would fall through to the locked
          # daemon below, leaving two daemons fighting over the bus name.
          pw_file="${config.home.homeDirectory}/.config/gnome-keyring/pass"
          if [ -r "$pw_file" ]; then
            exec /usr/bin/gnome-keyring-daemon --unlock --components=secrets --foreground < "$pw_file"
          fi
          exec /usr/bin/gnome-keyring-daemon --start --foreground --components=secrets
        '';
      };
    }
  ];

  # pi (coding agent) config is managed by ~/pi-config (install.sh links it).

  xdg.configFile = lib.mkMerge [ (lib.mkIf linkDotfiles {
    nvim.source = link "nvim";
    kitty.source = link "kitty";
    "fresh/config.json".source = link "fresh/config.json";
    "fresh/init.ts".source = link "fresh/init.ts";
    # Manage the complete Niri configuration directory from the repository.
    niri.source = link "niri";
    rofi.source = link "rofi";
    "noctalia-plugins".source = link "noctalia-plugins";
  }) {
    # Portal file pickers use Luciole, falling back to the GTK dialog.
    "xdg-desktop-portal/portals.conf".text = ''
      [preferred]
      default=gnome
      org.freedesktop.impl.portal.FileChooser=luciole;gtk
    '';
  } ];

  # Default web browser = Firefox (host RPM, org.mozilla.firefox.desktop). The desktop
  # ID must exist, or every launcher silently falls back on its own (gio -> Firefox,
  # mimeinfo.cache users -> Chromium). Covers every scheme/MIME type apps
  # use to launch a browser, so links stop opening in Chromium.
  xdg.mimeApps = let browser = "org.mozilla.firefox.desktop"; in {
    enable = true;
    defaultApplications = {
      "x-scheme-handler/http" = browser;
      "x-scheme-handler/https" = browser;
      "x-scheme-handler/chrome" = browser;
      "x-scheme-handler/about" = browser;
      "x-scheme-handler/unknown" = browser;
      "text/html" = browser;
      "text/xml" = browser;
      "application/xhtml+xml" = browser;
      "application/xml" = browser;
      "application/vnd.mozilla.xul+xml" = browser;
      "application/x-extension-htm" = browser;
      "application/x-extension-html" = browser;
      "application/x-extension-shtml" = browser;
      "application/x-extension-xht" = browser;
      "application/x-extension-xhtml" = browser;
      "application/pdf" = "org.gnome.Papers.desktop";
      "inode/directory" = "dev.noctalia.luciole.desktop";
      "application/zip" = "dev.noctalia.luciole.desktop";
      "application/x-tar" = "dev.noctalia.luciole.desktop";
      "application/x-7z-compressed" = "dev.noctalia.luciole.desktop";
      "application/vnd.rar" = "dev.noctalia.luciole.desktop";
      "application/gzip" = "dev.noctalia.luciole.desktop";
      "application/x-xz" = "dev.noctalia.luciole.desktop";
      "application/zstd" = "dev.noctalia.luciole.desktop";
      # preserve existing handler
      "x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";
      "x-scheme-handler/qoder" = "qoder.desktop";
      "x-scheme-handler/qoder-app" = "qoder.desktop";
      "application/x-archimate" = "archi.desktop";
    };
  };

  programs.git = {
    enable = true;
    settings = {
      user.name = "Rafi Putra Nugraha";
      user.email = "rafipeen@gmail.com";
      credential."https://github.com".helper = [ "" "!gh auth git-credential" ];
      credential."https://gist.github.com".helper = [ "" "!gh auth git-credential" ];
    };
  };

  programs.fzf = {
    enable = true;
    enableBashIntegration = true;
  };

  programs.zoxide = {
    enable = true;
    enableBashIntegration = true;
  };

  programs.direnv = {
    enable = true;
    enableBashIntegration = true;
  };

  # ---- File manager: Luciole ---------------------------------------------------
  # Nautilus owns org.freedesktop.FileManager1 via /usr/share/dbus-1/services;
  # a user-level service file wins over the system one, so Luciole is the
  # FileManager1 provider for "Show in folder" from browsers, Telegram, etc.
  xdg.dataFile = {
    "dbus-1/services/org.freedesktop.FileManager1.service".text = ''
      [D-BUS Service]
      Name=org.freedesktop.FileManager1
      Exec=${config.programs.luciole.package}/bin/luciole --file-manager-service
    '';
    # Luciole as the FileChooser portal backend (host portal frontend reads
    # backends from the user data dir; its D-Bus service must be user-level too).
    "xdg-desktop-portal/portals/luciole.portal".source =
      "${config.programs.luciole.package}/share/xdg-desktop-portal/portals/luciole.portal";
    "dbus-1/services/org.freedesktop.impl.portal.desktop.luciole.service".text = ''
      [D-BUS Service]
      Name=org.freedesktop.impl.portal.desktop.luciole
      Exec=${config.programs.luciole.package}/bin/luciole --file-chooser-service
    '';
    # Nautilus cannot be uninstalled: xdg-desktop-portal-gnome declares a hard
    # binary(nautilus) dependency and niri requires xdg-desktop-portal-gnome, so
    # moss remove nautilus cascades to 88 packages (portal-gnome, niri, gtk-4,
    # libadwaita, gvfs, gnome-keyring, udisks, ...). This user-level copy
    # shadows /usr/share/applications/org.gnome.Nautilus.desktop instead: hidden
    # from launchers and no longer registered for inode/directory.
    "applications/org.gnome.Nautilus.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Files
      Comment=Not used - Luciole is the file manager on this system
      Exec=nautilus --new-window %U
      Icon=org.gnome.Nautilus
      TryExec=nautilus
      Terminal=false
      NoDisplay=true
    '';
  };

  # ---- Keyring ---------------------------------------------------------------
  # Nothing in this system's PAM stack hands the login password to gnome-keyring
  # (AerynOS ships no pam_gnome_keyring line and no /etc/pam.d), so the daemon is
  # started from D-Bus with no session token and the login keyring stays locked.
  # libsecret clients then prompt for the keyring password on every login. No
  # client currently uses the Secret Service (niri hard-depends on gnome-keyring
  # anyway), so this is defensive. The wrapper starts the daemon already
  # unlocked; the password is generated once and kept in
  # ~/.config/gnome-keyring/pass (0600), never in the nix store or the repo.
  # User-level copy of the host's org.freedesktop.secrets service file, so the
  # daemon is always activated through the wrapper above.
  xdg.dataFile."dbus-1/services/org.freedesktop.secrets.service".text = ''
    [D-BUS Service]
    Name=org.freedesktop.secrets
    Exec=${config.home.homeDirectory}/.local/bin/gnome-keyring-unlocked
  '';

  # ---- Toolkit theming ------------------------------------------------------
  # Noctalia owns colors and light/dark mode: it writes gtk-{3,4}.0/gtk.css
  # (imports noctalia.css), flips adw-gtk3/adw-gtk3-dark and the color-scheme
  # key, and applies its KDE color scheme to kdeglobals. Home Manager only sets
  # the rules underneath: theme family, icons, font, widget style.
  gtk = {
    enable = true;
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    iconTheme = {
      name = "breeze-dark";
      package = pkgs.kdePackages.breeze-icons;
    };
    font = {
      name = "Noto Sans";
      size = 10;
    };
    # Leave gtk-4.0/gtk.css to Noctalia (libadwaita ignores gtk-theme-name).
    gtk4.theme = null;
  };

  # Qt/KDE apps read these from kdeglobals. kwriteconfig6 edits keys in place,
  # so Noctalia's ColorScheme and app-written state are left alone.
  qt.kde.settings.kdeglobals = {
    Icons.Theme = "breeze-dark";
    KDE.widgetStyle = "Breeze";
    General = {
      font = "Noto Sans,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";
      fixed = "Iosevka,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";
    };
  };

  # Japanese input via Fcitx5 + mozc.
  # niri's config (home-manager/config/niri/config.kdl) already spawns fcitx5
  # (`spawn-at-startup "fcitx5" "-d"`) and sets GTK/QT/XMODIFIERS/SDL_IM_MODULE, so
  # fcitx5 is single-instance and any systemd service + the spawn coexist fine.
  # Toggle between the Latin (keyboard-us) and Japanese (mozc) input methods with
  # Ctrl+Space inside the default group.
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      addons = with pkgs; [
        fcitx5-mozc
        fcitx5-gtk
      ];
      settings.inputMethod = {
        GroupOrder."0" = "Default";
        "Groups/0" = {
          Name = "Default";
          "Default Layout" = "us";
          DefaultIM = "mozc";
        };
        "Groups/0/Items/0".Name = "keyboard-us";
        "Groups/0/Items/1".Name = "mozc";
      };
    };
  };

  programs.home-manager.enable = true;

}
