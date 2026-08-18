# ==============================================================================
# Input Variables
# ==============================================================================

variable "aws_region" {
  type        = string
  description = "AWS region for deployment"
  default     = "us-east-1"
}

variable "project_name" {
  type        = string
  description = "Project name identifier prefix"
  default     = "aws-file-processor-pipeline"
}

variable "environment" {
  type        = string
  description = "Deployment environment name"
  default     = "dev"
}
