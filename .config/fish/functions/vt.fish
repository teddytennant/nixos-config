function vt --description 'Run VibeThinker-3B (Qwen2.5-3B reasoning) via llama.cpp'
    set -l model /home/nixos/models/VibeThinker-3B.Q6_K.gguf
    if test (count $argv) -gt 0
        # One-shot: vt "your prompt here"
        llama-cli -m $model -ngl 0 -c 8192 -n 2048 -no-cnv -p "$argv" </dev/null
    else
        # No args: interactive chat
        llama-cli -m $model -ngl 0 -c 8192 -n 2048
    end
end
