variable "name" {
  type = string
}

variable "alb_arn_suffix" {
  type = string
}

variable "target_group_arn_suffix" {
  type = string
}

variable "db_identifier" {
  type = string
}

variable "asg_name" {
  type = string
}

variable "region" {
  type = string
}

variable "email" {
  type    = string
  default = null
}

variable "minimum_healthy_hosts" {
  type    = number
  default = 1
}