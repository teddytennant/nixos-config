function windows-off --description "Shut down Windows VM and the libvirt stack. Use --force to power off."
    set -l force 0
    if contains -- --force $argv; or contains -- -f $argv
        set force 1
    end

    # 1. Stop the VM (graceful ACPI by default, destroy with --force)
    set -l state (sudo virsh -c qemu:///system domstate windows 2>/dev/null)
    if test "$state" = "running"
        if test $force -eq 1
            sudo virsh -c qemu:///system destroy windows
        else
            sudo virsh -c qemu:///system shutdown windows
            # wait up to 30s for graceful shutdown
            for i in (seq 1 30)
                sleep 1
                set state (sudo virsh -c qemu:///system domstate windows 2>/dev/null)
                if test "$state" != "running"
                    break
                end
            end
            if test "$state" = "running"
                echo "windows didn't shut down in 30s — leaving libvirt running. Use 'windows-off --force' to power off."
                return 1
            end
        end
    end

    # 2. Tear down the default network only if no other VMs are running
    set -l running_count (sudo virsh -c qemu:///system list --state-running --name 2>/dev/null | grep -c .)
    if test $running_count -eq 0
        set -l net_state (sudo virsh -c qemu:///system net-info default 2>/dev/null | awk '/Active:/ {print $2}')
        if test "$net_state" = "yes"
            sudo virsh -c qemu:///system net-destroy default >/dev/null
        end

        # 3. Stop libvirtd + sockets
        sudo systemctl stop libvirtd.service libvirtd.socket libvirtd-ro.socket libvirtd-admin.socket virtlogd.socket virtlockd.socket 2>/dev/null
        echo "windows stack stopped."
    else
        echo "windows stopped. libvirt left running ($running_count other VM(s) active)."
    end
end
