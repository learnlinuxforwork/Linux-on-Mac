#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC - Learn Linux for Work
#
# Linux-on-Mac DKMS pre-build step. install-cs8409-driver.sh copies this into
# /opt/snd_hda_macbookpro and points dkms.conf's PRE_BUILD at it. DKMS runs it
# in the build folder (a copy of the driver) before every build, including the
# automatic rebuilds after kernel updates. It prepares build/hda:
#   - Ubuntu: with the driver's own install.cirrus.driver.sh, unchanged.
#   - RHEL / Rocky: from Red Hat's own kernel source, saved in kernel-source/
#     by the installer. Red Hat's 6.12 kernels already carry the newer (6.17+)
#     sound/hda code, so the driver's 6.17+ steps are the ones that fit.
# Then it adapts the driver to what the kernel's headers show: the 6.17+ HDA
# interface on kernels that report an older version (Red Hat), and the
# linked-list jack table (jacktbl-list.sed) on 6.18.60+ and 7.4+.
set -euo pipefail
k=""
while [ $# -gt 0 ]; do
  case "$1" in -k|--kernel) k="${2:-}"; shift ;; esac
  shift
done
k="${k:-$(uname -r)}"

if compgen -G "kernel-source/sound-hda-*.tar.xz" >/dev/null; then
  src="kernel-source/sound-hda-$k.tar.xz"
  if [ ! -f "$src" ]; then
    src=$(ls -t kernel-source/sound-hda-*.tar.xz | head -1)
    echo "Linux-on-Mac: no saved kernel source for $k; using $src."
    echo "Linux-on-Mac: rerun scripts/install-cs8409-driver.sh after booting the new kernel."
  fi
  hda=build/hda
  rm -rf build
  mkdir -p "$hda"
  tar -xJf "$src" -C "$hda"
  cp makefiles/Makefile        "$hda/Makefile"
  cp makefiles/Makefile_common "$hda/common/Makefile"
  cp makefiles/Makefile_codecs "$hda/codecs/Makefile"
  cp makefiles/Makefile_cirrus "$hda/codecs/cirrus/Makefile"
  for h in cirrus_apple.h patch_cirrus_boot84.h patch_cirrus_new84.h \
           patch_cirrus_real84.h patch_cirrus_hda_generic_copy.h patch_cirrus_real84_i2c.h; do
    cp "patch_cirrus/$h" "$hda/codecs/cirrus/"
  done
  (cd "$hda" && patch -p1 < ../../patch_cs8409.c.diff && patch -p1 < ../../patch_cs8409.h.diff)
else
  ./install.cirrus.driver.sh -k "$k" --dkms
fi

hdr="/lib/modules/$k/build/include/sound/hda_codec.h"
# Red Hat's 6.12 kernels have the 6.17+ HDA interface (no codec->patch_ops), but
# report 6.12, so the driver's two "kernel 6.17 or newer" checks pick the old
# code. Decide by what the kernel actually has, not by its version number.
if [ -f "$hdr" ] && ! grep -q patch_ops "$hdr"; then
  sed -i 's/LINUX_VERSION_CODE >= KERNEL_VERSION(6, 17, 0)/1 \/* Linux-on-Mac: kernel has the 6.17+ HDA interface *\//' \
    build/hda/codecs/cirrus/cirrus_apple.h
fi

if grep -q jacktbl_used "$hdr" 2>/dev/null; then
  echo "Linux-on-Mac: kernel $k uses a linked-list jack table; adapting the driver."
  sed -i -f jacktbl-list.sed build/hda/codecs/cirrus/cirrus_apple.h
fi
