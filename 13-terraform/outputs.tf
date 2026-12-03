output "bucket" {
  value = aws_s3_bucket.uploads.bucket
}

output "table" {
  value = aws_dynamodb_table.shop.name
}

output "jobs_queue_url" {
  value = aws_sqs_queue.jobs.url
}

output "orders_topic_arn" {
  value = aws_sns_topic.orders.arn
}

output "event_bus" {
  value = aws_cloudwatch_event_bus.shop.name
}

output "lambda_function" {
  value = aws_lambda_function.hello.function_name
}

output "state_machine_arn" {
  value = aws_sfn_state_machine.order_approval.arn
}

# On LocalStack the API answers on <api-id>.execute-api.localhost.localstack.cloud:4566.
output "hello_url" {
  value = "http://${aws_api_gateway_rest_api.api.id}.execute-api.localhost.localstack.cloud:4566/${aws_api_gateway_stage.stage.stage_name}/hello?name=Terraform"
}
