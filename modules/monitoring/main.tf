# Alarms an on-call engineer would actually want paged for, plus one dashboard.
resource "aws_sns_topic" "alerts" {
  name              = "${var.name}-alerts"
  kms_master_key_id = "alias/aws/sns"
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.alert_email == "" ? 0 : 1
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

locals {
  alb_dims = { LoadBalancer = var.alb_arn_suffix }
  tg_dims  = { LoadBalancer = var.alb_arn_suffix, TargetGroup = var.target_group_arn_suffix }
  db_dims  = { DBInstanceIdentifier = var.db_identifier }
  alarms = {
    alb-5xx = {
      desc   = "Load balancer returning 5xx errors", ns = "AWS/ApplicationELB",
      metric = "HTTPCode_ELB_5XX_Count", stat = "Sum", threshold = 10,
      op     = "GreaterThanThreshold", dims = local.alb_dims
    }
    unhealthy-hosts = {
      desc   = "At least one app instance failing health checks", ns = "AWS/ApplicationELB",
      metric = "UnHealthyHostCount", stat = "Maximum", threshold = 0,
      op     = "GreaterThanThreshold", dims = local.tg_dims
    }
    slow-responses = {
      desc   = "p95-ish latency: average response time above 1s", ns = "AWS/ApplicationELB",
      metric = "TargetResponseTime", stat = "Average", threshold = 1,
      op     = "GreaterThanThreshold", dims = local.alb_dims
    }
    db-cpu = {
      desc   = "Database CPU above 80%", ns = "AWS/RDS",
      metric = "CPUUtilization", stat = "Average", threshold = 80,
      op     = "GreaterThanThreshold", dims = local.db_dims
    }
    db-storage = {
      desc   = "Database free storage below 2 GB", ns = "AWS/RDS",
      metric = "FreeStorageSpace", stat = "Minimum", threshold = 2147483648,
      op     = "LessThanThreshold", dims = local.db_dims
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "this" {
  for_each            = local.alarms
  alarm_name          = "${var.name}-${each.key}"
  alarm_description   = each.value.desc
  namespace           = each.value.ns
  metric_name         = each.value.metric
  statistic           = each.value.stat
  threshold           = each.value.threshold
  comparison_operator = each.value.op
  dimensions          = each.value.dims
  period              = 60
  evaluation_periods  = 3
  datapoints_to_alarm = 2
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = var.name
  dashboard_body = jsonencode({
    widgets = [
      { type = "metric", x = 0, y = 0, width = 12, height = 6, properties = {
        title = "Requests and 5xx", region = var.region, stat = "Sum", period = 60,
        metrics = [["AWS/ApplicationELB", "RequestCount", "LoadBalancer", var.alb_arn_suffix],
        [".", "HTTPCode_ELB_5XX_Count", ".", "."]]
      } },
      { type = "metric", x = 12, y = 0, width = 12, height = 6, properties = {
        title = "Healthy vs unhealthy instances", region = var.region, stat = "Maximum", period = 60,
        metrics = [["AWS/ApplicationELB", "HealthyHostCount", "TargetGroup", var.target_group_arn_suffix, "LoadBalancer", var.alb_arn_suffix],
        [".", "UnHealthyHostCount", ".", ".", ".", "."]]
      } },
      { type = "metric", x = 0, y = 6, width = 12, height = 6, properties = {
        title   = "App CPU (ASG)", region = var.region, stat = "Average", period = 60,
        metrics = [["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", var.asg_name]]
      } },
      { type = "metric", x = 12, y = 6, width = 12, height = 6, properties = {
        title = "Database CPU and connections", region = var.region, stat = "Average", period = 60,
        metrics = [["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", var.db_identifier],
        [".", "DatabaseConnections", ".", "."]]
      } }
    ]
  })
}
