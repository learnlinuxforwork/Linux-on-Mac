#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# install-nixos.sh — Linux-on-Mac baseline: built-in speakers, NixOS 26.05.
#
# Copies nixos/mac-speakers.nix and our reviewed copy of the driver
# (vendor/snd_hda_macbookpro → /etc/nixos/mac-speakers-driver) to /etc/nixos,
# adds ./mac-speakers.nix to the
# imports in configuration.nix (backing it up first) and rebuilds. Run it as
# your normal user (it uses sudo), then reboot.
#   ./scripts/install-nixos.sh            install
#   ./scripts/install-nixos.sh --remove   remove it again

set -euo pipefail
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
MODULE="$HERE/../nixos/mac-speakers.nix"
DRIVER="$HERE/../vendor/snd_hda_macbookpro"
NIXOS_DIR=/etc/nixos
CONF="$NIXOS_DIR/configuration.nix"

die() { echo "error: $*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "run this as your normal user, without sudo"
# shellcheck disable=SC1091
. /etc/os-release
[ "${ID:-}" = nixos ] || die "this script is for NixOS. On Ubuntu, RHEL or Rocky run: sudo ./scripts/install-cs8409-driver.sh"
ver="${VERSION_ID:-0}"; major="${ver%%.*}"; minor="${ver#*.}"
if [ "$major" -lt 26 ] || { [ "$major" = 26 ] && [ "${minor%%.*}" -lt 5 ]; }; then
  die "NixOS 26.05 or newer is required (found ${VERSION_ID:-unknown})"
fi
[ -f "$CONF" ] || die "no $CONF: import nixos/mac-speakers.nix in your config by hand"
backup="$CONF.before-mac-speakers-$(date +%Y%m%d-%H%M%S)"

if [ "${1:-}" = --remove ]; then
  sudo cp "$CONF" "$backup"
  sudo sed -i 's# \./mac-speakers\.nix##' "$CONF"
  sudo nixos-rebuild switch
  sudo rm -f "$NIXOS_DIR/mac-speakers.nix"
  sudo rm -rf "$NIXOS_DIR/mac-speakers-driver"
  sudo rm -f "$NIXOS_DIR/mac-speakers-jacktbl-list.sed"
  echo "Removed. Reboot to go back to the stock driver:  sudo reboot"
  exit 0
fi

[ "$(uname -m)" = x86_64 ] \
  || die "this fix is for Intel Macs (x86_64) only; this is $(uname -m). Apple Silicon (M1 and later) Macs need Asahi Linux instead: https://asahilinux.org"
[ "$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)" = "Apple Inc." ] \
  || die "this is not Apple Mac hardware: Linux-on-Mac covers Apple Macs only"
grep -qs 'Cirrus Logic CS8409' /proc/asound/card*/codec#* \
  || die "no Cirrus Logic CS8409 audio chip found: this fix does not apply to this Mac"

[ -f "$DRIVER/UPSTREAM" ] || die "our copy of the driver is missing ($DRIVER): use the full linux-on-mac download"
sudo install -m 0644 "$MODULE" "$NIXOS_DIR/mac-speakers.nix"
sudo install -m 0644 "$HERE/driver-compat/jacktbl-list.sed" "$NIXOS_DIR/mac-speakers-jacktbl-list.sed"
sudo rm -rf "$NIXOS_DIR/mac-speakers-driver"
sudo cp -R "$DRIVER" "$NIXOS_DIR/mac-speakers-driver"
sudo chown -R root:root "$NIXOS_DIR/mac-speakers-driver"
sudo chmod -R go-w "$NIXOS_DIR/mac-speakers-driver"
sudo cp "$CONF" "$backup"
if ! grep -q '\./mac-speakers\.nix' "$CONF"; then
  grep -q '\./hardware-configuration\.nix' "$CONF" \
    || die "couldn't find ./hardware-configuration.nix in the imports of $CONF; add ./mac-speakers.nix there by hand"
  sudo sed -i '0,/\.\/hardware-configuration\.nix/s##./hardware-configuration.nix ./mac-speakers.nix#' "$CONF"
  echo "Added ./mac-speakers.nix to the imports in $CONF"
fi
[ -f "$NIXOS_DIR/flake.nix" ] && echo "Flake-based config: make sure your flake imports configuration.nix, and 'git add' mac-speakers.nix, mac-speakers-jacktbl-list.sed and mac-speakers-driver/."

if ! sudo nixos-rebuild switch; then
  sudo cp "$backup" "$CONF"
  die "nixos-rebuild failed; your previous configuration.nix was put back"
fi
echo
echo "Done. Reboot to load the driver:  sudo reboot"
echo "Then validate the baseline:       $HERE/validate-mac-audio.sh"
