# ==============================================================================
# Complete Serverless File Processing Pipeline (Single-File Architecture)
# ==============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}



# ==============================================================================
# 2. Storage Layer (S3 Buckets)
# ==============================================================================

# A. Ingest Bucket (Where raw CSV files are dropped)
resource "aws_s3_bucket" "ingest" {
  bucket        = "${var.project_name}-ingest"
  force_destroy = true
}

# B. Processed Bucket (Where summary JSON reports are saved)
resource "aws_s3_bucket" "processed" {
  bucket        = "${var.project_name}-processed"
  force_destroy = true
}

# C. Web Dashboard Bucket (Static Website Hosting)
resource "aws_s3_bucket" "web" {
  bucket        = "${var.project_name}-web"
  force_destroy = true
}

resource "aws_s3_bucket_website_configuration" "web" {
  bucket = aws_s3_bucket.web.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "index.html"
  }
}

# Upload index.html
resource "aws_s3_object" "index_html" {
  bucket       = aws_s3_bucket.web.id
  key          = "index.html"
  source       = "${path.module}/../web/index.html"
  content_type = "text/html"
  etag         = filemd5("${path.module}/../web/index.html")
}

# Upload style.css
resource "aws_s3_object" "style_css" {
  bucket       = aws_s3_bucket.web.id
  key          = "style.css"
  source       = "${path.module}/../web/style.css"
  content_type = "text/css"
  etag         = filemd5("${path.module}/../web/style.css")
}


resource "aws_s3_bucket_public_access_block" "web" {
  bucket = aws_s3_bucket.web.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "web_public_read" {
  depends_on = [aws_s3_bucket_public_access_block.web]
  bucket     = aws_s3_bucket.web.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.web.arn}/*"
      }
    ]
  })
}

# ==============================================================================
# 3. Messaging Layer (SQS Queue + Dead-Letter Queue)
# ==============================================================================

# A. Dead-Letter Queue (DLQ)
resource "aws_sqs_queue" "dlq" {
  name                      = "${var.project_name}-dlq-${var.environment}"
  message_retention_seconds = 432000 # 5 days
}

# B. Main SQS Ingestion Queue
resource "aws_sqs_queue" "main" {
  name                       = "${var.project_name}-queue-${var.environment}"
  visibility_timeout_seconds = 300 # 5 minutes (gives Lambda time to process)
  message_retention_seconds  = 86400

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.dlq.arn
    maxReceiveCount     = 3
  })
}

# C. SQS Access Policy: Allow Ingest S3 Bucket to publish messages
resource "aws_sqs_queue_policy" "allow_s3" {
  queue_url = aws_sqs_queue.main.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowS3ToSendMessage"
        Effect = "Allow"
        Principal = {
          Service = "s3.amazonaws.com"
        }
        Action   = "sqs:SendMessage"
        Resource = aws_sqs_queue.main.arn
        Condition = {
          ArnEquals = {
            "aws:SourceArn" = aws_s3_bucket.ingest.arn
          }
        }
      }
    ]
  })
}

# D. S3 Event Notification -> Triggers SQS on file upload
resource "aws_s3_bucket_notification" "bucket_notification" {
  depends_on = [aws_sqs_queue_policy.allow_s3]
  bucket     = aws_s3_bucket.ingest.id

  queue {
    queue_arn     = aws_sqs_queue.main.arn
    events        = ["s3:ObjectCreated:*"]
    filter_suffix = ".csv"
  }
}

# ==============================================================================
# 4. Compute Layer (IAM & AWS Lambda)
# ==============================================================================

# A. Package Python source code into a ZIP
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/../src/lambda_processor.py"
  output_path = "${path.module}/lambda_function.zip"
}

# B. IAM Role for Lambda
resource "aws_iam_role" "lambda_role" {
  name = "${var.project_name}-lambda-role-${var.environment}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# C. IAM Policy: CloudWatch Logging + S3 Read/Write + SQS Consumer
resource "aws_iam_role_policy" "lambda_permissions" {
  name = "${var.project_name}-lambda-policy-${var.environment}"
  role = aws_iam_role.lambda_role.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # CloudWatch Logs
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      },
      # S3 Access: Read from Ingest, Write to Processed
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.ingest.arn,
          "${aws_s3_bucket.ingest.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.processed.arn,
          "${aws_s3_bucket.processed.arn}/*"
        ]
      },
      # SQS Consumer Permissions
      {
        Effect = "Allow"
        Action = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes"
        ]
        Resource = aws_sqs_queue.main.arn
      }
    ]
  })
}

# D. AWS Lambda Function
resource "aws_lambda_function" "processor" {
  filename         = data.archive_file.lambda_zip.output_path
  function_name    = "${var.project_name}-${var.environment}"
  role             = aws_iam_role.lambda_role.arn
  handler          = "lambda_processor.lambda_handler"
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  runtime          = "python3.12"
  timeout          = 60
  memory_size      = 256

  environment {
    variables = {
      PROCESSED_BUCKET = aws_s3_bucket.processed.id
      ENVIRONMENT      = var.environment
    }
  }
}

# E. SQS Event Source Mapping (Connects SQS -> Triggers Lambda)
resource "aws_lambda_event_source_mapping" "sqs_trigger" {
  event_source_arn = aws_sqs_queue.main.arn
  function_name    = aws_lambda_function.processor.arn
  batch_size       = 10
  enabled          = true
}

# ==============================================================================
# 5. Observability (CloudWatch Logs & DLQ Alarm)
# ==============================================================================

# CloudWatch Log Group for Lambda
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/aws/lambda/${aws_lambda_function.processor.function_name}"
  retention_in_days = 14
}

# CloudWatch Alarm: Fires if unprocessable files land in the DLQ
resource "aws_cloudwatch_metric_alarm" "dlq_alarm" {
  alarm_name          = "${var.project_name}-dlq-alarm-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 60
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "Triggered when messages fail processing and move to the Dead-Letter Queue"

  dimensions = {
    QueueName = aws_sqs_queue.dlq.name
  }
}


