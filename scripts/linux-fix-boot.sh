#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# linux-fix-boot.sh — run in the INSTALLED Linux (Ubuntu LTS or Rocky Linux
# 10+) on an Intel Mac, with sudo. Makes the Mac start straight into Linux:
#
#   • clears the Mac's saved "startup disk" (efi-boot-device). macOS Startup
#     Disk, or mac-startup-disk-boot.sh, stores it, and it overrides the boot
#     order: it's why the Mac keeps showing the USB stick's "EFI Boot" / GRUB
#     installer screen, or keeps starting macOS, after Linux is installed.
#     A backup copy is saved first.
#   • (re)installs the Linux boot entry if it's missing and puts it first.
#   • hides the GRUB menu (Ubuntu shows it for 30 s after any unclean
#     shutdown, and always when os-prober finds another system); hold Shift
#     or press Esc during start-up to see it.
#
#   sudo ./linux-fix-boot.sh               do all of the above
#   sudo ./linux-fix-boot.sh --menu 5      show the GRUB menu for 5 s instead
#   sudo ./linux-fix-boot.sh --refind      also install rEFInd: a menu to pick
#                                          macOS or Linux at every start-up
#   sudo ./linux-fix-boot.sh --macos-next  restart into macOS ONCE (for keyboards
#                                          the Mac doesn't detect at power-on)
#   sudo ./linux-fix-boot.sh --dry-run     show what it would do, change nothing
#
# To make macOS the default again later: in macOS, System Settings → General →
# Startup Disk → pick the macOS disk → Restart.

set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib-linux-on-mac.sh
. "$HERE/lib-linux-on-mac.sh"

DRY=no; MENU=hidden; REFIND=no; MACOS_NEXT=no
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY=yes ;;
    --menu) shift; MENU=${1:-}; case "$MENU" in ''|*[!0-9]*) die "--menu needs a number of seconds" ;; esac ;;
    --refind) REFIND=yes ;;
    --macos-next) MACOS_NEXT=yes ;;
    -h|--help) sed -n '6,29p' "$0"; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
  shift
done

run() { if [ "$DRY" = yes ]; then echo "  [dry run] $*"; else "$@"; fi; }

[ "$(uname -s)" = Linux ] || die "run this in the installed Linux, not macOS"
[ "$(id -u)" -eq 0 ] || die "run it with sudo: sudo $0 $*"
[ -d /sys/firmware/efi/efivars ] || die "this Linux didn't start in UEFI mode; can't change the boot settings"
vendor=$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || echo unknown)
case "$vendor" in *Apple*) ;; *) die "this isn't a Mac (vendor: $vendor); this script is for Macs only" ;; esac
if grep -qsE ' / (overlay|squashfs) ' /proc/mounts || [ -d /cdrom/casper ] || [ -d /run/initramfs/live ]; then
  die "you're in the live USB session. Install Linux first, restart into the INSTALLED Linux, then run this."
fi
. /etc/os-release
case " ${ID:-} ${ID_LIKE:-} " in
  *" ubuntu "*|*" debian "*) FAMILY=ubuntu ;;
  *" rhel "*|*" rocky "*|*" fedora "*|*" centos "*) FAMILY=rocky ;;
  *) die "unsupported distribution: ${PRETTY_NAME:-unknown}" ;;
esac

command -v efibootmgr >/dev/null 2>&1 || {
  step "Installing efibootmgr"
  if [ "$FAMILY" = ubuntu ]; then run apt-get install -y efibootmgr; else run dnf install -y efibootmgr; fi
}

if [ "$MACOS_NEXT" = yes ]; then
  mac=$(efibootmgr | grep -iE '^Boot[0-9A-F]{4}\*? .*(Mac ?OS|macOS)' | head -1 | sed -E 's/^Boot([0-9A-F]{4}).*/\1/')
  [ -n "$mac" ] || die "no macOS boot entry found. In macOS you can always pick the startup disk in System Settings → Startup Disk."
  run efibootmgr -n "$mac" >/dev/null
  ok "the next restart (only) goes to macOS (Boot$mac). Restart now: sudo reboot"
  exit 0
fi

echo "Linux-on-Mac: make this Mac start straight into ${PRETTY_NAME:-Linux}"

step "Current boot entries"
efibootmgr -v 2>/dev/null | sed 's/^/  /' || true

# The USB stick still plugged in? It isn't needed any more.
if lsblk -dno TRAN,RM 2>/dev/null | grep -qE '^usb +1'; then
  warn "a USB drive is plugged in. If it's the installer stick, remove it now."
fi

step "1. Clearing the Mac's saved startup disk (efi-boot-device)"
APPLE_GUID=7c436110-ab2a-4bbb-a880-fe41995c9f82
backup="/root/linux-on-mac-nvram-backup-$(date +%Y%m%d-%H%M%S)"
found=no
for v in efi-boot-device efi-boot-device-data efi-boot-next-data; do
  f="/sys/firmware/efi/efivars/$v-$APPLE_GUID"
  [ -e "$f" ] || continue
  found=yes
  echo "  found $v"
  if [ "$DRY" = no ]; then
    mkdir -p "$backup"
    cp "$f" "$backup/" 2>/dev/null || true
    chattr -i "$f" 2>/dev/null || true
    rm -f "$f" || warn "could not remove $v"
  else
    echo "  [dry run] back up and remove $f"
  fi
