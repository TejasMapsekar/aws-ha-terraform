variable "name" {
  type = string
}

variable "cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "az_count" {
  type    = number
  default = 2
  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "Use 2 or 3 availability zones for high availability."
  }
}

variable "single_nat_gateway" {
  description = "true = one NAT for all AZs (cheaper, not AZ-fault-tolerant)"
  type        = bool
  default     = true
}

variable "log_retention_days" {
  type    = number
  default = 14
}
