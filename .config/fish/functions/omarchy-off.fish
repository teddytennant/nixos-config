function omarchy-off --description "Shut down Omarchy VM and the libvirt stack. Use --force to power off."
    set -l force 0
    if contains -- --force $argv; or contains -- -f $argv
        set force 1
    end

    # 1. Stop the VM (graceful ACPI by default, destroy with --force)
    set -l state (sudo virsh -c qemu:///system domstate omarchy 2>/dev/null)
    if test "$state" = "running"
        if test $force -eq 1
            sudo virsh -c qemu:///system destroy omarchy
        else
            sudo virsh -c qemu:///system shutdown omarchy
            # wait up to 30s for graceful shutdown
            for i in (seq 1 30)
                sleep 1
                set state (sudo virsh -c qemu:///system domstate omarchy 2>/dev/null)
                if test "$state" != "running"
                    break
                end
            end
            if test "$state" = "running"
                echo "omarchy didn't shut down in 30s — leaving libvirt running. Use 'omarchy-off --force' to power off."
                return 1
            end
        end
    end

    # 2. Tear down the default network (removes virbr0 + per-bridge dnsmasq)
    set -l net_state (sudo virsh -c qemu:///system net-info default 2>/dev/null | awk '/Active:/ {print $2}')
    if test "$net_state" = "yes"
        sudo virsh -c qemu:///system net-destroy default >/dev/null
    end

    # 3. Stop libvirtd + sockets
    sudo systemctl stop libvirtd.service libvirtd.socket libvirtd-ro.socket libvirtd-admin.socket virtlogd.socket virtlockd.socket 2>/dev/null
    echo "omarchy stack stopped."
end
