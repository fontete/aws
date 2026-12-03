# Plain AWS provider: this file is identical for LocalStack and real AWS.
# LocalStack endpoints live in localstack_override.tf (see README).
provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project
      Stage     = var.stage
      ManagedBy = "terraform"
    }
  }
}
