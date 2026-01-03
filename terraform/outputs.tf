output "api_gateway_url" {
  description = "Base URL for API Gateway stage"
  value       = aws_api_gateway_stage.api.invoke_url
}

output "api_gateway_id" {
  description = "ID of the API Gateway REST API"
  value       = aws_api_gateway_rest_api.api.id
}

output "api_gateway_stage_name" {
  description = "Name of the API Gateway stage"
  value       = aws_api_gateway_stage.api.stage_name
}

output "lambda_function_name" {
  description = "Name of the Lambda function"
  value       = aws_lambda_function.api.function_name
}

output "lambda_function_arn" {
  description = "ARN of the Lambda function"
  value       = aws_lambda_function.api.arn
}

output "lambda_function_invoke_arn" {
  description = "Invoke ARN of the Lambda function"
  value       = aws_lambda_function.api.invoke_arn
}

output "lambda_role_arn" {
  description = "ARN of the Lambda IAM role"
  value       = aws_iam_role.lambda_role.arn
}

output "cloudwatch_log_group_name" {
  description = "Name of the CloudWatch Log Group"
  value       = aws_cloudwatch_log_group.lambda_logs.name
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB table"
  value       = aws_dynamodb_table.documents.name
}

output "dynamodb_table_arn" {
  description = "ARN of the DynamoDB table"
  value       = aws_dynamodb_table.documents.arn
}

output "test_commands" {
  description = "Commands to test the deployed API"
  value = {
    root_endpoint   = "curl ${aws_api_gateway_stage.api.invoke_url}/"
    hello_endpoint  = "curl ${aws_api_gateway_stage.api.invoke_url}/hello"
    list_documents  = "curl ${aws_api_gateway_stage.api.invoke_url}/documents"
    add_document    = <<-EOT
curl -X POST ${aws_api_gateway_stage.api.invoke_url}/documents -H 'Content-Type: application/json' -d '{"data":"example"}'
EOT
    clear_documents = "curl -X DELETE ${aws_api_gateway_stage.api.invoke_url}/documents"
  }
}

output "add_document_curl" {
  description = "Single-line curl command. Use: terraform output -raw add_document_curl"
  value       = "curl -X POST ${aws_api_gateway_stage.api.invoke_url}/documents -H 'Content-Type: application/json' -d '${jsonencode({ data = "example" })}'"
}