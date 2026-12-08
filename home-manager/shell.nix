{ config, pkgs, lib, ... }:

let
  # One alias list for fish (interactive) and bash (fallback / login), so
  # defining these twice would drift. Only genuinely shell-specific aliases go
  # in the per-shell blocks below.
  commonAliases = {
    # eza
    ls = "eza -T --level=1 --color=always --icons=always";
    la = "eza -a --icons=always";
    ll = "eza -l -a --icons=always --no-time";
    lst = "eza -T --level=2 --color=always --icons=always";
    lsf = "eza -f -a --color=always --icons=always";
    lstd = "eza -D -T --level=2 --color=always --icons=always";
    tree = "eza -T --level=3 --color=always --icons=always";

    cat = "bat";
    grep = "grep --color=auto";
    fgrep = "fgrep --color=auto";
    egrep = "egrep --color=auto";

    # navigation
    ".." = "cd ..";
    "..." = "cd ../..";
    root = "cd /";
    cd = "z";

    # misc
    clr = "clear";
    cls = "clear";
    clar = "clear";
    c = "clear";
    q = "exit";
    sshloq = "ssh pn@ssh.duskoide.org";
    dockerreset = "docker compose down -v && docker compose up -d && sleep 2 && docker compose ps";
    du = "du -sh";
    mkdir = "mkdir -pv";
    exe = "chmod +x";
    ff = "clr && fastfetch";
    sys = "btop";

    # fzf
    find = ''nvim $(fzf --preview="bat --color=always {}")'';

    # editors
    nv = "nvim";
    nvm = "nvim .";
    snv = "sudo -E nvim -d";
    vi = "nvim";
    vim = "nvim";
    svi = "sudo nvim";
    vis = ''nvim "+set si"'';
    spf = "superfile";

    # git
    add = "git add .";
    clone = "git clone";
    cloned = "git clone --depth=1";
    branch = "git branch -M main";
    commit = "git commit -m";
    push = "git push";
    pushm = "git push -u origin main";
    pusho = "git push origin";
    pull = "git pull";
    status = "git status";
    lg = "lazygit";

    # etc
    iplocal = "ip -br -c a";
    ipexternal = "curl -s ifconfig.me && echo";

    homeedit = "nvim ~/dotfiles/home-manager/home.nix";
    shelledit = "nvim ~/dotfiles/home-manager/shell.nix";

    # Generic Linux maintenance
    grubup = "sudo update-grub";
    susegrub = "sudo grub2-mkconfig -o /boot/grub2/grub.cfg";
    fedbup = "sudo grub2-mkconfig -o /boot/efi/EFI/fedora/grub.cfg";
    dup = "sudo zypper dup -y";

    homesw = "home-manager switch --flake /home/pn/.config/home-manager#pn";
  };

  # Bash copies of the shell functions (fish has its own in config/fish).
  shellFunctions = "[ -f ~/.config/shell/functions.sh ] && . ~/.config/shell/functions.sh";

  # Bash startup snippet.
  commonInit = ''
    # Token Harbor is NOT sourced here: its env.sh sets ANTHROPIC_* / OPENAI_*
    # gateway overrides that would break Claude Code's own auth. Only `pi`
    # loads it (pi() in config/shell/functions.sh). The marker lines below just
    # make `tokenharbor connect` think the hook exists, so it does not try to
    # append to the read-only generated rc file.
    # >>> tokenharbor connect >>>
    # <<< tokenharbor connect <<<

    # ssh-agent: auto-start and add key if not already loaded
    if [ -z "$SSH_AUTH_SOCK" ]; then
        eval "$(ssh-agent -s)" > /dev/null
        ssh-add ~/.ssh/id_ed25519 2>/dev/null
    fi
  '';
