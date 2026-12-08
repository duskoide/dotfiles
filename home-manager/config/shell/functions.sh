# Bash shell functions, sourced from ~/.bashrc. Fish has its own ports in
# config/fish/functions.fish; keep both in step.
# Keep this file portable POSIX-ish shell: no zsh-only builtins (`print`,
# `whence`, `setopt`) and no bash-only ones (`local -n`, `mapfile`).
# Aliases are *not* here: they live in shell.nix so both shells share one list.

# Resolve user-profile binaries before sudo replaces PATH.
sudonix() {
    if [ "$#" -eq 0 ]; then
        printf '%s\n' 'Usage: sudonix <command> [arguments...]' >&2
        return 2
    fi
    local executable
    executable=$(command -v -- "$1")
    # Externals resolve to an absolute path; builtins/aliases/not-found do not.
    case $executable in
        /*) ;;
        *)
            printf '%s\n' "sudonix: command not found: $1" >&2
            return 127
            ;;
    esac
    shift
    command sudo -- "$executable" "$@"
}

# fn to push git commits easily
gpush() {
    # Push function
    __push() {
        local current="$1"
        local commit="$2"
        if [ "$current" = "main" ]; then
            git add .
            git commit -m "$commit"
            git push
        else
            git add .
            git commit -m "$commit"
            git push origin "$current"
        fi
    }

    if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        printf '%s\n' "!! Not inside a Git repository."
        return 1
    fi

    local branch_name untracked_count unstaged_count staged_count msg
    branch_name=$(git branch --show-current 2>/dev/null)
    untracked_count=$(git status --porcelain | grep '^??' | wc -l)
    unstaged_count=$(git diff --name-only | wc -l)
    staged_count=$(git diff --cached --name-only | wc -l)

    [ -n "$branch_name" ] || return 0

    if [ "$untracked_count" -gt 0 ]; then
        printf '=> %s untracked files\n' "$untracked_count"
    fi
    if [ "$unstaged_count" -gt 0 ]; then
        printf '=> %s uncommitted changes\n' "$unstaged_count"
    fi
    if [ "$staged_count" -gt 0 ]; then
        printf '=> %s staged changes\n' "$staged_count"
    fi

    if [ "$untracked_count" -eq 0 ] && [ "$unstaged_count" -eq 0 ] && [ "$staged_count" -eq 0 ]; then
        printf '%s\n' "✓ Nothing to push."
        return 0
    fi

    printf '=> %s branch\n' "$branch_name"
    printf '\nWrite the commit message\n=> '
    read -r msg
    if [ -z "$msg" ]; then
        printf '%s\n' "!! Empty commit message, aborting."
        return 1
    fi
    echo

    if __push "$branch_name" "$msg"; then
        printf '%s\n' ":: Pushed successfully!"
    else
        printf '%s\n' "!! Sorry, push failed. Please check the errors above."
        return 1
    fi
}

# Package search: fzf picker on AUR helpers, plain search elsewhere.
ss() {
    local aur yay paru pkg

    aur=$(command -v yay || command -v paru)
    yay=$(command -v yay)
    paru=$(command -v paru)

    if [ -n "$aur" ] && [ "$aur" = "$yay" ]; then
        yay -Slq | fzf --multi --preview 'yay -Sii {1}' --preview-window=down:75% | xargs -ro yay -S --noconfirm
    elif [ -n "$aur" ] && [ "$aur" = "$paru" ]; then
        paru -Slq | fzf --multi --preview 'paru -Sii {1}' --preview-window=down:75% | xargs -ro paru -S --noconfirm
    else
        pkg=$(command -v apt || command -v dnf || command -v zypper)
        if [ -z "$1" ]; then
            printf '%s\n' "Please add your package name." 'Usage: ss <package_name>'
            return 2
        fi
        "$pkg" search "$1"
    fi
}

# Reboot once into the Windows UEFI boot entry.
winboot() {
    sudo efibootmgr --bootnext 0004 && sudo systemctl reboot
}

# Token Harbor gateway env is only for pi. It is loaded in a subshell so the
# ANTHROPIC_* / OPENAI_* overrides never reach the interactive shell (and so
# never touch Claude Code's own auth).
pi() {
    (
        [ -f ~/.tokenharbor/env.sh ] && . ~/.tokenharbor/env.sh
        exec ~/.local/bin/pi "$@"
    )
}
