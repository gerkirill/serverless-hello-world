# Terraform Deployment Guide

This directory contains Terraform configuration to deploy the Serverless Express application to AWS using Infrastructure as Code (IaC).

## Architecture

The Terraform configuration deploys:

- **AWS Lambda Function**: Runs your Node.js Express application with `nodejs20.x` runtime
- **API Gateway REST API**: Provides HTTP endpoints with Lambda proxy integration
  - Root endpoint (`/`) - catches all requests to the root path
  - Proxy endpoint (`/{proxy+}`) - catches all requests to subpaths
  - Both endpoints support ALL HTTP methods (ANY)
- **IAM Role**: Grants Lambda necessary permissions
- **CloudWatch Log Group**: Stores Lambda execution logs

## Prerequisites

1. **Terraform**: Install Terraform >= 1.0
   ```bash
   # macOS
   brew install terraform
   
   # Linux
   wget https://releases.hashicorp.com/terraform/1.14.3/terraform_1.14.3_linux_amd64.zip
   unzip terraform_1.14.3_linux_amd64.zip
   sudo mv terraform /usr/local/bin/
   
   # Verify installation
   terraform version
   ```

2. **AWS CLI**: Configure AWS credentials
   ```bash
   # Install AWS CLI
   pip install awscli
   
   # Configure credentials
   aws configure
   ```
   
   You'll need:
   - AWS Access Key ID
   - AWS Secret Access Key
   - Default region (e.g., `us-east-1`)

3. **Node.js Dependencies**: Install application dependencies
   ```bash
   cd ..
   npm install
   cd terraform
   ```

## Configuration

1. **Create your configuration file**:
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

2. **Edit `terraform.tfvars`** with your settings:
   ```hcl
   aws_region     = "us-east-1"        # Your preferred AWS region
   project_name   = "hello-world"      # Project name for resource naming
   api_stage_name = "prod"             # API Gateway stage name
   
   # Optional: Customize Lambda settings
   lambda_timeout     = 30
   lambda_memory_size = 128
   log_retention_days = 7
   
   # Optional: Add environment variables
   # lambda_environment_variables = {
   #   NODE_ENV = "production"
   # }
   ```

## Deployment Steps

### 1. Initialize Terraform

Initialize the Terraform working directory and download required providers:

```bash
terraform init
```

This command:
- Downloads the AWS and Archive providers
- Sets up the backend
- Prepares the working directory

### 2. Review the Deployment Plan

Preview what Terraform will create:

```bash
terraform plan
```

This shows:
- Resources to be created
- Configuration details
- Any potential issues

### 3. Deploy the Infrastructure

Apply the Terraform configuration:

```bash
terraform apply
```

- Review the plan
- Type `yes` to confirm
- Wait for deployment to complete (typically 1-2 minutes)

### 4. Get Deployment Information

After successful deployment, Terraform outputs important information:

```bash
terraform output
```

Example output:
```
api_gateway_url = "https://abc123xyz.execute-api.us-east-1.amazonaws.com/prod"
lambda_function_name = "hello-world-api"
test_commands = {
  "hello_endpoint" = "curl https://abc123xyz.execute-api.us-east-1.amazonaws.com/prod/hello"
  "root_endpoint" = "curl https://abc123xyz.execute-api.us-east-1.amazonaws.com/prod/"
}
```

## Testing the Deployment

Test your deployed API using the provided curl commands:

```bash
# Test root endpoint
curl https://YOUR-API-URL/prod/

# Expected response:
# {"message":"Hello world!"}

# Test /hello endpoint
curl https://YOUR-API-URL/prod/hello

# Expected response:
# {"message":"Hello from path!"}
```

Replace `YOUR-API-URL` with the actual URL from `terraform output api_gateway_url`.

## Updating the Application

When you make changes to your application code:

1. **Update the code** in [`handler.js`](../handler.js) or other files

2. **Redeploy**:
   ```bash
   terraform apply
   ```

Terraform will:
- Detect code changes via the ZIP file hash
- Update the Lambda function
- Redeploy the API Gateway if needed

## Managing the Infrastructure

### View Current State

```bash
# Show all resources
terraform show

# Show specific output
terraform output api_gateway_url
```

### Update Configuration

1. Modify `terraform.tfvars` or variable values
2. Run `terraform plan` to preview changes
3. Run `terraform apply` to apply changes

### Destroy Infrastructure

To remove all deployed resources:

```bash
terraform destroy
```

⚠️ **Warning**: This will permanently delete:
- Lambda function
- API Gateway
- IAM roles
- CloudWatch logs

## File Structure

```
terraform/
├── main.tf                    # Main Terraform configuration
├── variables.tf               # Variable definitions
├── outputs.tf                 # Output definitions
├── terraform.tfvars.example   # Example configuration
├── terraform.tfvars           # Your configuration (gitignored)
├── README.md                  # This file
└── lambda_function.zip        # Generated Lambda deployment package
```

## Important Notes

### Lambda Proxy Integration

The configuration uses **Lambda Proxy Integration** (`AWS_PROXY`), which means:
- Lambda receives the complete HTTP request
- Lambda must return a properly formatted response
- Express handles all routing internally
- No need to configure routes in API Gateway

### API Gateway Configuration

- **Root Resource** (`/`): Catches requests to the base URL
- **Proxy Resource** (`/{proxy+}`): Catches all subpath requests
- **ANY Method**: Accepts all HTTP methods (GET, POST, PUT, DELETE, etc.)
- **Stage**: Deployed to the stage specified in `api_stage_name` (default: `prod`)

### Cost Considerations

AWS resources incur costs:
- **Lambda**: Free tier includes 1M requests/month and 400,000 GB-seconds
- **API Gateway**: Free tier includes 1M API calls/month for 12 months
- **CloudWatch Logs**: $0.50/GB ingested, $0.03/GB stored

Monitor your usage in the AWS Console.

## Troubleshooting

### Issue: "Error: error creating Lambda Function"

**Solution**: Ensure `npm install` was run in the parent directory to create `node_modules`.

### Issue: "Error: error creating API Gateway"

**Solution**: Check AWS credentials and permissions. Ensure your IAM user has necessary permissions.

### Issue: Lambda function returns 502 Bad Gateway

**Solution**: 
1. Check CloudWatch Logs: `aws logs tail /aws/lambda/hello-world-api --follow`
2. Verify `handler.handler` matches your export in [`handler.js`](../handler.js)
3. Ensure all dependencies are included in the deployment package

### Issue: Changes not reflected after terraform apply

**Solution**: 
1. Verify the ZIP file was regenerated: `ls -lh lambda_function.zip`
2. Force recreation: `terraform taint aws_lambda_function.api && terraform apply`

## Additional Resources

- [Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [AWS Lambda Documentation](https://docs.aws.amazon.com/lambda/)
- [API Gateway Documentation](https://docs.aws.amazon.com/apigateway/)
- [Serverless HTTP Package](https://github.com/dougmoscrop/serverless-http)

## Support

For issues or questions:
1. Check CloudWatch Logs for Lambda errors
2. Review Terraform plan output carefully
3. Verify AWS credentials and permissions
4. Ensure all prerequisites are installed