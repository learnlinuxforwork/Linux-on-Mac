# Linux-on-Mac

Guides and scripts for running Linux on Apple Mac hardware (Intel Macs).
Each guide covers a single problem: how to diagnose it, the fix, how to check the fix worked, and how to undo it.

**Public site:** [mac.learnlinuxforwork.com](https://mac.learnlinuxforwork.com). It has the full guide, and anyone can download the scripts and use them under the AGPL. This repository is private and can't be forked. GitHub Pages publishes only `site/`, `scripts/`, `guides/` and `LICENSE` ([`pages.yml`](.github/workflows/pages.yml)).

## 🔒 Access, license and terms

> [!IMPORTANT]
> **This repository is private.** To request access, contact **Shea's Tech** at [school@sheastech.io](mailto:school@sheastech.io).
>
> - **License:** [GNU AGPL v3.0 or later](LICENSE).
> - **Terms and conditions:** by using this project you agree to the [Learn Linux for Work terms](https://learnlinuxforwork.com/terms).
> - **Support:** [Support Learn Linux for Work](https://pay.sheastech.io/b/aEU039dindBv6UU14l). An open source project of Shea's Tech, LLC.
> - **Links:** [Learn Linux for Work Linktree](https://linktr.ee/learnlinuxforwork) · [Shea's Tech Linktree](https://linktr.ee/sheastech)

---

## Guides

| Guide | Problem | Macs | Status |
|---|---|---|---|
| [iMac and MacBook Pro speakers (Cirrus CS8409)](guides/imac-cs8409-audio.md) | No sound from the built-in speakers, even though Linux shows an output device and nothing is muted | iMac 18,x / 19,1, MacBook Pro 13,x / 14,x | ✅ Tested on iMac 18,2 with Ubuntu 26.04 LTS, kernel 7.0 |

## Scripts

| Script | What it does |
|---|---|
| [`scripts/check-cs8409.sh`](scripts/check-cs8409.sh) | Read-only check for the CS8409 problem and the loaded driver |
| [`scripts/install-cs8409-driver.sh`](scripts/install-cs8409-driver.sh) | Installs the reviewed driver (pinned commit `1931615`, root-owned `/opt`) on Ubuntu. Run with `sudo` |
| [`scripts/uninstall-cs8409-driver.sh`](scripts/uninstall-cs8409-driver.sh) | Removes the driver and restores the stock module. Run with `sudo` |

## Tested on

| Machine | Operating system | Kernel |
|---|---|---|
| iMac 18,2 (21.5-inch, 2017) | Ubuntu 26.04.1 LTS | 7.0.0-44-generic |
