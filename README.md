# Hello World Serverless Application

A serverless REST API built with Express.js, AWS Lambda Web Adapter, and DynamoDB, deployed using Terraform.

## Architecture

- **Runtime**: Node.js 20 with AWS Lambda Web Adapter
- **Framework**: Express.js
- **Lambda Integration**: AWS Lambda Web Adapter (Lambda Layer)
- **Database**: DynamoDB
- **API Gateway**: AWS API Gateway REST API
- **Infrastructure**: Terraform
- **Deployment**: ZIP archive

## Migration from Serverless Framework

This application has been migrated from the Serverless Framework to use AWS Lambda Web Adapter. Key changes:

- Removed `serverless-http` dependency
- Express.js now runs directly with AWS Lambda Web Adapter
- Deployment uses ZIP archives with Lambda Web Adapter as a Lambda Layer
- Infrastructure managed entirely by Terraform (no CloudFormation)

## Prerequisites

- Node.js 20.x
- Terraform >= 1.0
- AWS CLI configured with appropriate credentials
- AWS account with permissions for Lambda, API Gateway, and DynamoDB

## Local Development

### 1. Install Dependencies

```bash
npm install
```

### 2. Configure Environment Variables

Copy the example environment file:

```bash
cp .env.example .env
```

Edit `.env` with your settings:

```bash
# AWS Region (should match your terraform.tfvars aws_region)
AWS_REGION=us-east-1

# DynamoDB Table Name (should match your terraform.tfvars project_name + "-documents")
DYNAMODB_TABLE_NAME=hello-world-documents

# Port for local development server
PORT=3000
```

**Note**: For local development with DynamoDB, you can either:
- Use AWS DynamoDB (requires AWS credentials)
- Use DynamoDB Local (see [promptbook/02-dev-db-connection.md](promptbook/02-dev-db-connection.md) for setup instructions)

### 3. Run Locally

```bash
npm start
```

The server will start on port 3000. Test endpoints:

```bash
curl http://localhost:3000/
curl http://localhost:3000/hello
```

## API Endpoints

- `GET /` - Hello world message
- `GET /hello` - Hello from path message
- `GET /documents` - List all documents
- `POST /documents` - Create a new document
- `DELETE /documents` - Clear all documents

## Deployment

### 1. Configure Terraform Variables

Copy the example variables file:

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your settings:

```hcl
aws_region     = "us-east-1"
project_name   = "hello-world"
lambda_runtime = "nodejs20.x"  # Optional: Lambda runtime (default: nodejs20.x)
```

### 2. Initialize Terraform

```bash
terraform init
```

### 3. Deploy

The deployment process will:
1. Create a ZIP archive of your application code
2. Create the Lambda function with the Web Adapter Layer
3. Set up API Gateway, DynamoDB, and all necessary IAM roles

```bash
terraform plan
terraform apply
```

### 4. Get API URL

After deployment, get your API URL:

```bash
terraform output api_gateway_url
```

### 5. Test the Deployment

```bash
# Get the API URL
API_URL=$(terraform output -raw api_gateway_url)

# Test endpoints
curl $API_URL/
curl $API_URL/hello
curl $API_URL/documents

# Add a document
curl -X POST $API_URL/documents \
  -H 'Content-Type: application/json' \
  -d '{"title":"Test","content":"Hello World"}'

# List documents
curl $API_URL/documents

# Clear all documents
curl -X DELETE $API_URL/documents
```

## AWS Lambda Web Adapter

The application uses AWS Lambda Web Adapter to run Express.js in Lambda:

- Deployed as a Lambda Layer (no Docker required)
- Runtime: `nodejs20.x` (configurable via `lambda_runtime` variable in terraform.tfvars)
- Handler: `run.sh` (shell script that starts Node.js)
- Port: 3000
- Invoke mode: `buffered` (configurable via environment variable)

The Lambda Web Adapter Layer ARN is automatically configured based on your AWS region.

