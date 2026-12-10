#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# linux-make-usb.sh — run on any Linux computer. Downloads Ubuntu LTS or Rocky
# Linux 10+, checks the publisher's SHA-256, asks you to plug in a USB stick,
# and writes the installer to it. Only the USB stick you confirm is erased.
#
#   ./linux-make-usb.sh                  asks which Linux
#   ./linux-make-usb.sh ubuntu           Ubuntu 26.04 LTS Desktop
#   ./linux-make-usb.sh rocky            Rocky Linux 10 (DVD image)
#   ./linux-make-usb.sh --iso FILE.iso   write an ISO you already have
#
# Environment: UBUNTU_LTS=26.04  ROCKY_MAJOR=10  ROCKY_VARIANT=dvd|boot|minimal
#              DOWNLOAD_DIR=~/Downloads/linux-on-mac

set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib-linux-on-mac.sh
. "$HERE/lib-linux-on-mac.sh"

[ "$(uname -s)" = Linux ] || die "this is the Linux version; on a Mac use ./mac-make-usb.sh"
[ "$(id -u)" -ne 0 ] || die "run it without sudo; it asks for your password when it writes the USB stick"
need lsblk; need dd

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

# usb_disks — whole USB disks (sdb ...), one per line.
usb_disks() { lsblk -dnpo NAME,TRAN,TYPE 2>/dev/null | awk '$2 == "usb" && $3 == "disk" {print $1}'; }

step "Plug in the USB stick"
echo "  Use a stick of at least $(( (iso_bytes / 1000000000) + 2 )) GB (16 GB or more recommended)."
echo "  EVERYTHING ON THE STICK WILL BE ERASED."
before=$(usb_disks | tr '\n' ' ')
[ -n "$before" ] && echo "  USB disks already connected: $before (unplug any you don't want to risk)"
pause "  Insert the USB stick now and press Enter... "

TARGET=""
printf '  Looking for a newly inserted disk'
i=0
while [ $i -lt 30 ]; do
  for d in $(usb_disks); do
    case " $before " in *" $d "*) ;; *) TARGET=$d ;; esac
  done
  [ -n "$TARGET" ] && break
  printf '.'; sleep 2; i=$((i + 1))
done
echo
if [ -z "$TARGET" ]; then
  current=$(usb_disks | tr '\n' ' ')
  [ -n "$current" ] || die "no USB disk found. Plug the stick in and run the script again."
  warn "no NEW disk appeared. USB disks connected now: $current"
  printf '  Type the disk to use (e.g. /dev/sdb), or Enter to cancel: '
  read -r TARGET </dev/tty
  [ -n "$TARGET" ] || die "cancelled: nothing changed"
  case " $current " in *" $TARGET "*) ;; *) die "$TARGET is not a connected USB disk" ;; esac
fi

# Refuse the disk the running system is on.
rootdisk=$(lsblk -no PKNAME "$(findmnt -no SOURCE /)" 2>/dev/null || true)
[ "/dev/$rootdisk" != "$TARGET" ] || die "$TARGET holds the running system: refusing"
size=$(lsblk -bdno SIZE "$TARGET")
[ "$size" -ge "$iso_bytes" ] || die "$TARGET is too small for $ISO_NAME"

step "This disk will be ERASED"
lsblk -o NAME,SIZE,MODEL,TRAN,FSTYPE,LABEL,MOUNTPOINTS "$TARGET" | sed 's/^/  /'
echo "  Image: $ISO_NAME"
echo
confirm_word "$(basename "$TARGET")" "Check the size and model above. Is this your USB stick?" || die "cancelled: nothing changed"

step "Writing $ISO_NAME to $TARGET"
for p in $(lsblk -lnpo NAME "$TARGET" | tail -n +2); do sudo umount "$p" 2>/dev/null || true; done
sudo dd if="$ISO_PATH" of="$TARGET" bs=4M status=progress oflag=sync conv=fsync
sync

ok "the $DISTRO_LABEL installer USB stick is ready on $TARGET"
echo
echo "Next, on the Mac:"
echo "  1. Plug the stick straight into the Mac (not a hub)."
echo "  2. Shut down. Hold Option (⌥) — Alt on a Windows keyboard — and press the power button."
echo "     Keep holding until the boot icons appear, then choose the orange 'EFI Boot'."
echo "  3. If the Mac goes straight to macOS, see $LOM_SITE/install-linux.html#no-startup-keys"
