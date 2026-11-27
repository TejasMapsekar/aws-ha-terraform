variable "name" {
  type = string
}

variable "region" {
  type = string
}

variable "alert_email" {
  description = "Email for alarm notifications (confirm the subscription mail); empty = none"
  type        = string
  default     = ""
}

variable "alb_arn_suffix" {
  type = string
}

variable "target_group_arn_suffix" {
  type = string
}

variable "asg_name" {
  type = string
}

variable "db_identifier" {
  type = string
}
