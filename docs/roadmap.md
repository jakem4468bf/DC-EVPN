# Roadmap

This roadmap lists the build order, the reason for each phase and the evidence each phase must produce.
Each phase ends with a .gns3project available in rollbacks.

**GNS3 verison halted containerlab port being made at https://github.com/jakem4468bf/DC-EVPN-CLAB**

## Status

| Phase | Name | Status |
| --- | --- | --- |
| 1 | Baseline EVPN-VXLAN with remote sites | Done |
| 2 | Encrypt the WAN with WireGuard | Done |
| 2b | Direct clinic to clinic tunnel | Planned |
| 3 | Tenant routing and a database demo | Planned |
| 4 | Policy and hardening | Planned |
| 5 | Resilience | Planned |
| 6 | Automation and testing | Planned |
| 7 | Operations and a second data center | Planned |

## Known limits and the phase that closes each

| Limit in the current design | Closed in |
| --- | --- |
| VXLAN crosses the WAN with no encryption | Phase 2 |
| Clinic traffic hairpins through the VPN gateway after phase 2 | Phase 2b |
| One Layer 2 segment and no routing between subnets | Phase 3 |
| BGP accepts any route. No authentication or limits | Phase 4 |
| Border1 and the VPN gateway are single points of failure | Phase 5 |
| Every config is applied by hand | Phase 6 |
| No monitoring and no second site | Phase 7 |

## Phase 1: Baseline EVPN-VXLAN (done)

Leaf-spine fabric with eBGP unnumbered, BGP EVPN and VXLAN VNI 10010. Two clinics join the
same Layer 2 segment as remote VTEPs. See docs/architecture.md.

Evidence: BGP and EVPN summaries, VNI table, MAC and IP routes, fdb entries, a capture showing
VXLAN in the clear on the WAN.

## Phase 2: Encrypt the WAN with WireGuard (done)

Goal: show how a data center connects remote sites over an untrusted network.

- Add a VPN gateway named dc-vpn between border1 and the WAN
- Build one WireGuard tunnel from each clinic to dc-vpn
- Run BGP, EVPN and VXLAN inside the tunnels
- Strip the overlay routes from the WAN routers so they carry only tunnel endpoint networks
- Add prefix filters so tunnel endpoint addresses never route through the tunnel
- Measure the MTU cost of VXLAN plus WireGuard

Evidence: a before and after capture on the WAN link. Before shows VXLAN in the clear.
After shows only WireGuard. A capture inside the data center shows VXLAN again, which marks
where encryption ends.

## Phase 2b: Direct clinic to clinic tunnel

Goal: show spoke to spoke traffic in a hub and spoke VPN.

- Add a WireGuard tunnel between clinicA and clinicB with BGP over it
- Let the shorter AS path move clinic traffic off dc-vpn
- Compare latency and path with the hub path

Evidence: traceroute before and after, and a capture showing traffic skip dc-vpn.

## Phase 3: Tenant routing and a database demo

Goal: route between subnets the way a hosting provider separates customers.

- Add a second VLAN and VNI
- Add VRF TENANT1 with L3VNI 50001 and symmetric IRB on the leaves and clinics
- Add an anycast gateway on the leaves
- Add a second tenant VRF and prove isolation, then leak one route on purpose
- Advertise external prefixes from the border with EVPN type 5 routes
- Place a small database on an Alpine node in the data center subnet
- Query it from a client in a clinic subnet through the tunnel

Evidence: VRF route tables, type 5 routes, an isolation test, and a query result from the clinic.

## Phase 4: Policy and hardening

Goal: replace the lab shortcuts with production habits.

- Replace no bgp ebgp-requires-policy with prefix lists and route maps
- Add maximum prefix limits and BGP authentication
- Add TTL security on the multihop sessions
- Narrow the WireGuard allowed IPs to the prefixes each peer owns
- Add a firewall on dc-vpn that allows only the WireGuard ports and BGP
- Remove unused services on every node

Evidence: a list of accepted and rejected routes, a test that a bad advertisement gets dropped, and the firewall rule set.

## Phase 5: Resilience

Goal: remove the single points of failure the failure tests exposed.

- Add a second border leaf
- Add a second VPN gateway and a second tunnel from each clinic
- Add BFD on the BGP sessions
- Use ECMP across both gateways
- Stretch goal: dual-home a host with EVPN multihoming or MLAG
- Time convergence for each failure and record the numbers

Evidence: a convergence table with before and after values.

## Phase 6: Automation and testing

Goal: build and verify the lab from code.

- Store addresses, ASNs and links in a YAML inventory
- Render configs with Jinja2
- Push configs with Ansible or Netmiko
- Write a validation script that checks the expected results in docs/verification.md
- Run linting and template checks on every commit with GitHub Actions
- Optional: a containerlab version of the FRR-only parts for a one command demo

Evidence: a passing CI run and a validation report from a live lab.

## Phase 7: Operations and a second data center

Goal: show how an operator watches and extends the network.

- Collect interface and BGP metrics with Prometheus and show them in Grafana
- Send syslog from every node to one collector
- Write runbooks for each failure test
- Optional: add a second small fabric and connect it with data center interconnect

Evidence: dashboard screenshots and the runbooks.