done
if [ "$found" = yes ]; then
  ok "cleared (backup in $backup). The firmware now follows the normal boot order."
else
  ok "no saved startup disk: nothing to clear"
fi

step "2. Making sure the Linux boot entry exists and is first"
if [ "$FAMILY" = ubuntu ]; then
  pattern='ubuntu'
else
  pattern='rocky|red hat|almalinux'
fi
entry=$(efibootmgr | grep -iE "^Boot[0-9A-F]{4}\*? .*($pattern)" | head -1 | sed -E 's/^Boot([0-9A-F]{4}).*/\1/')
if [ -z "$entry" ]; then
  warn "no Linux boot entry found: reinstalling the boot loader"
  esp=$(findmnt -no TARGET /boot/efi 2>/dev/null || true)
  [ -n "$esp" ] || die "/boot/efi isn't mounted; mount the EFI partition at /boot/efi and run this again"
  if [ "$FAMILY" = ubuntu ]; then
    run apt-get install -y --reinstall grub-efi-amd64 grub-efi-amd64-signed shim-signed
    run grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=ubuntu --recheck
  else
    src=$(findmnt -no SOURCE /boot/efi)
    disk="/dev/$(lsblk -no PKNAME "$src")"
    part=$(lsblk -no PARTN "$src" 2>/dev/null || cat "/sys/class/block/$(basename "$src")/partition")
    run dnf reinstall -y shim-x64 grub2-efi-x64
    run efibootmgr -c -d "$disk" -p "$part" -L "Rocky Linux" -l '\EFI\rocky\shimx64.efi'
  fi
  [ "$DRY" = yes ] || entry=$(efibootmgr | grep -iE "^Boot[0-9A-F]{4}\*? .*($pattern)" | head -1 | sed -E 's/^Boot([0-9A-F]{4}).*/\1/')
fi
if [ -n "$entry" ]; then
  order=$(efibootmgr | awk -F': ' '/^BootOrder/ {print $2}')
  rest=$(printf '%s' "$order" | tr ',' '\n' | grep -vx "$entry" | paste -sd, -)
  new="$entry${rest:+,$rest}"
  run efibootmgr -o "$new" >/dev/null
  ok "boot order: $new (Boot$entry = Linux first)"
  run efibootmgr -N >/dev/null 2>&1 || true   # clear any one-time BootNext
elif [ "$DRY" = no ]; then
  die "still no Linux boot entry; see the guide's troubleshooting section"
fi

step "3. GRUB menu: ${MENU}"
grubdef=/etc/default/grub
[ -f "$grubdef" ] || die "$grubdef not found"
[ "$DRY" = yes ] || cp "$grubdef" "$grubdef.linux-on-mac.bak"
setkv() { # setkv KEY VALUE — set or add KEY=VALUE in /etc/default/grub
  if [ "$DRY" = yes ]; then echo "  [dry run] $1=$2"; return; fi
  if grep -qE "^#?$1=" "$grubdef"; then sed -i -E "s|^#?$1=.*|$1=$2|" "$grubdef"; else echo "$1=$2" >> "$grubdef"; fi
}
if [ "$MENU" = hidden ]; then
  setkv GRUB_TIMEOUT_STYLE hidden
  setkv GRUB_TIMEOUT 0
  # When os-prober finds another system it forces the menu back on with a
  # countdown. macOS is reached with Option/Alt or Startup Disk, not GRUB.
  setkv GRUB_DISABLE_OS_PROBER true
else
  setkv GRUB_TIMEOUT_STYLE menu
  setkv GRUB_TIMEOUT "$MENU"
fi
if [ "$FAMILY" = ubuntu ]; then
  # Ubuntu shows the menu for 30 s after a failed/unclean boot: stop that too.
  if [ "$MENU" = hidden ]; then setkv GRUB_RECORDFAIL_TIMEOUT 0; else setkv GRUB_RECORDFAIL_TIMEOUT "$MENU"; fi
  run update-grub
else
  if [ "$MENU" = hidden ]; then run grub2-editenv - set menu_auto_hide=1; else run grub2-editenv - unset menu_auto_hide; fi
  run grub2-mkconfig -o /boot/grub2/grub.cfg
fi
ok "GRUB updated (backup: $grubdef.linux-on-mac.bak)"

if [ "$REFIND" = yes ]; then
  step "4. Installing rEFInd (a macOS / Linux menu at every start-up)"
  if [ "$FAMILY" = ubuntu ]; then
    run env DEBIAN_FRONTEND=noninteractive apt-get install -y refind
    run refind-install --yes
  else
    warn "rEFInd isn't in the Rocky Linux repositories: download the RPM from rodsbooks.com/refind and run: sudo dnf install ./refind-*.rpm"
  fi
fi

step "Result"
efibootmgr 2>/dev/null | sed 's/^/  /' || true
echo
ok "done. Remove any USB stick and restart: sudo reboot"
echo "  The Mac should now go straight into Linux."
echo "  If the grey Mac startup screen still appears: pick EFI Boot, hold Ctrl and press Enter"
echo "  (the arrow turns circular) to make it the Mac's default startup disk."
echo "  macOS: hold Option/Alt at power-on and pick the macOS disk (if your keyboard is detected then),"
echo "         or run this script with --refind for a menu every time."
