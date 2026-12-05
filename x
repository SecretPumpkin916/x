#!/usr/bin/env bash
# x — one-command quickstart for the Malus/Maluk system family.
#
#   ./x run       boot Maluk from a release image, show the shell working
#   ./x install   just download/cache the images, no boot
#   ./x info      show versions, cache location and prerequisites
#   ./x clean     clear cached images
#
# Design goal: clone this repo and run `./x run` with nothing but qemu
# installed.  No Rust, no pycdlib, no source tree — images come from the
# Maluk GitHub release.  Later this script grows into the project/system
# manager; the entry point stays the same.
set -euo pipefail

X_ROOT="$(cd "$(dirname "$0")" && pwd)"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/x-maluk"
RELEASE_TAG="${X_MALUK_TAG:-v0.1.0}"
API="https://api.github.com/repos/SecretPumpkin916/Maluk/releases/tags/$RELEASE_TAG"

# Resolved at install time from the GitHub API, cached in $CACHE/urls.env.
ISO_URL="https://github.com/SecretPumpkin916/Maluk/releases/download/$RELEASE_TAG/maluk.iso"
UEFI_URL="https://github.com/SecretPumpkin916/Maluk/releases/download/$RELEASE_TAG/maluk-uefi.img"

say() { printf '[x] %s\n' "$*"; }
die() { printf '[x] ERROR: %s\n' "$*" >&2; exit 1; }

cmd_install() {
    mkdir -p "$CACHE"
    for spec in "maluk.iso|$ISO_URL" "maluk-uefi.img|$UEFI_URL"; do
        name="${spec%%|*}"
        url="${spec#*|}"
        if [ -s "$CACHE/$name" ]; then
            say "cached: $CACHE/$name"
            continue
        fi
        say "downloading $name"
        if command -v curl >/dev/null 2>&1; then
            curl -fsSL --retry 2 -o "$CACHE/$name.part" "$url" \
                || die "download failed: $url"
        elif command -v wget >/dev/null 2>&1; then
            wget -q -O "$CACHE/$name.part" "$url" \
                || die "download failed: $url"
        else
            die "need curl or wget to fetch images"
        fi
        mv "$CACHE/$name.part" "$CACHE/$name"
    done
    say "images ready in $CACHE"
}

cmd_run() {
    command -v qemu-system-x86_64 >/dev/null 2>&1 \
        || die "qemu-system-x86_64 not found (brew install qemu)"
    cmd_install

    # Interactive console needs a persistent stdin.  The demo feed works
    # everywhere (CI, tool panels, plain pipes), so make it the default;
    # `./x console` opts into the raw-mode expect path when available.
    if [ "${1:-}" = "--console" ]; then
        exec qemu-system-x86_64 -m 512M -smp 2 -M q35 -display none \
            -no-reboot -cdrom "$CACHE/maluk.iso" -serial stdio
    fi

    if command -v expect >/dev/null 2>&1; then
        say "booting Maluk (demo commands auto-fed to the shell)"
        exec expect -c "
            set timeout 40
            spawn qemu-system-x86_64 -m 512M -smp 2 -M q35 -display none \\
                -no-reboot -cdrom {$CACHE/maluk.iso} -serial stdio
            expect \"malus> \"
            foreach c {{help} {ls} {cat /README} {version} {ps} {fork}} {
                send -- \"\$c\r\"
                expect \"malus> \"
            }
            send -- \"exit\r\"
            expect eof
        "
    fi

    say "expect not found: booting interactively (Ctrl-C to exit)"
    exec qemu-system-x86_64 -m 512M -smp 2 -M q35 -display none \
        -no-reboot -cdrom "$CACHE/maluk.iso" -serial stdio
}

cmd_info() {
    say "x quickstart"
    say "kernel family:  Malus (github.com/SecretPumpkin916/Malus)"
    say "system image:   Maluk $RELEASE_TAG"
    say "cache:          $CACHE"
    [ -s "$CACHE/maluk.iso" ] && say "iso:            $(du -h "$CACHE/maluk.iso" | cut -f1)" \
        || say "iso:            not downloaded"
    command -v qemu-system-x86_64 >/dev/null 2>&1 \
        && say "qemu:           $(qemu-system-x86_64 --version | head -1)" \
        || say "qemu:           MISSING (brew install qemu)"
    command -v expect >/dev/null 2>&1 \
        && say "expect:         present" \
        || say "expect:         missing (demo falls back to interactive)"
}

cmd_clean() {
    rm -rf "$CACHE"
    say "cleared $CACHE"
}

case "${1:-}" in
    run|start)       shift; cmd_run "$@" ;;
    console)         shift; cmd_run --console "$@" ;;
    install|fetch)   cmd_install ;;
    info|status)     cmd_info ;;
    clean)           cmd_clean ;;
    ""|-h|--help|help)
        cat <<'EOF'
x — one-command quickstart for the Malus/Maluk system family

Usage:
  ./x run            boot Maluk from a release image, auto-demo the shell
  ./x console        boot with an interactive serial console
  ./x install        download/cache the images without booting
  ./x info           show versions, cache path and prerequisites
  ./x clean          clear cached images

Env:
  X_MALUK_TAG=...    pin a different Maluk release (default: v0.1.0)
  XDG_CACHE_HOME=... move the image cache (default: ~/.cache/x-maluk)
EOF
        ;;
    *) die "unknown command: $1 (try ./x help)" ;;
esac
