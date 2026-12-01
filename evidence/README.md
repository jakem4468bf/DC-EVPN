# Evidence

Store proof from your own lab run here. Reviewers trust output they see.

Capture these and name the files as shown:

| File | What to capture |
| --- | --- |
| 01-leaf1-bgp-summary.png | `show bgp summary` on leaf1 with both spines Established |
| 02-border1-evpn-summary.png | `show bgp l2vpn evpn summary` on border1 with four peers |
| 03-leaf1-evpn-vni.png | `show evpn vni` with Remote VTEPs 3 |
| 04-leaf1-macip-routes.png | `show bgp l2vpn evpn route type macip` after host pings |
| 05-leaf1-fdb.png | `bridge fdb show` filtered on vxlan10010 with extern_learn entries |
| 06-client-a-to-client-b-ping.png | VPCS ping across the WAN |
| 07-capture-rdc-link.png | Wireshark on the R-DC link during the ping with no UDP 4789 |
| 08-capture-ra-rb-link.png | Wireshark on the R-A to R-B link showing VXLAN VNI 10010 |
| 09-topology.png | GNS3 canvas with all nodes up |

Copy the text output into the Result lines in docs/failure-tests.md as well.
