add .env file handling for the local lambda development environment.
create proper .env file, make sure relevant values are taken from the terraform.tfvars file
make sure app.js uses .env file in a case it exists (will be true for local development environment, but false for production)