#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# check-upstream-cs8409.sh — read-only. Compares our vendored copy of the
# CS8409 driver (vendor/snd_hda_macbookpro) with davidjo/snd_hda_macbookpro
# upstream, so changes can be reviewed and reconciled. Never installs anything
# and never changes our copy.
#
#   ./check-upstream-cs8409.sh          exit 0: up to date, 10: upstream has new commits
#   ./check-upstream-cs8409.sh --diff   also list the new commits and show the code diff
#
# Exit 2 means upstream couldn't be reached (offline is fine: our copy still works).

set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib-linux-on-mac.sh
. "$HERE/lib-linux-on-mac.sh"

DIFF=no
[ "${1:-}" = --diff ] && DIFF=yes

VENDOR="$HERE/../vendor/snd_hda_macbookpro"
[ -f "$VENDOR/UPSTREAM" ] || die "vendored driver not found at $VENDOR"
UPSTREAM_URL=$(awk -F= '/^UPSTREAM_URL=/ {print $2}' "$VENDOR/UPSTREAM")
UPSTREAM_BRANCH=$(awk -F= '/^UPSTREAM_BRANCH=/ {print $2}' "$VENDOR/UPSTREAM")
PINNED=$(awk -F= '/^UPSTREAM_COMMIT=/ {print $2}' "$VENDOR/UPSTREAM")
need git

echo "Our copy:  ${PINNED:0:7}  (vendor/snd_hda_macbookpro)"
head=$(git ls-remote "$UPSTREAM_URL" "refs/heads/$UPSTREAM_BRANCH" 2>/dev/null | awk '{print $1}') || true
if [ -z "$head" ]; then
  warn "couldn't reach $UPSTREAM_URL: skipping the upstream check"
  exit 2
fi
echo "Upstream:  ${head:0:7}  ($UPSTREAM_URL, $UPSTREAM_BRANCH)"

if [ "$head" = "$PINNED" ]; then
  ok "our copy matches upstream: nothing to reconcile"
  exit 0
fi

warn "upstream has changed since our reviewed copy."
echo "    Compare: ${UPSTREAM_URL%.git}/compare/${PINNED:0:12}...${head:0:12}"
echo "    We keep installing OUR reviewed copy until the changes are reviewed and merged"
echo "    (see vendor/README.md → Taking an upstream update)."

if [ "$DIFF" = yes ]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  git clone --quiet --filter=blob:none "$UPSTREAM_URL" "$tmp/up"
  step "New upstream commits"
  git -C "$tmp/up" log --oneline "$PINNED..$head" || warn "our pinned commit isn't in upstream history (force-push?): review everything"
  step "Code changes since our copy (excluding tests/*.wav)"
  mkdir "$tmp/new"
  git -C "$tmp/up" archive "$head" | tar -x -C "$tmp/new"
  rm -f "$tmp"/new/tests/*.wav
  diff -ru --exclude=UPSTREAM "$VENDOR" "$tmp/new" || true
fi
exit 10
