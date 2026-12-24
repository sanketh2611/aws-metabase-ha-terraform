variable "allowed_cidr" {
  description = "Public IPv4 address allowed to access Metabase"
  type        = string

  validation {
    condition = (
      can(cidrnetmask(var.allowed_cidr)) &&
      endswith(var.allowed_cidr, "/32")
    )

    error_message = "Provide a valid IPv4 CIDR with a /32 prefix."
  }
}

variable "alert_email" {
  description = "Email for CloudWatch alerts"
  type        = string
  default     = null
}