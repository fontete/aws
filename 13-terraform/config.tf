# Lessons 09 (SSM + Secrets Manager), 10 (CloudWatch) and 11 (Step Functions).

resource "aws_ssm_parameter" "db_host" {
  name  = "/${var.project}/${var.stage}/db/host"
  type  = "String"
  value = "db.local"
}

resource "aws_ssm_parameter" "db_port" {
  name  = "/${var.project}/${var.stage}/db/port"
  type  = "String"
  value = "5432"
}

# The secret's container is managed here; the real value is set out of band
# (console, CI, rotation Lambda) so it never lands in .tf files or git.
resource "aws_secretsmanager_secret" "payment" {
  name                    = "${var.project}/${var.stage}/payment"
  recovery_window_in_days = 0 # delete immediately on destroy; use 7-30 in prod
}

# --- CloudWatch: app log group, error metric filter, alarm -> SNS ------------

resource "aws_cloudwatch_log_group" "app" {
  name              = "/${var.project}/${var.stage}/app"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_metric_filter" "errors" {
  name           = "errors"
  log_group_name = aws_cloudwatch_log_group.app.name
  pattern        = "{ $.level = \"ERROR\" }"

  metric_transformation {
    name      = "AppErrors"
    namespace = "${var.project}/${var.stage}"
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "errors" {
  alarm_name          = "${local.name}-app-errors"
  namespace           = "${var.project}/${var.stage}"
  metric_name         = "AppErrors"
  statistic           = "Sum"
  period              = 60
  evaluation_periods  = 1
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.orders.arn]
}

# --- Step Functions: same order-approval flow as lesson 11 -------------------

data "aws_iam_policy_document" "sfn_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["states.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "sfn" {
  name               = "${local.name}-sfn-role"
  assume_role_policy = data.aws_iam_policy_document.sfn_assume.json
}

resource "aws_sfn_state_machine" "order_approval" {
  name       = "${local.name}-order-approval"
  role_arn   = aws_iam_role.sfn.arn
  definition = file("${path.module}/../11-step-functions/flow.asl.json")
}
