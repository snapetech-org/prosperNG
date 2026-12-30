#!/usr/bin/env bash
# Reuse the verified x86-64 payload, with a FreeBSD-native sh entry point.
set -euo pipefail
source_archive=${1:?expected the portable bundle}
output=${2:?expected the output directory}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/runtime" "$output"
tar -xzf "$source_archive" --strip-components=1 -C "$work/runtime"
binary="$work/runtime/usr/bin/prosper-app"
test -x "$binary"
readelf -h "$binary" | grep -F 'Advanced Micro Devices X86-64' >/dev/null
readelf -l "$binary" | grep -F 'ld-linux-x86-64.so.2' >/dev/null
test -d "$work/runtime/usr/lib"
cat > "$work/prosper-freebsd" <<'LAUNCH'
#!/bin/sh
# FreeBSD host entry point for the Linuxulator edition.
set -eu
fail() { echo "$*" >&2; exit 1; }
[ "$(uname -sm)" = "FreeBSD amd64" ] || fail 'FreeBSD amd64 is required.'
base=$(dirname "$(realpath "$0")")
root=$(sysctl -n compat.linux.emul_path 2>/dev/null) || fail 'Enable FreeBSD Linux binary compatibility first.'
[ -n "$root" ] || fail 'Missing Linux emulation root.'
loader="$root/lib64/ld-linux-x86-64.so.2"
[ -x "$loader" ] || loader="$root/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2"
[ -x "$loader" ] || fail "Missing x86-64 Linux dynamic loader under $root."
app="$base/runtime/usr/bin/prosper-app"
[ -x "$app" ] || fail "Missing executable $app."
libs="$base/runtime/usr/lib"
if [ "${1:-}" = --check ]; then
  "$loader" --library-path "$libs" --list "$app"
  exit
fi
exec "$loader" --library-path "$libs" "$app" "$@"
LAUNCH
chmod 755 "$work/prosper-freebsd"
sh -n "$work/prosper-freebsd"
cat > "$work/FREEBSD.txt" <<'INFO'
prosper for FreeBSD amd64 (experimental Linuxulator edition)

The application and bundled libraries use the Linux ABI. The launcher uses
FreeBSD /bin/sh. Configure Linux binary compatibility with a recent amd64
Linux userland (Ubuntu 24.04 or newer), a mounted linprocfs and linsysfs,
and Linux graphics/audio libraries appropriate for your GPU and desktop.
Keep the runtime directory next to the launcher. Run ./prosper-freebsd --check
to list shared libraries, then ./prosper-freebsd to start the application.
Library resolution does not verify display, GPU or audio device access.
https://docs.freebsd.org/en/books/handbook/linuxemu/
INFO
tar -czf "$output/prosper-freebsd-amd64-linuxulator.tar.gz" -C "$work" prosper-freebsd FREEBSD.txt runtime
(cd "$output" && sha256sum prosper-freebsd-amd64-linuxulator.tar.gz > prosper-freebsd-amd64-linuxulator.tar.gz.sha256)
