# Lessons 01 (IAM role), 06 (Lambda) and 07 (API Gateway REST API).
# Reuses the handler from 06-lambda/src so both lessons run the same code.

data "archive_file" "hello" {
  type        = "zip"
  source_dir  = "${path.module}/../06-lambda/src"
  output_path = "${path.module}/.build/hello.zip"
  excludes    = ["__pycache__"]
}

data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "hello" {
  name               = "${local.name}-hello-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
}

resource "aws_iam_role_policy_attachment" "hello_logs" {
  role       = aws_iam_role.hello.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Least privilege: the function may only read and write its own table.
resource "aws_iam_role_policy" "hello_table" {
  name = "shop-table"
  role = aws_iam_role.hello.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:Query"]
      Resource = aws_dynamodb_table.shop.arn
    }]
  })
}

resource "aws_cloudwatch_log_group" "hello" {
  name              = "/aws/lambda/${local.name}-hello"
  retention_in_days = 7
}

resource "aws_lambda_function" "hello" {
  function_name    = "${local.name}-hello"
  role             = aws_iam_role.hello.arn
  runtime          = "python3.12"
  handler          = "handler.handler"
  filename         = data.archive_file.hello.output_path
  source_code_hash = data.archive_file.hello.output_base64sha256
  timeout          = 10

  environment {
    variables = {
      STAGE      = var.stage
      TABLE_NAME = aws_dynamodb_table.shop.name
    }
  }

  depends_on = [aws_cloudwatch_log_group.hello, aws_iam_role_policy_attachment.hello_logs]
}

# --- REST API (API Gateway v1): GET /hello -> Lambda -------------------------
# HTTP API (apigatewayv2) is cheaper on real AWS, but the current LocalStack
# license does not include it, so this lesson uses the REST API like lesson 07.

resource "aws_api_gateway_rest_api" "api" {
  name = "${local.name}-api"
}

resource "aws_api_gateway_resource" "hello" {
  rest_api_id = aws_api_gateway_rest_api.api.id
  parent_id   = aws_api_gateway_rest_api.api.root_resource_id
  path_part   = "hello"
}

resource "aws_api_gateway_method" "hello_get" {
  rest_api_id   = aws_api_gateway_rest_api.api.id
  resource_id   = aws_api_gateway_resource.hello.id
  http_method   = "GET"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "hello" {
  rest_api_id             = aws_api_gateway_rest_api.api.id
  resource_id             = aws_api_gateway_resource.hello.id
  http_method             = aws_api_gateway_method.hello_get.http_method
  type                    = "AWS_PROXY"
  integration_http_method = "POST"
  uri                     = aws_lambda_function.hello.invoke_arn
}

resource "aws_api_gateway_deployment" "api" {
  rest_api_id = aws_api_gateway_rest_api.api.id

  # Redeploy when the route or its integration changes. Hash only stable inputs:
  # hashing whole resources picks up computed attributes and redeploys every plan.
  triggers = {
    redeploy = sha1(jsonencode([
      aws_api_gateway_resource.hello.id,
      aws_api_gateway_method.hello_get.id,
      aws_api_gateway_integration.hello.id,
      aws_api_gateway_integration.hello.uri,
    ]))
  }
  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "stage" {
  rest_api_id   = aws_api_gateway_rest_api.api.id
  deployment_id = aws_api_gateway_deployment.api.id
  stage_name    = var.stage
}

resource "aws_lambda_permission" "apigw" {
  statement_id  = "allow-rest-api"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.hello.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.api.execution_arn}/*/GET/hello"
}
