#!/bin/sh
# Run once as root on clinicA. Install wireguard-tools first (see docs/gns3-setup.md).
# Place frr.conf, 10-wg.start and vtep.start in their target paths before you run this.
#   frr.conf     -> /etc/frr/frr.conf
#   10-wg.start  -> /etc/local.d/10-wg.start
#   vtep.start   -> /etc/local.d/vtep.start
hostname clinicA
echo clinicA > /etc/hostname
sed -i 's/^bgpd=no/bgpd=yes/' /etc/frr/daemons
echo vxlan >> /etc/modules
echo bridge >> /etc/modules
echo wireguard >> /etc/modules
mkdir -p /etc/wireguard
if [ ! -f /etc/wireguard/private.key ]; then
  ( umask 077
    wg genkey > /etc/wireguard/private.key
    wg pubkey < /etc/wireguard/private.key > /etc/wireguard/public.key )
fi
echo "Public key for clinicA:"
cat /etc/wireguard/public.key
# Create /etc/wireguard/peers.env now. Copy peers.env.example and paste the dc-vpn public key.
# Never commit private.key or share it.
chown frr:frr /etc/frr/frr.conf
chmod 640 /etc/frr/frr.conf
chmod +x /etc/local.d/10-wg.start /etc/local.d/vtep.start
rc-update add local default
rc-update add frr default
lbu commit
