# =============================================================================
# AWS Serverless User Management System - Terraform Configuration
# =============================================================================
# This configuration deploys a complete serverless user management system:
# - DynamoDB table for user data storage
# - Lambda functions for CRUD operations
# - API Gateway for RESTful API endpoints
# - IAM roles and policies for secure access
# - CloudWatch logs for monitoring and debugging
# 
# Architecture Pattern: Serverless Microservices
# Last Updated: $(date +'%Y-%m-%d')
# =============================================================================

# Data sources
data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

# DynamoDB Table
resource "aws_dynamodb_table" "users" {
  name           = var.dynamodb_table_name
  billing_mode   = var.dynamodb_billing_mode
  hash_key       = "user_id"
  
  attribute {
    name = "user_id"
    type = "S"
  }
  
  tags = {
    Name = var.dynamodb_table_name
  }
}

# IAM Role for Lambda Functions
resource "aws_iam_role" "lambda_role" {
  name = "${var.environment}-lambda-role"
  
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# IAM Policy for Lambda Functions
resource "aws_iam_role_policy" "lambda_policy" {
  name = "${var.environment}-lambda-policy"
  role = aws_iam_role.lambda_role.id
  
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:UpdateItem",
          "dynamodb:DeleteItem",
          "dynamodb:Query",
          "dynamodb:Scan"
        ]
        Resource = aws_dynamodb_table.users.arn
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

# Archive Lambda functions
data "archive_file" "create_user_lambda" {
  type        = "zip"
  source_dir  = "${path.module}/src/functions/create_user"
  output_path = "${path.module}/create_user_lambda.zip"
}

data "archive_file" "get_user_lambda" {
  type        = "zip"
  source_dir  = "${path.module}/src/functions/get_user"
  output_path = "${path.module}/get_user_lambda.zip"
}

data "archive_file" "list_users_lambda" {
  type        = "zip"
  source_dir  = "${path.module}/src/functions/list_users"
  output_path = "${path.module}/list_users_lambda.zip"
}

data "archive_file" "update_user_lambda" {
  type        = "zip"
  source_dir  = "${path.module}/src/functions/update_user"
  output_path = "${path.module}/update_user_lambda.zip"
}

data "archive_file" "delete_user_lambda" {
  type        = "zip"
  source_dir  = "${path.module}/src/functions/delete_user"
  output_path = "${path.module}/delete_user_lambda.zip"
}

# Lambda Functions
resource "aws_lambda_function" "create_user" {
  filename         = data.archive_file.create_user_lambda.output_path
  function_name    = "${var.environment}-create-user"
  role            = aws_iam_role.lambda_role.arn
  handler         = "lambda_function.lambda_handler"
  runtime         = var.lambda_runtime
  timeout         = var.lambda_timeout
  memory_size     = var.lambda_memory_size
  
  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.users.name
    }
  }
  
  tags = {
    Name = "${var.environment}-create-user"
  }
}

resource "aws_lambda_function" "get_user" {
  filename         = data.archive_file.get_user_lambda.output_path
  function_name    = "${var.environment}-get-user"
  role            = aws_iam_role.lambda_role.arn
  handler         = "lambda_function.lambda_handler"
  runtime         = var.lambda_runtime
  timeout         = var.lambda_timeout
  memory_size     = var.lambda_memory_size
  
  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.users.name
    }
  }
  
  tags = {
    Name = "${var.environment}-get-user"
  }
}

resource "aws_lambda_function" "list_users" {
  filename         = data.archive_file.list_users_lambda.output_path
  function_name    = "${var.environment}-list-users"
  role            = aws_iam_role.lambda_role.arn
  handler         = "lambda_function.lambda_handler"
  runtime         = var.lambda_runtime
  timeout         = var.lambda_timeout
  memory_size     = var.lambda_memory_size
  
  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.users.name
    }
  }
  
  tags = {
    Name = "${var.environment}-list-users"
  }
}

resource "aws_lambda_function" "update_user" {
  filename         = data.archive_file.update_user_lambda.output_path
  function_name    = "${var.environment}-update-user"
  role            = aws_iam_role.lambda_role.arn
  handler         = "lambda_function.lambda_handler"
  runtime         = var.lambda_runtime
  timeout         = var.lambda_timeout
  memory_size     = var.lambda_memory_size
  
  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.users.name
    }
  }
  
  tags = {
    Name = "${var.environment}-update-user"
  }
}

resource "aws_lambda_function" "delete_user" {
  filename         = data.archive_file.delete_user_lambda.output_path
  function_name    = "${var.environment}-delete-user"
  role            = aws_iam_role.lambda_role.arn
  handler         = "lambda_function.lambda_handler"
  runtime         = var.lambda_runtime
  timeout         = var.lambda_timeout
  memory_size     = var.lambda_memory_size
  
  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.users.name
    }
  }
  
  tags = {
    Name = "${var.environment}-delete-user"
  }
}

