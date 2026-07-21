function omarchy --description "Bring up libvirt + Omarchy VM on demand, open virt-viewer"
    # 1. Start libvirt sockets/daemon (no-op if already running)
    sudo systemctl start virtlogd.socket virtlockd.socket libvirtd.socket libvirtd.service
    or return 1

    # 2. Bring up the default NAT network (virbr0) if it's down
    set -l net_state (sudo virsh -c qemu:///system net-info default 2>/dev/null | awk '/Active:/ {print $2}')
    if test "$net_state" != "yes"
        sudo virsh -c qemu:///system net-start default >/dev/null
        or return 1
    end

    # 3. Start the VM if it isn't already running
    set -l state (sudo virsh -c qemu:///system domstate omarchy 2>/dev/null)
    if test "$state" != "running"
        echo "starting omarchy..."
        sudo virsh -c qemu:///system start omarchy
        or return 1
        sleep 1
    end

    # 4. Attach the SPICE/VNC viewer
    virt-viewer --connect qemu:///system --attach omarchy &
    disown
end
