# Install Ubuntu LTS or Rocky Linux on an Intel Mac (2015 and later)

A step-by-step guide to installing **Ubuntu 26.04 LTS** or **Rocky Linux 10+** on Apple Intel Mac hardware, either next to macOS (dual boot) or on its own. A wizard script does the risky parts for you: it checks the Mac, makes room on the disk, downloads and verifies the installer, asks you to plug in a USB stick, writes it, and tells you what to click.

Only long-term-support releases are supported: **Ubuntu LTS** (26.04 or newer `YY.04` LTS) and **Rocky Linux 10 or higher**.

> [!IMPORTANT]
> **Back up your Mac first.** Resizing disks and installing an operating system can lose data if something goes wrong.

---

## Quick start

On the Mac, open **Terminal** (Applications → Utilities) and run:

```bash
curl -LO https://mac.learnlinuxforwork.com/downloads/linux-on-mac.tar.gz
```

```bash
tar -xzf linux-on-mac.tar.gz && cd linux-on-mac/scripts
```

```bash
./install-linux-on-mac.sh
```

The wizard runs these steps, and you can also run each script on its own:

| Step | Script (run in…) | What it does |
|---|---|---|
| 1 | `mac-check.sh` (macOS) | Read-only: Mac model, T2 chip, FileVault, SIP, disk type, free space |
| 2 | `mac-prepare-disk.sh` (macOS) | Shrinks macOS and leaves empty space for Linux (dual boot) |
| 3 | `mac-make-usb.sh` (macOS) | Downloads Ubuntu LTS or Rocky 10+, checks SHA-256, **asks you to plug in a USB stick**, writes it |
| 3b | `linux-make-usb.sh` (any Linux PC) | The same, if you make the stick on another Linux computer |
| 4 | `mac-startup-disk-boot.sh` (macOS) | *Experimental:* for keyboards the Mac doesn't detect at power-on |
| 5 | You, in the installer | The guide below says exactly what to click |
| 6 | `linux-postinstall.sh` (Linux) | Updates, firmware, fan control, Wi-Fi driver, hardware checks |
| 7 | `linux-fix-boot.sh` (Linux) | Makes the Mac start straight into Linux, with no EFI Boot / installer screen |

Every script that changes a disk shows its plan and asks you to **type a confirmation word** first.

---

## Which Macs?

