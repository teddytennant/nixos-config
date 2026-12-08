/opt/homebrew/bin/brew shellenv | source
# nix after brew, so nix's copy wins when both have a tool
fish_add_path -g /nix/var/nix/profiles/default/bin /run/current-system/sw/bin /etc/profiles/per-user/$USER/bin
fish_add_path -g ~/.local/bin ~/.cargo/bin
set -gx EDITOR nvim

status is-interactive; or return

set -g fish_greeting
set -g fish_prompt_pwd_dir_length 0

function fish_prompt
    set_color yellow
    echo -n (prompt_pwd)
    set_color normal
    echo -n ' $ '
end

command -q zoxide; and zoxide init fish | source
command -q fzf; and fzf --fish | source

# pre-accept the workspace trust dialog for this folder (git root, else cwd)
function c
    set -l cfg ~/.claude.json
    set -l dir (git rev-parse --show-toplevel 2>/dev/null; or pwd -P)
    if test -f $cfg
        jq --arg d "$dir" '.projects[$d].hasTrustDialogAccepted = true' $cfg >$cfg.tmp; and mv $cfg.tmp $cfg
    end
    claude --dangerously-skip-permissions $argv
end

# yazi: `y` opens yazi and cd's into the last directory on quit
function y
    set -l tmp (mktemp -t "yazi-cwd.XXXXXX")
    yazi $argv --cwd-file="$tmp"
    if read -z -l cwd <"$tmp"; and test -n "$cwd"; and test "$cwd" != "$PWD"
        builtin cd -- "$cwd"
    end
    rm -f -- "$tmp"
end

alias rb 'make -C ~/nixos switch'
alias w wizard
alias q qchat
alias ni 'ssh nixos@nixos-server'
alias no 'ssh nixos@nixos-server'
alias nt 'ssh teddy@monolith'

# Rex: muxon = tmux-style ` bindings from rex/init.lua, muxoff = Rex defaults.
# Edits the file in the repo: sed -i on ~/.config/rex/init.lua would replace
# the symlink with a copy.
set -l rexinit ~/nixos/dotfiles/rex/init.lua
alias muxon "sed -i '' 's/^local mux = false\$/local mux = true/' $rexinit && rex config reload"
alias muxoff "sed -i '' 's/^local mux = true\$/local mux = false/' $rexinit && rex config reload"
