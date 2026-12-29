# domus-lab

Proxmox homelab managed by IaC: **Make** (orchestration) + **Terraform** (infra) + **Ansible** (config).

## Tree

```
domus-lab/
├── .env.example          # shared config (copy to .env — never commit .env)
├── Makefile              # bootstrap / ops-* / deploy / health / validate
├── terraform/            # docker LXC (bpg/proxmox, vars via TF_VAR_*)
├── ansible/
│   ├── inventory/hosts.yml
│   ├── group_vars/all.yml
│   ├── roles/proxmox_host/   # ssh, token, storage ZFS, bind
│   ├── roles/docker_host/    # setup, deploy, health
│   └── playbooks/            # bootstrap · ops/* · deploy · health
├── apps/homepage/config/ # dashboard (services.yaml + icons)
└── docker-compose.yml    # services of the docker LXC
```

## Services (docker LXC 192.168.15.200)

| Service | Port |
|---|---|
| Pi-hole (DNS/adblock) | 53, web 8087 |
| Portainer | 9443 |
| Homepage | 3000 |
| Stirling-PDF | 8080 |
| Jellyfin | 8096 |
| Radarr / Sonarr | 7878 / 8989 |
| Prowlarr / Bazarr | 9696 / 6767 |
| qBittorrent | 8085 |
| Metube (YouTube) | 8081 |
| Caddy (proxy HTTP) | 80 |
| flixctl (start/stop stack) | 9191 |

HTTP-only reverse proxy (Caddy) na porta 80 — acesso sem porta: `http://home.lan`, `http://jellyfin.lan`, `http://metube.lan`. Data on ZFS `hdd-pool` -> bound into the LXC at `/data`.

## Quick start

```bash
cp .env.example .env     # fill PROXMOX_HOST, APPS_HOST, SSH keys, (temporary) PVE_ROOT_PASSWORD
make bootstrap           # first run: access + ZFS storage + token
make ops-token           # create token; paste the secret into .env
make deploy              # terraform + bind + docker + health
```