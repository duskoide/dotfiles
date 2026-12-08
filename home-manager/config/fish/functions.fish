# Fish ports of the helpers in ../shell/functions.sh (that file stays bash for
# the fallback bash setup). Linked to ~/.config/fish/conf.d/functions.fish.

# Resolve user-profile binaries before sudo replaces PATH.
function sudonix --description 'sudo with the caller PATH-resolved binary'
    if test (count $argv) -eq 0
        echo 'Usage: sudonix <command> [arguments...]' >&2
        return 2
    end
    set -l executable (type -P -- $argv[1])
    if test -z "$executable"
        echo "sudonix: command not found: $argv[1]" >&2
        return 127
    end
    command sudo -- $executable $argv[2..-1]
end

# Commit everything and push the current branch.
function gpush --description 'add, commit and push with a prompt for the message'
    if not git rev-parse --is-inside-work-tree >/dev/null 2>&1
        echo '!! Not inside a Git repository.'
        return 1
    end

    set -l branch (git branch --show-current 2>/dev/null)
    test -n "$branch"; or return 0

    set -l untracked (git status --porcelain | string match -r '^\?\?' | count)
    set -l unstaged (git diff --name-only | count)
    set -l staged (git diff --cached --name-only | count)

    test $untracked -gt 0; and echo "=> $untracked untracked files"
    test $unstaged -gt 0; and echo "=> $unstaged uncommitted changes"
    test $staged -gt 0; and echo "=> $staged staged changes"

    if test $untracked -eq 0 -a $unstaged -eq 0 -a $staged -eq 0
        echo '✓ Nothing to push.'
        return 0
    end

    echo "=> $branch branch"
    read -P \n'Write the commit message'\n'=> ' msg
    if test -z "$msg"
        echo '!! Empty commit message, aborting.'
        return 1
    end

    git add .
    and git commit -m "$msg"
    and begin
        if test "$branch" = main
            git push
        else
            git push origin $branch
        end
    end
    and echo ':: Pushed successfully!'
    or begin
        echo '!! Sorry, push failed. Please check the errors above.'
        return 1
    end
end

# Package search: fzf picker on AUR helpers, plain search elsewhere.
function ss --description 'search/install packages'
    set -l aur (command -v yay; or command -v paru)
    if test -n "$aur"
        set -l helper (basename $aur[1])
        $helper -Slq | fzf --multi --preview "$helper -Sii {1}" --preview-window=down:75% | xargs -ro $helper -S --noconfirm
    else
        set -l pkg (command -v apt; or command -v dnf; or command -v zypper)
        if test (count $argv) -eq 0
            echo 'Please add your package name.'
            echo 'Usage: ss <package_name>'
            return 2
        end
        $pkg search $argv[1]
    end
end

# Reboot once into the Windows UEFI boot entry.
function winboot --description 'reboot once into Windows'
    sudo efibootmgr --bootnext 0004; and sudo systemctl reboot
end

# Token Harbor gateway env (bash `export` syntax) is only for pi. It is loaded
# in a bash subprocess, so ANTHROPIC_* / OPENAI_* never reach this shell or
# Claude Code's own auth.
function pi --description 'run pi with the Token Harbor env'
    bash -c '[ -f ~/.tokenharbor/env.sh ] && . ~/.tokenharbor/env.sh; exec ~/.local/bin/pi "$@"' pi $argv
end
