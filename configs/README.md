# Device configs

Each folder holds the exact files used on that node.

| Path | Platform | Files |
| --- | --- | --- |
| cumulus/<node>/ | Cumulus VX 5.4 | interfaces, frr.conf |
| alpine/<clinic>/ | Alpine Linux with FRR 10.6 | frr.conf, vtep.start, bootstrap.sh |
| ios/ | Cisco 7200 (Dynamips) | one .cfg per router |
| vpcs/ | VPCS | one .vpc per host |

Cumulus nodes use the Linux files directly. Run `sudo systemctl disable --now nvued` first.
NVUE overwrites these files if it stays enabled. Do not run `nv set` or `nv config apply`.

Apply on Cumulus:

    sudo ifreload -a
    sudo systemctl restart frr
