Change the approach for this serverless application from using "serverless" framework to using express.js and AWS Lambda Web Adapter.
Keep deployment approach with .zip archive.
Make sure to remove obsolete dependencies and update the code and terraform accordingly.

---
please correct the solution, I insist on using archive deployment instead of docker image.
use AWS Lambda Web Adapter with ZIP archive deployment, not Docker containers.
also, please do not use cloudformation if possible, only terraform. thx

---

is .serverless/cloudformation-template-update-stack.json still being used? can we get rid of it? Maybe the whole .serverless folder can be deleted then, because we don't use "serverless" framework anymore?

---

The lambda deployed with the current project does not work, the page returns 500 internal server error, in the logs I can see
REPORT RequestId: 787776ae-cf5c-43af-9531-0465f21a78b5	Duration: 132.21 ms	Billed Duration: 133 ms	Memory Size: 128 MB	Max Memory Used: 74 MB	Status: error	Error Type: Runtime.ImportModuleError
Please fix that.

---

Please change terraform code so lambda_runtime from tfvars is applied to the lambda function.
Please check all the readmeed rerading streeming VS buffered  lambda and wrappter handling, makes sure README is changed according to the current code.