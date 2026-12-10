# No sound from iMac / MacBook Pro speakers (Cirrus CS8409)

**Symptom:** Linux shows a "Built-in Audio Analog Stereo" output, nothing is muted, and apps seem to play audio, but nothing comes out of the built-in speakers.

**Cause:** these Macs use a Cirrus Logic **CS8409** audio chip that drives separate speaker amplifiers. The CS8409 driver in the standard Linux kernel only supports the Dell versions of this chip, so it never sets up Apple's speaker amplifiers. Audio gets to the chip, but never reaches the speakers.

**Fix:** install the community driver [davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro), from our own reviewed copy of it in this project (`vendor/snd_hda_macbookpro`). It rebuilds the kernel's `snd-hda-codec-cs8409` module with Apple support and installs it with DKMS. The original module is kept and can be restored.

> [!NOTE]
> No first-party fix exists for the speakers. Without a third-party driver, your options are the headphone jack (may work on the stock driver), USB audio, or Bluetooth.

---

## ✅ Supported distributions

This guide and its scripts are built and tested for **these four systems only**, on Intel Macs:

| | Operating system | How the driver is installed | Status |
|:-:|---|---|---|
| 🟠 | **Ubuntu 26.04 LTS** | `sudo ./scripts/install-cs8409-driver.sh` (DKMS, Ubuntu's kernel source) | ✅ Tested on iMac 18,2, kernel 7.0 |
| 🔴 | **RHEL 10.2** (or newer 10.x) | `sudo ./scripts/install-cs8409-driver.sh` (DKMS from EPEL, Red Hat kernel source) | ✅ Supported · 🧪 real-hardware test pending |
| 🟢 | **Rocky Linux 10** | `sudo ./scripts/install-cs8409-driver.sh` (DKMS from EPEL, Rocky kernel source) | ✅ Supported · 🧪 real-hardware test pending |
| 🔵 | **NixOS 26.05** (or newer) | `./scripts/install-nixos.sh` (a NixOS module, no DKMS) | ✅ Supported · 🧪 real-hardware test pending |

Other systems are not supported: the scripts stop before changing anything.

---

## 1. Confirm you have this problem

```bash
cat /sys/class/dmi/id/product_name
```

Look for `iMac18,1`, `iMac18,2`, `iMac18,3`, `iMac19,1`, `MacBookPro13,x` or `MacBookPro14,x`.

```bash
grep -E 'Codec|Subsystem Id' /proc/asound/card*/codec#0
```

You should see `Codec: Cirrus Logic CS8409` and a subsystem ID starting with `0x106b` (Apple). These are the IDs the driver supports:

| Subsystem ID | Mac |
|---|---|
| `0x106b0e00` | iMac 18,1 |
| `0x106b0f00` | iMac 18,2 |
| `0x106b1000` | iMac 18,3 / 19,1 |
| `0x106b3300` | MacBook Pro 13,1 / 14,1 |
| `0x106b3600` | MacBook Pro 14,2 |
| `0x106b3900` | MacBook Pro 14,3 |

Or run `./scripts/validate-mac-audio.sh`. It checks all of this and prints PASS/FAIL lines.

Check that the sound software isn't the problem:

```bash
wpctl status
```

```bash
wpctl get-volume @DEFAULT_AUDIO_SINK@
```

If a sink is listed, it isn't `[MUTED]`, and `speaker-test -c2 -t sine -l1` runs without errors but you hear nothing, it's the driver.

## 2. Review the driver before you install it

The driver runs in the kernel, so read it before you install it. A review of commit **`1931615`** (2026-11-14) found:

- **Install scripts** (`install.cirrus.driver.sh`, `dkms.sh`): on Ubuntu they unpack only `sound/hda` from Ubuntu's own `linux-source` package. On other distros they download kernel source only from `cdn.kernel.org`. Then they apply two patches, build one module and register it with DKMS. They don't use `curl | sh`, encoded commands, cron jobs, services, or changes to `/etc` or user accounts.
- **Driver code:** ordinary HDA codec and I2C amplifier setup. It doesn't use sockets, file I/O, user-mode helpers, credential changes or symbol lookups. The one hook it uses (`exec_verb`) is the same mechanism the official Dell code uses.
- **One weakness (not malicious):** `dkms.sh` makes `/usr/src/snd_hda_macbookpro-0.1` point at the clone, and DKMS rebuilds from it as root on every kernel update. **Clone into a root-owned folder** (as below), not your home directory.
- **Our additions (outside the driver's own files):** `scripts/driver-compat/dkms-prebuild.sh` becomes DKMS's pre-build step. On Ubuntu it just runs the driver's own `install.cirrus.driver.sh`. On RHEL/Rocky it prepares the same files from your kernel's own source package. `scripts/driver-compat/jacktbl-list.sed` adapts three spots in `cirrus_apple.h` for kernels whose HDA jack table is a linked list (6.18.60+ and 7.4+). It's applied only when the kernel's headers show that layout. The driver copy in `vendor/` stays byte-for-byte upstream.

We keep our own copy of the version we reviewed, in this repository, so a later push upstream can't change what you install. A weekly check flags upstream changes for review ([vendor/README.md](../vendor/README.md)).

## 3. Install

**Ubuntu 26.04, RHEL 10.2 or Rocky Linux 10:**

```bash
sudo ./scripts/install-cs8409-driver.sh
```

**NixOS 26.05** (run it as your normal user; it uses sudo itself):

```bash
./scripts/install-nixos.sh
```

Then reboot with `sudo reboot`. The Ubuntu script runs the same steps shown below.

To install by hand on Ubuntu 26.04 LTS, run these one at a time.

The driver code comes from **our own reviewed copy** in [`vendor/snd_hda_macbookpro`](../vendor/snd_hda_macbookpro) (upstream commit `1931615`, GPL-2.0), shipped in the download from mac.learnlinuxforwork.com. Nothing is cloned from the upstream repository.

```bash
curl -LO https://mac.learnlinuxforwork.com/downloads/linux-on-mac.tar.gz
```

```bash
tar -xzf linux-on-mac.tar.gz
```

```bash
sudo apt install -y build-essential dkms linux-source-$(uname -r | cut -d- -f1)
```

```bash
sudo mkdir -p /opt/snd_hda_macbookpro && sudo cp -R linux-on-mac/vendor/snd_hda_macbookpro/. /opt/snd_hda_macbookpro/
```

```bash
cd /opt/snd_hda_macbookpro && sudo ./install.cirrus.driver.sh -i
```

To see whether upstream has changed since our copy was reviewed (read-only, and the install script does this for you):

```bash
linux-on-mac/scripts/check-upstream-cs8409.sh
```

The first step after the password can take several minutes, because it searches the whole compressed kernel source archive. A good install ends with:

```
contents of /lib/modules/<kernel>/updates/dkms
-rw-r--r-- 1 root root ... snd-hda-codec-cs8409.ko.zst
```

Then reboot:

```bash
sudo reboot
```

### RHEL 10.2 and Rocky Linux 10 notes

- The script turns on **CodeReady Builder** (CRB on Rocky) and **EPEL**, because DKMS comes from EPEL. RHEL must be registered first: `sudo rhc connect`.
- It installs `kernel-devel` for the kernel you're running. If that package isn't found, run `sudo dnf upgrade`, reboot into the newest kernel, and run the script again.
- Red Hat's 6.12 kernels already include the newer (6.17+) sound code, so the script downloads **your kernel's own source package** (`kernel-….src.rpm`, from the BaseOS source repository) and builds the driver from it, not from kernel.org. On RHEL it turns on `rhel-10-for-<arch>-baseos-source-rpms` for this.
- After a kernel update, run the script again once you've booted the new kernel, so the driver is rebuilt from that kernel's source.
- If the build fails, the script stops and shows where the build log is.

### NixOS 26.05 notes

- NixOS has no DKMS. [`nixos/mac-speakers.nix`](../nixos/mac-speakers.nix) builds the same reviewed driver (our copy of commit `1931615`, placed next to your configuration as `mac-speakers-driver/`) from your kernel's own source, and NixOS rebuilds it whenever the kernel changes.
- It needs **kernel 6.17 or newer** (NixOS 26.05's default kernel is newer). On an older kernel, add `boot.kernelPackages = pkgs.linuxPackages_latest;` to `configuration.nix`.
- To remove it: `./scripts/install-nixos.sh --remove`, then reboot.

## 4. Verify

```bash
modinfo -n snd_hda_codec_cs8409
```

This should show a path under `.../updates/` (Ubuntu, RHEL and Rocky: `/lib/modules/<kernel>/updates/dkms/`), not `kernel/sound/...`.

```bash
journalctl -k -b | grep -i 'trying APPLE'
```

Expect `Primary patch_cs8409 NOT FOUND trying APPLE`. This message is normal: the driver found no Dell match, so it is using the Apple setup.

```bash
speaker-test -c2 -t sine -f 440 -l1
```

You should hear the tone from the built-in speakers.

The kernel log will also say `module verification failed: signature and/or required key missing - tainting kernel`. This is expected for a self-built module when Secure Boot is off.

## 5. After kernel updates

DKMS rebuilds the driver automatically for each new kernel, but this script needs the matching `linux-source` package. If sound stops after an update:

```bash
sudo ./scripts/install-cs8409-driver.sh
```

Ubuntu HWE kernels have no `linux-source` package, so this method doesn't work on them.

**RHEL and Rocky:** DKMS rebuilds the driver for each new kernel. Keep `kernel-devel` updated with the kernel (`sudo dnf upgrade` does this). If sound stops, run `sudo ./scripts/install-cs8409-driver.sh` again.

**NixOS:** nothing to do. `nixos-rebuild` rebuilds the driver for the new kernel.

## 6. Uninstall

On NixOS, run `./scripts/install-nixos.sh --remove` and reboot. On Ubuntu, RHEL and Rocky, `sudo ./scripts/uninstall-cs8409-driver.sh` does the same as these steps, which restore the original kernel module:

```bash
cd /opt/snd_hda_macbookpro && sudo ./install.cirrus.driver.sh -r
```

```bash
sudo reboot
```

## Known issues (upstream)

The driver author lists these as still being worked on: audio after suspend/resume, headset microphones, and the internal microphone being blocked when a headset is plugged in.

## Credits and trademarks

This guide and the Linux-on-Mac scripts are original work of Shea's Tech, LLC, released under the GNU AGPL v3.0 or later. The driver itself is davidjo's work: the project ships an unmodified copy of it in `vendor/snd_hda_macbookpro`, under its own GPL-2.0 license.

| Product or mark | Belongs to | Used here for |
|---|---|---|
| snd_hda_macbookpro | davidjo and contributors (GPL-2.0) | The Apple CS8409 speaker driver: <https://github.com/davidjo/snd_hda_macbookpro> |
| Apple, Mac, iMac, MacBook Pro | Apple Inc. | The hardware this guide covers |
| Cirrus Logic, CS8409 | Cirrus Logic, Inc. | The audio chip in these Macs |
| Ubuntu | Canonical Ltd. | A distribution this guide supports |
| Red Hat, RHEL | Red Hat, Inc. | A distribution this guide supports |
| Rocky Linux | Rocky Enterprise Software Foundation | A distribution this guide supports |
| NixOS | NixOS Foundation | A distribution this guide supports |
