# Failure tests

Each test has a trigger, an expected result and a space for your observed result.

## 1. WAN link loss

Trigger on R-A:

    configure terminal
    interface FastEthernet0/0
     shutdown

Expected: the WireGuard packets from clinicA to dc-vpn reroute through R-B and R-DC. The tunnel
stays up. Tunnel traffic sometimes pauses briefly while WAN BGP converges. Restore with `no shutdown`.

Check on dc-vpn: `wg show` (latest handshake keeps refreshing) and `ping -c 3 10.99.1.2`

Result: (paste your output)

## 2. Spine loss

Trigger: stop spine1 in GNS3.

Expected: every leaf and border1 keep one working path through spine2. Pings between hosts continue.
`show ip route 10.0.0.2` on leaf1 shows a single next hop.

Result: (paste your output)

## 3. Tunnel loss

Trigger on dc-vpn: `ip link set wg-clinicA down`

Expected: the clinicA BGP and EVPN sessions drop. EVPN withdraws the clinicA routes. On leaf1,
`show evpn vni` drops to Remote VTEPs 2. Clinic A hosts lose the data center. Clinic B keeps working.
Restore with `ip link set wg-clinicA up`.

Result: (paste your output)

## 4. Border loss

Trigger on border1: `sudo ip link set swp3 down`

Expected: both clinic EVPN sessions drop. EVPN withdraws the clinic routes. On leaf1,
`show evpn vni` drops to one remote VTEP. Clinic to data center and clinic to clinic traffic both fail.

Restore with `sudo ip link set swp3 up`.

Result: (paste your output)

## 5. VPN gateway loss

Trigger: stop dc-vpn in GNS3.

Expected: both tunnels go down. Every clinic loses the data center and the other clinic.
The fabric inside the data center keeps working.

What this teaches: dc-vpn and border1 are single points of failure. Roadmap phase 5 adds a second
border and a second gateway.

Result: (paste your output)
