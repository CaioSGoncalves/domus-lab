#!/bin/bash
set -e

echo "1/2 Sincronizando arquivos de configuração..."
rsync -avz --delete ./configs/ root@192.168.15.200:/opt/homelab/configs/

echo "2/2 Aplicando Docker Compose no servidor..."
docker --context domus compose up -d --remove-orphans
docker --context domus restart caddy filebrowser
docker --context domus image prune -f