# API Gateway
resource "aws_api_gateway_rest_api" "main" {
  name = "${var.environment}-serverless-api"
  
  tags = {
    Name = "${var.environment}-serverless-api"
  }
}

# API Gateway Resources
resource "aws_api_gateway_resource" "users" {
  rest_api_id = aws_api_gateway_rest_api.main.id
  parent_id   = aws_api_gateway_rest_api.main.root_resource_id
  path_part   = "users"
}

resource "aws_api_gateway_resource" "user" {
  rest_api_id = aws_api_gateway_rest_api.main.id
  parent_id   = aws_api_gateway_resource.users.id
  path_part   = "{user_id}"
}

# API Gateway Methods
resource "aws_api_gateway_method" "create_user" {
  rest_api_id   = aws_api_gateway_rest_api.main.id
  resource_id   = aws_api_gateway_resource.users.id
  http_method   = "POST"
  authorization = "NONE"
}

resource "aws_api_gateway_method" "list_users" {
  rest_api_id   = aws_api_gateway_rest_api.main.id
  resource_id   = aws_api_gateway_resource.users.id
  http_method   = "GET"
  authorization = "NONE"
}

resource "aws_api_gateway_method" "get_user" {
  rest_api_id   = aws_api_gateway_rest_api.main.id
  resource_id   = aws_api_gateway_resource.user.id
  http_method   = "GET"
  authorization = "NONE"
}

resource "aws_api_gateway_method" "update_user" {
  rest_api_id   = aws_api_gateway_rest_api.main.id
  resource_id   = aws_api_gateway_resource.user.id
  http_method   = "PUT"
  authorization = "NONE"
}

resource "aws_api_gateway_method" "delete_user" {
  rest_api_id   = aws_api_gateway_rest_api.main.id
  resource_id   = aws_api_gateway_resource.user.id
  http_method   = "DELETE"
  authorization = "NONE"
}

# API Gateway Integrations
resource "aws_api_gateway_integration" "create_user" {
  rest_api_id = aws_api_gateway_rest_api.main.id
  resource_id = aws_api_gateway_resource.users.id
  http_method = aws_api_gateway_method.create_user.http_method
  
  integration_http_method = "POST"
  type                   = "AWS_PROXY"
  uri                    = aws_lambda_function.create_user.invoke_arn
}

resource "aws_api_gateway_integration" "list_users" {
  rest_api_id = aws_api_gateway_rest_api.main.id
  resource_id = aws_api_gateway_resource.users.id
  http_method = aws_api_gateway_method.list_users.http_method
  
  integration_http_method = "POST"
  type                   = "AWS_PROXY"
  uri                    = aws_lambda_function.list_users.invoke_arn
}

resource "aws_api_gateway_integration" "get_user" {
  rest_api_id = aws_api_gateway_rest_api.main.id
  resource_id = aws_api_gateway_resource.user.id
  http_method = aws_api_gateway_method.get_user.http_method
  
  integration_http_method = "POST"
  type                   = "AWS_PROXY"
  uri                    = aws_lambda_function.get_user.invoke_arn
}

resource "aws_api_gateway_integration" "update_user" {
  rest_api_id = aws_api_gateway_rest_api.main.id
  resource_id = aws_api_gateway_resource.user.id
  http_method = aws_api_gateway_method.update_user.http_method
  
  integration_http_method = "POST"
  type                   = "AWS_PROXY"
  uri                    = aws_lambda_function.update_user.invoke_arn
}

resource "aws_api_gateway_integration" "delete_user" {
  rest_api_id = aws_api_gateway_rest_api.main.id
  resource_id = aws_api_gateway_resource.user.id
  http_method = aws_api_gateway_method.delete_user.http_method
  
  integration_http_method = "POST"
  type                   = "AWS_PROXY"
  uri                    = aws_lambda_function.delete_user.invoke_arn
}

# Lambda Permissions
resource "aws_lambda_permission" "create_user" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.create_user.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.main.execution_arn}/*/*"
}

resource "aws_lambda_permission" "list_users" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.list_users.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.main.execution_arn}/*/*"
}

resource "aws_lambda_permission" "get_user" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.get_user.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.main.execution_arn}/*/*"
}

resource "aws_lambda_permission" "update_user" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.update_user.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.main.execution_arn}/*/*"
}

resource "aws_lambda_permission" "delete_user" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.delete_user.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.main.execution_arn}/*/*"
}

# API Gateway Deployment
resource "aws_api_gateway_deployment" "main" {
  depends_on = [
    aws_api_gateway_integration.create_user,
    aws_api_gateway_integration.list_users,
    aws_api_gateway_integration.get_user,
    aws_api_gateway_integration.update_user,
    aws_api_gateway_integration.delete_user
  ]
  
  rest_api_id = aws_api_gateway_rest_api.main.id
  stage_name  = var.environment
}

# API Gateway Stage
resource "aws_api_gateway_stage" "main" {
  deployment_id = aws_api_gateway_deployment.main.id
  rest_api_id   = aws_api_gateway_rest_api.main.id
  stage_name    = var.environment
} 