| Mac | Model identifiers | Support |
|---|---|---|
| iMac 2015–2019 | `iMac16,x` – `iMac19,x` | ✅ Works with the stock installers |
| MacBook Pro 2015–2017 | `MacBookPro11,4/11,5`, `12,x`, `13,x`, `14,x` | ✅ Works (2016–2017 keyboard/trackpad use the in-kernel `applespi` driver) |
| MacBook Air 2015–2017 | `MacBookAir7,x` | ✅ Works; Wi-Fi needs the `wl` driver (BCM4360) |
| MacBook 12-inch 2015–2017 | `MacBook8,1` – `10,1` | ✅ Mostly works |
| Macs with a **T2 chip** (most 2018–2020: MacBook Pro/Air 2018+, Mac mini 2018, iMac 2020, iMac Pro, Mac Pro 2019) | `MacBookPro15,x`–`16,x`, `MacBookAir8,x`–`9,1`, `Macmini8,1`, `iMac20,x`, `iMacPro1,1`, `MacPro7,1` | ⚠️ Advanced: needs Startup Security changes and a T2-patched kernel ([t2linux.org](https://t2linux.org)). Ubuntu only; Rocky Linux has no T2 support |
| Apple Silicon (M1 and later) | `Mac13,x`, `Mac14,x`, … | ❌ Not supported: see [Asahi Linux](https://asahilinux.org) |

Check your Mac: in macOS run `./mac-check.sh`, or look at  → About This Mac → More Info → System Report (**Model Identifier**, and **Controller** for the T2 chip).

> [!NOTE]
> Rocky Linux 10 needs an x86-64-v3 processor (Intel Haswell or newer, with AVX2). Every Intel Mac from 2015 on qualifies.

### What works after install

| Hardware | Ubuntu 26.04 LTS | Rocky Linux 10 |
|---|---|---|
| Graphics (Intel, AMD Radeon Pro) | ✅ | ✅ |
| Retina display | ✅ Set scale to 200% | ✅ Set scale to 200% |
| Wi-Fi BCM43602 (iMac 2015–2017, MacBook Pro 2015–2017) | ✅ `brcmfmac` | ✅ `brcmfmac` |
| Wi-Fi BCM4360 (MacBook Air 2015–2017, some others) | ✅ `bcmwl-kernel-source` | ⚠️ RPM Fusion `akmod-wl`, or USB Wi-Fi / Ethernet |
| Bluetooth, USB, Thunderbolt 3, Ethernet | ✅ | ✅ |
| Speakers on iMac 2017–2019 / MacBook Pro 2016–2017 (Cirrus CS8409) | ⚠️ Needs the [CS8409 fix](https://mac.learnlinuxforwork.com/#fix) | ⚠️ Needs the [CS8409 fix](https://mac.learnlinuxforwork.com/#fix) (Rocky 10) |
| FaceTime HD camera (PCIe, most models up to 2017) | ⚠️ Community `facetimehd` driver | ⚠️ Community `facetimehd` driver |
| Fans | ✅ `mbpfan` (firmware also controls them) | ✅ Firmware control |

---

## Part 1: Prepare macOS

1. **Back up** with Time Machine or to an external drive.
2. **Update macOS**:  menu → System Settings → General → Software Update. macOS updates also update the Mac's firmware, which matters for booting reliably.
3. **Turn FileVault off**: System Settings → Privacy & Security → FileVault. Wait until decryption finishes.
4. **Plug in Ethernet** if you can. It makes the installers and Wi-Fi drivers easier.
5. **Check the Mac**:

   ```bash
   ./mac-check.sh
   ```

### Fusion Drive?
If `mac-check.sh` reports a **Fusion Drive** (common on 1 TB and 2 TB iMacs), Linux sees it as two separate disks. Install Linux on an **external USB SSD** instead and leave the internal disk alone.

### macOS broken or missing?
Reinstall macOS over the internet. No USB is needed:

1. Shut down. Hold **⌥ Option + ⌘ Command + R** (Windows keyboard: **Alt + Windows + R**) and press power. Keep holding until a spinning globe appears.
2. In Disk Utility → View → **Show All Devices**, select the top-level internal disk → **Erase**: APFS, GUID Partition Map.
3. Quit Disk Utility → **Reinstall macOS**.

**Shift + ⌥ + ⌘ + R** installs the macOS the Mac shipped with instead of the newest one it supports.

---

## Part 2: Make room for Linux (dual boot)

Skip this part for a Linux-only install or an external SSD.

### With the script (recommended)

```bash
./mac-prepare-disk.sh
```

It shows the current layout and the macOS space used, asks how many GB to give Linux (at least 40 GB, and macOS keeps 40 GB spare), and runs `diskutil apfs resizeContainer` after you type `RESIZE`. The freed space is left **empty**, and both installers use empty space directly.

Use `--dry-run` to see the plan without changing anything.

### By hand, in Disk Utility

1. Disk Utility → View → **Show All Devices** → select the **top-level** disk (e.g. *APPLE SSD SM0256L Media*), not the macOS volume.
2. **Partition** → choose *Partition* (not *Add Volume*) → **+**.
3. Name `LINUX`, format **MS-DOS (FAT)** or **ExFAT** (either is fine: it's only a placeholder that the installer deletes), and a size of 60 GB or more → **Apply**.

### What a good layout looks like

```text
/dev/disk0 (internal, physical):
   #:                       TYPE NAME                    SIZE       IDENTIFIER
   0:      GUID_partition_scheme                        *251.0 GB   disk0
   1:                        EFI EFI                     314.6 MB   disk0s1   ← shared boot partition: never format
   2:                 Apple_APFS Container disk1         125.3 GB   disk0s2   ← macOS: leave alone
   3:       Microsoft Basic Data LINUX                   125.3 GB   disk0s4   ← for Linux (or empty "free space")
```

The `Writable: No` you may see on the macOS volume is normal: since Big Sur, the system volume is read-only and your files live on a separate Data volume.

---

## Part 3: Make the installer USB stick

You need a USB stick of **16 GB or more** (Ubuntu needs about 7 GB, Rocky DVD about 10 GB). **Everything on it is erased.**

### On the Mac

```bash
./mac-make-usb.sh            # asks: 1) Ubuntu 26.04 LTS  2) Rocky Linux 10
```

```bash
./mac-make-usb.sh ubuntu     # or: ./mac-make-usb.sh rocky
```

The script:
1. finds the newest point release (e.g. `ubuntu-26.04.1-desktop-amd64.iso`) in the publisher's checksum file,
2. downloads it to `~/Downloads/linux-on-mac/` and **checks its SHA-256** against the publisher's,
3. **asks you to plug in the USB stick** and detects which disk is new,
4. refuses internal disks and the macOS disk, shows the stick's size and name, and asks you to type its name (e.g. `disk2`),
5. writes the image with `dd` (press **Ctrl+T** for progress) and checks the result.

If macOS says *"The disk you inserted was not readable"* afterwards, click **Ignore**.

Options:

| Setting | Example |
|---|---|
| Use an ISO you already downloaded | `./mac-make-usb.sh --iso ~/Downloads/ubuntu-26.04.1-desktop-amd64.iso` |
| A newer Ubuntu LTS | `UBUNTU_LTS=28.04 ./mac-make-usb.sh ubuntu` (non-LTS versions are refused) |
| A newer Rocky major | `ROCKY_MAJOR=11 ./mac-make-usb.sh rocky` (below 10 is refused) |
| Rocky network installer | `ROCKY_VARIANT=boot ./mac-make-usb.sh rocky` (`dvd`, `boot` or `minimal`) |

### On another Linux computer

```bash
./linux-make-usb.sh
```

It works the same way: it detects the newly inserted USB disk with `lsblk`, then runs `dd … status=progress`.

By hand, find the stick by size with `lsblk`, then write the ISO to **the whole disk** (`/dev/sdb`, not `/dev/sdb1`):

```bash
sudo dd if=ubuntu-26.04.1-desktop-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

---

## Part 4: Start the Mac from the USB stick

1. Plug the stick **straight into the Mac**, not into a hub. On an iMac, use a port on the back.
2. **Shut down**, don't restart.
3. Press power and **immediately hold ⌥ Option**. On a **Windows keyboard** that's **Alt**.
4. Choose the orange **EFI Boot** icon and press Enter. If there are two, either one works.
5. In the menu, choose **Try or Install Ubuntu** or **Install Rocky Linux**.

**If the screen goes black or freezes:** restart, highlight the menu entry, press **e**, add `nomodeset` to the end of the `linux` line (after `quiet splash` on Ubuntu), then press **F10** or **Ctrl+X**.

### T2 Macs only
Before step 1, start in Recovery (**⌘ + R**), open **Utilities → Startup Security Utility**, set **Secure Boot: No Security** and **Allowed boot media: Allow booting from external media**. Then follow [t2linux.org](https://t2linux.org) for a T2 Ubuntu image.

<a id="no-startup-keys"></a>
### The Mac always starts macOS: the keyboard isn't detected at power-on

**Symptom:** you hold Alt or Option, but the Mac goes straight to macOS every time. `⌘ + R` doesn't open Recovery either.

**Cause:** the Mac's firmware only reads simple keyboards before macOS loads. Many **gaming, mechanical, wireless-dongle and some Windows keyboards** start working only once macOS is running, which is too late. If the keyboard worked at power-on, holding Alt would show the boot menu even with a bad USB stick.

**What doesn't work, and why:** with System Integrity Protection on (the default, and leave it on), macOS blocks setting the boot disk from Terminal:

```text
$ sudo bless --device /dev/disk2s2 --setBoot --nextonly
Could not set boot device property: 0xe00002e2
$ sudo nvram "recovery-boot-mode=unused"
Error setting variable - 'recovery-boot-mode': (iokit/common) not permitted.
```

`0xe00002e2` means "not permitted". Turning SIP off requires Recovery, and Recovery needs a keyboard the firmware can read, so that route is closed too.

**Fixes, in order:**

1. **Try a different port, and restart instead of shutting down.** Unplug other USB devices and plug the keyboard into a port on the back. In macOS, click  → Restart and hold Alt **as soon as the screen goes black**, for 20 seconds. Turn off any *NKRO / gaming mode*.
2. **Use a keyboard the Mac detects at power-on**, just for this one boot: any Apple keyboard (a Magic Keyboard works when plugged in with its cable) or a basic $10–15 wired USB office keyboard. A Windows keyboard is fine if it's a simple one. Your usual keyboard works normally once Ubuntu or Rocky has loaded.
3. **Experimental: choose the stick in Startup Disk.** System Settings → General → Startup Disk *is* allowed to change the startup disk with SIP on, but it only lists disks that look like Mac startup disks. This script adds a small Mac-format partition to the stick with a copy of the stick's own GRUB boot loader:

   ```bash
   ./mac-startup-disk-boot.sh disk2
   ```

   Then go to System Settings → General → Startup Disk, select **LOMBOOT** / **Linux Installer**, and click **Restart**. The installer menu starts on its own after a few seconds, with no keys needed. If it doesn't appear in Startup Disk, use fix 2.

> [!WARNING]
> If you use fix 3, the Mac **keeps starting from the USB stick** after Linux is installed. That's the *"it still shows the EFI bootloader screen"* problem. Remove the stick and run `sudo ./linux-fix-boot.sh` in Linux (Part 7).

---

## Part 5a: Install Ubuntu 26.04 LTS

1. Choose your language and connect to the network (Wi-Fi or Ethernet).
2. **Interactive installation** → **Default selection**.
3. Tick **Install third-party software for graphics and Wi-Fi hardware** and **Download and install support for additional media formats**.
4. Installation type:
   - **Dual boot:** **Manual installation** (see below).
   - **Linux only:** **Erase disk and install Ubuntu** → choose the **internal** disk. macOS is deleted.
   - **External SSD:** **Manual installation** on the external disk: a 512 MB FAT32 EFI partition at `/boot/efi`, plus Ext4 `/`. Set the boot loader to the external disk.

### Manual installation (dual boot)

The internal disk is usually `/dev/sda` on 2015–2017 iMacs (Apple's PCIe AHCI SSDs) and `/dev/nvme0n1` on newer Macs. **Go by size and type, not the number.**

| Partition | Size | Type | Action |
|---|---|---|---|
| `sda1` / `nvme0n1p1` | ~300 MB | fat32 / EFI | **Change** → *EFI System Partition*, mount `/boot/efi`, **Format UNTICKED** |
| `sda2` | macOS size | apfs / unknown | **Leave alone: this is macOS** |
| free space, or the `LINUX` exFAT/FAT partition | Linux size | — | Delete the placeholder if there is one (**–**). Then select free space → **+** → **Ext4**, mount point **`/`**, all of it |

- **Device for boot loader installation:** the internal disk (`/dev/sda` or `/dev/nvme0n1`), **not the USB stick**.
- On the summary screen, **only the new Ext4 partition** should be formatted. If anything mentions the APFS partition, go **Back**.
- Click **Install**, create your user, and choose **Restart Now** when it finishes. Remove the stick when asked.

## Part 5b: Install Rocky Linux 10

1. **Install Rocky Linux 10.x**. Pick your language.
2. **Network & Host Name:** switch the adapter **on**. You need this for Wi-Fi firmware and updates.
3. **Installation Destination:** select the disk.
   - **Dual boot:** *Storage Configuration* → **Custom** → **Done**. Then, in the free space:
     - **+** `/boot`, 1 GiB, xfs
     - **+** `swap`, 4–8 GiB
     - **+** `/`, leave the size blank to use the rest, xfs
     - select the existing ~300 MB **EFI System Partition** → mount point **`/boot/efi`**, **Reformat unticked**
     - **don't touch** the APFS partition
     - If Anaconda insists on a "Linux HFS+ ESP" (Mac EFI) partition, add one of 600 MiB with that type.
   - **Linux only:** Automatic → **Reclaim space** → **Delete all**. macOS is deleted.
   - **External SSD:** tick **only** the external disk → Automatic.
4. **Accept Changes** → set the root password and create a user (tick *administrator*) → **Begin Installation** → **Reboot System**. Remove the stick.

---

## Part 6: First start: set up the Mac hardware

Get the scripts in Linux (Ubuntu: Ctrl + Alt + T opens Terminal) and run the post-install script:

```bash
curl -LO https://mac.learnlinuxforwork.com/downloads/linux-on-mac.tar.gz
```

```bash
tar -xzf linux-on-mac.tar.gz && cd linux-on-mac/scripts
```

```bash
sudo ./linux-postinstall.sh
```

It updates the system, installs firmware and `efibootmgr`, sets up `mbpfan` fan control (where packaged), installs Broadcom's `wl` Wi-Fi driver when your chip needs it (Ubuntu), and checks for the FaceTime camera and the CS8409 speaker chip. If you have the CS8409 chip, follow the [speaker fix](https://mac.learnlinuxforwork.com/#fix).

Then set **Settings → Displays → Scale 200%** on Retina screens.

---

<a id="fix-boot"></a>

## Part 7: Start straight into Linux, with no EFI Boot screen

**Symptom:** after installing, each restart shows the USB stick's **EFI Boot** / GRUB installer screen, keeps starting macOS, or shows a GRUB menu with a countdown every time.

**Cause:** the Mac stores a saved startup disk (`efi-boot-device`) that **overrides** the normal boot order. macOS Startup Disk and fix 3 in Part 4 both set it, so after the install the Mac still heads for the USB stick (or macOS). Separately, Ubuntu shows its GRUB menu for 30 seconds after any unclean shutdown.

**Fix:** remove the USB stick, start Linux, and run:

```bash
sudo ./linux-fix-boot.sh
```

```bash
sudo reboot
```

The script:
1. **clears the saved startup disk** (`efi-boot-device`, `efi-boot-device-data`) after saving a backup to `/root/linux-on-mac-nvram-backup-…`. The firmware then follows the normal boot order.
2. makes sure the Linux boot entry exists (it re-runs `grub-install` on Ubuntu, or re-creates the shim entry on Rocky, if missing) and **puts it first** with `efibootmgr -o`.
3. **hides the GRUB menu** (`GRUB_TIMEOUT_STYLE=hidden`, `GRUB_TIMEOUT=0`, `GRUB_DISABLE_OS_PROBER=true`, because os-prober forces the menu back on when it finds another system, and `GRUB_RECORDFAIL_TIMEOUT=0` on Ubuntu; `menu_auto_hide` on Rocky) and regenerates the GRUB config. A backup is kept at `/etc/default/grub.linux-on-mac.bak`. Hold **Shift** or press **Esc** during start-up to see the menu.

| Option | What it does |
|---|---|
| `--menu 5` | Show the GRUB menu for 5 seconds instead of hiding it |
| `--refind` | Also install **rEFInd**: a graphical macOS / Linux picker at every start-up (Ubuntu) |
| `--macos-next` | Restart into **macOS once**: for keyboards the Mac doesn't detect at power-on |
| `--dry-run` | Show what it would do, change nothing |

### Still stops at the grey Mac startup screen?

If the Mac keeps stopping at its own startup screen (**EFI Boot** / macOS disk) and only starts Ubuntu when you pick it, set the default once:

1. **From the startup screen:** select **EFI Boot**, hold **Ctrl** until the arrow turns circular, then press **Enter**.
2. **If that doesn't stick, use macOS Recovery.** It allows `bless --setBoot`, which macOS itself blocks. Hold **⌘ + R** (Windows keyboard: **Windows + R**) at power-on → Utilities → Terminal:

   ```bash
   diskutil mount disk0s1
   ```

   ```bash
   ls /Volumes/EFI/EFI
   ```

   ```bash
   bless --mount /Volumes/EFI --file /Volumes/EFI/EFI/ubuntu/shimx64.efi --setBoot
   ```

   ```bash
   reboot
   ```

   For Rocky Linux, use `/Volumes/EFI/EFI/rocky/shimx64.efi`. If `disk0s1` isn't the ~300 MB EFI partition, check `diskutil list`.

By hand on Ubuntu, the same fix looks like this (replace `0000` with your *ubuntu* entry and `0080` with the others):

```bash
sudo efibootmgr -v
```

```bash
sudo chattr -i /sys/firmware/efi/efivars/efi-boot-device-7c436110-ab2a-4bbb-a880-fe41995c9f82
```

```bash
sudo rm /sys/firmware/efi/efivars/efi-boot-device-7c436110-ab2a-4bbb-a880-fe41995c9f82
```

```bash
sudo efibootmgr -o 0000,0080
```

---

## Part 8: Switching between macOS and Linux

| To… | Do this |
|---|---|
| Start Linux | Just power on (after `linux-fix-boot.sh`) |
| Make Linux the default from the grey startup screen | Select **EFI Boot**, hold **Ctrl** and press **Enter** |
| Start macOS once | Hold **Option** / **Alt** at power-on and pick the macOS disk, **or** in Linux: `sudo ./linux-fix-boot.sh --macos-next && sudo reboot` |
| Make macOS the default | In macOS: System Settings → General → Startup Disk → macOS disk → Restart |
| Make Linux the default again | In Linux: `sudo ./linux-fix-boot.sh` |
| A menu at every start-up | In Linux: `sudo ./linux-fix-boot.sh --refind` |

---

## Startup keys

| Hold at power-on | Apple keyboard | Windows keyboard |
|---|---|---|
| Choose the startup disk / USB | ⌥ Option | **Alt** |
| Recovery from the disk | ⌘ + R | **Windows + R** |
| Internet Recovery (newest macOS) | ⌥ + ⌘ + R | **Alt + Windows + R** |
| Internet Recovery (original macOS) | ⇧ + ⌥ + ⌘ + R | **Shift + Alt + Windows + R** |
| Reset NVRAM (about 20 s) | ⌥ + ⌘ + P + R | **Alt + Windows + P + R** |
| macOS Safe Mode | ⇧ Shift | **Shift** |

On a Mac, **Alt = Option** and the **Windows key = Command**. In Linux, the Windows key opens the app overview and copy/paste is Ctrl+C / Ctrl+V (Ctrl+Shift+C / V in Terminal).

---

## Troubleshooting

| Problem | Fix |
|---|---|
| Holding Alt/Option does nothing; the Mac starts macOS | Keyboard not detected at power-on: see [Part 4](#no-startup-keys) |
| Boot menu shows only the macOS disk, no EFI Boot | The stick wasn't written correctly. Rewrite it to the **whole** disk (`/dev/sdb`, not `sdb1`; `disk2`, not `disk2s1`), or try another stick or port |
| Black screen after choosing the installer | Add `nomodeset` to the `linux` line (Part 4) |
| Every restart shows the installer / EFI Boot screen | Remove the stick; `sudo ./linux-fix-boot.sh` (Part 7) |
| Mac starts macOS after installing Linux | `sudo ./linux-fix-boot.sh` from Linux, or choose Linux in macOS Startup Disk if it's listed |
| GRUB menu (*Ubuntu / Advanced options / UEFI Firmware Settings*) at every start | `sudo ./linux-fix-boot.sh` hides it, including when os-prober forces it on; or `--menu 5` |
| Grey Mac startup screen (**EFI Boot**, macOS disk) at every start, without holding a key | The saved startup disk is missing (usually the USB stick). Select **EFI Boot**, **hold Ctrl and press Enter** (the arrow turns circular). If it doesn't stick, set it from macOS Recovery with `bless … --setBoot` ([Part 7](#fix-boot)) |
| *Try or Install Ubuntu* menu at every start | The USB stick is still starting: unplug it, start Ubuntu, `sudo ./linux-fix-boot.sh` |
| No Wi-Fi | Use Ethernet, then `sudo ./linux-postinstall.sh` and restart |
| No sound from the built-in speakers | [CS8409 fix](https://mac.learnlinuxforwork.com/#fix) |
| `bless … --setBoot` gives `0xe00002e2` | Expected with SIP on: use Startup Disk, or a keyboard the Mac detects at power-on |
| Disk Utility can't shrink macOS | Turn FileVault off and wait; free up space; run First Aid; or paste `diskutil list` into a support request |
| Strange start-up behaviour | Reset NVRAM: **Alt + Windows + P + R** (Option + ⌘ + P + R) for 20 s. This also clears the saved startup disk |

---

## Lessons from the field (iMac 18,2, 2017)

This guide came from installing Linux on a 21.5-inch Retina 4K iMac (2017, 3.6 GHz quad-core i7, 256 GB Apple SSD SM0256L, no T2) using a Windows keyboard:

- The 256 GB SSD was split 125 GB / 125 GB with Disk Utility. An **ExFAT** placeholder works just as well as FAT.
- The Windows keyboard **wasn't detected at power-on**, so Alt never showed the boot menu.
- `bless --setBoot` (`0xe00002e2`) and `nvram recovery-boot-mode` (*not permitted*) are blocked by SIP. That's expected, not a fault.
- Making the stick selectable in **Startup Disk** gets around the keyboard problem, but the Mac then **keeps starting from the stick** until the saved startup disk is cleared. `linux-fix-boot.sh` was written for exactly that.

## Tested on

| Machine | Operating system | Status |
|---|---|---|
| iMac 18,2 (21.5-inch, 2017) | Ubuntu 26.04.1 LTS | Disk preparation, USB layout and SIP behaviour confirmed by hand; the CS8409 fix confirmed |
| Scripts | — | Checked with `shellcheck`; Ubuntu download and checksum lookup tested against releases.ubuntu.com. **The wizard, the Startup Disk method and `linux-fix-boot.sh` have not yet been run end to end on real hardware.** Report results to [school@sheastech.io](mailto:school@sheastech.io?subject=Linux-on-Mac) |

---

Licensed under the [GNU AGPL v3.0 or later](../LICENSE). Use is covered by the [Learn Linux for Work terms](https://learnlinuxforwork.com/terms).
