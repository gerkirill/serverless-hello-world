Write a terraform code to deploy the Serverless application. I have alredy done that manually, but now I want "infrastructrure as a code" approach. Provie a documentation on how tu run terraform deployment.

You will need:
- deploy lambda function (update exising one, if it exists)
- deploy API Gateway - you need to catch-all endpoings - one for root and one for all the subpaths (`{proxy+}`). Allow all HTTP methods (ANY). update exising API gateway endpoints, if they exist
- keep in mind the lambda handles all the routing by itself, so you need to make sure **Lambda proxy integration** is ON and **Proxy resource** option is ON in the API Gateway.