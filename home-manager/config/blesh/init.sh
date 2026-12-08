# ble.sh settings — the bash line editor that gives bash what zsh got from
# zsh-vi-mode + zsh-autosuggestions + zsh-syntax-highlighting (and the right
# prompt used by config/starship/starship.toml).
# Linked into ~/.config/blesh/init.sh; ble.sh sources it while loading.
# Full option list: https://github.com/akinomyoga/ble.sh/wiki/Manual

# ---- Keymap ----------------------------------------------------------------
# Emacs keys, matching bash's own readline default.
bleopt default_keymap=emacs

# ---- Prompt ----------------------------------------------------------------
# Collapse the prompt to its last line once the command line is left, similar
# to p10k's transient prompt.
bleopt prompt_ps1_transient=trim

# NB: do not set prompt_rps1 here — starship assigns it on every precmd from
# the right_format section of ~/.config/starship.toml.

# ---- Editing behaviour -----------------------------------------------------
# Syntax highlighting and inline autosuggestions (the zsh-autosuggestions
# equivalent) are on by default; keep them explicit so the intent is obvious.
bleopt highlight_syntax=1
bleopt complete_auto_complete=1

# ---- History ---------------------------------------------------------------
# Share history between concurrent bash sessions (zsh: SHARE_HISTORY).
bleopt history_share=1

# ---- Completion ------------------------------------------------------------
# Case-insensitive matching (zsh: matcher-list 'm:{a-z}={A-Za-z}') and a
# selectable menu (closest ble.sh gets to fzf-tab without fzf-tab itself).
bleopt complete_ambiguous=1
bleopt complete_menu_style=align-nowrap
bind 'set completion-ignore-case on'
bind 'set show-all-if-ambiguous on'