## Environment Variables

### Local Development

For local development, copy [`.env.example`](.env.example:1) to `.env` and configure:

- `PORT` - Server port (default: 3000)
- `AWS_REGION` - AWS region (should match your terraform.tfvars `aws_region`)
- `DYNAMODB_TABLE_NAME` - DynamoDB table name (should match your terraform.tfvars `project_name` + "-documents")

### Lambda Deployment

The following environment variables are automatically set by Terraform:

- `PORT` - Server port (default: 3000)
- `DYNAMODB_TABLE_NAME` - DynamoDB table name (set by Terraform)
- `AWS_REGION` - AWS region (set by Lambda runtime)
- `AWS_LWA_INVOKE_MODE` - Lambda Web Adapter invoke mode (set to `buffered`)
- `AWS_LAMBDA_EXEC_WRAPPER` - Lambda Web Adapter wrapper (set to `/opt/bootstrap`)

## Infrastructure Components

### Lambda Function
- Package type: Zip
- Runtime: nodejs20.x (configurable via `lambda_runtime` variable)
- Memory: 128 MB (configurable)
- Timeout: 30 seconds (configurable)
- Handler: run.sh
- Lambda Web Adapter Layer: Automatically configured based on AWS region

### DynamoDB Table
- Name: `{project_name}-documents`
- Billing mode: PAY_PER_REQUEST
- Primary key: `id` (String)

### API Gateway
- Type: REST API
- Stage: prod (configurable)
- Integration: Lambda Proxy

## Terraform Outputs

After deployment, Terraform provides:

- `api_gateway_url` - Base URL for the API
- `lambda_function_name` - Lambda function name
- `lambda_function_arn` - Lambda function ARN
- `dynamodb_table_name` - DynamoDB table name
- `test_commands` - Ready-to-use curl commands for testing

## Updating the Application

### Fast Code Deployments (Recommended)

For quick code updates without running Terraform:

```bash
# Make your code changes
vim app.js

# Deploy directly to Lambda
./deploy-lambda.sh
```

The deployment script will:
- Install production dependencies
- Create a deployment package
- Upload to Lambda via AWS CLI
- Wait for the update to complete

**Benefits:**
- ⚡ Much faster than Terraform (seconds vs minutes)
- 🎯 No infrastructure changes
- 🔄 No Terraform state drift (uses `ignore_changes`)

See [Fast Lambda Deployment Guide](doc/fast-lambda-deployment.md) for details.

### Infrastructure Updates

For infrastructure changes (memory, timeout, IAM roles, etc.):

```bash
cd terraform
terraform apply
```

Terraform will update the infrastructure configuration while preserving your code deployments.

## Cleanup

To destroy all resources:

```bash
cd terraform
terraform destroy
```

## Project Structure

```
.
├── app.js                     # Express.js application
├── run.sh                     # Lambda handler script
├── deploy-lambda.sh           # Fast deployment script (AWS CLI)
├── package.json               # Node.js dependencies
├── .env.example               # Example environment variables for local development
├── terraform/
│   ├── main.tf               # Main Terraform configuration
│   ├── variables.tf          # Input variables
│   ├── outputs.tf            # Output values
│   └── README.md             # Terraform-specific documentation
├── doc/
│   ├── fast-lambda-deployment.md  # Fast deployment guide
│   ├── gateway-config.md          # API Gateway configuration
│   └── ...                        # Other documentation
└── promptbook/               # Documentation and guides
```

## Troubleshooting

### Lambda Function Errors

Check CloudWatch Logs:

```bash
aws logs tail /aws/lambda/hello-world-api --follow
```

### Terraform State Issues

If Terraform state becomes corrupted:

```bash
terraform refresh
terraform plan
```

### Lambda Layer Issues

If the Lambda Web Adapter layer is not available in your region, check the [official documentation](https://github.com/awslabs/aws-lambda-web-adapter) for the correct ARN for your region.

## License

MIT