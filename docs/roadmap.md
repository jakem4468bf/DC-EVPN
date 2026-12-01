# Roadmap

## Phase 2: Routing between subnets

- Second VNI and VLAN
- VRF TENANT1 with L3VNI 50001
- Symmetric IRB on the leaves and clinics
- Anycast gateway on the leaves

## Phase 3: Encrypt the WAN

VXLAN has no encryption. This phase adds a site-to-site VPN under the overlay.

- Build WireGuard or IPsec tunnels between each clinic and a data center VPN gateway
- Run the VTEP loopbacks and VXLAN traffic through the tunnels
- Capture the WAN link to show ciphertext in place of VXLAN
- Measure the MTU cost and adjust client and tunnel MTU

## Phase 4: Resilience

- Add a second border leaf and a second WAN path
- Add BFD to the BGP sessions for faster failure detection
- Peer the clinics with both borders so no single node holds the control plane

## Phase 5: Automation and testing

- Generate configs from templates with Jinja2 and a YAML inventory
- Push configs with Ansible or Netmiko
- Write a validation script that checks the expected results in docs/verification.md
- Run lint and config checks on every commit

## Phase 6: Operations

- Add interface counters and BGP state monitoring
- Document runbooks for the failure tests
