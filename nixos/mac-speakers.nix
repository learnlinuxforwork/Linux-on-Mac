# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC - Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# Linux-on-Mac for NixOS 26.05: built-in speakers on Intel iMacs and MacBook Pros
# with the Cirrus CS8409 chip (iMac 18,x / 19,1, MacBook Pro 13,x / 14,x).
#
# NixOS has no DKMS, so this module builds the reviewed driver
# (davidjo/snd_hda_macbookpro, commit 1931615, from our own copy of it in
# ./mac-speakers-driver) against your running kernel's
# own source, the same way the driver's installer does on other systems, and
# adds it with boot.extraModulePackages. Rebuilds happen automatically when
# the kernel changes.
#
# scripts/install-nixos.sh copies this file to /etc/nixos/mac-speakers.nix and
# vendor/snd_hda_macbookpro to /etc/nixos/mac-speakers-driver (and
# scripts/driver-compat/jacktbl-list.sed to mac-speakers-jacktbl-list.sed), and adds
# ./mac-speakers.nix to the imports in configuration.nix.
{ config, lib, pkgs, ... }:

let
  kernel = config.boot.kernelPackages.kernel;

  # Our unmodified, reviewed copy of davidjo/snd_hda_macbookpro (upstream
  # commit 1931615d723899f64b352e9e7ed2368c21c49728, reviewed 2026-11-14,
  # GPL-2.0), from vendor/snd_hda_macbookpro in Linux-on-Mac. install-nixos.sh
  # copies it next to this file. Nothing is fetched from the upstream repository.
  driverSrc = ./mac-speakers-driver;

  snd-hda-macbookpro = pkgs.stdenv.mkDerivation {
    pname = "snd-hda-macbookpro";
    version = "1931615-${kernel.version}";
    src = driverSrc;

    nativeBuildInputs = kernel.moduleBuildDependencies;

    # The same steps as the driver's install.cirrus.driver.sh (kernel 6.17+):
    # take sound/hda from the kernel source, swap in the driver's Makefiles and
    # Apple headers, apply its two patches, and build the one module.
    buildPhase = ''
      runHook preBuild
      mkdir -p build
      tar -xf ${kernel.src} -C build --strip-components=2 --wildcards '*/sound/hda/*'
      hda=build/hda
      for m in "" common/ codecs/ codecs/cirrus/; do mv "$hda/''${m}Makefile" "$hda/''${m}Makefile.orig"; done
      cp makefiles/Makefile        $hda/Makefile
      cp makefiles/Makefile_common $hda/common/Makefile
      cp makefiles/Makefile_codecs $hda/codecs/Makefile
      cp makefiles/Makefile_cirrus $hda/codecs/cirrus/Makefile
      for h in cirrus_apple.h patch_cirrus_boot84.h patch_cirrus_new84.h \
               patch_cirrus_real84.h patch_cirrus_hda_generic_copy.h patch_cirrus_real84_i2c.h; do
        cp patch_cirrus/$h $hda/codecs/cirrus/
      done
      (cd $hda && patch -p1 < ../../patch_cs8409.c.diff && patch -p1 < ../../patch_cs8409.h.diff)
      # Kernels with a linked-list jack table (6.18.60+, 7.4+): adapt the driver.
      if grep -q jacktbl_used ${kernel.dev}/lib/modules/${kernel.modDirVersion}/source/include/sound/hda_codec.h; then
        sed -i -f ${./mac-speakers-jacktbl-list.sed} $hda/codecs/cirrus/cirrus_apple.h
      fi
      make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
        M=$PWD/$hda \
        CFLAGS_MODULE="-DAPPLE_PINSENSE_FIXUP -DAPPLE_CODECS -DCONFIG_SND_HDA_RECONFIG=1 -Wno-unused-variable -Wno-unused-function" \
        modules
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      ko=$(find build/hda -name 'snd-hda-codec-cs8409.ko*' | head -1)
      [ -n "$ko" ] || { echo "the driver module wasn't built"; exit 1; }
      install -Dm444 "$ko" "$out/lib/modules/${kernel.modDirVersion}/updates/$(basename "$ko")"
      # Make this module win over the kernel's own snd-hda-codec-cs8409.
      mkdir -p $out/etc/depmod.d
      echo "override snd_hda_codec_cs8409 * updates" > $out/etc/depmod.d/snd-hda-macbookpro.conf
      runHook postInstall
    '';

    meta = {
      description = "Apple CS8409 speaker driver (davidjo/snd_hda_macbookpro), built for this kernel";
      license = lib.licenses.gpl2Only;
      platforms = [ "x86_64-linux" ];
    };
  };
in
{
  assertions = [
    {
      assertion = pkgs.stdenv.hostPlatform.isx86_64;
      message = ''
        Linux-on-Mac speakers are for Intel Macs (x86_64) only. Apple Silicon
        (M1 and later) Macs need Asahi Linux instead: https://asahilinux.org
      '';
    }
    {
      assertion = lib.versionAtLeast kernel.version "6.17";
      message = ''
        Linux-on-Mac speakers need kernel 6.17 or newer (this system uses ${kernel.version}).
        Add this to configuration.nix:  boot.kernelPackages = pkgs.linuxPackages_latest;
      '';
    }
  ];

  boot.extraModulePackages = [ snd-hda-macbookpro ];

  # Tools to check the speakers: speaker-test (alsa-utils) and wpctl (WirePlumber).
  environment.systemPackages = with pkgs; [ alsa-utils wireplumber ];
}
