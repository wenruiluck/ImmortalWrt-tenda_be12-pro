#!/bin/sh
# Restore local sing-box TPROXY nftables rules after firewall reload.
# Only acts when sing-box is already running; never starts the core on its own.
/etc/init.d/mihomo-route start >/dev/null 2>&1 || true
