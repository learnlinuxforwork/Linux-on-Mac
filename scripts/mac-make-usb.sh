#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# mac-make-usb.sh — run in macOS Terminal. Downloads Ubuntu LTS or Rocky
# Linux 10+, checks the publisher's SHA-256, asks you to plug in a USB stick,
# and writes the installer to it. Only the USB stick you confirm is erased.
#
#   ./mac-make-usb.sh                    asks which Linux
#   ./mac-make-usb.sh ubuntu             Ubuntu 26.04 LTS Desktop
#   ./mac-make-usb.sh rocky              Rocky Linux 10 (DVD image)
#   ./mac-make-usb.sh --iso FILE.iso     write an ISO you already have
#
# Environment: UBUNTU_LTS=26.04  ROCKY_MAJOR=10  ROCKY_VARIANT=dvd|boot|minimal
#              DOWNLOAD_DIR=~/Downloads/linux-on-mac

set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib-linux-on-mac.sh
. "$HERE/lib-linux-on-mac.sh"

[ "$(uname -s)" = Darwin ] || die "this is the macOS version; on Linux use ./linux-make-usb.sh"
[ "$(id -u)" -ne 0 ] || die "run it without sudo; it asks for your password when it writes the USB stick"

DISTRO=""; LOCAL_ISO=""
while [ $# -gt 0 ]; do
  case "$1" in
    ubuntu|rocky) DISTRO=$1 ;;
    --iso) shift; LOCAL_ISO=${1:-} ;;
    -h|--help) sed -n '6,17p' "$0"; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
  shift
done
DOWNLOAD_DIR="${DOWNLOAD_DIR:-$HOME/Downloads/linux-on-mac}"

echo "Linux-on-Mac: make a Linux installer USB stick"

if [ -n "$LOCAL_ISO" ]; then
  use_local_iso "$LOCAL_ISO"
else
  choose_distro
  step "Finding the newest $DISTRO release"
  resolve_iso
  ok "$DISTRO_LABEL: $ISO_NAME"
  download_iso "$DOWNLOAD_DIR"
fi
iso_bytes=$(file_size_bytes "$ISO_PATH")

# external_disks — whole physical external disks, one per line (disk2 ...).
external_disks() {
  diskutil list external physical 2>/dev/null | awk '/^\/dev\/disk[0-9]+/ {sub("/dev/", "", $1); print $1}'
}

step "Plug in the USB stick"
echo "  Use a stick of at least $(( (iso_bytes / 1000000000) + 2 )) GB (16 GB or more recommended)."
echo "  EVERYTHING ON THE STICK WILL BE ERASED."
echo
before=$(external_disks | tr '\n' ' ')
if [ -n "$before" ]; then
  echo "  External disks already connected: $before"
  echo "  Unplug any external drive you don't want to risk, then:"
fi
pause "  Insert the USB stick now and press Enter... "

TARGET=""
printf '  Looking for a newly inserted disk'
i=0
while [ $i -lt 30 ]; do
  for d in $(external_disks); do
    case " $before " in *" $d "*) ;; *) TARGET=$d ;; esac
  done
  [ -n "$TARGET" ] && break
  printf '.'; sleep 2; i=$((i + 1))
done
echo
if [ -z "$TARGET" ]; then
  current=$(external_disks | tr '\n' ' ')
  [ -n "$current" ] || die "no external disk found. Plug the stick straight into the Mac (not a hub) and run the script again."
  warn "no NEW disk appeared. External disks connected now: $current"
  printf '  Type the disk to use (e.g. disk2), or Enter to cancel: '
  read -r TARGET </dev/tty
  [ -n "$TARGET" ] || die "cancelled: nothing changed"
  case " $current " in *" $TARGET "*) ;; *) die "$TARGET is not a connected external disk" ;; esac
fi

info=$(diskutil info "$TARGET")
printf '%s\n' "$info" | grep -qE 'Internal: *No|Device Location: *External' || die "$TARGET is not external: refusing"
printf '%s\n' "$info" | grep -qE 'Whole: *Yes' || die "$TARGET is not a whole disk: refusing"
boot_store=$(diskutil info / | awk -F': *' '/APFS Physical Store/ {print $2; exit}')
case "$boot_store" in "$TARGET"s*) die "$TARGET holds the running macOS: refusing" ;; esac
size=$(printf '%s\n' "$info" | awk -F'[()]' '/Disk Size/ {print $2; exit}' | awk '{print $1}')
name=$(printf '%s\n' "$info" | awk -F': *' '/Media Name|Device \/ Media Name/ {print $2; exit}')
[ -n "$size" ] && [ "$size" -ge "$iso_bytes" ] || die "$TARGET is too small for $ISO_NAME"

step "This disk will be ERASED"
echo "  Disk:  /dev/$TARGET  ($name, $((size / 1000000000)) GB)"
diskutil list "$TARGET" | sed 's/^/  /'
echo "  Image: $ISO_NAME"
echo
confirm_word "$TARGET" "Check the size and name above. Is this your USB stick?" || die "cancelled: nothing changed"

step "Writing $ISO_NAME to /dev/r$TARGET"
echo "  This takes 5–20 minutes. Press Ctrl+T to see progress."
echo "  If macOS says 'The disk you inserted was not readable' afterwards, click Ignore."
diskutil unmountDisk force "/dev/$TARGET" >/dev/null
sudo dd if="$ISO_PATH" of="/dev/r$TARGET" bs=4m
sync

step "Checking the USB stick"
sleep 3
diskutil list "$TARGET" | sed 's/^/  /'
if diskutil list "$TARGET" | grep -qE 'EFI|Microsoft Basic Data|FDisk|DOS_FAT|0xEF'; then
  ok "the stick has a boot partition the Mac can start from"
else
  warn "couldn't confirm the boot partition; the stick may still work"
fi

echo
ok "the $DISTRO_LABEL installer USB stick is ready on $TARGET"
echo
echo "Next:"
echo "  1. Leave the stick plugged in, straight into the Mac (not a hub)."
echo "  2. Shut down. Hold Option (⌥) — Alt on a Windows keyboard — and press the power button."
echo "     Keep holding until the boot icons appear, then choose the orange 'EFI Boot'."
echo "  3. If the Mac goes straight to macOS (keyboard not detected at startup), run:"
echo "       ./mac-startup-disk-boot.sh $TARGET"
echo "     or see $LOM_SITE/install-linux.html#no-startup-keys"
echo
echo "To use the stick in macOS again later: diskutil eject $TARGET"
