![Yongwrt for OrayBox X5 Pro](https://www.getpicion.com/wp-content/uploads/2026/09/image-2.png)

# Yongwrt for OrayBox X5 Pro

[简体中文](README.md) | [繁體中文](README.zh-TW.md) | **English**

Yongwrt firmware source for the Oray OrayBox X5 Pro (X5Pro-1258, MT7981B), based on the [ImmortalWrt](https://github.com/immortalwrt/immortalwrt) openwrt-25.12 branch (upstream commit `3a0f609352e0`). The original ImmortalWrt readme is in [README-ImmortalWrt.md](README-ImmortalWrt.md).

This repository holds the firmware source only. It does not include U-Boot.

**Firmware downloads: <https://github.com/yongnetwork/yongwrt-oraybox_x5pro/releases/latest>**

**Flashing guide (Chinese): <https://www.getpicion.com/archives/7599>**

## Before you flash

- The firmware only works with the Yongwrt U-Boot from the guide (114 MiB big-partition layout). The stock U-Boot only accepts Oray-signed images.
- The stock U-Boot is signature-locked and cannot be interrupted, so **the first U-Boot flash needs the case opened and a TTL serial adapter** (UART recovery). After that, upgrades, recovery and returning to stock can all be done from the web page.
- Before the first firmware flash from the U-Boot web page, run `mtd erase ubi` at the U-Boot prompt to clear what the stock system left behind. See the guide.

## Hardware

| | |
| --- | --- |
| SoC | MediaTek MT7981B, dual-core Cortex-A53 |
| RAM / flash | 512 MiB DDR3 / 128 MiB SPI-NAND |
| Wireless | Wi-Fi 6 dual band (2.4 GHz + 5 GHz), open-source mt76 driver |
| Ports | 4 × gigabit LAN (MT7531) + 1 × 2.5G WAN (RTL8221B) |
| LEDs / buttons | red, green and blue status LEDs; reset button |

## Partitions (114 MiB layout)

| Partition | Size | Notes |
| --- | --- | --- |
| BL2 | 1 MiB | stock, untouched |
| u-boot-env | 512 KiB | U-Boot environment |
| Factory | 2 MiB | Wi-Fi calibration and MAC, untouched |
| FIP | 2 MiB | U-Boot |
| bdinfo | 512 KiB | stock device info (LAN MAC, serial number), kept |
| ubi | 114 MiB | system and package space, merged from the stock dual-system partitions |

Bad blocks are handled by NMBM, with the same mapping in U-Boot and Linux.

## Changes

- **Device support**: new `mt7981b-oraybox-x5pro.dts` and `oraybox_x5pro` in `filogic.mk`. The kernel lives in UBI and the image format is sysupgrade-tar; about 80 MB is free for packages after flashing.
- **Ports**: port names match the panel. LAN1–LAN4 are switch ports 3, 2, 1, 0 (reversed); the 2.5G WAN is an RTL8221B on MT7531 port 5.
- **MAC addresses**: LAN comes from the stock address in bdinfo, WAN is LAN + 1; 2.4 GHz comes from Factory, 5 GHz is 2.4 GHz + 1. LAN, WAN and 2.4 GHz match stock. If bdinfo was overwritten by another flashing method, the LAN MAC is derived from Factory instead (2.4 GHz − 2, the same rule stock uses).
- **Upgrades**: `platform.sh` accepts this device's sysupgrade-tar image, so upgrades from the running system can keep settings.
- **U-Boot environment**: `fw_printenv` / `fw_setenv` use the 512 KiB u-boot-env partition.
- **Default hostname**: Yongwrt.
- **Kernel module feed**: a new `CONFIG_KMODS_REPO` option points the image's kmods feed at a self-hosted repository, see below.

The tree also carries the same author's changes for other devices (Xiaomi AX3000 / AX1800 / AX6000, Redmi AX5400, CMCC MR3000D-CI / RAX3000Q, all on qualcommax), kept in line with the sister repositories. They do not affect this device's build.

## Testing

Flashed to a real unit and tested on 2026-12-18:

- Flashing: U-Boot via UART recovery, firmware from the web page, holding reset at power-on to reach the U-Boot web page, LEDs blinking while flashing. All pass.
- Back to stock: both the no-disassembly method (web + SSH) and the TTL method work, as does going from stock back to this firmware.
- Ports, MACs, both radios, settings kept across reboots, installing kernel modules online (tun / WireGuard / exFAT): all work.
- Stability: 8 hours idle with no reboot, no link loss, no memory leak; 31–34 °C.

Router ↔ PC direct transfers (no NAT, for reference only, Mbps):

| | Router → PC | PC → router |
| --- | --- | --- |
| Wired (WAN port, gigabit PC NIC) | 934 | 688 |
| 5 GHz (80 MHz, about 1 m) | 604–637 | 868–892 |
| 2.4 GHz (20 MHz, about 1 m) | 43–48 | 195–210 |

2.4 GHz download is low at close range and rises to 104–144 Mbps with transmit power set to 10–20 dBm, so the signal is simply too strong that close. 2.5G speed has not been tested yet.

## Building

You need a Linux build host with the usual ImmortalWrt dependencies.

```sh
git clone https://github.com/yongnetwork/yongwrt-oraybox_x5pro.git
cd yongwrt-oraybox_x5pro
./scripts/feeds update -a
./scripts/feeds install -a
cp oraybox_x5pro.diffconfig .config
make defconfig
make download -j8
make -j$(nproc) IGNORE_ERRORS=m
```

Images land in `bin/targets/mediatek/filogic/`:

- `*-oraybox_x5pro-squashfs-sysupgrade.bin`: flash from the U-Boot web page, or upgrade from the running system
- `*-oraybox_x5pro-initramfs-kernel.bin`: boots from RAM without writing flash

About `oraybox_x5pro.diffconfig`:

- It enables `CONFIG_ALL_KMODS`, which builds every kernel module and takes a long time. Drop that line if you only want the image.
- A few NSS-related packages fail to build, hence `IGNORE_ERRORS=m`.
- `CONFIG_KMODS_REPO` points at the author's kernel module feed. Only an image with exactly the same kernel vermagic (`f66a7421…`) can install modules from it. Your own build will usually differ, so remove the line or point it at your own feed. The publishing script is [scripts/publish-kmods.sh](scripts/publish-kmods.sh).

Feed revisions used for the build:

| feed | commit |
| --- | --- |
| packages | `84bd86384928` |
| luci | `d6167ea0645c` |
| routing | `cc66db23430a` |
| telephony | `2618106d5846` |

## Defaults

- Web admin at `192.168.1.1`, user `root`, no password
- Hostname `Yongwrt`
- Wi-Fi has no password by default; set one after flashing

## License

GPL-2.0, like OpenWrt and ImmortalWrt; see [COPYING](COPYING).
