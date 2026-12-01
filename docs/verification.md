# Verification

Run the checks in order. Cumulus commands use sudo vtysh.

## 1. Underlay

| Node | Command | Expected |
| --- | --- | --- |
| spine1 | `show bgp summary` | Three neighbors on swp1, swp2, swp3 Established |
| leaf1 | `show bgp summary` | Both spines Established in IPv4 and EVPN sections |
| leaf1 | `show ip route 10.2.0.1` | BGP route with two next hops (ECMP over both spines) |
| leaf1 | `ping -c 3 -I 10.0.0.1 10.2.0.1` | 3 replies. Use the loopback of the node you run it on |
| border1 | `show ip route 10.1.0.1` | BGP route via 172.16.0.2 |
| R-DC | `show ip bgp summary` | Three neighbors with prefix counts |
| R-A | `show ip route 10.2.0.1` | BGP route via 172.16.3.2 |

## 2. Overlay

| Node | Command | Expected |
| --- | --- | --- |
| border1 | `show bgp l2vpn evpn summary` | Four Established peers: both spines and both clinics |
| leaf1 | `show evpn vni` | VNI 10010 type L2 with Remote VTEPs 3 |
| leaf1 | `show bgp l2vpn evpn route type multicast` | Type 3 routes from four VTEPs |
| clinicA | `vtysh -c "show bgp summary"` | 172.16.10.1 and 10.0.0.3 Established |
| clinicA | `vtysh -c "show evpn vni"` | VNI 10010 with Remote VTEPs 3 |

## 3. Data plane

Hosts send no traffic on boot. Ping first so the leaves learn MACs. Run each ping twice.

| Node | Command | Expected |
| --- | --- | --- |
| dc-host1 | `ping 192.168.10.21` and `ping 192.168.10.31` | Replies |
| client-a | `ping 192.168.10.31` | Replies |
| leaf1 | `show evpn mac vni 10010` | Local MAC on swp3 and remote MACs with VTEP addresses |
| leaf1 | `show bgp l2vpn evpn route type macip` | Type 2 routes for host MACs. Next hops are VTEP loopbacks |
| leaf1 | `bridge fdb show` filtered on vxlan10010 | Entries with dst 10.1.0.1 and 10.2.0.1 marked extern_learn |
| clinicA | `traceroute -s 10.1.0.1 10.2.0.1` | R-A, R-B, then 10.2.0.1. R-DC is absent |

## 4. Path proof

1. Capture the R-DC to R-A link in GNS3.
2. Ping client-b from client-a.
3. The capture shows BGP only. No UDP 4789.
4. Capture the R-A to R-B link. VXLAN with VNI 10010 appears.

## Notes

- vxlan10010 shows state UNKNOWN in `ip -br addr`. This is normal for VXLAN devices.
  Use `ip -d link show vxlan10010` and `show evpn vni` instead.
- Packet size: keep client packets under 1450 bytes.
