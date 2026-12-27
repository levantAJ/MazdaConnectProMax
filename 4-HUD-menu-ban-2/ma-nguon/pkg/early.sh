#!/bin/sh
# Called by the Service Manager preflight before bds.
PATH=/usr/sbin:/usr/bin:/sbin:/bin:/jci/bin
export PATH

# HUD menu save service (removed by its own USB pack; harmless without it)
[ ! -f /data_persist/hud-menu/boot.sh ] || setsid sh /data_persist/hud-menu/boot.sh </dev/null >/dev/null 2>&1 &

# The VietMap speed limit receiver is gone: the car keeps its own Bluetooth.
exit 0
