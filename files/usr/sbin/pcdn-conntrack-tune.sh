#!/bin/sh
log() {
    logger -t "pcdn-conntrack-tune" "$*"
}

apply() {
    sysctl -w net.netfilter.nf_conntrack_udp_timeout=2 >/dev/null 2>&1
    sysctl -w net.netfilter.nf_conntrack_udp_timeout_stream=10 >/dev/null 2>&1
    log "Applied full-time UDP conntrack timeouts: udp_timeout=2, udp_timeout_stream=10"
}

case "$1" in
    status)
        echo "=== Current Time: $(date '+%Y-%m-%d %H:%M:%S') ==="
        echo "Policy: Full-time (24h) udp_timeout=2, udp_timeout_stream=10"
        sysctl net.netfilter.nf_conntrack_udp_timeout net.netfilter.nf_conntrack_udp_timeout_stream
        ;;
    *)
        apply
        ;;
esac
