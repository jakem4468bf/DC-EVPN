# Architecture

## Goal

Extend one Layer 2 segment (VLAN 10, 192.168.10.0/24) from a data center to two remote
sites across an untrusted WAN. Use standards-based protocols for the fabric and the overlay, and
WireGuard for encryption.

## Layers

1. WAN underlay: three routers act as the internet.
2. VPN layer: WireGuard tunnels from each clinic to a gateway at the data center.
3. Routing inside the tunnels: eBGP carries the VTEP loopbacks.
4. Overlay: BGP EVPN and VXLAN.

## Fabric underlay

- Fabric links use BGP unnumbered. Each link needs no IP address. BGP uses IPv6 link-local
  addresses and extended next hop encoding (RFC 8950) to carry IPv4 routes.
- The two spines share ASN 65100. Each leaf and the border has its own ASN.
- Every VTEP advertises its /32 loopback. The VTEP address is the loopback.

A side effect: spine1 does not learn spine2's loopback through the leaves. Both spines are
ASN 65100, so BGP loop prevention drops the route. This does not affect the overlay.

## WAN underlay

R-DC, R-A and R-B run eBGP on numbered /30 links. Each router advertises only its edge /30 with a
network statement. The WAN carries no loopback and no overlay route. This models an internet
provider. The routers know where the tunnel endpoints are and nothing about the data inside.

## VPN layer

Dc-vpn sits between border1 and R-DC. It has two interfaces.

- eth0 (outside) at 172.16.0.1/30 faces the WAN.
- eth1 (inside) at 10.255.0.2/30 faces border1.

Each clinic builds one WireGuard tunnel to dc-vpn. Each tunnel is a routed point-to-point link with a /30.
The clinics use a default route to their WAN router to reach the dc-vpn outside address.

Each WireGuard interface holds one peer with allowed IPs 0.0.0.0/0. BGP and the routing table decide
which prefixes use the tunnel. A production design narrows the allowed IPs to the prefixes each peer owns.

## Routing inside the tunnels

Dc-vpn runs eBGP with border1 (ASN 65003), clinicA (ASN 65021) and clinicB (ASN 65031).
It exchanges only VTEP loopbacks.

A prefix list on dc-vpn and on each clinic accepts only 10.0.0.0/8 prefixes from the tunnel. The reason is
recursive routing. If a clinic learned the dc-vpn outside address through the tunnel, the
tunnel packets would try to travel inside the tunnel and the tunnel would fail. The filter makes this
impossible.

## Overlay

EVPN carries two route types.

- Type 3 (inclusive multicast): each VTEP announces that it takes part in VNI 10010.
  Other VTEPs add it to their flood list. This builds head-end replication for BUM traffic.
- Type 2 (MAC/IP): each VTEP announces the MACs it learned locally. Remote VTEPs install them
  as forwarding entries. VXLAN interfaces run with learning off, so BGP is the only source.

VNI 10010 maps to VLAN 10 on a VLAN-aware Linux bridge. On Cumulus the mapping comes from
bridge-access 10 on the vxlan10010 interface.

FRR derives automatic route targets from ASN and VNI. Every node has a different ASN, so the
automatic values would not match. The config sets 65000:10010 as import and export on every VTEP.

## Border and clinic peering

- Clinic VTEPs peer with border1 loopback 10.0.0.3 over multihop eBGP.
- Border1 peers with both clinics at 10.1.0.1 and 10.2.0.1 the same way.
- Border1 and the spines use attribute-unchanged next-hop for EVPN. The next hop stays the
  originating VTEP loopback.

The unchanged next hop is the key design point. Without it, remote VTEPs would send VXLAN to
border1 or a spine, and the receiver would not decapsulate it. With it, each VTEP sends VXLAN
straight to the right loopback. The multihop sessions run through dc-vpn, which forwards the packets as
a plain router.

## Control plane and data plane

- Control plane: clinic, tunnel, dc-vpn, border1, spines, leaves.
- Data plane, clinic to data center: VTEP to VTEP, inside the tunnel until dc-vpn, then plain VXLAN inside the data center.
- Data plane, clinic to clinic: through dc-vpn, decrypted and encrypted again.

## MTU

| Layer | Overhead |
| --- | --- |
| WireGuard over IPv4 | 60 bytes |
| VXLAN over IPv4 | 50 bytes |

The WAN links use 1500 bytes. The WireGuard interfaces use 1440. A client IP packet then has room for
about 1390 bytes before the VTEP fragments it. A production design raises the underlay MTU.
Cumulus ports default to 9216.

## Design limits

- Border1 is a single point of failure for the control plane. If it goes down, the clinic EVPN
  sessions drop and every remote MAC route is withdrawn.
- Dc-vpn is a single point of failure for both tunnels and for the border path.
- Clinic to clinic traffic hairpins through dc-vpn.
- WireGuard allowed IPs are open. BGP has no authentication or limits apart from the prefix filter.
- One VNI and no routing between subnets.
- No BFD, so failure detection depends on BGP timers and interface state.

The roadmap addresses each item.
