![Yongwrt for OrayBox X5 Pro](https://www.getpicion.com/wp-content/uploads/2026/09/image-2.png)

# Yongwrt for OrayBox X5 Pro

**简体中文** | [繁體中文](README.zh-TW.md) | [English](README.en.md)

贝锐蒲公英 X5 Pro(X5Pro-1258,MT7981B)的 Yongwrt 固件源码，基于 [ImmortalWrt](https://github.com/immortalwrt/immortalwrt) openwrt-25.12 分支(上游提交 `3a0f609352e0`)。原 ImmortalWrt 说明见 [README-ImmortalWrt.md](README-ImmortalWrt.md)。

本仓库只有固件源码，不含 U-Boot。

**固件下载:<https://github.com/yongnetwork/yongwrt-oraybox_x5pro/releases/latest>**

**刷机教程:<https://www.getpicion.com/archives/7599>**

## 刷之前先看

- 固件只能配合教程里的 Yongwrt U-Boot(114 MiB 大分区布局)使用。原厂 U-Boot 只认蒲公英签名固件，不能直接刷。
- 原厂 U-Boot 加了签名锁，打断不了，所以**第一次刷 U-Boot 要拆机接 TTL**(串口救砖)。之后升级、救砖、恢复原厂都可以只用网页完成。
- 第一次在 U-Boot 网页刷固件之前，要先在 U-Boot 命令行执行 `mtd erase ubi`,把原厂系统留下的数据擦掉，详见教程。

## 硬件

| 项目 | 说明 |
| --- | --- |
| SoC | MediaTek MT7981B,2 核 Cortex-A53 |
| 内存 / 闪存 | 512 MiB DDR3 / 128 MiB SPI-NAND |
| 无线 | Wi-Fi 6 双频(2.4 GHz + 5 GHz),开源 mt76 驱动 |
| 网口 | 4 个千兆 LAN(MT7531)+ 1 个 2.5G WAN(RTL8221B) |
| 灯 / 按键 | 红、绿、蓝三色状态灯;复位键 |

## 分区(114 MiB 大分区)

| 分区 | 大小 | 说明 |
| --- | --- | --- |
| BL2 | 1 MiB | 原厂，不改 |
| u-boot-env | 512 KiB | U-Boot 环境变量 |
| Factory | 2 MiB | 无线校准数据和 MAC,不改 |
| FIP | 2 MiB | U-Boot |
| bdinfo | 512 KiB | 原厂设备信息(LAN MAC、序列号),保留 |
| ubi | 114 MiB | 系统和插件空间，原厂双系统合并而来 |

闪存由 NMBM 管理坏块，U-Boot 和系统用同一套映射。

## 改动

- **设备支持**:新增 `mt7981b-oraybox-x5pro.dts` 和 `filogic.mk` 里的 `oraybox_x5pro`。内核放在 UBI 里，固件格式是 sysupgrade-tar,刷入后可装插件的空间约 80 MB。
- **网口**:网口名称和面板一致，LAN1–LAN4 对应交换芯片的 3、2、1、0 口(倒序);2.5G WAN 是挂在 MT7531 第 5 口上的 RTL8221B。
- **MAC 地址**:LAN 取 bdinfo 里的原厂地址，WAN 为 LAN +1;2.4G 取 Factory,5G 为 2.4G +1。LAN、WAN、2.4G 和原厂一致。bdinfo 被别的刷机方案覆盖掉时，自动改用 Factory 推算(2.4G −2,和原厂规律一致)。
- **升级**:`platform.sh` 识别本机的 sysupgrade-tar 镜像，可以在系统里保留配置升级。
- **U-Boot 环境变量**:`fw_printenv` / `fw_setenv` 读写 512 KiB 的 u-boot-env 分区。
- **默认主机名**:Yongwrt。
- **内核模块源**:新增 `CONFIG_KMODS_REPO` 选项，镜像里的 kmods 源指向自建仓库，见下文。

源码树里还有同一作者其他机型(小米 AX3000 / AX1800 / AX6000、红米 AX5400、移动 MR3000D-CI / RAX3000Q 等，都是 qualcommax 平台)的改动，和姊妹仓库保持一致，不影响本机型的编译结果。

## 实测

2026-12-18 在真机上刷入闪存实测：

- 刷机：串口救砖刷 U-Boot、网页刷固件、按住复位键上电进 U-Boot 网页、刷机时指示灯闪烁，全部通过。
- 恢复原厂：免拆(网页 + SSH)和接 TTL 两种方法都走通；从原厂再刷回本固件也走通。
- 网口、MAC、两路无线、重启后保存配置、在线安装内核模块(tun / WireGuard / exFAT)都正常。
- 稳定性：空载连续 8 小时，无重启、无掉线、内存无泄漏，温度 31–34°C。

路由器和电脑之间直接收发(不经过 NAT,只作参考，单位 Mbps):

| 项目 | 路由器 → 电脑 | 电脑 → 路由器 |
| --- | --- | --- |
| 有线(WAN 口，电脑千兆网卡) | 934 | 688 |
| 5 GHz(80 MHz,约 1 米) | 604–637 | 868–892 |
| 2.4 GHz(20 MHz,约 1 米) | 43–48 | 195–210 |

2.4 GHz 下载在近距离偏低，把发射功率调到 10–20 dBm 后升到 104–144 Mbps,是信号过强所致。2.5G 速率还没有实测。

## 编译

需要 Linux 编译环境，依赖和 ImmortalWrt 官方要求相同。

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

产物在 `bin/targets/mediatek/filogic/`:

- `*-oraybox_x5pro-squashfs-sysupgrade.bin`:在 U-Boot 网页刷入，或在系统里升级
- `*-oraybox_x5pro-initramfs-kernel.bin`:内存启动用，不写闪存

关于 `oraybox_x5pro.diffconfig`:

- 它开了 `CONFIG_ALL_KMODS`,会把全部内核模块都编出来，耗时很长。只想要固件镜像的话，删掉这一行。
- 有个别 NSS 相关的包编译不过，所以要加 `IGNORE_ERRORS=m` 跳过。
- `CONFIG_KMODS_REPO` 指向作者发布的内核模块源。只有内核 vermagic 完全一致的固件(`f66a7421…`)才能装那里的模块。自己编的固件 vermagic 一般不同，请删掉这一行，或者改成你自己的源。发布脚本是 [scripts/publish-kmods.sh](scripts/publish-kmods.sh)。

当时编译用的 feeds 版本:

| feed | 提交 |
| --- | --- |
| packages | `84bd86384928` |
| luci | `d6167ea0645c` |
| routing | `cc66db23430a` |
| telephony | `2618106d5846` |

## 默认设置

- 管理地址 `192.168.1.1`,用户 `root`,无密码
- 主机名 `Yongwrt`
- Wi-Fi 默认没有密码，刷完请先设置

## 许可

和 OpenWrt / ImmortalWrt 一样，以 GPL-2.0 发布，见 [COPYING](COPYING)。
