#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# install-linux-on-mac.sh — the step-by-step wizard. Run it in macOS Terminal
# on the Mac you want to put Linux on (Intel Mac, 2015 or later):
#
#   1. checks the Mac                     (mac-check.sh, read-only)
#   2. makes room next to macOS           (mac-prepare-disk.sh, optional)
#   3. downloads Ubuntu LTS or Rocky 10+, asks you to plug in a USB stick,
#      and writes the installer to it     (mac-make-usb.sh)
#   4. optional: makes the stick selectable in Startup Disk, for keyboards
#      the Mac doesn't detect at power-on (mac-startup-disk-boot.sh)
#   5. tells you exactly what to click in the Linux installer
#
# Every step that changes a disk shows what it will do and asks you to type a
# confirmation word first.

set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib-linux-on-mac.sh
. "$HERE/lib-linux-on-mac.sh"

[ "$(uname -s)" = Darwin ] || die "run this on the Mac, in macOS Terminal. On a Linux PC, use ./linux-make-usb.sh to make the stick."
[ "$(id -u)" -ne 0 ] || die "run it without sudo; it asks for your password when needed"

cat <<EOF
${C_B}Linux-on-Mac installer wizard${C_0}
Learn Linux for Work · $LOM_SITE

Before you start:
  • Back up the Mac (Time Machine or an external drive).
  • Plug in power, and Ethernet if you have it.
  • Have a USB stick of 16 GB or more that you can erase.
EOF
pause "Press Enter to start... "

step "Step 1 of 5: checking this Mac"
if ! "$HERE/mac-check.sh"; then
  echo
  yes_no "The check found problems. Continue anyway?" n || die "stopped. Fix the problems above and run the wizard again."
fi

step "Step 2 of 5: where should Linux go?"
echo "  1) Next to macOS on the internal disk (dual boot)       — recommended"
echo "  2) Linux only: the installer erases the whole internal disk (macOS is deleted)"
echo "  3) On a separate external SSD (Fusion Drive Macs, or to keep the internal disk untouched)"
echo "  4) I already made room for Linux"
LAYOUT=""
while [ -z "$LAYOUT" ]; do
  printf 'Choose 1–4: '; read -r p </dev/tty
  case "$p" in 1) LAYOUT=dual ;; 2) LAYOUT=only ;; 3) LAYOUT=external ;; 4) LAYOUT=ready ;; esac
done
if [ "$LAYOUT" = dual ]; then
  "$HERE/mac-prepare-disk.sh"
fi

step "Step 3 of 5: make the installer USB stick"
choose_distro
"$HERE/mac-make-usb.sh" "$DISTRO"
TARGET=$(diskutil list external physical | awk '/^\/dev\/disk[0-9]+/ {sub("/dev/", "", $1); d=$1} END {print d}')

step "Step 4 of 5: starting the Mac from the stick"
cat <<EOF
  Normal way: shut down, hold ${C_B}Option (⌥)${C_0} — ${C_B}Alt${C_0} on a Windows keyboard — press the
  power button, keep holding until the icons appear, choose the orange ${C_B}EFI Boot${C_0}.

  If the Mac ALWAYS goes straight to macOS, your keyboard isn't detected at
  power-on (common with gaming, wireless and some Windows keyboards). Either use
  a basic wired USB keyboard for this one boot, or let this wizard make the stick
  selectable in System Settings → Startup Disk (experimental).
EOF
if yes_no "Make the stick selectable in Startup Disk now?" n; then
  "$HERE/mac-startup-disk-boot.sh" "${TARGET:-}" || warn "that didn't work; use a keyboard the Mac detects at startup"
fi

step "Step 5 of 5: what to click in the installer"
if [ "$DISTRO" = ubuntu ]; then
  cat <<'EOF'
  Ubuntu installer:
   1. "Try or Install Ubuntu". If the screen goes black, restart, press e at the menu,
      add nomodeset after "quiet splash", press F10.
   2. Connect to the network. Tick "Install third-party software" and "media formats".
EOF
  case "$LAYOUT" in
    dual|ready) cat <<'EOF'
   3. Choose "Manual installation", then:
        • select the FREE SPACE (the size you gave Linux) → + → Ext4, mount point /
        • select the ~300 MB FAT32 EFI partition → Use as EFI System Partition,
          mount /boot/efi, Format UNTICKED
        • leave the APFS partition (macOS) alone
        • Boot loader device: the internal disk (e.g. /dev/sda or /dev/nvme0n1), not the USB
   4. On the summary, only the new Ext4 partition may be formatted. Then Install.
EOF
    ;;
    only) echo "   3. Choose \"Erase disk and install Ubuntu\" and pick the INTERNAL disk. macOS is deleted." ;;
    external) echo "   3. Choose \"Manual installation\", pick the EXTERNAL SSD: EFI partition (FAT32, 512 MB, /boot/efi) + Ext4 /. Boot loader: the external SSD." ;;
  esac
else
  cat <<'EOF'
  Rocky Linux installer (Anaconda):
   1. "Install Rocky Linux". If the screen goes black, restart, press e, add nomodeset
      to the linux line, press Ctrl+X.
   2. Installation Destination → select the disk → Storage Configuration: Custom → Done.
EOF
  case "$LAYOUT" in
    dual|ready) cat <<'EOF'
   3. Create, in the free space:  /boot 1 GiB (xfs),  / rest (xfs),  swap 4–8 GiB.
      Select the existing ~300 MB "EFI System Partition" → mount point /boot/efi,
      Reformat UNTICKED. Don't touch the APFS (macOS) partition.
      If Anaconda asks for a "Linux HFS+ ESP" (Mac EFI) partition, add one of 600 MiB.
   4. Accept Changes → Network & Host Name → turn on → Begin Installation.
EOF
    ;;
    only) echo "   3. Select the INTERNAL disk, Automatic, and \"Reclaim space\" → Delete all. macOS is deleted." ;;
    external) echo "   3. Select only the EXTERNAL SSD, Automatic. Leave the internal disk unticked." ;;
  esac
fi

cat <<EOF

  After the install:
   • Remove the USB stick when asked, then restart.
   • In Linux, get the scripts and run the post-install and boot fixes:
       curl -LO $LOM_SITE/downloads/linux-on-mac.tar.gz
       tar -xzf linux-on-mac.tar.gz && cd linux-on-mac/scripts
       sudo ./linux-postinstall.sh
       sudo ./linux-fix-boot.sh
     linux-fix-boot.sh makes the Mac start straight into Linux, with no USB/EFI Boot screen.

  Full guide: $LOM_SITE/install-linux.html
EOF
ok "wizard finished"
