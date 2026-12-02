#!/bin/sh
# Test image only: USB Ethernet (CDC-ECM) for SSH, no WLAN on the RG350M.
# Device 192.168.7.2/24, host should use 192.168.7.1/24.

[ -z "$1" ] || [ "x$1" = "xstart" ] || exit 0

# Known login for the test image (the normal image has no password).
cp /usr/share/rg350m/testrig/shadow.od /usr/local/etc/shadow
chmod 600 /usr/local/etc/shadow

# SSH keys of the build host (build.sh testrig puts them into the image).
KEYS=/usr/share/rg350m/testrig/authorized_keys
HOMEDIR=/media/data/local/home
if [ -s $KEYS ] && ! grep -qsFf $KEYS $HOMEDIR/.ssh/authorized_keys; then
	mkdir -p $HOMEDIR/.ssh
	cat $KEYS >> $HOMEDIR/.ssh/authorized_keys
	chown -R 1000:100 $HOMEDIR/.ssh
	chmod 700 $HOMEDIR/.ssh
	chmod 600 $HOMEDIR/.ssh/authorized_keys
fi

# Keep ECM mode across boots: the udev rule (61-usb.rules) runs "usb start"
# with this mode as soon as a cable is plugged in.
CONF=/usr/local/etc/usb.conf
if ! grep -q '^USB_MODE=cdc$' $CONF 2>/dev/null; then
	sed -i '/^USB_MODE=/d' $CONF 2>/dev/null
	echo USB_MODE=cdc >> $CONF
fi

# In the background, so the boot does not wait for it.
(
	# Let udev finish its own "usb start" first. Restarting the gadget while
	# udev sets it up removed usb0 under ifup, and then xinetd (started from
	# if-up.d) never ran: ping worked, SSH did not.
	udevadm settle --timeout=10

	CFG=/sys/kernel/config/usb_gadget/mtp/configs/c.1/strings/0x409/configuration
	[ "$(cat $CFG 2>/dev/null)" = cdc ] || /usr/sbin/usb restart ecm

	for i in $(seq 1 20); do
		IF=$(ls /sys/class/net 2>/dev/null | grep '^usb' | head -n1)
		[ -n "$IF" ] && break
		sleep 1
	done

	if [ -n "$IF" ]; then
		ip addr add 192.168.7.2/24 dev "$IF" 2>/dev/null
		ip link set "$IF" up
	fi

	# Do not depend on ifup for SSH; -o: fine if it already runs.
	/sbin/start-stop-daemon -o -S -q -x /usr/sbin/xinetd -- -pidfile /run/xinetd.pid
) </dev/null >/dev/null 2>&1 &
