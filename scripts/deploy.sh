#!/bin/bash
rsync -avz --delete ./configs/ root@192.168.15.200:/opt/homelab/configs/
docker --context domus compose up -d
