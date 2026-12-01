# Failure tests

Each test has a trigger, an expected result and a space for your observed result.

## 1. WAN link loss

Trigger on R-A:

    configure terminal
    interface FastEthernet0/0
     shutdown

Expected: clinicA reaches the data center through R-B. On leaf1, the AS path to 10.1.0.1 grows
by one hop. The EVPN session to border1 sometimes flaps briefly while BGP reconverges.
Clinic to clinic traffic keeps using the R-A to R-B link.

Check on leaf1: `sudo vtysh -c "show bgp ipv4 unicast 10.1.0.1/32"`

Result: (paste your output)

## 2. Spine loss

Trigger: stop spine1 in GNS3.

Expected: every leaf and border1 keep one working path through spine2. Pings between hosts continue.
`show ip route 10.0.0.2` on leaf1 shows a single next hop.

Result: (paste your output)

## 3. Border loss

Trigger on border1: `sudo ip link set swp3 down`

Expected: both clinic EVPN sessions drop. EVPN withdraws the clinic routes. On leaf1,
`show evpn vni` drops to one remote VTEP. Clinic hosts lose the data center. Clinic to clinic
traffic also fails after the withdrawal because the clinics learn each other only through border1.

Restore with `sudo ip link set swp3 up`.

What this teaches: a single border is a control plane single point of failure. The roadmap adds
a second border or direct clinic peering.

Result: (paste your output)
