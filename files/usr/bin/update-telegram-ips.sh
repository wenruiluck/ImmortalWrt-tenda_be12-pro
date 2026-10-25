#!/bin/sh
set -e

TMP_DIR="/tmp/telegram_ips_update"
mkdir -p "$TMP_DIR"
URL="https://testingcf.jsdelivr.net/gh/Loyalsoldier/geoip@release/text/telegram.txt"

echo "Fetching latest Telegram IP ranges from Loyalsoldier release..."
if curl -sL --max-time 15 "$URL" | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/[0-9]+' > "$TMP_DIR/telegram_ipv4.txt"; then
    LINES=$(wc -l < "$TMP_DIR/telegram_ipv4.txt")
    if [ "$LINES" -ge 5 ]; then
        cat << 'NEOF' > "$TMP_DIR/telegram_ips.nft"
table inet mihomo_proxy {
    set telegram_ips {
        type ipv4_addr
        flags interval
        elements = {
NEOF
        awk '{printf "            %s,\n", $1}' "$TMP_DIR/telegram_ipv4.txt" >> "$TMP_DIR/telegram_ips.nft"
        sed -i '$ s/,$//' "$TMP_DIR/telegram_ips.nft"
        echo "        }" >> "$TMP_DIR/telegram_ips.nft"
        echo "    }" >> "$TMP_DIR/telegram_ips.nft"
        echo "}" >> "$TMP_DIR/telegram_ips.nft"

        cp "$TMP_DIR/telegram_ips.nft" /etc/mihomo/telegram_ips.nft
        /etc/init.d/mihomo-route restart >/dev/null 2>&1 || true
        echo "Telegram IP ranges updated successfully ($LINES subnets)."
    else
        echo "Error: List too short ($LINES), aborted."
        rm -rf "$TMP_DIR"
        exit 1
    fi
else
    echo "Error: Failed to fetch Telegram IP ranges."
    rm -rf "$TMP_DIR"
    exit 1
fi
rm -rf "$TMP_DIR"
