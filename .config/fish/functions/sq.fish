function sq --description "syncthing: burst-sync then quit"
    set -l api (grep -oP '(?<=<apikey>)[^<]+' ~/.config/syncthing/config.xml | head -1)
    set -l bin (systemctl cat syncthing | grep -oE '/nix/store/[^ ]*/bin/syncthing' | head -1)
    $bin --config=$HOME/.config/syncthing --data=$HOME/.config/syncthing --gui-address=127.0.0.1:8384 --no-browser >/dev/null 2>&1 &
    sleep 15
    set -l clean 0
    for i in (seq 1 300)
        set -l n (curl -sf -H "X-API-Key: $api" http://127.0.0.1:8384/rest/db/completion | jq -r '.needBytes // 0')
        test "$n" = "0"; and set clean (math $clean + 1); or set clean 0
        test $clean -ge 3; and break
        printf "\r  %s bytes pending  " $n
        sleep 2
    end
    echo
    curl -sfX POST -H "X-API-Key: $api" http://127.0.0.1:8384/rest/system/shutdown >/dev/null
end
