# Terraform merges any *_override.tf file on top of the matching block.
# This one points the AWS provider at LocalStack. Delete it (or run with
# `lstk terraform`, which injects the same settings) to target real AWS.
provider "aws" {
  access_key = "test"
  secret_key = "test"

  # LocalStack accepts any credentials and has no EC2 metadata service.
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  # Path-style S3 URLs (localhost:4566/bucket) avoid per-bucket DNS names.
  s3_use_path_style = true

  endpoints {
    apigateway     = "http://localhost.localstack.cloud:4566"
    cloudwatch     = "http://localhost.localstack.cloud:4566"
    cloudwatchlogs = "http://localhost.localstack.cloud:4566"
    dynamodb       = "http://localhost.localstack.cloud:4566"
    eventbridge    = "http://localhost.localstack.cloud:4566"
    iam            = "http://localhost.localstack.cloud:4566"
    lambda         = "http://localhost.localstack.cloud:4566"
    s3             = "http://s3.localhost.localstack.cloud:4566"
    secretsmanager = "http://localhost.localstack.cloud:4566"
    sfn            = "http://localhost.localstack.cloud:4566"
    sns            = "http://localhost.localstack.cloud:4566"
    sqs            = "http://localhost.localstack.cloud:4566"
    ssm            = "http://localhost.localstack.cloud:4566"
    sts            = "http://localhost.localstack.cloud:4566"
  }
}
