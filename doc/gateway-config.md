# API Gateway configuration in detail

## Overview
Your API Gateway acts as the front door to your Lambda function, routing HTTP requests from the internet to your Lambda-based web application.

## The Resources

### 1. **REST API** (`aws_api_gateway_rest_api`)
This is the top-level container for your API. It creates a REST API endpoint in AWS.

```hcl
resource "aws_api_gateway_rest_api" "api" {
  name        = "${var.project_name}-api"
  endpoint_configuration {
    types = ["REGIONAL"]  # API is deployed in your specific region
  }
}
```

### 2. **Proxy Resource** (`aws_api_gateway_resource`)
```hcl
resource "aws_api_gateway_resource" "proxy" {
  parent_id   = aws_api_gateway_rest_api.api.root_resource_id
  path_part   = "{proxy+}"  # The magic happens here
}
```

The `{proxy+}` is a **greedy path variable** that matches any path with at least one segment:
- ✅ Matches: `/users`, `/api/docs`, `/a/b/c/d`
- ❌ Doesn't match: `/` (exact root)

This is why you need both root and proxy configurations.

### 3. **Methods** (Define what HTTP verbs are accepted)

**For Root Path:**
```hcl
resource "aws_api_gateway_method" "root_any" {
  resource_id   = aws_api_gateway_rest_api.api.root_resource_id  # "/"
  http_method   = "ANY"  # Accepts GET, POST, PUT, DELETE, etc.
  authorization = "NONE"  # No auth required
}
```

**For Proxy Path:**
```hcl
resource "aws_api_gateway_method" "proxy_any" {
  resource_id   = aws_api_gateway_resource.proxy.id  # "/{proxy+}"
  http_method   = "ANY"
  authorization = "NONE"
}
```

`ANY` means all HTTP methods are forwarded to Lambda.

### 4. **Integrations** (How API Gateway talks to Lambda)

Both use `AWS_PROXY` integration type, which means:
- API Gateway passes the entire request to Lambda as-is (headers, body, query params, path)
- Lambda must return a response in API Gateway's expected format
- Your Lambda Web Adapter handles this formatting automatically

```hcl
integration_http_method = "POST"  # API Gateway always POSTs to Lambda
type                    = "AWS_PROXY"
uri                     = aws_lambda_function.api.invoke_arn
```

### 5. **Deployment** (Making changes live)

```hcl
resource "aws_api_gateway_deployment" "api" {
  triggers = {
    redeployment = sha1(jsonencode([...]))  # Redeploy when configs change
  }
}
```

API Gateway requires an explicit deployment to activate changes. The `triggers` block ensures redeployment when any route/integration changes.

### 6. **Stage** (Environment naming)
```hcl
resource "aws_api_gateway_stage" "api" {
  stage_name = var.api_stage_name  # e.g., "prod", "dev"
}
```

Your final URL will be: `https://{api-id}.execute-api.{region}.amazonaws.com/{stage_name}/`

### 7. **Lambda Permissions** (Allow API Gateway to invoke Lambda)

```hcl
source_arn = "${api.execution_arn}/*/*"    # Root: stage + method
source_arn = "${api.execution_arn}/*/*/*"  # Proxy: stage + method + path
```

Without these, API Gateway would get a 403 error when trying to invoke your Lambda.

## Request Flow Example

When someone hits `https://your-api.com/api/users/123`:

1. **API Gateway** receives the request
2. Matches it to the `{proxy+}` resource (because it's not exactly `/`)
3. The `ANY` method accepts it (regardless of GET/POST/etc.)
4. **Integration** forwards entire request to Lambda via `AWS_PROXY`
5. **Lambda Web Adapter** converts the Lambda event to an HTTP request
6. Your Node.js app (running on port 3000) handles it
7. Response flows back through the same chain

## Why This Setup?

This configuration creates a **catch-all proxy** pattern, perfect for:
- Single-page applications
- REST APIs with multiple routes
- Any web framework that handles its own routing (Express, Fastify, etc.)

The Lambda Web Adapter lets you write normal web applications without worrying about Lambda's event format.
