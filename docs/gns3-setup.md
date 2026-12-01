# GNS3 setup

## GNS3 VM

- 16 GB RAM and 12 vCPUs
- Nested virtualization (VT-x) enabled so Qemu uses KVM
- On Windows, turn off Hyper-V and Memory Integrity if the VM starts slowly

Memory use: five Cumulus VX at 2048 MB, three Alpine at 512 MB, three C7200 at 256 MB, plus overhead.
Total is about 14.5 GB. If memory runs short, drop each Cumulus node to 1536 MB.

## Cumulus VX template

| Setting | Value |
| --- | --- |
| Name | Cumulus-VX |
| Binary | qemu-system-x86_64 |
| RAM | 2048 MB |
| vCPUs | 2 |
| Console | telnet |
| Disk interface | virtio |
| Adapters | 6, name format swp{port0}, type virtio-net-pci |
| Linked base VM | enabled |

Adapter 1 is eth0 (management). Leave it unconnected. Adapter 2 is swp1.
Default login is cumulus with password cumulus. The first login forces a password change.

## Alpine FRR template

| Setting | Value |
| --- | --- |
| Name | Alpine-FRR |
| RAM | 512 MB |
| vCPUs | 1 |
| Console | telnet |
| Adapters | 3, name format eth{0}, type virtio-net-pci |

Adapter 1 is eth0 (WAN). Adapter 2 is eth1 (client LAN or inside link). Adapter 3 is eth2 and exists only
for package installs.

## Routers and hosts

- C7200 with 256 MB RAM and PA-2FE-TX in slot 1 (gives fa1/0 and fa1/1)
- Set idle-pc on the first router and reuse it on the others
- VPCS for all hosts

## Cabling

| From | To |
| --- | --- |
| spine1 swp1 | leaf1 swp1 |
| spine1 swp2 | leaf2 swp1 |
| spine1 swp3 | border1 swp1 |
| spine2 swp1 | leaf1 swp2 |
| spine2 swp2 | leaf2 swp2 |
| spine2 swp3 | border1 swp2 |
| leaf1 swp3 | dc-host1 |
| leaf2 swp3 | dc-host2 |
| border1 swp3 | dc-vpn eth1 |
| dc-vpn eth0 | R-DC fa0/0 |
| R-DC fa1/0 | R-A fa0/0 |
| R-DC fa1/1 | R-B fa0/0 |
| R-A fa1/0 | R-B fa1/0 |
| R-A fa1/1 | clinicA eth0 |
| R-B fa1/1 | clinicB eth0 |
| clinicA eth1 | client-a |
| clinicB eth1 | client-b |

## Install WireGuard tools

Run on dc-vpn, clinicA and clinicB. Attach a NAT node (on the GNS3 VM) to eth2 of the node.

    ip link set eth2 up
    udhcpc -i eth2
    apk update
    apk add wireguard-tools
    modprobe wireguard
    wg --version
    lbu commit

Alpine leaves eth2 down until you bring it up. Without `ip link set eth2 up`, udhcpc reports Network is down.
Run lbu commit only if the image boots in diskless mode. Disconnect the NAT node afterward.

## Generate keys

Run on each of the three Alpine nodes. Record the public key of each node.

    mkdir -p /etc/wireguard
    umask 077
    wg genkey > /etc/wireguard/private.key
    wg pubkey < /etc/wireguard/private.key > /etc/wireguard/public.key
    cat /etc/wireguard/public.key

Never commit or share a private key.

## Build order

1. Start the Cumulus nodes. Wait two minutes.
2. Configure spine1, spine2, leaf1, leaf2.
3. Configure dc-vpn.
4. Configure R-DC, R-A, R-B.
5. Configure border1.
6. Configure clinicA and clinicB.
7. Configure the four hosts.

## Per-node steps

Cumulus:

    sudo systemctl disable --now nvued
    sudo hostnamectl set-hostname <node>
    sudo cp /etc/network/interfaces /etc/network/interfaces.orig
    sudo cp /etc/frr/frr.conf /etc/frr/frr.conf.orig
    grep bgpd /etc/frr/daemons
    sudo ifreload -a
    sudo systemctl restart frr

The nodes have no path to this repo. Paste the file contents with a tee command, for example
`sudo tee /etc/frr/frr.conf`. The grep must show bgpd=yes.

Alpine: paste frr.conf to /etc/frr/frr.conf and the scripts to /etc/local.d. Create /etc/wireguard/peers.env
from peers.env.example with the real public keys. Run `cat -A /etc/wireguard/peers.env` and confirm each line starts
with its variable name. Then run bootstrap.sh, lbu commit if needed, and reboot.

IOS: paste the .cfg file in configure terminal mode, then run write memory.

VPCS: run the ip line, then save.

## Saving and shutdown

The Cumulus files persist on the node disk. Run `sudo sync` and `sudo shutdown -h now` before
you stop a node. On Alpine, run `lbu commit` if the image boots in diskless mode.
