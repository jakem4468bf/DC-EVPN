# Data Center EVPN-VXLAN Lab with Encrypted Remote Sites

A small data center fabric and two remote clinics, built in GNS3. One Layer 2 segment stretches
from the data center to both clinics across a routed WAN. WireGuard tunnels encrypt the WAN
path, so the overlay crosses an untrusted network without exposure.

The lab runs Cumulus Linux, FRR, WireGuard and Cisco 7200 routers. It uses eBGP for the
underlay, BGP EVPN with VXLAN for the overlay and WireGuard for site-to-site encryption.
Every config is plain text in this repo.

## What this shows

- How a leaf-spine data center builds its underlay with BGP unnumbered
- How EVPN distributes MAC addresses and VTEP membership with BGP
- How a data center extends a Layer 2 segment to remote sites
- How a VPN gateway encrypts the WAN and where encryption starts and ends
- How the WAN routers act as an internet that knows nothing about the overlay
- How the network reacts to link, node, tunnel and region failures

## Topology

```mermaid
graph TB
  spine1 --- leaf1
  spine1 --- leaf2
  spine1 --- border1
  spine2 --- leaf1
  spine2 --- leaf2
  spine2 --- border1
  leaf1 --- dchost1[dc-host1]
  leaf2 --- dchost2[dc-host2]
  border1 --- dcvpn[dc-vpn]
  dcvpn --- RDC[R-DC]
  RDC --- RA[R-A]
  RDC --- RB[R-B]
  RA --- RB
  RA --- clinicA
  RB --- clinicB
  clinicA --- clienta[client-a]
  clinicB --- clientb[client-b]
  clinicA -. WireGuard .- dcvpn
  clinicB -. WireGuard .- dcvpn
```

| Site | Nodes |
| --- | --- |
| Data center | spine1, spine2, leaf1, leaf2, border1 (Cumulus VX), dc-vpn (FRR and WireGuard on Alpine), dc-host1, dc-host2 |
| WAN | R-DC, R-A, R-B (Cisco 7200) |
| Clinic A | clinicA (FRR and WireGuard on Alpine), client-a |
| Clinic B | clinicB (FRR and WireGuard on Alpine), client-b |

## Design

| Layer | Choice |
| --- | --- |
| Fabric underlay | eBGP unnumbered. Both spines share ASN 65100. Each leaf has its own ASN |
| WAN | Three routers run eBGP and carry only the /30 edge networks. They hold no overlay routes |
| Site-to-site VPN | WireGuard tunnels from each clinic to dc-vpn. dc-vpn peers eBGP with border1 and both clinics |
| Overlay | BGP EVPN with VXLAN. VNI 10010 carries VLAN 10 and 192.168.10.0/24 |
| Route targets | Manual 65000:10010 on every VTEP because the ASNs differ |
| EVPN control plane | Clinic VTEPs peer with border1 over multihop eBGP between loopbacks, inside the tunnels |
| Data plane | VXLAN runs inside the tunnels. Clinic to clinic traffic passes through dc-vpn |

Read docs/architecture.md for the reasoning behind each choice.

### Addressing

| Node | Loopback | ASN |
| --- | --- | --- |
| spine1 | 10.0.0.11 | 65100 |
| spine2 | 10.0.0.12 | 65100 |
| leaf1 | 10.0.0.1 | 65001 |
| leaf2 | 10.0.0.2 | 65002 |
| border1 | 10.0.0.3 | 65003 |
| dc-vpn | 10.0.0.4 | 65004 |
| clinicA | 10.1.0.1 | 65021 |
| clinicB | 10.2.0.1 | 65031 |
| R-DC, R-A, R-B | none | 65010, 65020, 65030 |

| Link | Subnet |
| --- | --- |
| dc-vpn to R-DC (outside) | 172.16.0.0/30 |
| border1 to dc-vpn (inside) | 10.255.0.0/30 |
| R-DC to R-A | 172.16.1.0/30 |
| R-DC to R-B | 172.16.2.0/30 |
| R-A to R-B | 172.16.3.0/30 |
| R-A to clinicA | 172.16.10.0/30 |
| R-B to clinicB | 172.16.20.0/30 |
| WireGuard clinicA to dc-vpn | 10.99.1.0/30, UDP 51821 on dc-vpn |
| WireGuard clinicB to dc-vpn | 10.99.2.0/30, UDP 51822 on dc-vpn |

Hosts sit in 192.168.10.0/24 (.11 .12 .21 .31).

## How traffic flows

Control plane: each clinic sends its EVPN routes to border1 through its tunnel and dc-vpn.
Border1 passes them to the spines and leaves without changing the next hop. Every VTEP learns the
others by their loopback.

Data plane, clinic to data center: clinicA encapsulates the frame in VXLAN. The packet enters
the WireGuard tunnel, crosses the WAN as UDP, reaches dc-vpn, leaves the tunnel and travels
through border1 and a spine to the leaf.

Data plane, clinic to clinic: the VXLAN packet reaches dc-vpn inside one tunnel. dc-vpn decrypts it and
encrypts it again into the second tunnel. A direct clinic tunnel is on the roadmap.

A capture on the WAN shows only WireGuard on UDP 51820 to 51822. A capture on the link between dc-vpn and
border1 shows plain VXLAN on UDP 4789. Encryption ends at dc-vpn.

## Requirements

- GNS3 with a GNS3 VM (tested with 16 GB RAM and 12 vCPUs)
- Cumulus VX 5.4.0 qcow2 image (download from NVIDIA)
- Alpine Linux image with FRR 10.6 installed. WireGuard tools install with apk
- Cisco 7200 image for Dynamips (not included)

Images are not in this repo. The .gitignore blocks them and all key files.

## Quick start

1. Follow docs/gns3-setup.md to create templates and cable the topology.
2. Apply the files from configs/ to each node. See configs/README.md.
3. Run the checks in docs/verification.md.
4. Run the tests in docs/failure-tests.md.

## Repo layout

    configs/      Device configs by platform
    docs/         Architecture, setup, verification, failure tests, troubleshooting, roadmap
    evidence/     Screenshots and captures from a real run

## Scope and limits

This is a single-tenant Layer 2 lab. Border1 and dc-vpn are each a single point of failure.
BGP accepts any route from its peers apart from one prefix filter on the tunnels.
Tenant routing, policy hardening, resilience and automation are on the roadmap. See docs/roadmap.md.

## Skills demonstrated

BGP (eBGP, unnumbered, multihop, route targets, prefix filters), EVPN type 2 and type 3 routes, VXLAN,
WireGuard site-to-site VPN, Linux bridging and routing, Cumulus Linux, FRR, Cisco IOS, GNS3,
packet capture analysis, MTU planning, failure testing.
