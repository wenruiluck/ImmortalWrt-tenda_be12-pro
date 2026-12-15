#!/bin/sh
set -eu

LOCK_FILE="/var/lock/rule-update.lock"
TARGET="/etc/chinadns-ng/gfwlist.txt"
TMP_DIR=$(mktemp -d /tmp/gfwlist-update.XXXXXX)
trap 'rm -rf "$TMP_DIR"' EXIT

exec 9>"$LOCK_FILE"
flock -x 9

fetch_with_fallback() {
    local out="$1"
    shift
    for url in "$@"; do
        if curl -fLsS --connect-timeout 10 --max-time 30 "$url" -o "$out"; then
            return 0
        fi
    done
    return 1
}

fetch_with_fallback "$TMP_DIR/gfw_raw.txt" \
    "https://testingcf.jsdelivr.net/gh/Loyalsoldier/v2ray-rules-dat@release/gfw.txt" \
    "https://raw.githubusercontent.com/Loyalsoldier/v2ray-rules-dat/release/gfw.txt"

if fetch_with_fallback "$TMP_DIR/annas_raw.txt" \
    "https://testingcf.jsdelivr.net/gh/v2fly/domain-list-community@master/data/annas-archive" \
    "https://raw.githubusercontent.com/v2fly/domain-list-community/master/data/annas-archive"; then
    sed -E 's/[[:space:]]*#.*$//; s/^[[:space:]]+//; s/[[:space:]]+$//' "$TMP_DIR/annas_raw.txt" | \
        grep -E '^[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$' > "$TMP_DIR/annas.txt" || true
else
    : > "$TMP_DIR/annas.txt"
fi

cat "$TMP_DIR/gfw_raw.txt" "$TMP_DIR/annas.txt" | \
    tr 'A-Z' 'a-z' | \
    sed -E 's/[[:space:]]*#.*$//; s/^[[:space:]]+//; s/[[:space:]]+$//' | \
    grep -E '^[a-z0-9.-]+$' | \
    sort -u > "$TMP_DIR/gfwlist.txt"

LINES=$(wc -l < "$TMP_DIR/gfwlist.txt")
if [ "$LINES" -lt 1000 ]; then
    logger -t update-gfwlist "Aborted: list too short ($LINES lines)"
    exit 1
fi

if [ -f "$TARGET" ] && cmp -s "$TMP_DIR/gfwlist.txt" "$TARGET"; then
    logger -t update-gfwlist "No changes ($LINES domains)"
    exit 0
fi

TMP_TARGET="${TARGET}.tmp.$$"
cp "$TMP_DIR/gfwlist.txt" "$TMP_TARGET"
mv -f "$TMP_TARGET" "$TARGET"
/etc/init.d/chinadns-ng restart
logger -t update-gfwlist "Updated successfully ($LINES domains)"
