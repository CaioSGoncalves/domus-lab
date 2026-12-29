variable "proxmox_host" {
  description = "Proxmox host URL (TF_VAR_proxmox_host, from .env)"
  type        = string
  sensitive   = true
}

variable "proxmox_token_id" {
  description = "Proxmox API token ID (TF_VAR_proxmox_token_id, from .env)"
  type        = string
  sensitive   = true
}

variable "proxmox_token_secret" {
  description = "Proxmox API token secret (TF_VAR_proxmox_token_secret, from .env)"
  type        = string
  sensitive   = true
}

variable "pve_node" {
  description = "Proxmox node name"
  type        = string
  default     = "pve"
}

variable "docker_id" {
  description = "VMID of the docker LXC"
  type        = number
  default     = 100
}

variable "docker_hostname" {
  description = "Hostname of the docker LXC"
  type        = string
  default     = "dockers"
}

variable "docker_template" {
  description = "LXC template on Proxmox (downloaded by bootstrap)"
  type        = string
  default     = "local:vztmpl/debian-12-standard_12.12-1_amd64.tar.zst"
}

variable "docker_datastore" {
  description = "Storage for the rootfs (SSD)"
  type        = string
  default     = "local-lvm"
}

variable "docker_ip" {
  description = "Static IP of the docker LXC (CIDR), from .env"
  type        = string
}

variable "docker_gateway" {
  description = "Network gateway"
  type        = string
  default     = "192.168.15.1"
}

variable "docker_dns" {
  description = "DNS for the docker LXC (router; pihole runs inside the LXC)"
  type        = string
  default     = "192.168.15.1"
}

variable "docker_cores" {
  description = "CPU cores of the docker LXC"
  type        = number
  default     = 4
}

variable "docker_memory" {
  description = "Memory of the docker LXC (MB)"
  type        = number
  default     = 3072
}

variable "docker_disk" {
  description = "Rootfs size of the docker LXC (GB)"
  type        = number
  default     = 40
}

variable "docker_ssh_public_key" {
  description = "Path to the public key injected into the LXC (TF_VAR_docker_ssh_public_key)"
  type        = string
}

variable "docker_bridge" {
  description = "Network bridge of the docker LXC"
  type        = string
  default     = "vmbr0"
}