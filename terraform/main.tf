terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.74"
    }
  }
}

provider "proxmox" {
  endpoint  = var.proxmox_host
  api_token = "${var.proxmox_token_id}=${var.proxmox_token_secret}"
  insecure  = true
}

locals {
  docker_ip_addr = split("/", var.docker_ip)[0]
}

resource "proxmox_virtual_environment_container" "docker" {
  vm_id        = var.docker_id
  description  = "dockers - apps stack of domus-lab"
  node_name    = var.pve_node
  tags         = ["homelab"]
  unprivileged = true

  operating_system {
    template_file_id = var.docker_template
    type             = "debian"
  }

  initialization {
    hostname = var.docker_hostname

    dns {
      servers = [var.docker_dns]
    }

    ip_config {
      ipv4 {
        address = var.docker_ip
        gateway = var.docker_gateway
      }
    }

    user_account {
      keys = [trimspace(file(pathexpand(var.docker_ssh_public_key)))]
    }
  }

  cpu {
    cores = var.docker_cores
  }

  memory {
    dedicated = var.docker_memory
  }

  disk {
    datastore_id = var.docker_datastore
    size         = var.docker_disk
  }

  features {
    nesting = true
  }

  network_interface {
    name   = "eth0"
    bridge = var.docker_bridge
  }

  lifecycle {
    ignore_changes = [mount_point]
  }
}

output "docker_ip" {
  value = local.docker_ip_addr
}