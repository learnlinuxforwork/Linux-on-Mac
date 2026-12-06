#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# mac-startup-disk-boot.sh — EXPERIMENTAL. For Macs whose keyboard isn't
# detected at power-on, so holding Option/Alt never shows the boot menu.
#
# With System Integrity Protection on, `bless --setBoot` and `nvram` are
# blocked (0xe00002e2 / "not permitted"), but System Settings → Startup Disk
# is still allowed to change the startup disk. This script makes the Linux USB
# stick show up there: it adds a small Mac-format (HFS+) partition to the stick
# holding a copy of the stick's own GRUB boot loader, and blesses it.
#
#   ./mac-startup-disk-boot.sh disk2
#
# Only the USB stick is changed. Tested with the Ubuntu stick layout (GPT with
# a spare partition); Rocky Linux sticks may not have room for the extra
# partition. If it doesn't appear in Startup Disk, use a keyboard the Mac
# detects at startup (any basic wired USB keyboard) instead.
#
# AFTER INSTALLING LINUX: the Mac will keep starting from this stick. Remove
# the stick and run linux-fix-boot.sh in Linux (or pick the internal disk in
# macOS Startup Disk).

set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib-linux-on-mac.sh
. "$HERE/lib-linux-on-mac.sh"

[ "$(uname -s)" = Darwin ] || die "run this on the Mac, in macOS Terminal"
[ "$(id -u)" -ne 0 ] || die "run it without sudo; it asks for your password when needed"
if system_profiler SPiBridgeDataType 2>/dev/null | grep -qi T2; then
  die "this Mac has a T2 chip: use Startup Security Utility in Recovery instead (see the guide)"
fi

LABEL="LOMBOOT"
TARGET=${1:-}
if [ -z "$TARGET" ]; then
  disks=$(diskutil list external physical | awk '/^\/dev\/disk[0-9]+/ {sub("/dev/", "", $1); print $1}')
  [ "$(printf '%s\n' "$disks" | grep -c .)" -eq 1 ] || die "give the USB disk, e.g.: $0 disk2  (external disks: $(printf "%s " $disks))"
  TARGET=$disks
fi
TARGET=${TARGET#/dev/}
info=$(diskutil info "$TARGET") || die "no such disk: $TARGET"
printf '%s\n' "$info" | grep -qE 'Internal: *No|Device Location: *External' || die "$TARGET is not external: refusing"
printf '%s\n' "$info" | grep -qE 'Whole: *Yes' || die "give the whole disk (e.g. disk2), not a partition"

echo "Linux-on-Mac: make the USB stick selectable in Startup Disk (EXPERIMENTAL)"
step "USB stick $TARGET"
layout=$(diskutil list "$TARGET")
printf '%s\n' "$layout" | sed 's/^/  /'

esp=$(printf '%s\n' "$layout" | awk '$2 ~ /^EFI$/ || $2 ~ /^EFI_/ || /EFI ESP|EFI EFI/ {print $NF; exit}')
[ -n "$esp" ] || die "no EFI partition found on $TARGET: is it a Linux installer stick made with mac-make-usb.sh?"
ok "EFI boot partition: $esp"

# Find or make the HFS+ partition.
hfs=$(printf '%s\n' "$layout" | awk -v l="$LABEL" '$0 ~ l {print $NF; exit}')
if [ -z "$hfs" ]; then
  spare=$(printf '%s\n' "$layout" | awk '/Linux Filesystem/ && $1 !~ /^1:/ {print $NF; exit}')
  if [ -n "$spare" ]; then
    echo
    echo "  $spare is a spare 'Linux Filesystem' partition on the stick (not the installer itself)."
    confirm_word ERASE "Erase $spare (on the USB stick only) and reuse it as $LABEL?" || die "cancelled: nothing changed"
    sudo diskutil eraseVolume JHFS+ "$LABEL" "$spare"
    hfs=$spare
  else
    last=$(printf '%s\n' "$layout" | awk '/^ +[0-9]+:/ {id=$NF} END {print id}')
    echo
    echo "  Adding a new $LABEL partition after $last, in the stick's empty space."
    confirm_word ADD "This changes the USB stick's partition table only. Continue?" || die "cancelled: nothing changed"
    sudo diskutil addPartition "$last" JHFS+ "$LABEL" 0 \
      || die "macOS couldn't add a partition to this stick (common with Rocky Linux sticks). Use a keyboard the Mac detects at startup instead."
    hfs=$(diskutil list "$TARGET" | awk -v l="$LABEL" '$0 ~ l {print $NF; exit}')
  fi
fi
[ -n "$hfs" ] || die "could not find the $LABEL partition"
diskutil mount "$hfs" >/dev/null 2>&1 || sudo diskutil mount "$hfs" >/dev/null
vol=$(diskutil info "$hfs" | awk -F': *' '/Mount Point/ {print $2; exit}')
[ -d "$vol" ] || die "could not mount $hfs"
ok "$LABEL partition: $hfs at $vol"

sudo diskutil mount "$esp" >/dev/null
espdir=$(diskutil info "$esp" | awk -F': *' '/Mount Point/ {print $2; exit}')
[ -d "$espdir" ] || die "could not mount the EFI partition $esp"
bootdir=$(find "$espdir" -maxdepth 2 -type d -ipath '*/efi/boot' | head -1)
[ -n "$bootdir" ] || die "no EFI/BOOT folder on $esp"
loader=$(find "$bootdir" -maxdepth 1 -type f -iname 'grubx64.efi' | head -1)
[ -n "$loader" ] || loader=$(find "$bootdir" -maxdepth 1 -type f -iname 'bootx64.efi' | head -1)
[ -n "$loader" ] || die "no GRUB boot loader in $bootdir"
ok "boot loader: $loader"

step "Copying the boot loader into a Mac-style startup folder"
cs="$vol/System/Library/CoreServices"
sudo mkdir -p "$cs"
# copy the whole EFI/BOOT folder (Rocky's GRUB reads grub.cfg next to itself)
sudo cp -R "$bootdir"/. "$cs"/
sudo cp "$loader" "$cs/boot.efi"
sudo tee "$cs/SystemVersion.plist" >/dev/null <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>ProductName</key><string>Linux Installer</string>
  <key>ProductVersion</key><string>1.0</string>
  <key>ProductUserVisibleVersion</key><string>1.0</string>
  <key>ProductBuildVersion</key><string>LOM1</string>
</dict>
</plist>
EOF
sudo diskutil unmount "$esp" >/dev/null 2>&1 || true

step "Blessing the startup folder (this is allowed with SIP on; --setBoot is not used)"
sudo bless --folder "$cs" --file "$cs/boot.efi" --label "Linux Installer"
ok "done"

step "Choose it in Startup Disk"
open "x-apple.systempreferences:com.apple.Startup-Disk-Settings.extension" 2>/dev/null \
  || open "/System/Library/PreferencePanes/StartupDisk.prefPane" 2>/dev/null || true
echo "  In System Settings → General → Startup Disk:"
echo "    • if '$LABEL' or 'Linux Installer' appears, select it, enter your password, click Restart."
echo "    • the installer menu starts on its own after a few seconds: no keys needed."
echo "    • if it doesn't appear, this Mac won't accept it: use a keyboard the Mac detects at startup."
echo
warn "after Linux is installed, REMOVE the stick and run in Linux:  sudo ./linux-fix-boot.sh"
echo "    Otherwise the Mac keeps trying to start from the stick."
