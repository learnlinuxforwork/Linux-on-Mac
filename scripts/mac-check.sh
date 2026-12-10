#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# mac-check.sh — run in macOS Terminal. Read-only: checks whether this Mac can
# run Ubuntu LTS or Rocky Linux 10+, and whether it is ready for a dual boot.
# Changes nothing. No sudo needed.

set -u
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib-linux-on-mac.sh
. "$HERE/lib-linux-on-mac.sh"

[ "$(uname -s)" = Darwin ] || die "run this on the Mac, in macOS Terminal"

PROBLEMS=0
problem() { bad "$*"; PROBLEMS=$((PROBLEMS + 1)); }

echo "Linux-on-Mac: hardware and readiness check"

step "Mac model"
model=$(sysctl -n hw.model 2>/dev/null || echo unknown)
cpu=$(sysctl -n machdep.cpu.brand_string 2>/dev/null || echo unknown)
echo "  Model identifier: $model"
echo "  Processor:        $cpu"

if [ "$(uname -m)" = arm64 ] || sysctl -n hw.optional.arm64 2>/dev/null | grep -q 1; then
  problem "Apple Silicon (M-series) Mac: the Ubuntu and Rocky Linux x86-64 installers can't run on it."
  echo "    See Asahi Linux (asahilinux.org) for Linux on Apple Silicon. This guide is for Intel Macs."
  exit 1
fi

# Intel Macs from 2015 on. Model identifier -> first year.
family=$(printf '%s' "$model" | sed 's/[0-9].*//')
major=$(printf '%s' "$model" | sed 's/^[A-Za-z]*//; s/,.*//')
minor=$(printf '%s' "$model" | sed 's/.*,//')
case "$major" in ''|*[!0-9]*) major=0 ;; esac
case "$minor" in ''|*[!0-9]*) minor=0 ;; esac
supported=no
case "$family" in
  iMac)        [ "$major" -ge 16 ] && supported=yes ;;
  iMacPro)     supported=yes ;;
  MacBookPro)  { [ "$major" -ge 12 ] || { [ "$major" -eq 11 ] && [ "$minor" -ge 4 ]; }; } && supported=yes ;;
  MacBookAir)  [ "$major" -ge 7 ] && supported=yes ;;
  MacBook)     [ "$major" -ge 8 ] && supported=yes ;;
  Macmini)     [ "$major" -ge 8 ] && supported=yes ;;
  MacPro)      [ "$major" -ge 7 ] && supported=yes ;;
esac
if [ "$supported" = yes ]; then
  ok "Intel Mac from 2015 or later: covered by this guide"
else
  warn "older than 2015 (or unknown): Linux may still work, but this guide doesn't cover it"
fi

step "Apple T2 security chip"
t2=no
if system_profiler SPiBridgeDataType 2>/dev/null | grep -qi 'T2'; then t2=yes; fi
if [ "$t2" = yes ]; then
  warn "this Mac has a T2 chip (most 2018–2020 Intel Macs)."
  echo "    Extra steps: allow booting from external media in Startup Security Utility,"
  echo "    and use a T2-patched kernel (t2linux.org) for keyboard, trackpad, audio and Wi-Fi."
  echo "    Ubuntu has T2 images from the t2linux project. Rocky Linux has no T2 support."
else
  ok "no T2 chip: the stock Ubuntu / Rocky Linux installers boot without security changes"
fi

step "macOS"
echo "  $(sw_vers -productName 2>/dev/null) $(sw_vers -productVersion 2>/dev/null) ($(sw_vers -buildVersion 2>/dev/null))"
echo "  Keep macOS updated before you install Linux: macOS updates also update the Mac's firmware."

sip=$(csrutil status 2>/dev/null | sed 's/^System Integrity Protection status: //')
echo "  System Integrity Protection: ${sip:-unknown}"
echo "    (Leave it on. It's why 'bless --setBoot' and 'nvram' fail with 0xe00002e2 / 'not permitted'.)"

fv=$(fdesetup status 2>/dev/null || echo unknown)
case "$fv" in
  *"is On"*)  problem "FileVault is ON: turn it off (System Settings → Privacy & Security → FileVault) and wait for decryption to finish before resizing the disk" ;;
  *"is Off"*) ok "FileVault is off" ;;
  *)          warn "FileVault status unknown: $fv" ;;
esac

step "Startup disk"
store=$(diskutil info / 2>/dev/null | awk -F': *' '/APFS Physical Store/ {print $2; exit}')
if [ -z "$store" ]; then
  problem "could not find the APFS container for / (is macOS on APFS?)"
else
  echo "  macOS APFS container is on: $store"
  if diskutil info "$store" | grep -qE 'Solid State: *Yes'; then ok "it's an SSD"; else warn "not an SSD (hard drive): Linux will work, but slowly"; fi
  if diskutil apfs list 2>/dev/null | grep -qiE 'Fusion( Drive)?: *Yes'; then
    problem "Fusion Drive: Linux sees it as two disks. Install Linux on an external USB SSD instead (see the guide)."
  else
    ok "not a Fusion Drive"
  fi
  wholedisk=$(printf '%s' "$store" | sed 's/s[0-9]*$//')
  echo
  diskutil list "$wholedisk" | sed 's/^/  /'
  if diskutil list "$wholedisk" | grep -qE 'Microsoft Basic Data|Linux|Free Space|ExFAT|MS-DOS'; then
    ok "there's already a non-macOS partition or free space on this disk (space for Linux may already be made)"
  fi
  cap=$(diskutil info "$store" | awk -F'[()]' '/Disk Size/ {print $2; exit}' | awk '{print $1}')
  free=$(diskutil info / | awk -F'[()]' '/Container Free Space/ {print $2; exit}' | awk '{print $1}')
  if [ -n "$cap" ] && [ -n "$free" ]; then
    echo "  APFS container: $((cap / 1000000000)) GB, free inside it: $((free / 1000000000)) GB"
    if [ $((free / 1000000000)) -lt 60 ]; then
      problem "less than 60 GB free in macOS: free up space before making room for Linux"
    fi
  fi
fi

step "Startup keys"
echo "  To pick a USB stick at power-on, hold Option (⌥) — on a Windows keyboard, Alt."
echo "  If your keyboard isn't detected at startup (the Mac always boots macOS), see the guide:"
echo "  $LOM_SITE/install-linux.html#no-startup-keys"

echo
if [ "$PROBLEMS" -eq 0 ]; then
  ok "ready. Next: ./mac-prepare-disk.sh (dual boot) or ./mac-make-usb.sh (make the USB stick)"
else
  bad "$PROBLEMS problem(s) to fix first (see above)"
  exit 1
fi
