# Architecture

## Goal

Extend one Layer 2 segment (VLAN 10, 192.168.10.0/24) from a data center to two remote
sites. Use standards-based protocols only: BGP, EVPN and VXLAN.

## Underlay

The underlay gives every VTEP loopback a route to every other one.

- Fabric links use BGP unnumbered. Each link needs no IP address. BGP uses IPv6 link-local
  addresses and extended next hop encoding (RFC 8950) to carry IPv4 routes.
- The two spines share ASN 65100. Each leaf and the border has its own ASN. This is a common
  leaf-spine eBGP pattern and keeps path selection simple.
- The WAN uses numbered eBGP on /30 links. Each WAN router has its own ASN.
- Every VTEP advertises its /32 loopback. The VTEP address is the loopback.

A side effect: spine1 does not learn spine2's loopback through the leaves. Both spines are
ASN 65100, so BGP loop prevention drops the route. This does not affect the overlay.

## Overlay

EVPN carries two route types in this lab.

- Type 3 (inclusive multicast): each VTEP announces that it takes part in VNI 10010.
  Other VTEPs add it to their flood list. This builds head-end replication for BUM traffic.
- Type 2 (MAC/IP): each VTEP announces the MACs it learned locally. Remote VTEPs install them
  as forwarding entries. VXLAN interfaces run with learning off, so BGP is the only source.

VNI 10010 maps to VLAN 10 on a VLAN-aware Linux bridge. On Cumulus the mapping comes from
bridge-access 10 on the vxlan10010 interface.

## Route targets

FRR derives automatic route targets from ASN and VNI. Every node has a different ASN, so the
automatic values would not match. The config sets 65000:10010 as import and export on every VTEP.

## Border and clinic peering

Border1 connects the fabric to the WAN. The clinics do not peer with the leaves.

- Clinic VTEPs peer with border1 loopback 10.0.0.3 over multihop eBGP.
- Border1 peers with both clinics at 10.1.0.1 and 10.2.0.1 the same way.
- Border1 and the spines use attribute-unchanged next-hop for EVPN. The next hop stays the
  originating VTEP loopback.

The unchanged next hop is the key design point. Without it, remote VTEPs would send VXLAN to
border1 or a spine, and border1 would not decapsulate it. With it, each VTEP sends VXLAN
straight to the right loopback.

## Control plane and data plane

- Control plane: clinic to border1 to spines to leaves.
- Data plane: VTEP to VTEP across the WAN.

For client-a to client-b, the VXLAN packet goes clinicA to R-A to R-B to clinicB. R-DC and the
fabric see none of it.

## MTU

VXLAN adds 50 bytes. The WAN links use 1500 bytes. Clients must send packets under 1450 bytes.
A production design raises the underlay MTU. Cumulus ports default to 9216.

## Design limits

- Border1 is a single point of failure for the control plane. If it goes down, the clinic EVPN
  sessions drop and every remote MAC route is withdrawn, including clinic to clinic.
- No encryption on the WAN. VXLAN is a tunnel and gives no confidentiality.
- One VNI and no routing between subnets.
- No BFD, so failure detection depends on BGP timers and interface state.

The roadmap addresses each item.
