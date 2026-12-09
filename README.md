# Linux-on-Mac

Guides and scripts for running Linux on Apple Mac hardware (Intel Macs).
Each guide covers a single problem: how to diagnose it, the fix, how to check the fix worked, and how to undo it.

**Public site:** [mac.learnlinuxforwork.com](https://mac.learnlinuxforwork.com). It has the full guide, and anyone can download the scripts and use them under the AGPL. This repository is public: [fork it](https://github.com/learnlinuxforwork/Linux-on-Mac/fork) to make your own copy. GitHub Pages publishes only `site/`, `scripts/`, `guides/` and `LICENSE` ([`pages.yml`](.github/workflows/pages.yml)).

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
| [iMac and MacBook Pro speakers (Cirrus CS8409)](guides/imac-cs8409-audio.md) | No sound from the built-in speakers, even though Linux shows an output device and nothing is muted | iMac 18,x / 19,1, MacBook Pro 13,x / 14,x | ✅ Tested on iMac 18,2 with Ubuntu 26.04 LTS, kernel 7.0 |

## Scripts

| Script | What it does |
|---|---|
| [`scripts/validate-mac-audio.sh`](scripts/validate-mac-audio.sh) | Validates the Mac against the audio baseline: Apple hardware, supported model and chip, supported OS, driver active. PASS/FAIL lines, read-only |
| [`scripts/install-cs8409-driver.sh`](scripts/install-cs8409-driver.sh) | Installs the reviewed driver (pinned commit `1931615`, root-owned `/opt`) on Ubuntu. Run with `sudo` |
| [`scripts/uninstall-cs8409-driver.sh`](scripts/uninstall-cs8409-driver.sh) | Removes the driver and restores the stock module. Run with `sudo` |

## Tested on

| Machine | Operating system | Kernel |
|---|---|---|
| iMac 18,2 (21.5-inch, 2017) | Ubuntu 26.04.1 LTS | 7.0.0-44-generic |

## Credits and trademarks

The guide, site and scripts are original work of Shea's Tech, LLC (AGPL-3.0-or-later) and contain no third-party code. The install script downloads the driver from its own repository and runs that project's installer.

| Product or mark | Belongs to | Used here for |
|---|---|---|
| snd_hda_macbookpro | davidjo and contributors (GPL-2.0) | The Apple CS8409 speaker driver, reviewed at commit `1931615`: <https://github.com/davidjo/snd_hda_macbookpro> |
| Apple, Mac, iMac, MacBook Pro | Apple Inc. | The hardware these guides cover |
| Cirrus Logic, CS8409 | Cirrus Logic, Inc. | The audio chip in these Macs |
| Ubuntu | Canonical Ltd. | The distribution the scripts support and were tested on |

Not affiliated with, sponsored by or endorsed by any of the above.
