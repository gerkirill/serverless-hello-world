output "api_endpoint" {
  description = "API Gateway endpoint URL"
  value       = "${aws_api_gateway_stage.api.invoke_url}"
}

output "api_gateway_id" {
  description = "API Gateway REST API ID"
  value       = aws_api_gateway_rest_api.api.id
}

output "lambda_function_name" {
  description = "Lambda function name"
  value       = aws_lambda_function.api.function_name
}

output "lambda_function_arn" {
  description = "Lambda function ARN"
  value       = aws_lambda_function.api.arn
}

output "dynamodb_table_name" {
  description = "DynamoDB table name"
  value       = aws_dynamodb_table.documents.name
}

output "dynamodb_table_arn" {
  description = "DynamoDB table ARN"
  value       = aws_dynamodb_table.documents.arn
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group name for Lambda"
  value       = aws_cloudwatch_log_group.lambda_logs.name
}

output "iam_role_arn" {
  description = "IAM role ARN for Lambda"
  value       = aws_iam_role.lambda_role.arn
}

output "deployment_info" {
  description = "Deployment information summary"
  value = {
    project     = var.project_name
    environment = var.environment
    region      = var.aws_region
    base_name   = local.base_name
    endpoint    = "${aws_api_gateway_stage.api.invoke_url}"
  }
}

output "resource_names" {
  description = "All resource names for easy reference"
  value = {
    lambda_function  = aws_lambda_function.api.function_name
    api_gateway      = aws_api_gateway_rest_api.api.name
    dynamodb_table   = aws_dynamodb_table.documents.name
    iam_role         = aws_iam_role.lambda_role.name
    log_group        = aws_cloudwatch_log_group.lambda_logs.name
  }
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

output "deployment_commands" {
  description = "Commands for deploying Lambda code updates without Terraform"
  value = {
    deploy_script     = "./deploy-lambda.sh"
    deploy_with_name  = "./deploy-lambda.sh ${aws_lambda_function.api.function_name}"
    manual_deploy     = "aws lambda update-function-code --function-name ${aws_lambda_function.api.function_name} --zip-file fileb://lambda_function.zip"
  }
}

output "quick_deploy_guide" {
  description = "Quick guide for fast Lambda deployments"
  value = <<-EOT
Fast Lambda Deployment (without Terraform):

1. Make your code changes in app.js or other files
2. Run the deployment script:
   ./deploy-lambda.sh

The script will:
- Install production dependencies
- Create a deployment package
- Upload to Lambda: ${aws_lambda_function.api.function_name}
- Wait for the update to complete

Note: Terraform won't detect these changes as drift due to lifecycle ignore_changes.
EOT
}