# CMCC boards such as the RAX3000Q leave ART's MAC fields erased; the stock
# firmware stores the factory address in the TZPARAM partition as a
# SYS_MAC_ADDRESS record ("SYS_MAC_ADDRESS" followed by 12 hex digits).

. /lib/functions.sh
. /lib/functions/system.sh

CMCC_TZPARAM_CACHE=/tmp/.cmcc_tzparam_mac

cmcc_tzparam_mac() {
	local idx size off mac

	if [ -s "$CMCC_TZPARAM_CACHE" ]; then
		cat "$CMCC_TZPARAM_CACHE"
		return
	fi

	# smem-part names it "tzparam"; the stock kernel shows "TZPARAM"
	idx=$(find_mtd_index tzparam)
	[ -n "$idx" ] || idx=$(find_mtd_index TZPARAM)
	[ -n "$idx" ] || return
	size=$(cat /sys/class/mtd/mtd$idx/size)

	# Scan in overlapping 128 KiB windows and stop at the first record:
	# piping the whole partition through strings takes ~9 s at boot (the
	# hotplug environment ignores SIGPIPE, so strings never stops early),
	# long enough for netifd to set up WiFi before the radios exist.
	off=0
	while [ $((off * 65536)) -lt "$size" ]; do
		mac=$(dd if=/dev/mtd$idx bs=64k skip=$off count=2 2>/dev/null | \
			strings | grep -m1 -A1 '^SYS_MAC_ADDRESS$' | tail -n1 | \
			tr -dc '0-9A-Fa-f')
		[ ${#mac} -eq 12 ] && break
		mac=
		off=$((off + 1))
	done
	[ -n "$mac" ] || return

	mac=$(macaddr_canonicalize "$mac")
	echo "$mac" > "$CMCC_TZPARAM_CACHE"
	echo "$mac"
}

# Factory MAC with $1 added to the fourth byte, as stock does for WLAN
cmcc_tzparam_mac_byte4() {
	local mac b4

	mac=$(cmcc_tzparam_mac)
	[ -n "$mac" ] || return
	b4=$(printf '%02x' $(( (0x${mac:9:2} + $1) & 0xff )))
	echo "${mac:0:9}${b4}${mac:11}"
}
