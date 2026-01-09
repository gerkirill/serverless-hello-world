#!/bin/bash

# Lambda Deployment Script
# This script deploys Lambda function code updates without using Terraform
# Usage: ./deploy-lambda.sh [function-name]

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored messages
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    print_error "AWS CLI is not installed. Please install it first."
    exit 1
fi

# Get Lambda function name from argument or Terraform output
if [ -n "$1" ]; then
    FUNCTION_NAME="$1"
    print_info "Using provided function name: $FUNCTION_NAME"
else
    # Try to get function name from Terraform output
    if [ -f "terraform/terraform.tfstate" ]; then
        FUNCTION_NAME=$(cd terraform && terraform output -raw lambda_function_name 2>/dev/null || echo "")
        if [ -z "$FUNCTION_NAME" ]; then
            print_error "Could not get Lambda function name from Terraform output"
            print_info "Usage: $0 <function-name>"
            exit 1
        fi
        print_info "Using function name from Terraform: $FUNCTION_NAME"
    else
        print_error "No Terraform state found and no function name provided"
        print_info "Usage: $0 <function-name>"
        exit 1
    fi
fi

# Verify the Lambda function exists
print_info "Verifying Lambda function exists..."
if ! aws lambda get-function --function-name "$FUNCTION_NAME" &> /dev/null; then
    print_error "Lambda function '$FUNCTION_NAME' not found"
    exit 1
fi

# Create temporary directory for build
BUILD_DIR=$(mktemp -d)
trap "rm -rf $BUILD_DIR" EXIT

print_info "Building deployment package..."

# Install production dependencies
print_info "Installing production dependencies..."
npm ci --omit=dev

# Make run.sh executable
chmod +x run.sh

# Create ZIP file excluding unnecessary files
print_info "Creating deployment package..."
zip -r "$BUILD_DIR/lambda_function.zip" . \
    -x "*.git*" \
    -x "terraform/*" \
    -x "promptbook/*" \
    -x "doc/*" \
    -x "README.md" \
    -x "Dockerfile" \
    -x "deploy-lambda.sh" \
    -x ".env*" \
    -x "*.md" \
    > /dev/null

ZIP_SIZE=$(du -h "$BUILD_DIR/lambda_function.zip" | cut -f1)
print_info "Deployment package size: $ZIP_SIZE"

# Update Lambda function code
print_info "Uploading code to Lambda function: $FUNCTION_NAME"
UPDATE_OUTPUT=$(aws lambda update-function-code \
    --function-name "$FUNCTION_NAME" \
    --zip-file "fileb://$BUILD_DIR/lambda_function.zip" \
    --output json)

# Extract and display update information
LAST_MODIFIED=$(echo "$UPDATE_OUTPUT" | grep -o '"LastModified": "[^"]*"' | cut -d'"' -f4)
CODE_SHA256=$(echo "$UPDATE_OUTPUT" | grep -o '"CodeSha256": "[^"]*"' | cut -d'"' -f4)

print_info "Deployment successful!"
echo ""
echo "Function: $FUNCTION_NAME"
echo "Last Modified: $LAST_MODIFIED"
echo "Code SHA256: $CODE_SHA256"
echo ""

# Wait for function to be updated
print_info "Waiting for function update to complete..."
aws lambda wait function-updated --function-name "$FUNCTION_NAME"

print_info "Lambda function is ready!"
echo ""
print_info "You can test your function with:"
echo "  aws lambda invoke --function-name $FUNCTION_NAME response.json"
echo ""
print_info "Or test via API Gateway endpoint (if available):"
if [ -f "terraform/terraform.tfstate" ]; then
    API_ENDPOINT=$(cd terraform && terraform output -raw api_endpoint 2>/dev/null || echo "")
    if [ -n "$API_ENDPOINT" ]; then
        echo "  curl $API_ENDPOINT/"
    fi
fi