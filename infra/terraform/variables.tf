variable "aws_account_id" {
  description = "The only AWS account this stack may touch."
  type        = string
  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "aws_account_id must be 12 digits."
  }
}

variable "aws_region" {
  description = "AWS region of the stack."
  type        = string
  default     = "us-west-2"
}

variable "project_name" {
  description = "Prefix of resource names and the Project tag."
  type        = string
  default     = "nba-sim"
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,31}$", var.project_name))
    error_message = "project_name must start with a letter and use up to 32 lowercase letters, digits, or dashes."
  }
}

variable "environment" {
  description = "Environment tag."
  type        = string
  default     = "prod"
}

variable "instance_type" {
  description = "EC2 instance type. Graviton (arm64) to match the AMI."
  type        = string
  default     = "t4g.micro"
  validation {
    condition     = can(regex("^(t4g|m7g|c7g|m8g|c8g)[.]", var.instance_type))
    error_message = "instance_type must be a Graviton (arm64) type, to match the AMI."
  }
}

variable "root_volume_gb" {
  description = "Size of the root EBS volume in GiB."
  type        = number
  default     = 8
}

variable "data_volume_gb" {
  description = "Size of the separately retained SQLite volume in GiB."
  type        = number
  default     = 8
}

variable "availability_zone" {
  description = "Availability zone for the instance and its SQLite volume. Pin this after the initial plan."
  type        = string
  default     = null
}

variable "backup_retention_days" {
  description = "Days before S3 deletes a snapshot."
  type        = number
  default     = 90
}

variable "cloudflare_account_id" {
  description = "Cloudflare account that owns the tunnel."
  type        = string
}

variable "cloudflare_zone_id" {
  description = "ID of the active Cloudflare Free zone that owns the app hostname."
  type        = string
}

variable "hostname" {
  description = "Fully qualified public hostname in the Cloudflare zone without a final dot."
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9-]+([.][a-z0-9-]+)+$", var.hostname))
    error_message = "hostname must be a lowercase fully qualified domain name."
  }
}

variable "alert_email" {
  description = "Optional notification email for nightly backup failures and low CPU credits."
  type        = string
  default     = null
}
