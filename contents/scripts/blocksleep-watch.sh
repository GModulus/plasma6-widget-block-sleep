#!/bin/sh
# Block Sleep notifier — must run as ROOT (unprivileged users are denied
# D-Bus eavesdropping on the system bus). Watches systemd-logind for
# Suspend/Hibernate/HybridSleep method calls; when the "Block Sleep" inhibitor
# is currently held, the call is being refused, so surface a notification on
# the logged-in user's session bus (Plasma itself stays silent).
#
# Install as a persistent service (starts on boot; see blocksleep-watch.service):
#   sudo install -m755 blocksleep-watch.sh /var/usrlocal/bin/blocksleep-watch.sh
#   sudo install -m644 blocksleep-watch.service /etc/systemd/system/blocksleep-watch.service
#   sudo systemctl enable --now blocksleep-watch
# Stop/disable: sudo systemctl disable --now blocksleep-watch
set -u

COOLDOWN=30                       # seconds between notifications
STAMP=/run/blocksleep-watch.last  # cooldown marker (root-owned, tmpfs)

# The desktop user = owner of the only /run/user/<uid>/bus socket.
get_target_uid() {
    for bus in /run/user/*/bus; do
        [ -S "$bus" ] || continue
        [ "$(stat -c %s "$bus" 2>/dev/null)" = "0" ] || continue
        stat -c %u "$bus"
        return 0
    done
    return 1
}

notify_refused() {
    now=$(date +%s)
    last=$(cat "$STAMP" 2>/dev/null || echo 0)
    [ $((now - last)) -lt "$COOLDOWN" ] && return 0
    echo "$now" > "$STAMP"

    uid=$(get_target_uid) || { echo "no session bus user found" >&2; return 0; }
    uname=$(getent passwd "$uid" | cut -d: -f1) || true
    [ -n "$uname" ] || { echo "no user for uid $uid" >&2; return 0; }
    # Only notify when OUR block is the reason for the refusal.
    systemd-inhibit --list --no-pager 2>/dev/null | grep -q "Block Sleep" || return 0
    echo "suspending call detected while blocked -> notifying $uname (uid $uid)" >&2
    runuser -u "$uname" -- env \
        DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
        XDG_RUNTIME_DIR="/run/user/$uid" \
        notify-send -a "Block Sleep" -t 10000 "Sleep is blocked" \
        "A suspend request was refused. Toggle the moon icon to allow sleep." \
        || echo "notify-send failed rc=$?" >&2
}

# Auto-restart the monitor if busctl ever exits.
while true; do
    busctl --system monitor --json=short org.freedesktop.login1 2>/dev/null |
        while IFS= read -r line; do
            case "$line" in
                *'"member":"Suspend'*|*'"member":"Hibernate'*|*'"member":"HybridSleep'*)
                    notify_refused
                    ;;
            esac
        done
    sleep 2
done
