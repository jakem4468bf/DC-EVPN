# Troubleshooting

## Fabric and BGP

| Symptom | Check |
| --- | --- |
| BGP session stays Active or Connect | Ping the neighbor IP. For multihop sessions, ping loopback to loopback with `ping -I <own loopback> <peer loopback>` |
| `ping -I` returns "Cannot assign requested address" | The source address is not on that node. Use the node's own loopback |
| Remote VTEPs below 3 on a leaf | Run `show bgp l2vpn evpn summary` on border1. A clinic session that is down causes this |
| `show evpn mac vni 10010` is empty | No host has sent traffic yet. Ping from the hosts first |
| Pings work in the data center and fail to clinics | Confirm the leaves reach clinic loopbacks. Then check `show evpn vni` on the clinic and `wg show` on dc-vpn |
| Small pings work and large ones fail | MTU. VXLAN plus WireGuard leaves about 1390 bytes for a client IP packet |
| Cumulus config disappears | NVUE overwrote the files. Run `sudo systemctl disable --now nvued` and reapply |
| vxlan10010 shows UNKNOWN | Normal for VXLAN. Use `ip -d link show vxlan10010` |

## WireGuard and Alpine

| Symptom | Check |
| --- | --- |
| `udhcpc -i eth2` says Network is down | Alpine leaves eth2 down. Run `ip link set eth2 up` first |
| Tunnel ping returns "Required key not available" | No handshake completed. Check `wg show`. Confirm the other end is configured and the WAN underlay works with a ping to its outside address |
| `ip -br link` shows the wg interfaces but `wg show` lists no peer and a random port | The `wg set` line failed. A bad value in peers.env is the usual cause. Fix the file, then rerun the `wg set` line by hand |
| peers.env still shows PASTE text | The placeholder was never replaced. The startup script then loads no valid key |
| peers.env has a bare key with no variable name | The shell reads the key as a command and the variable stays empty. Each line needs NAME=key. Check with `cat -A /etc/wireguard/peers.env` |
| Public keys look right and the handshake still fails | Compare each node's public.key with the key stored on the peer. dc-vpn needs both clinic keys. Each clinic needs the dc-vpn key |
| Interface names are case sensitive | Type wg-clinicB with a capital B |
| Alpine loses its setup after reboot | Run `lbu commit` and confirm the scripts are in /etc/local.d with execute permission |
| Startup script errors with File exists on a second run | The links already exist. Reboot the node before you rerun the script |
| Tunnel is up and BGP over it stays down | Check ip_forward on dc-vpn (`sysctl net.ipv4.ip_forward`) and the OVERLAY prefix list on both ends |
