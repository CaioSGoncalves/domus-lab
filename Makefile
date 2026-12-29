SHELL := /bin/bash
env   := . ./.env &&

TF_DIR := terraform
ANS    := ansible

.PHONY: help bootstrap ops-ssh ops-token ops-add-disk ops-replace-disk ops-remove-disk \
        ops-migrate-storage ops-backup deploy health validate

help:
	@echo "domus-lab commands (LOCAL and CI)"
	@echo ""
	@echo "BOOTSTRAP (first run)"
	@echo "  make bootstrap              SSH access + ZFS storage + token (asks root password if PVE_ROOT_PASSWORD empty)"
	@echo ""
	@echo "OPS (explicit, on demand)"
	@echo "  make ops-ssh                install public keys (SSH_PUBLIC_KEY_PATH)"
	@echo "  make ops-token              create token and print the secret -> save in .env as PROXMOX_TOKEN_SECRET"
	@echo "  make ops-add-disk           add disk to pool (DEV_OLD=sdX DEV_NEW=sdY)"
	@echo "  make ops-replace-disk       replace disk (DEV_OLD=sdX DEV_NEW=sdY)"
	@echo "  make ops-remove-disk        remove disk (DEV=sdX)"
	@echo "  make ops-migrate-storage    migrate legacy LVM -> ZFS (DEST=/path, from ops-backup)"
	@echo "  make ops-backup             rsync data before migrations (DEST=/path)"
	@echo ""
	@echo "DEPLOY (every infra change)"
	@echo "  make deploy                 terraform apply + bind + docker (compose up) + health"
	@echo "  make health                 validate the services"
	@echo "  make validate               syntax/format (CI)"
	@echo ""
	@echo "ENV VARS: local sets them in .env (make sources it); CI must set the same vars as secrets."

bootstrap:
	@$(env) if [ -n "$$PVE_ROOT_PASSWORD" ]; then \
		cd $(ANS) && ansible-playbook -e "ansible_password=$$PVE_ROOT_PASSWORD" playbooks/bootstrap.yml; \
	else \
		cd $(ANS) && ansible-playbook --ask-pass playbooks/bootstrap.yml; \
	fi

ops-ssh:
	@$(env) cd $(ANS) && ansible-playbook playbooks/ops/ssh.yml

ops-token:
	@$(env) cd $(ANS) && ansible-playbook playbooks/ops/token.yml

ops-add-disk:
	@$(env) cd $(ANS) && ansible-playbook playbooks/ops/add-disk.yml -e "old_device=$(DEV_OLD)" -e "new_device=$(DEV_NEW)"

ops-replace-disk:
	@$(env) cd $(ANS) && ansible-playbook playbooks/ops/replace-disk.yml -e "old_device=$(DEV_OLD)" -e "new_device=$(DEV_NEW)"

ops-remove-disk:
	@$(env) cd $(ANS) && ansible-playbook playbooks/ops/remove-disk.yml -e "device=$(DEV)"

ops-migrate-storage:
	@$(env) cd $(ANS) && ansible-playbook playbooks/ops/migrate-storage.yml -e "backup_dest=$(DEST)"

ops-backup:
	@$(env) cd $(ANS) && ansible-playbook playbooks/ops/backup.yml -e "backup_dest=$(DEST)"

deploy:
	@$(env) cd $(TF_DIR) && terraform apply -auto-approve
	@$(env) cd $(ANS) && ansible-playbook playbooks/deploy.yml

health:
	@$(env) cd $(ANS) && ansible-playbook playbooks/health.yml

validate:
	@$(env) cd $(TF_DIR) && terraform fmt -check && terraform validate
	@for p in ansible/playbooks/*.yml ansible/playbooks/ops/*.yml; do \
		case "$$p" in *migrate-storage.yml) continue;; esac; \
		ansible-playbook --syntax-check "$$p" || exit 1; done
	@docker compose config --quiet
	@echo "validate OK"