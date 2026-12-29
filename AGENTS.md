# domus-lab — Agent Notes

Agent-editable file. `README.md` belongs to the owner — only edit with explicit permission.

## Access
- `ssh domus-pve` -> PVE host (root). Note: the host was reset — old keys are NOT authorized; root access needs the password.
- `ssh dockers` -> docker LXC (root, key injected by Terraform).

## Flow
- `make help` — commands by category (bootstrap / ops / deploy) + env-var guidance (local x CI).
- `make bootstrap` — first run: SSH access (user `ansible`), ZFS storage, token. Asks root password (`--ask-pass`) if `PVE_ROOT_PASSWORD` is empty; CI runs non-interactive.
- `make ops-*` — explicit ops: ssh, token, add/replace/remove-disk, migrate-storage, backup.
- `make deploy` — `terraform apply` + bind + docker (compose up) + health. Runs on every infra change.
- `make health` / `make validate` — service health / syntax (CI).

## Shared config (.env, never committed)
- `PROXMOX_HOST`, `PROXMOX_TOKEN_ID`, `PROXMOX_TOKEN_SECRET`, `APPS_HOST`, `PVE_ROOT_PASSWORD`, `SSH_*_KEY_PATH`.
- Terraform reads `TF_VAR_*`; Ansible reads `lookup('env', ...)`; Makefile sources `.env`.

## Decisions
- Categories: **bootstrap** (first run) / **ops** (explicit) / **deploy** (every change). Mirrored in Makefile and ansible layout.
- **ZFS**: pool `hdd-pool` -> mount `/hdd-pool`, bound into the LXC as `mp0 /hdd-pool -> /data`. `zfs_arc_max=768MB` (host has 4GB RAM). Datasets `apps/media/downloads` (lz4, atime=off, recordsize=1M on media).
- Storage: **idempotent ensure** runs at bootstrap; **discrete ops** (add/replace/remove disk) in `ops/`. `deploy` NEVER touches host storage.
- Token: `ansible@pam!terraform` (least privilege: PVEAuditor + PVEVMAdmin on the LXC + PVEDatastoreAdmin). Secret printed by `ops-token` (local step; CI pre-provisions). Never write secrets to versioned files.
- Access: one SSH user (`ansible`, passwordless sudo) on PVE; the docker LXC is accessed as `root` (Terraform-injected key).
- Docker LXC: `vm_id=100`, static IP from `APPS_HOST`, no `mount_point` in terraform (`ignore_changes=[mount_point]`; bind via `proxmox_host` role).
- Homepage links use DNS names (`http://*.lan:<port>`); Proxmox widget URL uses the IP (server-side fetch can't resolve `.lan`).

## State
- ✅ **ZFS ativo**: pool `hdd-pool` (464G) no `/dev/sdb`, datasets `apps/media/downloads` montados no CT via `mp0..mp3` (bind de cada dataset; um bind do pool mostra os sub-datasets vazios). `chown 100000:100000 /hdd-pool` (uid do root do LXC). Dados migrados de LVM (backup em `/root/backup-hdd-pool`).
- ✅ **CT 100 `dockers`** recriado (terraform), IP `192.168.15.200`, acesso root (chave injetada). Token `ansible@pam!terraform` (role `Terraform` na raiz).
- ✅ **Deploy verde**: `make deploy` (terraform + bind + docker + compose + DNS + health) — health 13 checks. `make validate` OK.
- ✅ **Caddy HTTP-only** (porta 80): reverse proxy `http://*.lan` → apps (sem porta). Caddyfile usa `http://` explícito + `auto_https off` (senão o caddy assume https/443 e a porta 80 fica morta). `metube.lan`, `flix.lan`, `pihole.lan` etc. no Caddyfile + DNS.
- ✅ **Metube** (yt-dlp, porta 8081): downloads de YouTube/música para `/data/media/youtube` (volume `/downloads`). Testado (download real OK). Para ver no Jellyfin: adicionar library apontando para `/data/media/youtube` (UI, uma vez).
- ✅ Serviços (sem Caddy HTTPS): caddy, metube, pihole, portainer, homepage, stirling-pdf, jellyfin, radarr, sonarr, prowlarr, bazarr, qbittorrent + flixctl. Pi-hole no mesmo IP (roteador).
- ⚠️ Fixes aplicados durante o test: repos enterprise do PVE desabilitados (401 sem assinatura) + repo no-subscription; `sudo` instalado (Debian mínimo); `group_vars` em `inventory/group_vars/`; ACL do token via role `Terraform`; `HOME_ALLOWED_HOSTS` com `home.lan:3000`; Portainer link https.
- Aviso: `setup.yml` (docker) usa `apt_repository` (deprecado — trocar por `deb822_repository`).