variable "region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Prefix for every resource name, keeps them apart from the CLI demos."
  type        = string
  default     = "tf"
}

variable "stage" {
  description = "Deployment stage, part of resource names."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.stage)
    error_message = "stage must be dev, staging or prod."
  }
}

variable "big_order_threshold" {
  description = "Orders above this total are routed to the big-orders queue."
  type        = number
  default     = 1000000
}

locals {
  name = "${var.project}-${var.stage}"
}
