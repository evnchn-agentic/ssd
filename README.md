<img src="archive/images/hero_banner.png" width="280" align="right" alt="Six SSDs orbiting a hexagonal pendant" />

# ssd

**Firmware updates and SMART monitoring for every SSD in a multi-node homelab — four Lenovo OEM drives flashed, three methods, zero bricks, and one `_ENC` binary that turned out to need no decryption.**

> Built entirely through agentic coding with [Claude Code](https://claude.ai/code). The agent researched firmware versions, extracted binaries from Lenovo packages, deployed tools over SSH, and flashed drives in-place on Linux — while the human handled the one step that required hands: swapping an NVMe between chassis for the SATA flash.

---

## Flashing your own drive

Find your exact model with `sudo nvme id-ctrl /dev/nvme0n1 | grep -E "^mn |^fr "` (NVMe) or `sudo smartctl -i /dev/sda` (SATA).

| Exact model | Firmware in the package | Package | Runs on |
|---|---|---|---|
| INTEL SSDPEKKF256G8L, SSDPEKKF512G8L, SSDPEKKF010T8L | L15P | [isful03.zip](https://download.lenovo.com/pccbbs/mobiles/isful03.zip) ([notes](https://download.lenovo.com/pccbbs/mobiles/isful03.txt)) | Linux, [section 2](#2-intel-pro-7600p--linux-native-flashing-180-178) |
| SAMSUNG MZVLB256HAHQ-000L7 | 1L2QEXD7 | [fwnva70.exe](https://download.lenovo.com/pccbbs/mobiles/fwnva70.exe) ([notes](https://download.lenovo.com/pccbbs/mobiles/fwnva70.txt)) | Windows, or Linux with `nvme-cli`, [section 3](#3-samsung-pm981--the-encrypted-firmware-172) |
| INTEL SSDSC2KF240H6L | LSFL44P | [fwsa14w.zip](https://download.lenovo.com/pccbbs/mobiles/fwsa14w.zip) ([notes](https://download.lenovo.com/pccbbs/mobiles/fwsa14w.txt)) | Windows 10 (64-bit) only, [section 4](#4-intel-pro-5400s--windows-required-creative-bootstrapping-156) |

- **Back up the drive first.** Lenovo warns that losing power during the update can damage it.
- **Match the whole model number.** MZVLB256H**B**HQ-000L7 is a different drive with different firmware (5M2QEXH7).
- **On Windows, run only `fwwinsd.exe`.** Lenovo warns that the other programs in the package could ruin the drive.
- **Shut down and power on again afterwards**, even if the new version already shows. Lenovo's notes for all three packages say the drive will not work properly until you do.

Lenovo supports the PM981 package on Windows only; the `nvme-cli` route is what worked on the one drive here. Versions and links checked against Lenovo's release notes on 31 December 2026. The flashing itself was done once, in March and April 2026, on the four drives below.

## The Problem

A homelab-wide SMART scan revealed that several nodes were running Lenovo OEM SSDs with outdated firmware. One drive (.156's Intel Pro 5400s) had 252 reallocated sectors, 92 uncorrectable errors, and 12 CRC errors on only 2,226 power-on hours — a pattern consistent with previous-owner PSU abuse. Firmware updates wouldn't fix physical NAND damage, but they could improve block management and address known bugs.

The complication: Lenovo OEM drives use proprietary firmware tracks (L-prefix for Intel, leading-digit revision for Samsung) that aren't available through standard tools. Solidigm Storage Tool says "No Firmware Update Available." Samsung Magician refuses to touch OEM drives. LVFS/fwupd has nothing. The firmware exists only inside Lenovo's own packages, and all but one of those need Windows.

## The Drives

| Node | Drive | Model | Before | After | Gap |
|---|---|---|---|---|---|
| .180 | Intel Pro 7600p 256GB NVMe | SSDPEKKF256G8L | L08P | **L15P** | 7 versions behind |
| .178 | Intel Pro 7600p 256GB NVMe | SSDPEKKF256G8L | L12P | **L15P** | 3 versions behind |
| .172 | Samsung PM981 256GB NVMe | MZVLB256HAHQ-000L7 | 0L2QEXD7 | **1L2QEXD7** | 1 revision behind |
| .156 | Intel Pro 5400s 240GB SATA | SSDSC2KF240H6L | LSFL43P | **LSFL44P** | 1 version behind |

## Prelude: Disk migration on .156

Before the firmware work began, .156's boot drive was migrated from a Samsung 860 EVO 500GB (SATA) to the Intel Pro 5400s 240GB (SATA). The Samsung was larger but the Intel was the target drive. Since `dd` wouldn't work (465G source > 224G destination, despite only 135G used), the migration used filesystem-level copy:

1. Partition sda (Intel) as GPT: 512M EFI (FAT32) + rest as ext4
2. `rsync -axHAX` from the running root to the new partition
3. Copy EFI contents
4. Update `/etc/fstab` with new UUIDs
5. `chroot` + `grub-install` + `grub-mkconfig`

One gotcha: the initial rsync missed `/usr` entirely (11GB, showed as 4K on the copy). A second targeted `rsync /usr/ /mnt/newroot/usr/` fixed it. The `usr-is-merged` symlink structure was intact but the contents weren't copied on the first pass.

## The Journey

### 1. Finding the firmware

Lenovo distributes SSD firmware through model-specific packages on their support site. The key packages:

- **[fwnva70](https://support.lenovo.com/ar/en/downloads/DS119265)** — Windows NVMe firmware for Intel Pro 7600p, Samsung PM981, and others
- **[isful03](https://support.lenovo.com/ar/en/downloads/DS119265)** — Linux-native Intel NVMe firmware updater (`irmfuu` binary + `.so` modules). Same download page, separate zip.
- **[fwsa14w](https://support.lenovo.com/us/en/downloads/DS119265)** — Windows SATA firmware for Intel Pro 2500/5400s series and others. Same download page, separate zip.

### 2. Intel Pro 7600p — Linux native flashing (.180, .178)

The `isful03.zip` package contains a Linux ELF binary (`irmfuu_7.1.25_64`) with firmware modules as shared libraries (`.so` files instead of Windows `.dll`). It runs directly on the target node:

```bash
chmod +x irmfuu_7.1.25_64
sudo ./irmfuu_7.1.25_64 show    # dry run — confirms drive detection
sudo ./irmfuu_7.1.25_64          # flash
```

The tool auto-detects the drive, validates the firmware, and flashes to NVMe firmware slot 1 with the old firmware preserved in slot 2 as fallback. The new version showed up immediately, but Lenovo's notes still require a shutdown and power-on before the drive works properly.

.180 was flashed in-place over SSH (L08P -> L15P). Later, .178's NVMe was temporarily installed in .156 via NVMe-to-miniPCIe riser and flashed there too (L12P -> L15P) — the same riser setup was reused to boot .178's Windows for the SATA flash (see section 4).

### 3. Samsung PM981 — The "encrypted" firmware (.172)

The Lenovo fwnva70 package contains Samsung firmware as `1L2QEXD7_Noformat_ENC.bin` — the "ENC" suggesting encryption. The file has Shannon entropy of 7.98 bits/byte, confirming it looks fully random.

However, the [lolyinseo/samsung-nvme-firmware](https://github.com/lolyinseo/samsung-nvme-firmware) GitHub repo hosts the same firmware for the same model. Comparing the two:

```
SHA256 (Lenovo ENC): 5d6b8374cbeab6e676310303d28e7b228e9ee777e04ef18d320986fa5ed5feff
SHA256 (GitHub):     5d6b8374cbeab6e676310303d28e7b228e9ee777e04ef18d320986fa5ed5feff
```

**Identical**, so the GitHub copy is Lenovo's file, not a decrypted version. It is not plaintext either: apart from a short readable header, the contents look random. The drive accepts the file as it is, so nothing has to be decrypted first.

On Linux you can take it straight from Lenovo's package and check it before flashing:

```bash
innoextract fwnva70.exe
cp 'code$GetExtractPath$/SAMSUNG/1L2QEXD7_Noformat_ENC.bin' 1L2QEXD7.bin
sha256sum 1L2QEXD7.bin    # must match the hash above
```

Then flash it with standard NVMe commands:

```bash
sudo nvme fw-download /dev/nvme0n1 --fw=1L2QEXD7.bin
sudo nvme fw-commit /dev/nvme0n1 --slot=2 --action=3   # action=3: activate immediately without reset
```

The PM981 supports 3 firmware slots and activation without reset (`frmw: 0x16`). On this drive the old firmware stayed in slot 1 as a fallback; check yours with `sudo nvme fw-log /dev/nvme0n1` before you flash, and give `--slot` a slot that is not the active one (`afi`). Shut down and power on again afterwards, as Lenovo's notes require.

### Samsung firmware version semantics

Samsung doesn't document their 8-character version format. The following is inferred from cross-referencing dozens of versions across consumer and OEM drives:

| Position | Char | Meaning |
|---|---|---|
| 1 | `0`/`1` | Sequential revision number (higher = newer) |
| 2 | `L` | OEM code (L = Lenovo, B = consumer retail, M = Lenovo PM981a) |
| 3-4 | `2Q` | Product generation / NAND config |
| 5-7 | `EXD` | Firmware code branch |
| 8 | `7` | Constant |

So `0L2QEXD7` -> `1L2QEXD7` is a genuine revision bump, not an OEM relabeling.

### 4. Intel Pro 5400s — Windows required, creative bootstrapping (.156)

The SATA firmware tool (`fwwinsd.exe` from fwsa14w) is Windows-only, no WinPE support, and the target node (.156) runs Linux. DeskPC had no SATA ports. USB-SATA adapters aren't supported by the tool.

Solution: pull .178's Windows NVMe, install it in .156 via NVMe-to-miniPCIe riser, boot Windows, run the firmware tool against the local SATA drive. The tool detected the drive (identifying it as "Intel SSD Pro 5400s Series Opal Ready" — not Pro 2500 as previously assumed) and flashed LSFL43P -> LSFL44P.

**Bonus:** Post-firmware-update, SMART showed reallocated sectors dropped from 252 to 191 and available reserved space increased from 94% to 96%. Why the count fell is not known, and it does not mean the damaged cells recovered.

### 5. SMART monitoring

Along the way, the existing router health dashboard (NiceGUI on .180:8090) was expanded with a `/smart` page:

- Summary table with color-coded health indicators across all nodes
- Temperature and reallocated sector history charts
- `smart_report.sh` collector deployed to all nodes via cron (every 6 hours)
- API: `POST /api/smart` for ingestion, `GET /api/smart/latest` for current state

## Tools and techniques

| Tool | Used for |
|---|---|
| `irmfuu` (Lenovo/Intel Linux binary) | Intel NVMe firmware flashing |
| `nvme-cli` (`fw-download` + `fw-commit`) | Samsung NVMe firmware flashing |
| `fwwinsd.exe` (Lenovo Windows GUI) | Intel SATA firmware flashing |
| `smartctl` / `smartmontools` | SMART health monitoring |
| `innoextract` | Extracting Inno Setup packages (fwnva70.exe) |
| `7z` | Extracting PE resources from firmware DLLs |
| NVMe firmware slots | Fallback preservation (old FW in slot 2) |
| NVMe `frmw` capability bits | Checking slot count and reset-free activation support |

## Files

```
archive/
  smart_report.sh          # SMART collector script (deployed to all nodes)
  smart_dashboard_diff.md  # Changes made to router-health main.py
  firmware_matrix.md       # Complete firmware version matrix for all 8 drives
```

## What didn't work

- **LVFS/fwupd** — Both drives detected as "Updatable" but LVFS has no Lenovo OEM firmware. Dead end.
- **Solidigm Storage Tool** — Says "No Firmware Update Available" for OEM drives. Only supports Intel retail firmware tracks.
- **Samsung Magician** — Refuses to recognize OEM PM981 drives entirely.
- **Intel SSD Firmware Update Tool v4.x** — Removed all NAND SSD support; only covers Optane now.
- **hdparm --fwdownload** — Viable for SATA but no raw Intel firmware binaries exist publicly to feed it.
- **Windows PE** — Lenovo readme explicitly states "FW update is not supported on Windows PE."

## Useful reconnaissance commands

```bash
# Identify NVMe drive and current firmware
sudo nvme id-ctrl /dev/nvme0n1 | grep -E "^fr |^mn |frmw"

# Check firmware slot count, active slot, and slot contents
sudo nvme fw-log /dev/nvme0n1
# frmw bits: bit 4 = activation without reset supported
#            bits 3:1 = number of firmware slots

# SATA drive firmware version
sudo smartctl -i /dev/sda | grep "Firmware Version"

# Extract Inno Setup installer (e.g., fwnva70.exe)
innoextract -e fwnva70.exe

# Extract PE resources from firmware DLLs
7z x firmware_module.dll -o/tmp/extracted/

# Measure entropy of a binary (Python one-liner)
python3 -c "import math,collections; d=open('file.bin','rb').read(); e=-sum((c/len(d))*math.log2(c/len(d)) for c in collections.Counter(d).values()); print(f'{e:.2f} bits/byte')"
```

## Outcome

Every Lenovo OEM drive in the homelab is now on latest firmware. The four non-OEM drives (Samsung 870 EVO, Samsung 860 EVO, Crucial BX500, SEIWHALE S3500) were already on latest or have no updates available. Continuous SMART monitoring is in place to catch any future degradation.
