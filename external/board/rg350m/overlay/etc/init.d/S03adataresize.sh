#!/bin/sh
# First boot: grow the data partition (the one after the system partition)
# to fill the SD card, then grow its ext4 filesystem. Runs before
# S03mountdata.sh, while it is unmounted.
#
# The two steps are checked separately: if the kernel could not pick up the
# new partition size right away, the filesystem is grown on the next boot.
# (Checking only for free space on the card left the filesystem at its
# image size forever.) Output goes to /var/log/adataresize.log.

[ -z "$1" ] || [ "x$1" = "xstart" ] || exit 0

BOOT_PARTITION=$(sed -n 's/.*root=\([[:alnum:]:\/]\+\).*/\1/p' /proc/cmdline)
case "$BOOT_PARTITION" in
	/dev/mmcblk*p[0-9]) ;;
	*) exit 0 ;;
esac

DISK=${BOOT_PARTITION%p*}
PARTNUM=$(expr ${BOOT_PARTITION##*p} + 1)
DATA=${DISK}p${PARTNUM}
NAME=${DATA##*/}
SYS=/sys/block/${DISK##*/}
LOG=/var/log/adataresize.log

[ -b "$DATA" ] || exit 0
[ "$(blkid_fs $DATA)" = ext4 ] || exit 0

mkdir -p /var/log

DISK_SECTORS=$(cat $SYS/size)
START=$(cat $SYS/$NAME/start)
SIZE=$(cat $SYS/$NAME/size)

# More than 16 MiB unused at the end of the card: grow the partition.
if [ $(expr $DISK_SECTORS - $START - $SIZE) -ge 32768 ]; then
	psplash_write "Expanding data partition..."
	echo ", +" | sfdisk --no-reread --no-tell-kernel -N $PARTNUM $DISK >>$LOG 2>&1 || exit 0
	partx -u -n $PARTNUM $DISK >>$LOG 2>&1
	SIZE=$(cat $SYS/$NAME/size)
fi

# Filesystem size in 512-byte sectors.
FS_SECTORS=$(dumpe2fs -h $DATA 2>/dev/null | awk -F: '
	/^Block count/ { n = $2 }
	/^Block size/  { b = $2 }
	END { if (n && b) printf "%.0f\n", n * b / 512 }')
[ -n "$FS_SECTORS" ] || exit 0

# Filesystem more than 16 MiB smaller than its partition: grow it.
if [ $(expr $SIZE - $FS_SECTORS) -ge 32768 ]; then
	psplash_write "Expanding data filesystem..."
	e2fsck -f -y $DATA >>$LOG 2>&1
	resize2fs $DATA >>$LOG 2>&1
fi
