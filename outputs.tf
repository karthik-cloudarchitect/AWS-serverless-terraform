output "api_gateway_url" {
  description = "API Gateway base URL"
  value       = aws_api_gateway_stage.main.invoke_url
}

output "dynamodb_table_name" {
  description = "DynamoDB table name"
  value       = aws_dynamodb_table.users.name
}

output "dynamodb_table_arn" {
  description = "DynamoDB table ARN"
  value       = aws_dynamodb_table.users.arn
}

output "lambda_functions" {
  description = "Lambda function names"
  value = {
    create_user = aws_lambda_function.create_user.function_name
    get_user    = aws_lambda_function.get_user.function_name
    list_users  = aws_lambda_function.list_users.function_name
    update_user = aws_lambda_function.update_user.function_name
    delete_user = aws_lambda_function.delete_user.function_name
  }
}

output "api_endpoints" {
  description = "API Gateway endpoints"
  value = {
    create_user = "${aws_api_gateway_stage.main.invoke_url}/users"
    list_users  = "${aws_api_gateway_stage.main.invoke_url}/users"
    get_user    = "${aws_api_gateway_stage.main.invoke_url}/users/{user_id}"
    update_user = "${aws_api_gateway_stage.main.invoke_url}/users/{user_id}"
    delete_user = "${aws_api_gateway_stage.main.invoke_url}/users/{user_id}"
  }
}

output "api_gateway_rest_api_id" {
  description = "API Gateway REST API ID"
  value       = aws_api_gateway_rest_api.main.id
} 