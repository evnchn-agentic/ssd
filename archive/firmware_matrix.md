# Homelab Disk Firmware Matrix

Scanned 2026-03-31.

## Lenovo OEM Drives (updated)

| Node | IP | Drive | Model | Type | Before | After | Method | Package |
|---|---|---|---|---|---|---|---|---|
| N5095-AIO-T1 | .180 | Intel Pro 7600p 256GB | SSDPEKKF256G8L | NVMe | L08P | L15P | irmfuu Linux | isful03 |
| Netflix Rig | .178 | Intel Pro 7600p 256GB | SSDPEKKF256G8L | NVMe | L12P | L15P | irmfuu Linux (via .156) | isful03 |
| System-Product-Name | .172 | Samsung PM981 256GB | MZVLB256HAHQ-000L7 | NVMe | 0L2QEXD7 | 1L2QEXD7 | nvme-cli | fwnva70 (GitHub bin) |
| To-be-filled-by-O-E-M | .156 | Intel Pro 5400s 240GB | SSDSC2KF240H6L | SATA | LSFL43P | LSFL44P | fwwinsd Windows | fwsa14w |

## Consumer/Retail Drives (already latest)

| Node | IP | Drive | Model | Type | Firmware | Status |
|---|---|---|---|---|---|---|
| BIOSTAR-H61MLV2 | .68 | Samsung 870 EVO 500GB | Samsung SSD 870 EVO 500GB | SATA | SVT02B6Q | Latest |
| VivoBook-Flip-14 | .134 | Crucial BX500 240GB | CT240BX500SSD1 | SATA | M6CR054 | Latest |
| Battle-Axe-C-B360M-HD | .141 | SEIWHALE S3500 512GB | SEIWHALE S3500 512GB NVMe M.2 | NVMe | T1103F0L | No updates exist |
| RTX3060 | .153 | Samsung 860 EVO 500GB | Samsung SSD 860 EVO 500GB | SATA | RVT04B6Q | Latest |

## SMART Health (post-update)

| Node | Drive | Health | Realloc | Uncorr | CRC | Wear % Used | Temp | Hours |
|---|---|---|---|---|---|---|---|---|
| .68 | Samsung 870 EVO | PASSED | 0 | 0 | 0 | 1% | 38C | 10,096 |
| .134 | Crucial BX500 | PASSED | 0 | 0 | 0 | 1% | 40C | 273 |
| .141 | SEIWHALE S3500 | PASSED | 0 | 0 | 0 | 1% | 40C | 3,719 |
| .153 | Samsung 860 EVO | PASSED | 0 | 0 | 0 | 8% | 31C | 30,156 |
| .156 | Intel Pro 5400s | PASSED | 191 | 92 | 12 | 23% | 32C | 2,226 |
| .172 | Samsung PM981 | PASSED | 0 | 0 | 0 | 6% | 46C | 20,017 |
| .180 | Intel Pro 7600p | PASSED | 0 | 0 | 0 | 13% | 43C | 33,745 |

## Lenovo Firmware Packages

| Package | Type | Drives | Download |
|---|---|---|---|
| isful03.zip | Linux NVMe | Intel Pro 7600p (SSDPEKKF*G8L) | [Lenovo DS119265](https://support.lenovo.com/ar/en/downloads/DS119265) |
| fwnva70.exe | Windows NVMe | Intel Pro 7600p + Samsung PM981 + others | [Lenovo DS119265](https://support.lenovo.com/ar/en/downloads/DS119265) |
| fwsa14w.zip | Windows SATA | Intel Pro 2500/5400s (SSDSC2KF*H6L) + others | [Lenovo DS119265](https://support.lenovo.com/ar/en/downloads/DS119265) |

Note: All three packages are available from the same Lenovo support page (DS119265) as separate downloads.
