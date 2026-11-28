#!/bin/sh
# Block Sleep: holds the logind "sleep" inhibitor for the plasmoid toggle.
# Started via: systemd-run --user --unit=io.github.gmodulus.blocksleep --collect -- sh <thisfile>
# Suspended/hibernate requests are refused while this runs; screen lock and
# DPMS are untouched. Refusal notifications are handled by blocksleep-watch.sh
# (run as root, see README of the plasmoid).
set -u
exec systemd-inhibit --what=sleep --who="Block Sleep" \
    --why="Toggled from the Plasma panel" --mode=block \
    sleep infinity
