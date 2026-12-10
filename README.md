<div align="center">

# 🍎 Linux-on-Mac

**Give your older Intel Mac a second life with Linux: install it step by step, then fix the things that don't work out of the box.**

Simple guides · Ready-to-run scripts · Every fix can be undone

![Ubuntu 26.04 LTS](https://img.shields.io/badge/Ubuntu-26.04_LTS-E95420?logo=ubuntu&logoColor=white)
![RHEL 10.2](https://img.shields.io/badge/RHEL-10.2-EE0000?logo=redhat&logoColor=white)
![Rocky Linux 10](https://img.shields.io/badge/Rocky_Linux-10-10B981?logo=rockylinux&logoColor=white)
![NixOS 26.05](https://img.shields.io/badge/NixOS-26.05-5277C3?logo=nixos&logoColor=white)
![Intel Macs](https://img.shields.io/badge/Intel_Macs-2015_and_later-999?logo=apple&logoColor=white)

**🌐 [mac.learnlinuxforwork.com](https://mac.learnlinuxforwork.com)** · **⬇️ [Download](https://mac.learnlinuxforwork.com/downloads/linux-on-mac.tar.gz)** · **🍴 [Fork](https://github.com/learnlinuxforwork/Linux-on-Mac/fork)**

</div>

---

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

## 📦 What's inside

| | |
|:-:|---|
| 💿 | **An install wizard** for macOS that makes a USB installer for **Ubuntu LTS** or **Rocky Linux 10+**, makes room on the disk and walks you through dual boot |
| 🚦 | **A boot fix** so the Mac starts straight into Linux instead of stopping at the grey startup screen |
| 🔊 | **Speaker fix** for iMacs and MacBook Pros that show a sound output but stay silent |
| 🔍 | **A checker** that tells you in plain PASS / FAIL lines whether your Mac is covered and whether the fix is working. It changes nothing |
| 🧰 | **A one-command installer** for Ubuntu, RHEL and Rocky Linux, plus a **NixOS module** |
| ↩️ | **An undo command** that puts everything back the way it was |
| 📘 | **Step-by-step guides** for doing it all by hand, if you'd rather see each step |

---

## ✅ Supported distributions

The **speaker fix** is built and tested for **these four systems only**, on Intel Macs. On anything else, the scripts stop before changing anything.

| | Operating system | Status |
|:-:|---|---|
| 🟠 | **Ubuntu 26.04 LTS** | ✅ Tested on an iMac 18,2 (kernel 7.0) |
| 🔴 | **Red Hat Enterprise Linux 10.2** (or newer 10.x) | ✅ Supported · 🧪 real-hardware test pending |
| 🟢 | **Rocky Linux 10** | ✅ Supported · 🧪 real-hardware test pending |
| 🔵 | **NixOS 26.05** (or newer) | ✅ Supported · 🧪 real-hardware test pending |

The **install wizard** writes a USB installer for **Ubuntu LTS only** (26.04 by default; `UBUNTU_LTS=YY.04` for a later LTS, and non-LTS versions are refused) or **Rocky Linux 10 or higher** (`ROCKY_MAJOR`, `ROCKY_VARIANT=dvd|boot|minimal`). ISOs are found in the publisher's checksum file and checked against its SHA-256.

---

## 💻 Which Macs?

| What | Macs |
|---|---|
| 💿 Installing Linux | Intel iMac, MacBook Pro, MacBook Air, Mac mini and Mac Pro from 2015 on (Macs with a T2 chip: advanced) |
| 🔊 Speaker fix | 🖥️ iMac 18,1 · 18,2 · 18,3 · 19,1 (2017 to 2019) · 💻 MacBook Pro 13,x · 14,x (2016 to 2017) |

Not sure which one you have? Run `cat /sys/class/dmi/id/product_name`, or just run the checker below.

[![Mac with an M1–M3 chip? Use Asahi Linux](https://img.shields.io/badge/🍏_M1–M3_Mac%3F-Use_Asahi_Linux-blue?style=for-the-badge)](https://asahilinux.org/)

---

## 💿 Quick start: install Linux

On the Mac, in macOS Terminal:

```bash
curl -LO https://mac.learnlinuxforwork.com/downloads/linux-on-mac.tar.gz
tar -xzf linux-on-mac.tar.gz && cd linux-on-mac/scripts
./install-linux-on-mac.sh
```

The wizard checks your Mac, makes room for Linux, asks you to **insert a USB stick** and writes the installer to it. Then it tells you how to start from the stick and what to pick in the installer. Full steps: [Install Ubuntu LTS or Rocky Linux on an Intel Mac](guides/install-linux-on-mac.md).

Mac still stops at the grey screen with **EFI Boot** after Linux is installed? In Linux, run:

```bash
sudo ./scripts/linux-fix-boot.sh
```

---

## 🚀 Quick start: fix the speakers

**1. Download and unpack:**

```bash
curl -LO https://mac.learnlinuxforwork.com/downloads/linux-on-mac.tar.gz
tar -xzf linux-on-mac.tar.gz && cd linux-on-mac
```

**2. Check your Mac** (changes nothing):

```bash
./scripts/validate-mac-audio.sh
```

**3. Install the fix:**

```bash
sudo ./scripts/install-cs8409-driver.sh      # Ubuntu, RHEL or Rocky Linux
```
```bash
./scripts/install-nixos.sh                   # NixOS (no sudo, it asks when needed)
```

**4. Restart, then check again:**

```bash
sudo reboot
```
```bash
./scripts/validate-mac-audio.sh
```

You should see `RESULT: baseline met`. Test the speakers with `speaker-test -c2 -t sine -l1`.

> [!TIP]
> Read a script before you run it with sudo. The install script adds a driver to your system's kernel.

---

## 📘 Guides

| Guide | Problem | Macs |
|---|---|---|
| 💿 [Install Ubuntu LTS or Rocky Linux on an Intel Mac](guides/install-linux-on-mac.md) ([web](https://mac.learnlinuxforwork.com/install-linux.html)) | Dual boot or Linux-only install, USB installer, keyboards not detected at power-on, the EFI Boot screen after install. 🧪 Steps confirmed by hand on an iMac 18,2; scripts not yet run end to end on hardware | Intel Macs 2015+ |
| 🔊 [iMac and MacBook Pro speakers](guides/imac-cs8409-audio.md) | No sound from the built-in speakers, even though Linux shows an output and nothing is muted | iMac 18,x / 19,1, MacBook Pro 13,x / 14,x |

---

## 🧰 Scripts

### 💿 Install Linux

| Script | Runs on | What it does |
|---|---|---|
| 🧙 [`install-linux-on-mac.sh`](scripts/install-linux-on-mac.sh) | macOS | **The wizard.** Runs the steps below in order and tells you what to click in the installer |
| 🔍 [`mac-check.sh`](scripts/mac-check.sh) | macOS | Read-only: model, Apple Silicon/T2, FileVault, SIP, Fusion Drive, free space |
| 💽 [`mac-prepare-disk.sh`](scripts/mac-prepare-disk.sh) | macOS | Shrinks the macOS APFS container and leaves empty space for Linux. `--dry-run`; asks you to type `RESIZE` |
| 🔌 [`mac-make-usb.sh`](scripts/mac-make-usb.sh) | macOS | Downloads and verifies the ISO, **prompts you to insert a USB stick**, detects it, refuses internal disks, writes it with `dd` |
| 🐧 [`linux-make-usb.sh`](scripts/linux-make-usb.sh) | Any Linux PC | The same, using `lsblk` |
| 🧪 [`mac-startup-disk-boot.sh`](scripts/mac-startup-disk-boot.sh) | macOS | **Experimental.** Makes the stick selectable in System Settings → Startup Disk, for keyboards the firmware doesn't detect (SIP blocks `bless --setBoot` and `nvram`) |
| 🛠️ [`linux-postinstall.sh`](scripts/linux-postinstall.sh) | Installed Linux | Updates, firmware, `mbpfan`, Broadcom `wl` Wi-Fi where needed, FaceTime/CS8409 checks. `sudo` |
| 🚦 [`linux-fix-boot.sh`](scripts/linux-fix-boot.sh) | Installed Linux | Start straight into Linux: clears the Mac's saved startup disk (`efi-boot-device`, backed up first), puts Linux first in `efibootmgr`, hides the GRUB menu. `--macos-next`, `--refind`, `--menu N`, `--dry-run`. `sudo` |
| 📚 [`lib-linux-on-mac.sh`](scripts/lib-linux-on-mac.sh) | — | Shared helpers (bash 3.2 compatible for macOS) |

### 🔊 Speakers (CS8409)

| Script | What it does |
|---|---|
| 🔍 [`validate-mac-audio.sh`](scripts/validate-mac-audio.sh) | Checks your Mac, chip, system and driver. Plain PASS / FAIL lines. Changes nothing |
| 🧰 [`install-cs8409-driver.sh`](scripts/install-cs8409-driver.sh) | Installs the speaker fix on Ubuntu, RHEL or Rocky Linux. Run with `sudo` |
| ❄️ [`install-nixos.sh`](scripts/install-nixos.sh) | Adds the speaker fix to NixOS ([`nixos/mac-speakers.nix`](nixos/mac-speakers.nix)). `--remove` undoes it |
| ↩️ [`uninstall-cs8409-driver.sh`](scripts/uninstall-cs8409-driver.sh) | Removes the fix and puts the original driver back (Ubuntu, RHEL, Rocky). Run with `sudo` |
| 🔁 [`check-upstream-cs8409.sh`](scripts/check-upstream-cs8409.sh) | Read-only: compares our copy of the driver with upstream; `--diff` shows new commits and code changes |

<details>
<summary><b>🔧 Technical details</b></summary>

<br>

- The speaker fix uses the community driver [davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro), reviewed at commit `1931615`. **Our copy is in [`vendor/`](vendor/README.md)**, and the scripts install from it into a root-owned folder (`/opt/snd_hda_macbookpro`); they never clone upstream.
- **Ubuntu:** DKMS builds it from Ubuntu's `linux-source` package. HWE and custom kernels aren't supported.
- **RHEL / Rocky:** the script turns on CodeReady Builder and EPEL, installs DKMS and `kernel-devel`, and builds the driver from your kernel's own source package (Red Hat's 6.12 kernels carry the newer sound code). Rerun it after kernel updates.
- **NixOS:** no DKMS. The module builds the driver (our copy, placed in `/etc/nixos/mac-speakers-driver`) from your kernel's own source (kernel 6.17 or newer) and `nixos-rebuild` rebuilds it with every kernel update.
- GitHub Pages publishes only `site/`, `scripts/`, `guides/`, `nixos/`, `vendor/` and `LICENSE` ([`pages.yml`](.github/workflows/pages.yml)).

</details>

---

## 📦 Vendored code

All code our scripts run comes from this repository, served from mac.learnlinuxforwork.com.

| Folder | Upstream | Commit | License |
|---|---|---|---|
| [`vendor/snd_hda_macbookpro`](vendor/snd_hda_macbookpro) | [davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro) | `1931615` (2026-11-14) | GPL-2.0 (its own license) |

The [`upstream-check`](.github/workflows/upstream-check.yml) workflow runs weekly and opens an issue when upstream has new commits. The install script also checks before it installs. Review new commits, then follow [vendor/README.md](vendor/README.md) to update our copy.

---

## 🧪 Tested on

| Machine | Operating system | Kernel |
|---|---|---|
| 🖥️ iMac 18,2 (21.5-inch, 2017) | Ubuntu 26.04.1 LTS | 7.0.0-44-generic |

The install scripts pass `shellcheck` and the Ubuntu ISO lookup is tested against releases.ubuntu.com. Rocky Linux's checksum format is parsed in both styles it has used, but hasn't been tested live.

Tested it on another Mac or system? [Open an issue](https://github.com/learnlinuxforwork/Linux-on-Mac/issues) with the checker's output and we'll add it here.

---

## 🙏 Credits and trademarks

The guides, site and scripts are original work of Shea's Tech, LLC (AGPL-3.0-or-later). The repository also includes one third-party project, unmodified and under its own license: davidjo's `snd_hda_macbookpro` in [`vendor/`](vendor/README.md) (GPL-2.0). The install scripts install the driver from that copy.

| Product or mark | Belongs to | Used here for |
|---|---|---|
| snd_hda_macbookpro | davidjo and contributors (GPL-2.0) | The Apple CS8409 speaker driver, reviewed at commit `1931615` and kept in `vendor/`: <https://github.com/davidjo/snd_hda_macbookpro> |
| Apple, Mac, iMac, MacBook Pro, MacBook Air, Mac mini, Mac Pro, macOS | Apple Inc. | The hardware and operating system these guides cover |
| Cirrus Logic, CS8409 | Cirrus Logic, Inc. | The audio chip in these Macs |
| Ubuntu | Canonical Ltd. | A distribution the scripts install and support (tested) |
| Red Hat, RHEL | Red Hat, Inc. | A distribution the scripts support |
| Rocky Linux | Rocky Enterprise Software Foundation | A distribution the scripts install and support |
| NixOS | NixOS Foundation | A distribution the scripts support |

Not affiliated with, sponsored by or endorsed by any of the above.
