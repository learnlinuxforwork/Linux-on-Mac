#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# uninstall-cs8409-driver.sh — remove the Apple CS8409 DKMS driver and restore
# the stock kernel module. Run with sudo. Reboot afterwards.

set -euo pipefail

DEST="/opt/snd_hda_macbookpro"

[ "$(id -u)" -eq 0 ] || { echo "error: run this with sudo: sudo $0" >&2; exit 1; }
[ -x "$DEST/install.cirrus.driver.sh" ] || { echo "error: $DEST not found: nothing to uninstall" >&2; exit 1; }

cd "$DEST"
./install.cirrus.driver.sh -r

echo
echo "Driver removed and the original module restored. Reboot:  sudo reboot"
echo "To also delete the source folder afterwards:             sudo rm -r $DEST"
