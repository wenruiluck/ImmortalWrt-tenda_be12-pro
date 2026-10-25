#!/bin/sh
# Dynamically extract Armbian host IPv6 address with hostid ::109
IP=$(ip -6 addr show dev br-lan scope global 2>/dev/null | grep -oE "2[0-9a-f:]+::1" | head -n1 | sed "s/1$/109/")
if [ -z "$IP" ]; then
    # Fallback to query DHCPv6 leases for hostid 109 or hostname armbian
    IP=$(ubus call dhcp ipv6leases 2>/dev/null | jsonfilter -e '@.device["br-lan"].leases[*]["ipv6-addr"][*].address' | grep -E "::109$" | head -n1)
fi
echo "$IP"
