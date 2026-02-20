if status is-interactive
    fish_vi_key_bindings
    zoxide init fish | source
end
function spf
    command superfile $argv
    set -l lastdir "$HOME/.local/state/superfile/lastdir"
    if test -f "$lastdir"
        source "$lastdir"
        rm -f "$lastdir"
    end
end
alias claudel="ANTHROPIC_AUTH_TOKEN=ollama ANTHROPIC_BASE_URL=http://localhost:11434 claude --model glm-4.7-flash:latest --dangerously-skip-permissions"
alias rgboff="openrgb --mode off"
alias rgbred="openrgb --mode static --color FF0000"
alias rgbblue="openrgb --mode static --color 0000FF"
alias rgbgreen="openrgb --mode static --color 00FF00"
alias rgbwhite="openrgb --mode static --color FFFFFF"
alias rgbpurple="openrgb --mode static --color 800080"
alias rgbyellow="openrgb --mode static --color FFD700"
alias rgborange="openrgb --mode static --color FF4500"
alias rgbcyan="openrgb --mode static --color 00FFFF"
alias rgbpink="openrgb --mode static --color FF1493"