#!/bin/bash

# --- AJUSTE ESTAS 4 VARIÁVEIS ---
CT_ID=101
TEMPLATE="local:vztmpl/debian-12-standard_12.12-1_amd64.tar.zst"
IP_CIDR="192.168.15.200/24"
GATEWAY="192.168.15.1"

# 1. Prepara e monta o HDD (/dev/sdb) no host Proxmox
mkfs.ext4 -F -L dados1 /dev/sdb
mkdir -p /mnt/dados1
UUID_SDB=$(blkid -s UUID -o value /dev/sdb)
grep -q "$UUID_SDB" /etc/fstab || echo "UUID=$UUID_SDB /mnt/dados1 ext4 defaults,nofail 0 2" >> /etc/fstab
mount -a
chown -R 101000:101000 /mnt/dados1

# 2. Cria e configura o Container LXC Debian 12 com Docker e HDD mapeado
pct create $CT_ID $TEMPLATE \
  --hostname docker-server \
  --storage local-lvm \
  --rootfs local-lvm:32 \
  --cores 4 \
  --memory 4096 \
  --swap 2048 \
  --net0 name=eth0,bridge=vmbr0,ip=$IP_CIDR,gw=$GATEWAY \
  --unprivileged 1 \
  --features nesting=1,keyctl=1 \
  --mp0 /mnt/dados1,mp=/mnt/dados1 \
  --onboot 1

# 3. Inicia o container, pede a senha no prompt, libera SSH e instala o Docker
pct start $CT_ID
sleep 5
pct exec $CT_ID passwd
pct exec $CT_ID -- bash -c "
  apt update && apt upgrade -y && \
  apt install -y curl git ca-certificates nano openssh-server rsync && \
  sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin yes/' /etc/ssh/sshd_config && \
  (systemctl restart ssh.socket ssh.service) && \
  apt install -y docker docker-compose && \
  usermod -aG docker $USER && newgrp docker
"

# 4. Configura Tailscale
grep -q 'c 10:200 rwm' /etc/pve/lxc/101.conf || echo 'lxc.cgroup2.devices.allow: c 10:200 rwm' >> /etc/pve/lxc/101.conf
grep -q '/dev/net/tun' /etc/pve/lxc/101.conf || echo 'lxc.mount.entry: /dev/net/tun dev/net/tun none bind,create=file' >> /etc/pve/lxc/101.conf
pct exec 101 -- test -c /dev/net/tun || { pct reboot 101 && sleep 10; }
pct exec 101 -- sh -c "curl -fsSL https://tailscale.com/install.sh | sh && tailscale up"

# 5. IP Foward + Rota no Tailscale
pct exec $CT_ID -- bash -c "grep -q 'net.ipv4.ip_forward = 1' /etc/sysctl.conf || echo 'net.ipv4.ip_forward = 1' >> /etc/sysctl.conf"
pct exec $CT_ID -- bash -c "sysctl -p"
pct exec $CT_ID -- bash -c "tailscale up --advertise-routes=192.168.15.200/32"
