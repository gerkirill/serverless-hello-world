# Terraform Deployment Guide

This directory contains Terraform configuration to deploy the Serverless Express application to AWS using Infrastructure as Code (IaC) with AWS Lambda Web Adapter.

## Architecture

The Terraform configuration deploys:

- **AWS Lambda Function**: Runs your Express.js application with AWS Lambda Web Adapter Layer
- **API Gateway REST API**: Provides HTTP endpoints with Lambda proxy integration
  - Root endpoint (`/`) - catches all requests to the root path
  - Proxy endpoint (`/{proxy+}`) - catches all requests to subpaths
  - Both endpoints support ALL HTTP methods (ANY)
- **DynamoDB Table**: NoSQL database for document storage
- **IAM Roles**: Grants Lambda necessary permissions for DynamoDB and CloudWatch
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
    lambda_runtime     = "nodejs20.x"   # Lambda runtime (e.g., nodejs20.x, nodejs18.x)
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

The deployment process will:
1. Create a ZIP archive of your application code
2. Create the Lambda function with the Web Adapter Layer
3. Set up API Gateway, DynamoDB, and all necessary IAM roles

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
dynamodb_table_name = "hello-world-documents"
test_commands = {
  "add_document" = "curl -X POST https://abc123xyz.execute-api.us-east-1.amazonaws.com/prod/documents -H 'Content-Type: application/json' -d '{\"data\":\"example\"}'"
  "clear_documents" = "curl -X DELETE https://abc123xyz.execute-api.us-east-1.amazonaws.com/prod/documents"
  "hello_endpoint" = "curl https://abc123xyz.execute-api.us-east-1.amazonaws.com/prod/hello"
  "list_documents" = "curl https://abc123xyz.execute-api.us-east-1.amazonaws.com/prod/documents"
  "root_endpoint" = "curl https://abc123xyz.execute-api.us-east-1.amazonaws.com/prod/"
}
```

## Testing the Deployment

Test your deployed API using the provided curl commands:

```bash
# Get the API URL
API_URL=$(terraform output -raw api_gateway_url)

# Test root endpoint
curl $API_URL/

# Expected response:
# {"message":"Hello world!"}

# Test /hello endpoint
curl $API_URL/hello

# Expected response:
# {"message":"Hello from path!"}

# List documents
curl $API_URL/documents

# Add a document
curl -X POST $API_URL/documents \
  -H 'Content-Type: application/json' \
  -d '{"title":"Test","content":"Hello World"}'

# Clear all documents
curl -X DELETE $API_URL/documents
```

## Updating the Application

When you make changes to your application code:

1. **Update the code** in [`app.js`](../app.js) or other files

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
terraform output dynamodb_table_name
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
- DynamoDB table and all data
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
└── lambda_function.zip        # Generated Lambda deployment package (gitignored)
```

## Important Notes

### AWS Lambda Web Adapter

The application uses AWS Lambda Web Adapter to run Express.js in Lambda:
- Deployed as a Lambda Layer (no Docker required)
- Runtime: `nodejs20.x` (configurable via `lambda_runtime` variable)
- Handler: `run.sh` (shell script that starts Node.js)
- Port: 3000
- Invoke mode: `buffered` (configurable via environment variable)

The Lambda Web Adapter Layer ARN is automatically configured based on your AWS region:
- Format: `arn:aws:lambda:{region}:753240598075:layer:LambdaAdapterLayerX86:24`
- Supports x86_64 architecture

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

### DynamoDB Configuration

- **Table Name**: `{project_name}-documents`
- **Billing Mode**: PAY_PER_REQUEST (no capacity planning needed)
- **Primary Key**: `id` (String)
- **Attributes**: Dynamically created as documents are added

### Cost Considerations

AWS resources incur costs:
- **Lambda**: Free tier includes 1M requests/month and 400,000 GB-seconds
- **API Gateway**: Free tier includes 1M API calls/month for 12 months
- **DynamoDB**: Free tier includes 25 GB storage and 25 read/write capacity units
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
2. Verify [`run.sh`](../run.sh) is executable and starts the application correctly
3. Ensure all dependencies are included in the deployment package
4. Check that the Lambda Web Adapter layer is available in your region

### Issue: Changes not reflected after terraform apply

**Solution**: 
1. Verify the ZIP file was regenerated: `ls -lh lambda_function.zip`
2. Force recreation: `terraform taint aws_lambda_function.api && terraform apply`

### Issue: DynamoDB access denied

**Solution**:
1. Check IAM role has DynamoDB permissions
2. Verify `DYNAMODB_TABLE_NAME` environment variable is set
3. Check table exists: `aws dynamodb describe-table --table-name hello-world-documents`

### Issue: Lambda Web Adapter layer not found

**Solution**:
1. Verify the layer ARN is correct for your region
2. Check the [official repository](https://github.com/awslabs/aws-lambda-web-adapter) for the latest layer version
3. Update the layer ARN in [`main.tf`](main.tf:133) if needed

## Additional Resources

- [Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [AWS Lambda Web Adapter](https://github.com/awslabs/aws-lambda-web-adapter)
- [AWS Lambda Documentation](https://docs.aws.amazon.com/lambda/)
- [API Gateway Documentation](https://docs.aws.amazon.com/apigateway/)
- [DynamoDB Documentation](https://docs.aws.amazon.com/dynamodb/)

## Support

For issues or questions:
1. Check CloudWatch Logs for Lambda errors
2. Review Terraform plan output carefully
3. Verify AWS credentials and permissions
4. Ensure all prerequisites are installed
5. Verify the Lambda Web Adapter layer is available in your region