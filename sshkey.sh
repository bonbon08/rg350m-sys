#!/bin/sh
# Test image only: install your SSH key on the RG350M (asks once for the
# password of user od), so "ssh od@192.168.7.2" works without a password.
exec ssh-copy-id -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
	od@${1:-192.168.7.2}
