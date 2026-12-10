#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# lib-linux-on-mac.sh — shared helpers for the Linux-on-Mac install scripts.
# Sourced by the other scripts; running it on its own does nothing.
#
# Works with the bash 3.2 that ships with macOS and with bash 5 on Linux.
#
# Supported distributions (LTS / enterprise releases only):
#   ubuntu  Ubuntu Desktop LTS  (default 26.04; set UBUNTU_LTS=YY.04, even YY)
#   rocky   Rocky Linux 10+     (default 10; set ROCKY_MAJOR=10 or higher,
#                                ROCKY_VARIANT=dvd|boot|minimal)

# shellcheck disable=SC2034  # variables are used by the scripts that source this file

LOM_SITE="https://mac.learnlinuxforwork.com"
UBUNTU_LTS="${UBUNTU_LTS:-26.04}"
ROCKY_MAJOR="${ROCKY_MAJOR:-10}"
ROCKY_VARIANT="${ROCKY_VARIANT:-dvd}"

if [ -t 1 ]; then
  C_G=$'\033[32m'; C_Y=$'\033[33m'; C_R=$'\033[31m'; C_B=$'\033[1m'; C_0=$'\033[0m'
else
  C_G=""; C_Y=""; C_R=""; C_B=""; C_0=""
fi

ok()   { printf '  %s✔%s %s\n' "$C_G" "$C_0" "$*"; }
warn() { printf '  %s!%s %s\n' "$C_Y" "$C_0" "$*"; }
bad()  { printf '  %s✘%s %s\n' "$C_R" "$C_0" "$*"; }
step() { printf '\n%s==> %s%s\n' "$C_B" "$*" "$C_0"; }
die()  { printf '%serror:%s %s\n' "$C_R" "$C_0" "$*" >&2; exit 1; }

# pause "message" — wait for Enter.
pause() { printf '%s' "${1:-Press Enter to continue...}"; read -r _ </dev/tty; }

# confirm_word WORD "question" — returns 0 only if the user types WORD exactly.
confirm_word() {
  local word=$1 question=$2 answer
  printf '%s\n  Type %s%s%s to continue, anything else to cancel: ' "$question" "$C_B" "$word" "$C_0"
  read -r answer </dev/tty
  [ "$answer" = "$word" ]
}

# yes_no "question" [default y|n] — returns 0 for yes.
yes_no() {
  local question=$1 def=${2:-n} answer hint="[y/N]"
  [ "$def" = y ] && hint="[Y/n]"
  printf '%s %s ' "$question" "$hint"
  read -r answer </dev/tty
  [ -z "$answer" ] && answer=$def
  case "$answer" in y|Y|yes|YES|Yes) return 0 ;; *) return 1 ;; esac
}

need() { command -v "$1" >/dev/null 2>&1 || die "missing command: $1"; }

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'
  else shasum -a 256 "$1" | awk '{print $1}'; fi
}

# choose_distro — sets DISTRO to ubuntu or rocky (asks if DISTRO is empty).
choose_distro() {
  if [ -n "${DISTRO:-}" ]; then
    case "$DISTRO" in ubuntu|rocky) return 0 ;; *) die "unknown distro '$DISTRO' (use ubuntu or rocky)" ;; esac
  fi
  echo
  echo "Which Linux do you want to install?"
  echo "  1) Ubuntu ${UBUNTU_LTS} LTS Desktop   (recommended: best Mac hardware support)"
  echo "  2) Rocky Linux ${ROCKY_MAJOR}           (enterprise / RHEL-compatible)"
  local pick
  while :; do
    printf 'Choose 1 or 2: '; read -r pick </dev/tty
    case "$pick" in 1) DISTRO=ubuntu; return 0 ;; 2) DISTRO=rocky; return 0 ;; esac
  done
}

# _validate_versions — only LTS / enterprise releases are allowed.
_validate_versions() {
  case "$UBUNTU_LTS" in
    [0-9][0-9].04) ;;
    *) die "UBUNTU_LTS='$UBUNTU_LTS' is not an LTS version (LTS releases are YY.04 with an even YY, e.g. 26.04)" ;;
  esac
  local yy=${UBUNTU_LTS%%.*}
  yy=${yy#0}
  [ $((yy % 2)) -eq 0 ] || die "Ubuntu $UBUNTU_LTS is not an LTS release; only LTS releases are supported"
  [ "$yy" -ge 26 ] || die "Ubuntu $UBUNTU_LTS is older than this guide supports (26.04 LTS or newer)"
  case "$ROCKY_MAJOR" in ''|*[!0-9]*) die "ROCKY_MAJOR must be a number" ;; esac
  [ "$ROCKY_MAJOR" -ge 10 ] || die "Rocky Linux $ROCKY_MAJOR is not supported (10 or higher only)"
  case "$ROCKY_VARIANT" in dvd|boot|minimal) ;; *) die "ROCKY_VARIANT must be dvd, boot or minimal" ;; esac
}

