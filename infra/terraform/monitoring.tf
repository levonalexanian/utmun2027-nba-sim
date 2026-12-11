resource "aws_sns_topic" "ops" {
  count = var.alert_email == null ? 0 : 1
  name  = "${var.project_name}-ops"
}

resource "aws_sns_topic_subscription" "ops" {
  count     = length(aws_sns_topic.ops)
  topic_arn = aws_sns_topic.ops[0].arn
  protocol  = "email"
  endpoint  = var.alert_email
}

resource "aws_cloudwatch_metric_alarm" "backup" {
  count               = length(aws_sns_topic.ops)
  alarm_name          = "${var.project_name}-nightly-backup-missing"
  alarm_description   = "Approximate missed-nightly SQLite snapshot upload alarm"
  namespace           = local.backup_metrics
  metric_name         = "SnapshotUploaded"
  statistic           = "Sum"
  comparison_operator = "LessThanThreshold"
  threshold           = 1
  period              = 3600
  evaluation_periods  = 25
  treat_missing_data  = "breaching"
  alarm_actions       = [aws_sns_topic.ops[0].arn]
}

resource "aws_cloudwatch_metric_alarm" "replica" {
  count               = length(aws_sns_topic.ops)
  alarm_name          = "${var.project_name}-replica-sync-missing"
  alarm_description   = "No successful force-sync probe in the recent replication periods"
  namespace           = local.backup_metrics
  metric_name         = "ReplicaSyncSucceeded"
  statistic           = "Sum"
  comparison_operator = "LessThanThreshold"
  threshold           = 1
  period              = 300
  evaluation_periods  = 3
  treat_missing_data  = "breaching"
  alarm_actions       = [aws_sns_topic.ops[0].arn]
}

resource "aws_cloudwatch_metric_alarm" "cpu" {
  count               = startswith(var.instance_type, "t4g.") ? length(aws_sns_topic.ops) : 0
  alarm_name          = "${var.project_name}-cpu-credits-low"
  alarm_description   = "The origin has fewer than 12 CPU credits for three five-minute periods"
  namespace           = "AWS/EC2"
  metric_name         = "CPUCreditBalance"
  statistic           = "Minimum"
  comparison_operator = "LessThanThreshold"
  threshold           = 12
  period              = 300
  evaluation_periods  = 3
  treat_missing_data  = "notBreaching"
  dimensions          = { InstanceId = aws_instance.app.id }
  alarm_actions       = [aws_sns_topic.ops[0].arn]
}
