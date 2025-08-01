# Serverless Architecture: API Gateway → Lambda → DynamoDB (Terraform)

This repository contains the Terraform implementation of a serverless architecture using AWS services.

## Architecture Overview

```
Client → API Gateway → Lambda → DynamoDB
```

## Components

- **API Gateway**: Receives HTTP requests and routes to Lambda functions
- **Lambda Functions**: Process requests and interact with DynamoDB
- **DynamoDB**: NoSQL database for data storage
- **IAM Roles & Policies**: Security and permissions

## Prerequisites

- AWS CLI configured
- Terraform installed (version >= 1.0)
- Python 3.8+

## Project Structure

```
serverless-terraform/
├── README.md
├── requirements.txt
├── main.tf
├── variables.tf
├── outputs.tf
├── providers.tf
├── src/
│   ├── utils/
│   │   └── dynamodb.py
│   └── functions/
│       ├── create_user/
│       │   └── lambda_function.py
│       ├── get_user/
│       │   └── lambda_function.py
│       ├── list_users/
│       │   └── lambda_function.py
│       ├── update_user/
│       │   └── lambda_function.py
│       └── delete_user/
│           └── lambda_function.py
└── tests/
    └── test_create_user.py
```

## Deployment

### Using Terraform CLI

1. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```

2. Initialize Terraform:
   ```bash
   terraform init
   ```

3. Plan the deployment:
   ```bash
   terraform plan
   ```

4. Deploy the infrastructure:
   ```bash
   terraform apply
   ```

### Using Terraform Cloud

1. Connect your repository to Terraform Cloud
2. Configure variables in Terraform Cloud
3. Run terraform apply through the web interface

## Testing

Run the tests:
```bash
pytest tests/
```

## Features

- Complete CRUD operations for users
- DynamoDB integration with proper error handling
- API Gateway with CORS support
- Comprehensive input validation
- Detailed logging and monitoring
- Terraform state management

## Cleanup

```bash
terraform destroy
```

## API Endpoints

- `POST /users` - Create a new user
- `GET /users` - List all users (with pagination)
- `GET /users/{user_id}` - Get a specific user
- `PUT /users/{user_id}` - Update a user
- `DELETE /users/{user_id}` - Delete a user

## Monitoring

- CloudWatch Logs for Lambda functions
- DynamoDB metrics and alarms
- API Gateway access logs
- X-Ray tracing (optional) 