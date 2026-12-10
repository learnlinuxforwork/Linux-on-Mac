<div align="center">

# 🍎 Linux-on-Mac

**Give your older Intel Mac a second life with Linux, and fix the things that don't work out of the box.**

Simple guides · Ready-to-run scripts · Every fix can be undone

![Ubuntu 26.04 LTS](https://img.shields.io/badge/Ubuntu-26.04_LTS-E95420?logo=ubuntu&logoColor=white)
![RHEL 10.2](https://img.shields.io/badge/RHEL-10.2-EE0000?logo=redhat&logoColor=white)
![Rocky Linux 10](https://img.shields.io/badge/Rocky_Linux-10-10B981?logo=rockylinux&logoColor=white)
![NixOS 26.05](https://img.shields.io/badge/NixOS-26.05-5277C3?logo=nixos&logoColor=white)
![Intel Macs](https://img.shields.io/badge/Intel_Macs-iMac_·_MacBook_Pro-999?logo=apple&logoColor=white)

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
| 🔊 | **Speaker fix** for iMacs and MacBook Pros that show a sound output but stay silent |
| 🔍 | **A checker** that tells you in plain PASS / FAIL lines whether your Mac is covered and whether the fix is working. It changes nothing |
| 🧰 | **A one-command installer** for Ubuntu, RHEL and Rocky Linux, plus a **NixOS module** |
| ↩️ | **An undo command** that puts everything back the way it was |
| 📘 | **A step-by-step guide** for doing it all by hand, if you'd rather see each step |

---

## ✅ Supported distributions

Built and tested for **these four systems only**, on Intel Macs. On anything else, the scripts stop before changing anything.

| | Operating system | Status |
|:-:|---|---|
| 🟠 | **Ubuntu 26.04 LTS** | ✅ Tested on an iMac 18,2 (kernel 7.0) |
| 🔴 | **Red Hat Enterprise Linux 10.2** (or newer 10.x) | ✅ Supported · 🧪 real-hardware test pending |
| 🟢 | **Rocky Linux 10** | ✅ Supported · 🧪 real-hardware test pending |
| 🔵 | **NixOS 26.05** (or newer) | ✅ Supported · 🧪 real-hardware test pending |

---

## 💻 Which Macs?

| Mac | Years |
|---|---|
| 🖥️ iMac 18,1 · 18,2 · 18,3 · 19,1 | 2017 to 2019 |
| 💻 MacBook Pro 13,x · 14,x | 2016 to 2017 |

Not sure which one you have? Run `cat /sys/class/dmi/id/product_name`, or just run the checker below.

[![Mac with an M1–M3 chip? Use Asahi Linux](https://img.shields.io/badge/🍏_M1–M3_Mac%3F-Use_Asahi_Linux-blue?style=for-the-badge)](https://asahilinux.org/)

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
| 🔊 [iMac and MacBook Pro speakers](guides/imac-cs8409-audio.md) | No sound from the built-in speakers, even though Linux shows an output and nothing is muted | iMac 18,x / 19,1, MacBook Pro 13,x / 14,x |

---

## 🧰 Scripts

| Script | What it does |
|---|---|
| 🔍 [`validate-mac-audio.sh`](scripts/validate-mac-audio.sh) | Checks your Mac, chip, system and driver. Plain PASS / FAIL lines. Changes nothing |
| 🧰 [`install-cs8409-driver.sh`](scripts/install-cs8409-driver.sh) | Installs the speaker fix on Ubuntu, RHEL or Rocky Linux. Run with `sudo` |
| ❄️ [`install-nixos.sh`](scripts/install-nixos.sh) | Adds the speaker fix to NixOS ([`nixos/mac-speakers.nix`](nixos/mac-speakers.nix)). `--remove` undoes it |
| ↩️ [`uninstall-cs8409-driver.sh`](scripts/uninstall-cs8409-driver.sh) | Removes the fix and puts the original driver back (Ubuntu, RHEL, Rocky). Run with `sudo` |

<details>
<summary><b>🔧 Technical details</b></summary>

<br>

- The speaker fix uses the community driver [davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro), pinned to reviewed commit `1931615` and kept in a root-owned folder (`/opt/snd_hda_macbookpro`).
- **Ubuntu:** DKMS builds it from Ubuntu's `linux-source` package. HWE and custom kernels aren't supported.
- **RHEL / Rocky:** the script turns on CodeReady Builder and EPEL, installs DKMS and `kernel-devel`, and the driver builds from kernel.org source.
- **NixOS:** no DKMS. The module builds the driver from your kernel's own source (kernel 6.17 or newer) and `nixos-rebuild` rebuilds it with every kernel update.
- GitHub Pages publishes only `site/`, `scripts/`, `guides/`, `nixos/` and `LICENSE` ([`pages.yml`](.github/workflows/pages.yml)).

</details>

---

## 🧪 Tested on

| Machine | Operating system | Kernel |
|---|---|---|
| 🖥️ iMac 18,2 (21.5-inch, 2017) | Ubuntu 26.04.1 LTS | 7.0.0-44-generic |

Tested it on another Mac or system? [Open an issue](https://github.com/learnlinuxforwork/Linux-on-Mac/issues) with the checker's output and we'll add it here.

---

## 🙏 Credits and trademarks

The guide, site and scripts are original work of Shea's Tech, LLC (AGPL-3.0-or-later) and contain no third-party code. The install script downloads the driver from its own repository and runs that project's installer.

| Product or mark | Belongs to | Used here for |
|---|---|---|
| snd_hda_macbookpro | davidjo and contributors (GPL-2.0) | The Apple CS8409 speaker driver, reviewed at commit `1931615`: <https://github.com/davidjo/snd_hda_macbookpro> |
| Apple, Mac, iMac, MacBook Pro | Apple Inc. | The hardware these guides cover |
| Cirrus Logic, CS8409 | Cirrus Logic, Inc. | The audio chip in these Macs |
| Ubuntu | Canonical Ltd. | A distribution the scripts support (tested) |
| Red Hat, RHEL | Red Hat, Inc. | A distribution the scripts support |
| Rocky Linux | Rocky Enterprise Software Foundation | A distribution the scripts support |
| NixOS | NixOS Foundation | A distribution the scripts support |

Not affiliated with, sponsored by or endorsed by any of the above.
