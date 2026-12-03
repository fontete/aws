# Lessons 04 (SQS + DLQ), 05 (SNS fan-out) and 08 (EventBridge rule).

resource "aws_sqs_queue" "jobs_dlq" {
  name = "${local.name}-jobs-dlq"
}

resource "aws_sqs_queue" "jobs" {
  name                       = "${local.name}-jobs"
  visibility_timeout_seconds = 30
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.jobs_dlq.arn
    maxReceiveCount     = 3
  })
}

# --- SNS topic fanning out to two queues, one of them filtered -------------

resource "aws_sns_topic" "orders" {
  name = "${local.name}-orders"
}

resource "aws_sqs_queue" "orders" {
  for_each = toset(["all", "big"])
  name     = "${local.name}-orders-${each.key}"
}

resource "aws_sqs_queue_policy" "orders_from_sns" {
  for_each  = aws_sqs_queue.orders
  queue_url = each.value.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "sns.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = each.value.arn
      Condition = { ArnEquals = { "aws:SourceArn" = aws_sns_topic.orders.arn } }
    }]
  })
}

resource "aws_sns_topic_subscription" "orders" {
  for_each             = aws_sqs_queue.orders
  topic_arn            = aws_sns_topic.orders.arn
  protocol             = "sqs"
  endpoint             = each.value.arn
  raw_message_delivery = true
  filter_policy        = each.key == "big" ? jsonencode({ tier = ["big"] }) : null
}

# --- EventBridge: custom bus, content-based rule, SQS target ----------------

resource "aws_cloudwatch_event_bus" "shop" {
  name = "${local.name}-shop-bus"
}

resource "aws_sqs_queue" "big_orders" {
  name = "${local.name}-big-orders"
}

resource "aws_cloudwatch_event_rule" "big_orders" {
  name           = "${local.name}-big-orders"
  event_bus_name = aws_cloudwatch_event_bus.shop.name
  event_pattern = jsonencode({
    source        = ["shop.orders"]
    "detail-type" = ["OrderPlaced"]
    detail        = { total = [{ numeric = [">", var.big_order_threshold] }] }
  })
}

resource "aws_cloudwatch_event_target" "big_orders" {
  rule           = aws_cloudwatch_event_rule.big_orders.name
  event_bus_name = aws_cloudwatch_event_bus.shop.name
  target_id      = "queue"
  arn            = aws_sqs_queue.big_orders.arn
}

resource "aws_sqs_queue_policy" "big_orders_from_events" {
  queue_url = aws_sqs_queue.big_orders.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "events.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = aws_sqs_queue.big_orders.arn
      Condition = { ArnEquals = { "aws:SourceArn" = aws_cloudwatch_event_rule.big_orders.arn } }
    }]
  })
}
