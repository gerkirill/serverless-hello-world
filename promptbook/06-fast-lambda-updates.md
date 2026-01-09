I want the following: 
 - the overall structure of the project in AWS cloud is created with Terraform, and is not updated often
 - the lambda update is possible without Terraform, with just AWS cli - create bash script for that
 - properly set `ignore_changes` on the code-related attributes so subsequent code deployments via CLI don't cause drift detection