# Evidence

Store proof from your own lab run here. Reviewers trust output they see.

Capture these and name the files as shown:

| File | What to capture |
| --- | --- |
| 01-phase1-wan-vxlan-clear.pcap or png | Capture on the R-A to R-B link before encryption, showing VXLAN UDP 4789 in the clear |
| 02-leaf1-bgp-summary.png | `show bgp summary` on leaf1 with both spines Established |
| 03-border1-evpn-summary.png | `show bgp l2vpn evpn summary` on border1 with four peers |
| 04-leaf1-evpn-vni.png | `show evpn vni` with Remote VTEPs 3 |
| 05-dc-vpn-wg-show.png | `wg show` on dc-vpn with both peers and recent handshakes |
| 06-dc-vpn-bgp-summary.png | `show bgp summary` on dc-vpn with three Established neighbors |
| 07-r-dc-bgp-routes.png | `show ip route bgp` on R-DC with only 172.16 prefixes |
| 08-wan-capture-wireguard.png | Wireshark on the R-DC to R-A link showing WireGuard and no UDP 4789 |
| 09-inside-capture-vxlan.png | Wireshark on the dc-vpn to border1 link showing readable VXLAN |
| 10-leaf1-macip-routes.png | `show bgp l2vpn evpn route type macip` after host pings |
| 11-client-a-to-client-b-ping.png | VPCS ping across the WAN |
| 12-topology.png | GNS3 canvas with all nodes up |

Never add private keys, key files or full pcaps with sensitive data. Copy the text output of each
failure test into the Result lines in docs/failure-tests.md.
