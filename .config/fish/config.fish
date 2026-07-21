if status is-interactive
    fish_vi_key_bindings
    bind --mode insert \t accept-autosuggestion
    bind --mode default \t accept-autosuggestion
    if not test -f $HOME/.cache/zoxide_init.fish
        zoxide init fish >$HOME/.cache/zoxide_init.fish
    end
    source $HOME/.cache/zoxide_init.fish
    if not test -f $HOME/.cache/direnv_init.fish
        direnv hook fish >$HOME/.cache/direnv_init.fish
    end
    source $HOME/.cache/direnv_init.fish
    fish_add_path -g $HOME/bin
    fish_add_path -g $HOME/.local/opt/swift/bin-wrapped
    fish_add_path -g $HOME/.npm-global/bin
    fish_add_path -g $HOME/.opencode/bin
    fish_add_path -g $HOME/.cargo/bin
end
# Swift 6.3 (official Linux toolchain under ~/.local/opt/swift) — shared libs via wrapper LD_LIBRARY_PATH
if test -f $HOME/.local/opt/swift/libpath
    set -gx LD_LIBRARY_PATH (cat $HOME/.local/opt/swift/libpath) $LD_LIBRARY_PATH
end
set -gx TERMINFO_DIRS /run/current-system/sw/share/terminfo
set -gx PKG_CONFIG_PATH "/nix/store/dc72jfp5c14q51ji8xdkkvlpblilh15p-openssl-3.6.1-dev/lib/pkgconfig" $PKG_CONFIG_PATH
set -gx CLAUDE_CODE_NO_FLICKER 1
set -gx LIBVA_DRIVER_NAME iHD
function spf
    command superfile $argv
    set -l lastdir "$HOME/.local/state/superfile/lastdir"
    if test -f "$lastdir"
        source "$lastdir"
        rm -f "$lastdir"
    end
end
alias w="wizard"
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
alias qwen16="ollama run qwen3.5:9b-bf16"
alias dk="llama-cli -m ~/models/deckard-gemma4.gguf --jinja -ngl 99 -c 8192 -cnv"
alias kd="llama-cli -m ~/models/deckard-gemma4-q4.gguf --jinja -ngl 99 -c 8192 -cnv"
alias hc="llama-cli -m ~/models/qwen36-27b-iq3xs.gguf --jinja -ngl 99 -fa on -c 4096 -cnv"
alias openwebui="$HOME/scripts/openwebui-launch"
alias openwebui-stop="$HOME/scripts/openwebui-stop"
alias emptytrash="trash-empty -f"
alias update="nh os switch -u"
alias eduroam="$HOME/scripts/eduroam-setup"
alias wifi-join="$HOME/scripts/eduroam-setup"
function c
    claude --dangerously-skip-permissions $argv
    printf '\e[?1049l\e[H\e[2J'
end

function dl
    if not curl -s -o /dev/null http://127.0.0.1:8089/v1/models
        echo "starting llama-server..."
        nohup llama-server -m ~/models/deckard-gemma4-q4.gguf \
            --host 127.0.0.1 --port 8089 \
            -ngl 99 -c 16384 --jinja --api-key sk-local \
            >/tmp/llama-server.log 2>&1 &
        while not curl -s -o /dev/null http://127.0.0.1:8089/v1/models
            sleep 0.5
        end
    end
    droid $argv
end

function nosleep --description "Don't suspend on lid close (until reboot or 'nosleep-off')"
    if pgrep -f "systemd-inhibit --who=nosleep" >/dev/null
        echo "nosleep already active"
        return 0
    end
    setsid systemd-inhibit \
        --who=nosleep \
        --why="user opted out of lid-close suspend" \
        --what=handle-lid-switch \
        --mode=block \
        sleep infinity </dev/null >/dev/null 2>&1 &
    disown
    echo "lid close will not suspend (run 'nosleep-off' to revert)"
end

function nosleep-off --description "Revert: lid close will suspend again (default)"
    set -l pid (pgrep -of "systemd-inhibit --who=nosleep")
    if test -z "$pid"
        echo "nosleep was not active"
        return 0
    end
    pkill -g $pid
    echo "lid close will suspend again"
end

function fish_greeting
    if command -q fortune
        set -l cache $HOME/.cache/fortune-cache
        if not test -s $cache
            fortune ~/.local/share/fortune/void >$cache 2>/dev/null
        end
        set_color brwhite
        cat $cache
        set_color normal
        echo ""
        fish -c "fortune ~/.local/share/fortune/void >$cache 2>/dev/null" &
        disown
    end
end
# >>> grok installer >>>
fish_add_path $HOME/.grok/bin
# <<< grok installer <<<

# OpenClaude + xAI (OAuth helper lives in ~/.local/bin)
fish_add_path -g $HOME/.local/bin
alias ocx="$HOME/.local/bin/openclaude-xai"
alias openclaude-xai="$HOME/.local/bin/openclaude-xai"

function ocx-p
    "$HOME/.local/bin/openclaude-xai" -p $argv
end

# Use kitty's ssh kitten when running inside kitty so remote hosts get
# kitty's terminfo automatically (no garbled keys/colors over SSH). Falls
# back to plain ssh from any other terminal.
function ssh --description 'kitten ssh inside kitty, plain ssh elsewhere'
    if test "$TERM" = xterm-kitty; and type -q kitten
        kitten ssh $argv
    else
        command ssh $argv
    end
end

# spore → xAI (token helper refreshes from local OAuth state)
set -gx SPORE_PROVIDER openai
set -gx SPORE_BASE_URL https://api.x.ai/v1/chat/completions
set -gx SPORE_MODEL grok-4.5
set -gx SPORE_API_KEY_CMD "$HOME/.local/bin/xai-oauth-token"
