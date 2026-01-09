# Fast Lambda Deployment Guide

This guide explains how to deploy Lambda code updates quickly without running Terraform.

## Overview

The project is configured to allow fast Lambda deployments via AWS CLI while maintaining Terraform as the source of truth for infrastructure. This is achieved through:

1. **Terraform `ignore_changes` lifecycle**: Prevents drift detection on code-related attributes
2. **Deployment script**: Automates the packaging and upload process
3. **AWS CLI**: Direct Lambda function updates

## Quick Start

After making code changes, simply run:

```bash
./deploy-lambda.sh
```

The script will automatically:
- Install production dependencies
- Create a deployment package (ZIP)
- Upload to your Lambda function
- Wait for the update to complete

## How It Works

### 1. Terraform Configuration

The Lambda function in [`terraform/main.tf`](../terraform/main.tf:155) includes a lifecycle block:

```hcl
lifecycle {
  ignore_changes = [
    filename,
    source_code_hash,
    last_modified,
    environment
  ]
}
```

This tells Terraform to ignore changes to these attributes, preventing drift detection when you deploy code via CLI.

### 2. Deployment Script

The [`deploy-lambda.sh`](../deploy-lambda.sh) script:

- Automatically detects the Lambda function name from Terraform state
- Installs production dependencies (`npm ci --omit=dev`)
- Creates a ZIP package excluding unnecessary files
- Uploads the package using `aws lambda update-function-code`
- Waits for the update to complete

### 3. What Gets Deployed

The deployment package includes:
- ✅ `app.js` - Your application code
- ✅ `run.sh` - Lambda Web Adapter bootstrap script
- ✅ `package.json` - Dependencies manifest
- ✅ `node_modules/` - Production dependencies only

Excluded from deployment:
- ❌ `.git/` - Git repository
- ❌ `terraform/` - Infrastructure code
- ❌ `promptbook/` - Documentation
- ❌ `doc/` - Documentation
- ❌ `.env*` - Environment files
- ❌ `README.md`, `*.md` - Markdown files

## Usage Examples

### Basic Deployment

```bash
# Deploy using auto-detected function name
./deploy-lambda.sh
```

### Deploy to Specific Function

```bash
# Deploy to a specific Lambda function
./deploy-lambda.sh my-project-dev-api
```

### Manual Deployment

If you prefer manual control:

```bash
# 1. Install dependencies
npm ci --omit=dev

# 2. Create ZIP package
zip -r lambda_function.zip . \
    -x "*.git*" \
    -x "terraform/*" \
    -x "promptbook/*" \
    -x "doc/*" \
    -x "README.md" \
    -x "Dockerfile" \
    -x "deploy-lambda.sh" \
    -x ".env*" \
    -x "*.md"

# 3. Upload to Lambda
aws lambda update-function-code \
    --function-name YOUR_FUNCTION_NAME \
    --zip-file fileb://lambda_function.zip

# 4. Wait for update
aws lambda wait function-updated \
    --function-name YOUR_FUNCTION_NAME
```

## Workflow

### Development Cycle

1. **Initial Infrastructure Setup** (once)
   ```bash
   cd terraform
   terraform init
   terraform apply
   ```

2. **Code Development** (iterative)
   ```bash
   # Make changes to app.js or other code files
   vim app.js
   
   # Deploy changes
   ./deploy-lambda.sh
   
   # Test
   curl $(cd terraform && terraform output -raw api_endpoint)/
   ```

3. **Infrastructure Changes** (when needed)
   ```bash
   cd terraform
   terraform apply
   ```

### When to Use Each Method

**Use `./deploy-lambda.sh` for:**
- Code changes in `app.js`
- Dependency updates in `package.json`
- Quick iterations during development
- Hotfixes in production

**Use `terraform apply` for:**
- Lambda configuration changes (memory, timeout, etc.)
- Environment variable updates
- IAM role/policy changes
- API Gateway configuration
- DynamoDB table changes
- Any infrastructure modifications

## Terraform State Management

### No Drift Detection

Thanks to `ignore_changes`, Terraform won't detect drift for:
- Lambda function code (`filename`, `source_code_hash`)
- Last modified timestamp
- Environment variables (if you update them via CLI)

### Terraform Still Manages

Terraform continues to manage:
- Lambda function configuration (memory, timeout, runtime)
- IAM roles and policies
- API Gateway setup
- DynamoDB tables
- CloudWatch log groups

## Verification

After deployment, verify your changes:

```bash
# Get API endpoint
API_ENDPOINT=$(cd terraform && terraform output -raw api_endpoint)

# Test the endpoint
curl $API_ENDPOINT/

# Check Lambda logs
aws logs tail /aws/lambda/YOUR_FUNCTION_NAME --follow
```

## Troubleshooting

### Script Can't Find Function Name

If the script can't auto-detect the function name:

```bash
# Provide it explicitly
./deploy-lambda.sh my-project-dev-api

# Or check Terraform outputs
cd terraform
terraform output lambda_function_name
```

### AWS CLI Not Configured

Ensure AWS CLI is configured:

```bash
aws configure
# Or use environment variables
export AWS_PROFILE=your-profile
```

### Permission Denied

Make the script executable:

```bash
chmod +x deploy-lambda.sh
```

### Deployment Package Too Large

If your package exceeds Lambda limits (50MB zipped, 250MB unzipped):

1. Review dependencies - remove unused packages
2. Use Lambda layers for large dependencies
3. Consider using S3 for deployment packages

## Best Practices

1. **Test Locally First**: Use `npm start` to test changes locally before deploying
2. **Version Control**: Commit code changes before deploying
3. **Gradual Rollout**: Test in dev environment before production
4. **Monitor Logs**: Watch CloudWatch logs after deployment
5. **Keep Dependencies Updated**: Regularly update `package.json` dependencies
6. **Document Changes**: Update documentation when adding new features

## Integration with CI/CD

You can integrate this script into your CI/CD pipeline:

```yaml
# Example GitHub Actions workflow
- name: Deploy Lambda
  run: |
    ./deploy-lambda.sh ${{ secrets.LAMBDA_FUNCTION_NAME }}
  env:
    AWS_ACCESS_KEY_ID: ${{ secrets.AWS_ACCESS_KEY_ID }}
    AWS_SECRET_ACCESS_KEY: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
    AWS_REGION: us-east-1
```

## Related Documentation

- [Terraform Deployment Guide](../terraform/README.md)
- [AWS Lambda Web Adapter](03-web-adapter.md)
- [DynamoDB Integration](../promptbook/01-dynamodb.md)