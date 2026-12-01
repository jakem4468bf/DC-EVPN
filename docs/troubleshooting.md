# Troubleshooting

| Symptom | Check |
| --- | --- |
| BGP session stays Active or Connect | Ping the neighbor IP. For multihop sessions, ping loopback to loopback with `ping -I <own loopback> <peer loopback>` |
| `ping -I` returns "Cannot assign requested address" | The source address is not on that node. Use the node's own loopback |
| Remote VTEPs below 3 on a leaf | Run `show bgp l2vpn evpn summary` on border1. A clinic session that is down causes this |
| `show evpn mac vni 10010` is empty | No host has sent traffic yet. Ping from the hosts first |
| Pings work in the data center and fail to clinics | Confirm leaves reach clinic loopbacks. Then check `show evpn vni` on the clinic |
| Small pings work and large ones fail | MTU. Keep client packets under 1450 bytes |
| Cumulus config disappears | NVUE overwrote the files. Run `sudo systemctl disable --now nvued` and reapply |
| Alpine loses its setup after reboot | Run `lbu commit` and confirm vtep.start is in /etc/local.d |
| vxlan10010 shows UNKNOWN | Normal for VXLAN. Use `ip -d link show vxlan10010` |
