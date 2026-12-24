#!/bin/sh
# Fennec 94 rootfs customization hook
# Executed inside the target rootfs chroot (avoids broken absolute symlinks in root-overlay)

set -e

# Create Pale Moon binary symlink inside target rootfs
if [ -x /opt/palemoon/palemoon ]; then
    ln -sf /opt/palemoon/palemoon /usr/bin/palemoon
fi

# Register OpenRC services cleanly in their runlevels
if command -v rc-update >/dev/null 2>&1; then
    if [ -x /etc/init.d/consolefont ]; then
        rc-update add consolefont boot 2>/dev/null || true
    fi
    for svc in acpid alsasound dbus elogind lightdm local metalog NetworkManager; do
        if [ -x "/etc/init.d/${svc}" ]; then
            rc-update add "${svc}" default 2>/dev/null || true
        fi
    done
fi
