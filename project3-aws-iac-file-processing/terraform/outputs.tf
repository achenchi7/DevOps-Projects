# ==============================================================================
# Outputs
# ==============================================================================

output "ingest_bucket" {
  value       = aws_s3_bucket.ingest.id
  description = "Drop your raw CSV files here"
}

output "processed_bucket" {
  value       = aws_s3_bucket.processed.id
  description = "View processed JSON reports here"
}

output "web_dashboard_url" {
  value       = "http://${aws_s3_bucket_website_configuration.web.website_endpoint}"
  description = "Static Web Dashboard URL"
}

output "sqs_queue_url" {
  value       = aws_sqs_queue.main.id
  description = "SQS Main Queue URL"
}

output "sqs_dlq_url" {
  value       = aws_sqs_queue.dlq.id
  description = "SQS Dead-Letter Queue URL"
}

output "lambda_function_name" {
  value       = aws_lambda_function.processor.function_name
  description = "Lambda Processor Function Name"
}
