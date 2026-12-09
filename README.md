# Linux-on-Mac

Guides and scripts for running Linux on Apple Intel Macs (2015 and later): install **Ubuntu LTS** or **Rocky Linux 10+** with a step-by-step wizard, then fix the Mac hardware.
Each guide covers how to diagnose a problem, the fix, how to check the fix worked, and how to undo it.

**Public site:** [mac.learnlinuxforwork.com](https://mac.learnlinuxforwork.com). It has the full guide, and anyone can download the scripts and use them under the AGPL. This repository is public: [fork it](https://github.com/learnlinuxforwork/Linux-on-Mac/fork) to make your own copy. GitHub Pages publishes only `site/`, `scripts/`, `guides/`, `vendor/` and `LICENSE` ([`pages.yml`](.github/workflows/pages.yml)).

## 📜 License and terms

> [!NOTE]
> **This repository is public.** Download it, or [fork it](https://github.com/learnlinuxforwork/Linux-on-Mac/fork) to make your own copy on GitHub.
> Questions: contact **Shea's Tech** at [school@sheastech.io](mailto:school@sheastech.io).
>
> - **License:** [GNU AGPL v3.0 or later](LICENSE).
> - **Terms and conditions:** by using this project you agree to the [Learn Linux for Work terms](https://learnlinuxforwork.com/terms).
> - **Support:** [Support Learn Linux for Work](https://pay.sheastech.io/b/aEU039dindBv6UU14l). An open source project of Shea's Tech, LLC.
> - **Links:** [Learn Linux for Work Linktree](https://linktr.ee/learnlinuxforwork) · [Shea's Tech Linktree](https://linktr.ee/sheastech)

---

## Guides

| Guide | Problem | Macs | Status |
|---|---|---|---|
| [Install Ubuntu LTS or Rocky Linux on an Intel Mac](guides/install-linux-on-mac.md) ([web](https://mac.learnlinuxforwork.com/install-linux.html)) | Dual boot or Linux-only install, USB installer, keyboards not detected at power-on, the EFI Boot screen after install | Intel Macs 2015+ (T2 Macs: advanced) | 🧪 Steps confirmed by hand on iMac 18,2; scripts not yet run end to end on hardware |
| [iMac and MacBook Pro speakers (Cirrus CS8409)](guides/imac-cs8409-audio.md) | No sound from the built-in speakers, even though Linux shows an output device and nothing is muted | iMac 18,x / 19,1, MacBook Pro 13,x / 14,x | ✅ Tested on iMac 18,2 with Ubuntu 26.04 LTS, kernel 7.0 |

## Quick start

On the Mac, in macOS Terminal:

```bash
curl -LO https://mac.learnlinuxforwork.com/downloads/linux-on-mac.tar.gz
tar -xzf linux-on-mac.tar.gz && cd linux-on-mac/scripts
./install-linux-on-mac.sh
```

Supported releases: **Ubuntu LTS only** (26.04 by default; `UBUNTU_LTS=YY.04` for a later LTS, and non-LTS versions are refused) and **Rocky Linux 10 or higher** (`ROCKY_MAJOR`, `ROCKY_VARIANT=dvd|boot|minimal`). ISOs are found in the publisher's checksum file and checked against its SHA-256.

## Scripts

### Install Linux

| Script | Runs on | What it does |
|---|---|---|
| [`install-linux-on-mac.sh`](scripts/install-linux-on-mac.sh) | macOS | **The wizard.** Runs the steps below in order and tells you what to click in the installer |
| [`mac-check.sh`](scripts/mac-check.sh) | macOS | Read-only: model, Apple Silicon/T2, FileVault, SIP, Fusion Drive, free space |
| [`mac-prepare-disk.sh`](scripts/mac-prepare-disk.sh) | macOS | Shrinks the macOS APFS container and leaves empty space for Linux. `--dry-run`; asks you to type `RESIZE` |
| [`mac-make-usb.sh`](scripts/mac-make-usb.sh) | macOS | Downloads and verifies the ISO, **prompts you to insert a USB stick**, detects it, refuses internal disks, writes it with `dd` |
| [`linux-make-usb.sh`](scripts/linux-make-usb.sh) | Any Linux PC | The same, using `lsblk` |
| [`mac-startup-disk-boot.sh`](scripts/mac-startup-disk-boot.sh) | macOS | **Experimental.** Makes the stick selectable in System Settings → Startup Disk, for keyboards the firmware doesn't detect (SIP blocks `bless --setBoot` and `nvram`) |
| [`linux-postinstall.sh`](scripts/linux-postinstall.sh) | Installed Linux | Updates, firmware, `mbpfan`, Broadcom `wl` Wi-Fi where needed, FaceTime/CS8409 checks. `sudo` |
| [`linux-fix-boot.sh`](scripts/linux-fix-boot.sh) | Installed Linux | Start straight into Linux: clears the Mac's saved startup disk (`efi-boot-device`, backed up first), puts Linux first in `efibootmgr`, hides the GRUB menu. `--macos-next`, `--refind`, `--menu N`, `--dry-run`. `sudo` |
| [`lib-linux-on-mac.sh`](scripts/lib-linux-on-mac.sh) | — | Shared helpers (bash 3.2 compatible for macOS) |

### Speakers (CS8409)

| Script | What it does |
|---|---|
| [`scripts/validate-mac-audio.sh`](scripts/validate-mac-audio.sh) | Validates the Mac against the audio baseline: Apple hardware, supported model and chip, supported OS, driver active. PASS/FAIL lines, read-only |
| [`scripts/install-cs8409-driver.sh`](scripts/install-cs8409-driver.sh) | Installs **our vendored copy** of the driver (upstream commit `1931615`) into root-owned `/opt` on Ubuntu, Apple hardware only. Never clones upstream. Run with `sudo` |
| [`scripts/uninstall-cs8409-driver.sh`](scripts/uninstall-cs8409-driver.sh) | Removes the driver and restores the stock module. Run with `sudo` |
| [`scripts/check-upstream-cs8409.sh`](scripts/check-upstream-cs8409.sh) | Read-only: compares our copy with upstream; `--diff` shows new commits and code changes |

## Vendored code

All code our scripts run comes from this repository, served from mac.learnlinuxforwork.com.

| Folder | Upstream | Commit | License |
|---|---|---|---|
| [`vendor/snd_hda_macbookpro`](vendor/snd_hda_macbookpro) | [davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro) | `1931615` (2026-11-14) | GPL-2.0 (its own license) |

The [`upstream-check`](.github/workflows/upstream-check.yml) workflow runs weekly and opens an issue when upstream has new commits. Review them, then follow [vendor/README.md](vendor/README.md) to update our copy.

## Tested on

| Machine | Operating system | Kernel |
|---|---|---|
| iMac 18,2 (21.5-inch, 2017) | Ubuntu 26.04.1 LTS | 7.0.0-44-generic |

The install scripts pass `shellcheck` and the Ubuntu ISO lookup is tested against releases.ubuntu.com. Rocky Linux's checksum format is parsed in both styles it has used, but hasn't been tested live. Please report results from real Macs.

## Credits and trademarks

The guide, site and scripts are original work of Shea's Tech, LLC (AGPL-3.0-or-later). The repository also includes one third-party project, unmodified and under its own license: davidjo's `snd_hda_macbookpro` in [`vendor/`](vendor/README.md) (GPL-2.0). The install script installs the driver from that copy.

| Product or mark | Belongs to | Used here for |
|---|---|---|
| snd_hda_macbookpro | davidjo and contributors (GPL-2.0) | The Apple CS8409 speaker driver, reviewed at commit `1931615` and kept in `vendor/`: <https://github.com/davidjo/snd_hda_macbookpro> |
| Apple, Mac, iMac, MacBook Pro, MacBook Air, macOS | Apple Inc. | The hardware and operating system these guides cover |
| Cirrus Logic, CS8409 | Cirrus Logic, Inc. | The audio chip in these Macs |
| Ubuntu | Canonical Ltd. | A distribution the scripts install and support |
| Rocky Linux | Rocky Enterprise Software Foundation | A distribution the scripts install and support |

Not affiliated with, sponsored by or endorsed by any of the above.
