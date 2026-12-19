#!/bin/sh
# Publish this build's kernel modules to the self-hosted repository that
# CONFIG_KMODS_REPO points images at. Run after a successful build.
#
# usage: scripts/publish-kmods.sh <rclone remote:bucket>
#
# The modules are staged in bin/kmods-repo/targets/<target>/<subtarget>/kmods/
# <kernel version>-<release>-<vermagic>/ with an index signed by the build key.
# Uploads use "rclone copy", which never deletes, so images built against an
# older kernel keep finding their modules.

set -e

[ -n "$1" ] || { echo "usage: $0 <rclone remote:bucket>" >&2; exit 1; }
DEST=$1

TOPDIR=$(cd "$(dirname "$0")/.." && pwd)
cd "$TOPDIR"

conf() { sed -n "s/^CONFIG_$1=\"\{0,1\}\([^\"]*\)\"\{0,1\}\$/\1/p" .config; }
BOARD=$(conf TARGET_BOARD)
SUBTARGET=$(conf TARGET_SUBTARGET)
REPO=$(conf KMODS_REPO)
PKGDIR=${PKGDIR:-bin/targets/$BOARD/$SUBTARGET/packages}

set -- "$PKGDIR"/kernel-*.apk
[ $# -eq 1 ] && [ -f "$1" ] || {
	echo "expected exactly one kernel package in $PKGDIR, found: $*" >&2
	exit 1
}
KERNEL_APK=$1

# kernel-6.12.103~<vermagic>-r1.apk -> 6.12.103-1-<vermagic>
KVER=$(basename "$KERNEL_APK" | sed -E 's/^kernel-([0-9.]+)~([0-9a-f]+)-r([0-9]+)\.apk$/\1-\3-\2/')
REL=targets/$BOARD/$SUBTARGET/kmods/$KVER
OUT=bin/kmods-repo/$REL

# every kmod version starts with the kernel version; this skips leftovers
# from an earlier kernel that may still sit in $PKGDIR
mkdir -p "$OUT"
cp "$KERNEL_APK" "$PKGDIR"/kmod-*-"${KVER%%-*}"[.-]*.apk "$OUT"/
(cd "$OUT" && "$TOPDIR"/staging_dir/host/bin/apk mkndx \
	--root "$TOPDIR" --keys-dir "$TOPDIR" --allow-untrusted \
	--sign "$TOPDIR"/private-key.pem --output packages.adb *.apk)

# packages first and the index last, so the index never refers to a file
# that is not there yet
rclone copy --s3-no-check-bucket --exclude packages.adb bin/kmods-repo "$DEST"
rclone copy --s3-no-check-bucket --include packages.adb bin/kmods-repo "$DEST"

[ -n "$REPO" ] || exit 0
URL=$REPO/$REL/packages.adb
if [ "$(curl -sfL "$URL" | md5sum)" = "$(md5sum < "$OUT"/packages.adb)" ]; then
	echo "published $URL"
else
	echo "the public $URL does not match the local index" >&2
	exit 1
fi