# resolve_iso — sets ISO_NAME, ISO_URL, ISO_SHA256, DISTRO_LABEL for $DISTRO,
# using the publisher's own checksum file (newest point release wins).
resolve_iso() {
  need curl
  _validate_versions
  local base sums
  case "$DISTRO" in
    ubuntu)
      base="https://releases.ubuntu.com/${UBUNTU_LTS}"
      sums=$(curl -fsSL "$base/SHA256SUMS") || die "could not download $base/SHA256SUMS"
      # lines look like: <sha256> *ubuntu-26.04.1-desktop-amd64.iso
      local line
      line=$(printf '%s\n' "$sums" | awk -v v="$UBUNTU_LTS" '
        { name=$2; sub(/^\*/, "", name)
          pre="ubuntu-" v
          if (index(name, pre) != 1 || name !~ /-desktop-amd64\.iso$/) next
          rest=substr(name, length(pre) + 1); sub(/-desktop-amd64\.iso$/, "", rest)
          if (rest == "") p=0; else if (rest ~ /^\.[0-9]+$/) p=substr(rest, 2) + 0; else next
          if (best == "" || p > bp) { best=$1 " " name; bp=p } }
        END { print best }')
      [ -n "$line" ] || die "no Ubuntu $UBUNTU_LTS desktop ISO listed in $base/SHA256SUMS"
      ISO_SHA256=${line%% *}; ISO_NAME=${line#* }
      ISO_URL="$base/$ISO_NAME"
      DISTRO_LABEL="Ubuntu ${UBUNTU_LTS} LTS"
      ;;
    rocky)
      base="https://download.rockylinux.org/pub/rocky/${ROCKY_MAJOR}/isos/x86_64"
      sums=$(curl -fsSL "$base/CHECKSUM") || die "could not download $base/CHECKSUM"
      # accepts BSD style:  SHA256 (Rocky-10.1-x86_64-dvd1.iso) = <sha256>
      #        and GNU style: <sha256>  Rocky-10.1-x86_64-dvd1.iso
      local line
      line=$(printf '%s\n' "$sums" | awk -v m="$ROCKY_MAJOR" -v var="$ROCKY_VARIANT" '
        /^SHA256 \(/ { name=$2; gsub(/[()]/, "", name); h=$4 }
        length($1) == 64 && $1 ~ /^[0-9a-f]+$/ && NF >= 2 { h=$1; name=$2; sub(/^\*/, "", name) }
        name != "" {
          pre="Rocky-" m "."
          if (index(name, pre) == 1 && name ~ ("-x86_64-" var "[0-9]*\\.iso$")) {
            minor=substr(name, length(pre) + 1); sub(/-.*/, "", minor)
            if (minor ~ /^[0-9]+$/ && (best == "" || minor + 0 > bm)) { best=h " " name; bm=minor + 0 }
          }
          name=""
        }
        END { print best }')
      [ -n "$line" ] || die "no Rocky Linux $ROCKY_MAJOR $ROCKY_VARIANT ISO listed in $base/CHECKSUM"
      ISO_SHA256=${line%% *}; ISO_NAME=${line#* }
      ISO_URL="$base/$ISO_NAME"
      DISTRO_LABEL="Rocky Linux ${ISO_NAME#Rocky-}"; DISTRO_LABEL=${DISTRO_LABEL%%-x86_64*}
      ;;
    *) die "resolve_iso: DISTRO not set" ;;
  esac
  case "$ISO_SHA256" in
    *[!0-9a-f]*|'') die "checksum for $ISO_NAME looks wrong: '$ISO_SHA256'" ;;
  esac
  [ ${#ISO_SHA256} -eq 64 ] || die "checksum for $ISO_NAME looks wrong: '$ISO_SHA256'"
}

# download_iso DIR — downloads ISO_URL into DIR (resumes), verifies SHA-256,
# sets ISO_PATH. Skips the download when a verified copy is already there.
download_iso() {
  local dir=$1
  mkdir -p "$dir"
  ISO_PATH="$dir/$ISO_NAME"
  if [ -f "$ISO_PATH" ] && [ "$(sha256_of "$ISO_PATH")" = "$ISO_SHA256" ]; then
    ok "already downloaded and verified: $ISO_PATH"
    return 0
  fi
  step "Downloading $ISO_NAME"
  echo "  from $ISO_URL"
  curl -fL --retry 3 -C - -o "$ISO_PATH" "$ISO_URL" || die "download failed (run the script again to resume)"
  step "Checking the SHA-256 checksum"
  local got
  got=$(sha256_of "$ISO_PATH")
  if [ "$got" != "$ISO_SHA256" ]; then
    rm -f "$ISO_PATH"
    die "checksum mismatch for $ISO_NAME (expected $ISO_SHA256, got $got). The file was deleted; run the script again."
  fi
  ok "checksum matches the publisher's: $ISO_SHA256"
}

# use_local_iso PATH — use an ISO the user already has (no checksum available).
use_local_iso() {
  [ -f "$1" ] || die "no such file: $1"
  ISO_PATH=$1; ISO_NAME=$(basename "$1"); ISO_SHA256=""
  case "$ISO_NAME" in
    ubuntu-*) DISTRO_LABEL="Ubuntu (local ISO)"; DISTRO=${DISTRO:-ubuntu} ;;
    Rocky-*)  DISTRO_LABEL="Rocky Linux (local ISO)"; DISTRO=${DISTRO:-rocky} ;;
    *) DISTRO_LABEL="local ISO" ;;
  esac
  warn "using a local ISO: its checksum is not checked by this script; verify it yourself"
}

file_size_bytes() {
  if stat -c %s "$1" >/dev/null 2>&1; then stat -c %s "$1"; else stat -f %z "$1"; fi
}
