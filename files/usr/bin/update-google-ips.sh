#!/bin/sh
set -e

TMP_DIR="/tmp/google_ips_update"
mkdir -p "$TMP_DIR"
URL="https://www.gstatic.com/ipranges/goog.json"

echo "Fetching latest Google IP ranges..."
if curl -sL --max-time 15 "$URL" | grep -o '"ipv4Prefix": *"[^"]*"' | cut -d'"' -f4 > "$TMP_DIR/google_ipv4.txt"; then
    LINES=$(wc -l < "$TMP_DIR/google_ipv4.txt")
    if [ "$LINES" -gt 50 ]; then
        cat << 'NEOF' > "$TMP_DIR/google_ips.nft"
table inet mihomo_proxy {
    set google_ips {
        type ipv4_addr
        flags interval
        elements = {
NEOF
        awk '{printf "            %s,\n", $1}' "$TMP_DIR/google_ipv4.txt" >> "$TMP_DIR/google_ips.nft"
        sed -i '$ s/,$//' "$TMP_DIR/google_ips.nft"
        echo "        }" >> "$TMP_DIR/google_ips.nft"
        echo "    }" >> "$TMP_DIR/google_ips.nft"
        echo "}" >> "$TMP_DIR/google_ips.nft"

        cp "$TMP_DIR/google_ips.nft" /etc/mihomo/google_ips.nft
        /etc/init.d/mihomo-route restart >/dev/null 2>&1 || true
        echo "Google IP ranges updated successfully ($LINES subnets)."
    else
        echo "Error: List too short ($LINES), aborted."
        rm -rf "$TMP_DIR"
        exit 1
    fi
else
    echo "Error: Failed to fetch Google IP ranges."
    rm -rf "$TMP_DIR"
    exit 1
fi
rm -rf "$TMP_DIR"
