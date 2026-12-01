# Data Center EVPN-VXLAN Lab with Remote Sites

A small data center fabric and two remote clinics, built in GNS3. A single Layer 2
segment stretches from the data center to both clinics across a routed WAN.

The lab runs on Cumulus Linux, FRR and Cisco 7200 routers. It uses eBGP for the
underlay and BGP EVPN with VXLAN for the overlay. Every config is plain text in this repo.

## What this shows

- How a leaf-spine data center builds its underlay with BGP unnumbered
- How EVPN distributes MAC addresses and VTEP membership with BGP
- How a data center extends a Layer 2 segment to remote sites
- How control plane and data plane take different paths
- How the network reacts to link, node and region failures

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
  border1 --- RDC[R-DC]
  RDC --- RA[R-A]
  RDC --- RB[R-B]
  RA --- RB
  RA --- clinicA
  RB --- clinicB
  clinicA --- clienta[client-a]
  clinicB --- clientb[client-b]
```

| Site | Nodes |
| --- | --- |
| Data center | spine1, spine2, leaf1, leaf2, border1 (Cumulus VX), dc-host1, dc-host2 |
| WAN | R-DC, R-A, R-B (Cisco 7200) |
| Clinic A | clinicA (FRR on Alpine), client-a |
| Clinic B | clinicB (FRR on Alpine), client-b |

## Design

| Layer | Choice |
| --- | --- |
| Fabric underlay | eBGP unnumbered. Both spines share ASN 65100. Each leaf has its own ASN |
| WAN underlay | Numbered eBGP on /30 links. One ASN per router |
| Overlay | BGP EVPN with VXLAN. VNI 10010 carries VLAN 10 and 192.168.10.0/24 |
| Route targets | Manual 65000:10010 on every VTEP because the ASNs differ |
| EVPN control plane | Clinic VTEPs peer with border1 over multihop eBGP between loopbacks |
| Data plane | VXLAN goes VTEP to VTEP. Clinic traffic skips the data center |

Read docs/architecture.md for the reasoning behind each choice.

### Addressing

| Node | Loopback (VTEP) | ASN |
| --- | --- | --- |
| spine1 | 10.0.0.11 | 65100 |
| spine2 | 10.0.0.12 | 65100 |
| leaf1 | 10.0.0.1 | 65001 |
| leaf2 | 10.0.0.2 | 65002 |
| border1 | 10.0.0.3 | 65003 |
| clinicA | 10.1.0.1 | 65021 |
| clinicB | 10.2.0.1 | 65031 |
| R-DC / R-A / R-B | none | 65010 / 65020 / 65030 |

WAN links use 172.16.0.0/30 through 172.16.3.0/30, plus 172.16.10.0/30 and 172.16.20.0/30
for the clinic access links. Hosts sit in 192.168.10.0/24 (.11 .12 .21 .31).

## How traffic flows

Control plane: each clinic sends its EVPN routes to border1. Border1 passes them to the
spines and leaves without changing the next hop. Every VTEP then learns the others by their loopback.

Data plane: when client-a pings client-b, clinicA encapsulates the frame in VXLAN and sends
it to clinicB (10.2.0.1) over R-A and R-B. The packet never touches R-DC or the fabric.
A packet capture on the R-DC link shows no UDP 4789 during the ping.

## Requirements

- GNS3 with a GNS3 VM (tested with 16 GB RAM and 12 vCPUs)
- Cumulus VX 5.4.0 qcow2 image (download from NVIDIA)
- Alpine Linux image with FRR 10.6 installed (build your own)
- Cisco 7200 image for Dynamips (not included)

Images are not in this repo. The .gitignore blocks them.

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

This is a single-tenant Layer 2 lab. The VXLAN overlay is a tunnel and carries no encryption.
Layer 3 routing between subnets, encryption between sites and a second border are on the
roadmap. See docs/roadmap.md.

## Skills demonstrated

BGP (eBGP, unnumbered, multihop, route targets), EVPN type 2 and type 3 routes, VXLAN,
Linux bridging, Cumulus Linux, FRR, Cisco IOS, GNS3, packet capture analysis, failure testing.
