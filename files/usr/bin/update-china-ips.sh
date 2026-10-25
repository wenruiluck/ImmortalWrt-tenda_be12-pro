#!/bin/sh
set -e

TMP_DIR="/tmp/china_ips_update"
mkdir -p "$TMP_DIR"
URL="https://testingcf.jsdelivr.net/gh/Loyalsoldier/geoip@release/text/cn.txt"

echo "Downloading China IP list (IPv4 + IPv6) from Loyalsoldier release..."
if curl -sL --max-time 25 "$URL" | grep -E "^[0-9a-fA-F:\.]+" > "$TMP_DIR/china_ip.txt"; then
    LINES=$(wc -l < "$TMP_DIR/china_ip.txt")
    if [ "$LINES" -gt 6000 ]; then
        echo "Valid list received ($LINES subnets). Updating MosDNS rules..."
        mkdir -p /etc/mosdns
        cp "$TMP_DIR/china_ip.txt" /etc/mosdns/china_ip.txt

        echo "Reloading MosDNS..."
        /etc/init.d/mosdns restart >/dev/null 2>&1 || true
        echo "China IP list updated and MosDNS reloaded successfully!"
    else
        echo "Error: Downloaded list too small ($LINES subnets), aborting."
        rm -rf "$TMP_DIR"
        exit 1
    fi
else
    echo "Error: Download failed."
    rm -rf "$TMP_DIR"
    exit 1
fi

rm -rf "$TMP_DIR"
