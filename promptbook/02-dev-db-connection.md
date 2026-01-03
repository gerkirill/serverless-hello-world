Q: How to run the lambda locally with DynamoDB? Can a local instance connect to the DynamoDB in the clooud? How is development usually done in this scenario?

--
A: 
### Run the Lambda locally **with DynamoDB**
You have two common setups:

#### Option A (most common): local Lambda + **DynamoDB Local** (offline)
- Run DynamoDB Local (typically via Docker).
- Point AWS SDK in your Lambda to the local endpoint (override the DynamoDB endpoint).
- Run the Lambda locally via Serverless Framework.

In your code you currently create the client as [`DynamoDBClient()`](handler.js:11) with only a region; that will always talk to AWS **cloud** DynamoDB unless you add an `endpoint` override.

Typical pattern (conceptually):
- If `DYNAMODB_ENDPOINT` is set → use it (e.g. `http://localhost:8000`)
- Else → default AWS endpoint (cloud)

You’d also keep using your existing [`DynamoDBDocumentClient.from()`](handler.js:12) / [`ScanCommand`](handler.js:30) / [`PutCommand`](handler.js:62) / [`DeleteCommand`](handler.js:102) code unchanged.

#### Option B: local Lambda + **LocalStack** (offline “AWS emulator”)
Same idea as Option A, but LocalStack emulates more AWS services, useful if you need more than DynamoDB.

---

### Can a local Lambda connect to **cloud DynamoDB**?
Yes. If you run the function locally (for example via [`serverless dev`](README.md:69)), the code in [`handler.js`](handler.js:1) is just Node.js on your machine, so the AWS SDK can call real AWS DynamoDB as long as:
- You have valid AWS credentials locally (profile/env vars/SSO),
- Correct region (you already default `AWS_REGION` in [`DynamoDBClient()`](handler.js:11)),
- `DYNAMODB_TABLE_NAME` points to an existing table,
- IAM permissions allow access (e.g., `dynamodb:Scan`, `dynamodb:PutItem`, `dynamodb:DeleteItem`).

This is totally workable, but usually done against a **dedicated dev/staging table** to avoid nuking prod (your DELETE endpoint in [`app.delete("/documents")`](handler.js:83) is a good example of why).

---

### How development is usually done
Most teams use a layered approach:

1) **Fast local loop (offline DB)**  
   DynamoDB Local/LocalStack + local Lambda invocation for quick iteration (no AWS latency, no costs, no risk).

2) **Integration testing against AWS (real DB)**  
   A separate AWS “dev” stage/account/table. Run the same code locally (or in CI) against cloud DynamoDB to catch IAM/throughput/real-service behavior.

3) **Deployed dev environment**  
   Deploy to a dev stage and test end-to-end (API Gateway + Lambda + DynamoDB) before promoting.

---

### What this means for this repo
- Running locally via Serverless is already suggested in [`README.md`](README.md:64) using [`serverless dev`](README.md:69).
- Right now, because [`DynamoDBClient()`](handler.js:11) has no custom endpoint, local execution will hit **cloud** DynamoDB (if credentials are present).
- To use DynamoDB Local, you’d add an endpoint env var (and optionally dummy credentials for local) and keep `DYNAMODB_TABLE_NAME` set to a local table name.