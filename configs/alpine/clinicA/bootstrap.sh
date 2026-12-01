#!/bin/sh
# Run once as root on clinicA. Paste frr.conf and vtep.start into place first.
hostname clinicA
echo clinicA > /etc/hostname
sed -i 's/^bgpd=no/bgpd=yes/' /etc/frr/daemons
echo vxlan >> /etc/modules
echo bridge >> /etc/modules
chown frr:frr /etc/frr/frr.conf
chmod 640 /etc/frr/frr.conf
chmod +x /etc/local.d/vtep.start
rc-update add local default
rc-update add frr default
/etc/local.d/vtep.start
lbu commit
