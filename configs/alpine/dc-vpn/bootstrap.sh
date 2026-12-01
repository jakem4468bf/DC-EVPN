#!/bin/sh
# Run once as root on dc-vpn. Install wireguard-tools first (see docs/gns3-setup.md).
# Place frr.conf and 10-wg.start in their target paths before you run this.
#   frr.conf     -> /etc/frr/frr.conf
#   10-wg.start  -> /etc/local.d/10-wg.start
hostname dc-vpn
echo dc-vpn > /etc/hostname
sed -i 's/^bgpd=no/bgpd=yes/' /etc/frr/daemons
echo wireguard >> /etc/modules
echo 'net.ipv4.ip_forward=1' > /etc/sysctl.d/10-forward.conf
mkdir -p /etc/wireguard
if [ ! -f /etc/wireguard/private.key ]; then
  ( umask 077
    wg genkey > /etc/wireguard/private.key
    wg pubkey < /etc/wireguard/private.key > /etc/wireguard/public.key )
fi
echo "Public key for dc-vpn:"
cat /etc/wireguard/public.key
# Create /etc/wireguard/peers.env now. Copy peers.env.example and paste both clinic public keys.
# Each line needs the variable name before the key. Check with: cat -A /etc/wireguard/peers.env
# Never commit private.key or share it.
chown frr:frr /etc/frr/frr.conf
chmod 640 /etc/frr/frr.conf
chmod +x /etc/local.d/10-wg.start
rc-update add local default
rc-update add frr default
lbu commit
