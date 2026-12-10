#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# mac-prepare-disk.sh — run in macOS Terminal for a DUAL BOOT. Shrinks the
# macOS APFS container and leaves the freed space EMPTY (unallocated) for the
# Linux installer to use. macOS and your files stay. Nothing else is touched.
#
#   ./mac-prepare-disk.sh              asks how much space to give Linux
#   ./mac-prepare-disk.sh 120          gives Linux 120 GB
#   ./mac-prepare-disk.sh --dry-run    shows what it would do, changes nothing
#
# Back up first. Turn FileVault off first.

set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib-linux-on-mac.sh
. "$HERE/lib-linux-on-mac.sh"

[ "$(uname -s)" = Darwin ] || die "run this on the Mac, in macOS Terminal"

DRY=no; LINUX_GB=""
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=yes ;;
    ''|*[!0-9]*) die "usage: $0 [--dry-run] [GB_FOR_LINUX]" ;;
    *) LINUX_GB=$a ;;
  esac
done

echo "Linux-on-Mac: make room for Linux next to macOS"

case "$(fdesetup status 2>/dev/null)" in
  *"is On"*|*"in progress"*) die "FileVault is on (or still changing). Turn it off in System Settings → Privacy & Security → FileVault and wait until it finishes." ;;
esac

store=$(diskutil info / | awk -F': *' '/APFS Physical Store/ {print $2; exit}')
[ -n "$store" ] || die "could not find the APFS container for / (is macOS on APFS?)"
diskutil info "$store" | grep -qE 'Internal: *Yes|Device Location: *Internal' \
  || die "$store is not an internal disk; this script only resizes the internal macOS disk"
if diskutil apfs list 2>/dev/null | grep -qiE 'Fusion( Drive)?: *Yes'; then
  die "this Mac has a Fusion Drive. Install Linux on an external USB SSD instead (see the guide)."
fi
wholedisk=$(printf '%s' "$store" | sed 's/s[0-9]*$//')

cap=$(diskutil info "$store" | awk -F'[()]' '/Disk Size/ {print $2; exit}' | awk '{print $1}')
free=$(diskutil info / | awk -F'[()]' '/Container Free Space/ {print $2; exit}' | awk '{print $1}')
[ -n "$cap" ] && [ -n "$free" ] || die "could not read the container size"
cap_gb=$((cap / 1000000000)); free_gb=$((free / 1000000000)); used_gb=$((cap_gb - free_gb))

step "Current layout of $wholedisk"
diskutil list "$wholedisk" | sed 's/^/  /'
echo
echo "  macOS container $store: ${cap_gb} GB, used ${used_gb} GB, free ${free_gb} GB"

# macOS keeps what it uses now + 40 GB for updates and caches; Linux needs >= 40 GB.
max_linux=$((cap_gb - used_gb - 40))
[ "$max_linux" -ge 40 ] || die "not enough free space: free up space in macOS first (Linux needs 40 GB+, macOS keeps 40 GB spare)"
suggest=$((cap_gb / 2)); [ "$suggest" -gt "$max_linux" ] && suggest=$max_linux

if [ -z "$LINUX_GB" ]; then
  printf '\nHow many GB for Linux? (40–%s, Enter for %s): ' "$max_linux" "$suggest"
  read -r LINUX_GB </dev/tty
  [ -z "$LINUX_GB" ] && LINUX_GB=$suggest
fi
case "$LINUX_GB" in ''|*[!0-9]*) die "not a number: $LINUX_GB" ;; esac
[ "$LINUX_GB" -ge 40 ] || die "give Linux at least 40 GB"
[ "$LINUX_GB" -le "$max_linux" ] || die "at most $max_linux GB can go to Linux on this Mac"
new_mac=$((cap_gb - LINUX_GB))

cmd="diskutil apfs resizeContainer $store ${new_mac}g"
step "Plan"
echo "  macOS keeps:  ${new_mac} GB  (you use ${used_gb} GB now)"
echo "  Linux gets:   ${LINUX_GB} GB of empty (unallocated) space"
echo "  Command:      sudo $cmd"
echo
echo "  The freed space is left empty on purpose: the Ubuntu and Rocky installers use it directly."

if [ "$DRY" = yes ]; then
  echo; ok "dry run: nothing changed"; exit 0
fi

echo
confirm_word RESIZE "Make sure you have a backup. Resizing can take a few minutes; don't close the lid or turn off the Mac." \
  || die "cancelled: nothing changed"

step "Resizing (macOS stays usable while this runs)"
# shellcheck disable=SC2086
sudo $cmd

step "New layout"
diskutil list "$wholedisk" | sed 's/^/  /'
echo
ok "done. Next: ./mac-make-usb.sh to make the installer USB stick"
