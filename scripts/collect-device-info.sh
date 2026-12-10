#!/data/data/com.termux/files/usr/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu
umask 077
for tool in getprop uname awk df mktemp tar; do
    command -v "$tool" >/dev/null || { echo "Missing: $tool" >&2; exit 1; }
done
dir=$(mktemp -d "${TMPDIR:-.}/cadra-info.XXXXXX")
trap 'rm -f "$dir/device.txt"; rmdir "$dir"' EXIT
{
    for key in ro.product.model ro.product.device ro.soc.model ro.soc.manufacturer ro.board.platform ro.build.display.id ro.build.version.release ro.build.version.sdk ro.build.version.security_patch ro.product.cpu.abilist; do
        echo "$key=$(getprop "$key")"
    done
    uname -mr
    awk '/^(MemTotal|MemAvailable):/' /proc/meminfo
    df -k "$HOME"
} > "$dir/device.txt"
out=$(mktemp "$PWD/cadra-device.XXXXXX.tar.gz")
tar -czf "$out" -C "$dir" device.txt
echo "$out"