in
{
  # Bash is the login shell and scripting fallback (/etc/passwd lists
  # /usr/bin/bash); fish is the interactive shell.
  # Prompt: starship (config/starship/starship.toml) — the bash counterpart of
  # the old p10k setup. Line editing: ble.sh (autosuggestions + syntax
  # highlighting, like fish gives out of the box), and it is also the
  # only reason bash gets starship's right prompt.
  # Session variables (PATH, IM modules, Nix profile, ...) come from
  # hm-session-vars.sh.
  programs.bash = {
    enable = true;

    historyFile = "$HOME/.bash_history";
    historySize = 10000;
    historyFileSize = 10000;
    # zsh: ignoreSpace + ignoreAllDups + saveNoDups.
    historyControl = [
      "ignoreboth"
      "erasedups"
    ];
    shellOptions = [
      "autocd"       # zsh: autocd
      "cdspell"      # zsh: correct (for cd)
      "dirspell"
      "nocaseglob"   # zsh: case-insensitive matching
      "histappend"
      "extglob"
      "globstar"
      "checkjobs"
      "checkwinsize"
    ];

    shellAliases = commonAliases // {
      # refresh the *current* shell's rc file
      src = "source ~/.bashrc";
    };

    # ble.sh wants to be sourced early with --attach=none and attached at the
    # end of .bashrc (the ble-attach entry in initExtra). This must run before
    # starship's init: starship only wires up the right prompt when it sees
    # BLE_VERSION.
    #
    # Functions are sourced here, not in initExtra: bash expands aliases at
    # *parse* time, and Home Manager emits shellAliases before initExtra, so
    # loading the file later would rewrite `grep`/`cd`/`mkdir` inside the
    # function bodies (or turn `ss() {` into `ss -Slq() {` on a name clash).
    bashrcExtra = ''
      [[ $- == *i* ]] && source -- ${pkgs.blesh}/share/blesh/ble.sh --attach=none
      ${shellFunctions}
    '';

    initExtra = lib.mkMerge [
      # Attach the line editor *after* starship's initExtra (order 1900) so its
      # blehook PRECMD!/PREEXEC! registrations are already in place.
      (lib.mkOrder 2100 ''
        [[ ! ''${BLE_VERSION-} ]] || ble-attach
      '')
      ''
        ${commonInit}
        # API keys (private, never committed). The file holds plain `export`
        # lines, which bash can read as-is.
        [[ -f ~/.config/shell/secrets.sh ]] && source ~/.config/shell/secrets.sh
        [[ "$TERM_PROGRAM" == "kiro" ]] && . "$(kiro --locate-shell-integration-path bash)"
        # pi() lives in config/shell/functions.sh.
      ''
    ];
  };

  # ~/.config/starship.toml is linked from config/starship/starship.toml in
  # home.nix, so don't set `settings` here — Home Manager would generate its own
  # file instead. Starship itself only needs enabling plus bash integration.
  programs.starship = {
    enable = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
  };

  # Fish is the interactive shell (kitty.conf shell -> ~/.nix-profile/bin/fish).
  # The account login shell stays bash: Wayland session startup and the display
  # manager read POSIX profiles. Session variables / PATH come from
  # hm-session-vars.sh, which Home Manager translates for fish with babelfish.
  # Prompt: starship (same config/starship/starship.toml as bash). Functions:
  # config/fish/functions.fish, linked into conf.d in home.nix.
  programs.fish = {
    enable = true;

    # `status` is a reserved word in fish, so that alias becomes `gst` here.
    shellAliases = lib.removeAttrs commonAliases [ "status" ] // {
      gst = "git status";
      # refresh the *current* shell's rc file
      src = "source ~/.config/fish/config.fish";
    };

    interactiveShellInit = ''
      set -g fish_greeting

      # API keys (private, never committed). The file holds bash `export`
      # lines, so translate it with babelfish instead of sourcing it directly.
      if test -f ~/.config/shell/secrets.sh
          ${pkgs.babelfish}/bin/babelfish < ~/.config/shell/secrets.sh | source
      end

      # Token Harbor is NOT loaded here: its env.sh sets ANTHROPIC_* / OPENAI_*
      # gateway overrides that would break Claude Code's own auth. Only `pi`
      # loads it (config/fish/functions.fish). Marker lines make `tokenharbor
      # connect` think its hook exists, so it skips editing rc files.
      # >>> tokenharbor connect >>>
      # <<< tokenharbor connect <<<

      # ssh-agent: auto-start and add key if not already loaded
      if test -z "$SSH_AUTH_SOCK"
          eval (ssh-agent -c) >/dev/null
          ssh-add ~/.ssh/id_ed25519 2>/dev/null
      end

      if test "$TERM_PROGRAM" = kiro
          . (kiro --locate-shell-integration-path fish)
      end
    '';
  };
}
