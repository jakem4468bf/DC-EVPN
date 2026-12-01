# Device configs

Each folder holds the exact files used on that node.

| Path | Platform | Files |
| --- | --- | --- |
| cumulus/<node>/ | Cumulus VX 5.4 | interfaces, frr.conf |
| alpine/<clinic>/ | Alpine Linux with FRR 10.6 and WireGuard | frr.conf, 10-wg.start, vtep.start, bootstrap.sh, peers.env.example |
| alpine/dc-vpn/ | Alpine Linux with FRR 10.6 and WireGuard | frr.conf, 10-wg.start, bootstrap.sh, peers.env.example |
| ios/ | Cisco 7200 (Dynamips) | one .cfg per router |
| vpcs/ | VPCS | one .vpc per host |

## Cumulus

Cumulus nodes use the Linux files directly. Run `sudo systemctl disable --now nvued` first.
NVUE overwrites these files if it stays enabled. Do not run `nv set` or `nv config apply`.

    sudo ifreload -a
    sudo systemctl restart frr

## Alpine nodes

Startup scripts go in /etc/local.d. They run in name order at boot, so 10-wg.start runs before
vtep.start. The scripts load WireGuard keys from /etc/wireguard/peers.env.

Create peers.env from the peers.env.example in each folder. Keep the variable name at the start of
each line. Paste real public keys only. The real file is not stored in this repo.

Keys never enter this repo. The .gitignore blocks key files. Generate a new key pair on each node
with the commands in bootstrap.sh.

## Scripts and images

Run `lbu commit` after changes if the image boots in diskless mode. Without it, the node loses the files at reboot.
