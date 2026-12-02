#!/bin/sh
# Flash the RG350M-SYS image to the internal card (TF1) in a card reader.
#
#   ./flash.sh              normal image (output/)
#   ./flash.sh testrig      test image (output-testrig/)
#   ./flash.sh [testrig] /dev/sdX    use this device instead of detecting it
#
# Finds the card reader card by itself (removable USB/MMC disk up to 256 GB),
# shows it, asks once, unmounts it and writes the image with sudo dd.
set -e

TOP=$(cd "$(dirname "$0")" && pwd)
O="$TOP/output"
if [ "$1" = testrig ]; then
	O="$TOP/output-testrig"
	shift
fi
IMG="$O/images/rg350m-sys.img"
DEV=$1

[ -r "$IMG" ] || { echo "No image at $IMG, build it first (./build.sh)." >&2; exit 1; }

# Candidates: whole disks (no CD drives) on USB or MMC, with a medium inserted, up to 256 GB.
candidates() {
	lsblk -dnbpo NAME,TYPE,TRAN,SIZE | while read -r name type tran size; do
		[ "$type" = disk ] || continue
		case "$tran" in usb|mmc) ;; *) continue ;; esac
		[ "$size" -gt 0 ] && [ "$size" -le 274877906944 ] && echo "$name"
	done
}

if [ -z "$DEV" ]; then
	set -- $(candidates)
	case $# in
		0) echo "No SD card found. Is the card in the reader?" >&2; exit 1 ;;
		1) DEV=$1 ;;
		*)
			echo "Several cards found:"
			i=0
			for d in "$@"; do
				i=$((i + 1))
				echo "  $i) $d  $(lsblk -dno SIZE,MODEL "$d")"
			done
			printf "Number: "
			read -r n
			DEV=$(eval echo "\${$n}")
			;;
	esac
fi

[ -b "$DEV" ] || { echo "$DEV is not a block device." >&2; exit 1; }
# Never a disk that holds a mounted system path.
if lsblk -nro MOUNTPOINTS "$DEV" | grep -qxE '/|/boot|/home|/usr|/var|\[SWAP\]'; then
	echo "$DEV holds a system mount, refusing." >&2
	exit 1
fi

echo
echo "Image:  $IMG"
echo "Target: $DEV"
lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS "$DEV"
echo
echo "EVERYTHING on $DEV will be erased."
printf "Type 'ja' to continue: "
read -r answer
[ "$answer" = ja ] || { echo "Cancelled."; exit 1; }

for p in $(lsblk -lnpo NAME "$DEV" | tail -n +2); do
	if [ -n "$(lsblk -no MOUNTPOINTS "$p")" ]; then
		udisksctl unmount -b "$p" >/dev/null 2>&1 || sudo umount "$p"
	fi
done

sudo dd if="$IMG" of="$DEV" bs=4M conv=fsync status=progress
sync

echo
echo "Done. Put the card back into the RG350M (TF1) and switch it on."
