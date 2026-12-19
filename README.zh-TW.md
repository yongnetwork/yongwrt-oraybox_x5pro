![Yongwrt for OrayBox X5 Pro](https://www.getpicion.com/wp-content/uploads/2026/09/image-2.png)

# Yongwrt for OrayBox X5 Pro

[简体中文](README.md) | **繁體中文** | [English](README.en.md)

貝銳蒲公英 X5 Pro(X5Pro-1258,MT7981B)的 Yongwrt 韌體原始碼，基於 [ImmortalWrt](https://github.com/immortalwrt/immortalwrt) openwrt-25.12 分支(上游提交 `3a0f609352e0`)。原 ImmortalWrt 說明見 [README-ImmortalWrt.md](README-ImmortalWrt.md)。

本倉庫只有韌體原始碼，不含 U-Boot。

**韌體下載:<https://github.com/yongnetwork/yongwrt-oraybox_x5pro/releases/latest>**

**刷機教學:<https://www.getpicion.com/archives/7599>**

## 刷機前必讀

- 韌體只能搭配教學裡的 Yongwrt U-Boot(114 MiB 大分割區配置)使用。原廠 U-Boot 只接受蒲公英簽章韌體，不能直接刷。
- 原廠 U-Boot 加了簽章鎖，無法中斷，所以**第一次刷 U-Boot 要拆機接 TTL**(序列埠救磚)。之後升級、救磚、恢復原廠都可以只用網頁完成。
- 第一次在 U-Boot 網頁刷韌體之前，要先在 U-Boot 命令列執行 `mtd erase ubi`,把原廠系統留下的資料清掉，詳見教學。

## 硬體

| 項目 | 說明 |
| --- | --- |
| SoC | MediaTek MT7981B,2 核 Cortex-A53 |
| 記憶體 / 快閃記憶體 | 512 MiB DDR3 / 128 MiB SPI-NAND |
| 無線 | Wi-Fi 6 雙頻(2.4 GHz + 5 GHz),開源 mt76 驅動 |
| 網路埠 | 4 個 Gigabit LAN(MT7531)+ 1 個 2.5G WAN(RTL8221B) |
| 燈 / 按鍵 | 紅、綠、藍三色狀態燈;重設鍵 |

## 分割區(114 MiB 大分割區)

| 分割區 | 大小 | 說明 |
| --- | --- | --- |
| BL2 | 1 MiB | 原廠，不改 |
| u-boot-env | 512 KiB | U-Boot 環境變數 |
| Factory | 2 MiB | 無線校準資料和 MAC,不改 |
| FIP | 2 MiB | U-Boot |
| bdinfo | 512 KiB | 原廠裝置資訊(LAN MAC、序號),保留 |
| ubi | 114 MiB | 系統和外掛空間，由原廠雙系統合併而來 |

快閃記憶體由 NMBM 管理壞區塊，U-Boot 和系統使用同一套對應。

## 改動

- **裝置支援**:新增 `mt7981b-oraybox-x5pro.dts` 和 `filogic.mk` 裡的 `oraybox_x5pro`。核心放在 UBI 裡，韌體格式為 sysupgrade-tar,刷入後可裝外掛的空間約 80 MB。
- **網路埠**:網路埠名稱和面板一致，LAN1–LAN4 對應交換晶片的 3、2、1、0 埠(倒序);2.5G WAN 是接在 MT7531 第 5 埠上的 RTL8221B。
- **MAC 位址**:LAN 取 bdinfo 裡的原廠位址，WAN 為 LAN +1;2.4G 取 Factory,5G 為 2.4G +1。LAN、WAN、2.4G 和原廠一致。bdinfo 被其他刷機方案覆蓋時，自動改用 Factory 推算(2.4G −2,和原廠規律一致)。
- **升級**:`platform.sh` 識別本機的 sysupgrade-tar 映像，可在系統內保留設定升級。
- **U-Boot 環境變數**:`fw_printenv` / `fw_setenv` 讀寫 512 KiB 的 u-boot-env 分割區。
- **預設主機名稱**:Yongwrt。
- **核心模組來源**:新增 `CONFIG_KMODS_REPO` 選項，映像裡的 kmods 來源指向自建倉庫，見下文。

原始碼樹裡還有同一作者其他機型(小米 AX3000 / AX1800 / AX6000、紅米 AX5400、中國移動 MR3000D-CI / RAX3000Q 等，都是 qualcommax 平台)的改動，和姊妹倉庫保持一致，不影響本機型的編譯結果。

## 實測

2026-12-18 在實機上刷入快閃記憶體實測：

- 刷機：序列埠救磚刷 U-Boot、網頁刷韌體、按住重設鍵上電進 U-Boot 網頁、刷機時指示燈閃爍，全部通過。
- 恢復原廠：免拆(網頁 + SSH)和接 TTL 兩種方法都走通；從原廠再刷回本韌體也走通。
- 網路埠、MAC、兩路無線、重開機後保留設定、線上安裝核心模組(tun / WireGuard / exFAT)都正常。
- 穩定性：空載連續 8 小時，無重開機、無斷線、記憶體無洩漏，溫度 31–34°C。

路由器和電腦之間直接收發(不經過 NAT,僅供參考，單位 Mbps):

| 項目 | 路由器 → 電腦 | 電腦 → 路由器 |
| --- | --- | --- |
| 有線(WAN 埠，電腦 Gigabit 網卡) | 934 | 688 |
| 5 GHz(80 MHz,約 1 公尺) | 604–637 | 868–892 |
| 2.4 GHz(20 MHz,約 1 公尺) | 43–48 | 195–210 |

2.4 GHz 下載在近距離偏低，把發射功率調到 10–20 dBm 後升到 104–144 Mbps,是訊號過強所致。2.5G 速率尚未實測。

## 編譯

需要 Linux 編譯環境，相依套件和 ImmortalWrt 官方要求相同。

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

產物在 `bin/targets/mediatek/filogic/`:

- `*-oraybox_x5pro-squashfs-sysupgrade.bin`:在 U-Boot 網頁刷入，或在系統內升級
- `*-oraybox_x5pro-initramfs-kernel.bin`:記憶體開機用，不寫入快閃記憶體

關於 `oraybox_x5pro.diffconfig`:

- 它開了 `CONFIG_ALL_KMODS`,會把全部核心模組都編出來，耗時很長。只想要韌體映像的話，刪掉這一行。
- 有個別 NSS 相關的套件編譯不過，所以要加 `IGNORE_ERRORS=m` 跳過。
- `CONFIG_KMODS_REPO` 指向作者發布的核心模組來源。只有核心 vermagic 完全一致的韌體(`f66a7421…`)才能安裝那裡的模組。自己編的韌體 vermagic 一般不同，請刪掉這一行，或改成你自己的來源。發布腳本是 [scripts/publish-kmods.sh](scripts/publish-kmods.sh)。

當時編譯用的 feeds 版本:

| feed | 提交 |
| --- | --- |
| packages | `84bd86384928` |
| luci | `d6167ea0645c` |
| routing | `cc66db23430a` |
| telephony | `2618106d5846` |

## 預設設定

- 管理位址 `192.168.1.1`,使用者 `root`,無密碼
- 主機名稱 `Yongwrt`
- Wi-Fi 預設沒有密碼，刷完請先設定

## 授權

和 OpenWrt / ImmortalWrt 一樣，以 GPL-2.0 發布，見 [COPYING](COPYING)。
