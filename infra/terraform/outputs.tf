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
