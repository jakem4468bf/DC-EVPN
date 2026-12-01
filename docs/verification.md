# Verification

Run the checks in order. Cumulus commands use sudo vtysh.

## 1. WAN underlay

| Node | Command | Expected |
| --- | --- | --- |
| R-DC | `show ip bgp summary` | Two neighbors (R-A, R-B) Established |
| R-DC | `show ip route bgp` | Only 172.16 prefixes. No 10.x.x.x route |
| dc-vpn | `ping -c 3 172.16.10.2` and `ping -c 3 172.16.20.2` | 3 replies each |
| clinicA | `ping -c 3 172.16.0.1` | 3 replies |

## 2. Tunnels

| Node | Command | Expected |
| --- | --- | --- |
| dc-vpn | `wg show` | Two interfaces. Each peer shows a latest handshake and nonzero transfer counters |
| clinicA | `wg show` | One peer with endpoint 172.16.0.1:51821 and a recent handshake |
| dc-vpn | `ping -c 3 10.99.1.2` and `ping -c 3 10.99.2.2` | 3 replies each. Run twice. The first packet starts the handshake |

## 3. BGP inside the tunnels

| Node | Command | Expected |
| --- | --- | --- |
| dc-vpn | `vtysh -c "show bgp summary"` | Neighbors 10.255.0.1, 10.99.1.2 and 10.99.2.2 Established |
| clinicA | `ip route` | Default route via eth0. 10.0.0.x routes via 10.99.1.1 on wg-dc |
| clinicA | `ping -c 3 -I 10.1.0.1 10.0.0.1` | 3 replies |
| clinicA | `traceroute -s 10.1.0.1 10.2.0.1` | 10.99.1.1 then 10.2.0.1. Traffic hairpins through dc-vpn |

## 4. Fabric and EVPN

| Node | Command | Expected |
| --- | --- | --- |
| leaf1 | `show bgp summary` | Both spines Established |
| leaf1 | `ping -c 3 -I 10.0.0.1 10.2.0.1` | 3 replies. Use the loopback of the node you run it on |
| border1 | `show bgp summary` | swp1, swp2 and 10.255.0.2 Established |
| border1 | `show bgp l2vpn evpn summary` | Four Established peers: both spines and both clinics |
| leaf1 | `show evpn vni` | VNI 10010 type L2 with Remote VTEPs 3 |
| leaf1 | `show bgp l2vpn evpn route type multicast` | Type 3 routes from four VTEPs |

## 5. Data plane

Hosts send no traffic on boot. Ping first so the leaves learn MACs. Run each ping twice.

| Node | Command | Expected |
| --- | --- | --- |
| dc-host1 | `ping 192.168.10.21` and `ping 192.168.10.31` | Replies |
| client-a | `ping 192.168.10.31` | Replies |
| leaf1 | `show evpn mac vni 10010` | Local MAC on swp3 and remote MACs with VTEP addresses |
| leaf1 | `show bgp l2vpn evpn route type macip` | Type 2 routes for host MACs. Next hops are VTEP loopbacks |
| leaf1 | `bridge fdb show` filtered on vxlan10010 | Entries with dst 10.1.0.1 and 10.2.0.1 marked extern_learn |

## 6. Encryption proof

Run a ping from client-a to dc-host1 during each capture.

| Capture point | Expected |
| --- | --- |
| R-DC to R-A link | UDP between 172.16.0.1 and 172.16.10.2 on ports 51820 and 51821, shown as WireGuard. No UDP 4789. No readable ICMP |
| dc-vpn eth1 to border1 swp3 | Plain VXLAN on UDP 4789 between 10.1.0.1 and 10.0.0.1 with VNI 10010. Inner ICMP is readable |
| R-A to R-B link | No clinic to clinic traffic. Phase 1 showed VXLAN here |

Place the phase 1 capture next to the capture from this phase in evidence/. The contrast is the proof.

## 7. MTU cost

| Command | Expected |
| --- | --- |
| `ping 192.168.10.11 -l 1300` from client-a | Replies |
| `ping 192.168.10.11 -l 1450` from client-a | Slower replies or loss. Record what you see |

## Notes

- vxlan10010 shows state UNKNOWN in `ip -br addr`. This is normal for VXLAN devices.
  Use `ip -d link show vxlan10010` and `show evpn vni` instead.
- A tunnel ping that returns "Required key not available" means no handshake completed yet. See docs/troubleshooting.md.
