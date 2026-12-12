output "instance_id" {
  description = "SSM-managed origin instance."
  value       = aws_instance.app.id
}

output "backup_bucket" {
  description = "Private bucket containing release bundles and SQLite recovery points."
  value       = aws_s3_bucket.backups.bucket
}

output "tunnel_id" {
  description = "Cloudflare tunnel ID used by the deploy script to retrieve its connector token."
  value       = cloudflare_zero_trust_tunnel_cloudflared.app.id
}

output "app_url" {
  description = "Public HTTPS endpoint."
  value       = "https://${var.hostname}"
}

locals {
  host_env = join("\n", [
    "AWS_REGION='${var.aws_region}'",
    "AWS_DEFAULT_REGION='${var.aws_region}'",
    "AWS_USE_DUALSTACK_ENDPOINT=true",
    "AWS_EC2_METADATA_SERVICE_ENDPOINT_MODE=IPv6",
    "BACKUP_BUCKET='${aws_s3_bucket.backups.bucket}'",
    "DATA_VOLUME='${aws_ebs_volume.sqlite.id}'",
    "SECRET_PREFIX='${local.secret_prefix}'",
    "METRIC_NAMESPACE='${local.backup_metrics}'",
  ])
}

output "host_env" {
  description = "Applied host settings for the SSM rollout and host configuration command."
  value       = local.host_env
}

output "secret_prefix" {
  description = "Applied Parameter Store path for origin credentials."
  value       = local.secret_prefix
}

output "cloudflare_account_id" {
  description = "Applied Cloudflare account containing the origin tunnel."
  value       = var.cloudflare_account_id
}

output "aws_region" {
  description = "Applied region of the origin and S3 backups."
  value       = var.aws_region
}

output "recovery_alarms" {
  description = "CloudWatch alarms and metrics to verify after confirming the SNS subscription."
  value = {
    for alarm in concat(aws_cloudwatch_metric_alarm.backup, aws_cloudwatch_metric_alarm.replica) :
    alarm.alarm_name => { namespace = alarm.namespace, metric = alarm.metric_name }
  }
}
