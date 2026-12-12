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
  validation {
    condition     = can(regex("^[a-z]{2}(-[a-z0-9]+)+-[0-9]+$", var.aws_region))
    error_message = "aws_region must be an AWS region name."
  }
}

variable "project_name" {
  description = "Prefix of resource names and the Project tag."
  type        = string
  default     = "nba-sim"
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,31}$", var.project_name)) && !can(regex("^(aws|ssm)", var.project_name))
    error_message = "Use up to 32 lowercase letters, digits or dashes starting with a letter. Parameter Store reserves aws and ssm prefixes."
  }
}

variable "environment" {
  description = "Environment tag and Parameter Store path segment."
  type        = string
  default     = "prod"
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,31}$", var.environment))
    error_message = "environment must start with a letter and use up to 32 lowercase letters, digits, or dashes."
  }
}

variable "instance_type" {
  description = "EC2 instance type. Graviton (arm64) to match the AMI."
  type        = string
  default     = "t4g.micro"
  validation {
    condition     = can(regex("^(t4g|m7g|c7g|m8g|c8g)[.](nano|micro|small|medium|large|[0-9]*xlarge|metal(-[0-9]+xl)?)$", var.instance_type))
    error_message = "Specify a complete t4g, m7g, c7g, m8g or c8g Graviton instance type."
  }
}

variable "root_volume_gb" {
  description = "Size of the root EBS volume in GiB."
  type        = number
  default     = 8
  nullable    = false
  validation {
    condition     = floor(var.root_volume_gb) == var.root_volume_gb && var.root_volume_gb >= 8 && var.root_volume_gb <= 65536
    error_message = "root_volume_gb must be an integer between 8 and 65536 GiB."
  }
}

variable "data_volume_gb" {
  description = "Size of the separately retained SQLite volume in GiB."
  type        = number
  default     = 8
  nullable    = false
  validation {
    condition     = floor(var.data_volume_gb) == var.data_volume_gb && var.data_volume_gb >= 1 && var.data_volume_gb <= 65536
    error_message = "data_volume_gb must be an integer between 1 and 65536 GiB."
  }
}

variable "availability_zone" {
  description = "Availability zone for the instance and its SQLite volume. Pin this after the initial plan."
  type        = string
  default     = null
}

variable "backup_retention_days" {
  description = "Days before S3 expires current nightly snapshot objects."
  type        = number
  default     = 90
  validation {
    condition     = var.backup_retention_days > 0 && floor(var.backup_retention_days) == var.backup_retention_days
    error_message = "backup_retention_days must be a positive integer."
  }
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
    condition     = length(var.hostname) <= 253 && can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?([.][a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)+$", var.hostname))
    error_message = "hostname must be a lowercase fully qualified domain name."
  }
}

variable "alert_email" {
  description = "Optional notification email for backup and replication failures and low CPU credits."
  type        = string
  default     = null
  validation {
    condition     = var.alert_email == null ? true : can(regex("^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$", var.alert_email))
    error_message = "Omit alert_email or supply an email address without spaces."
  }
}

variable "bot_fight_mode" {
  description = "Enable zone-wide Bot Fight Mode. Use the SSM loopback path for operator dumps when enabled."
  type        = bool
  default     = false
}
