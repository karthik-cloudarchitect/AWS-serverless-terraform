#!/bin/bash

# AWS Serverless Infrastructure Deployment Script
# Automated deployment using Terraform with environment management

set -e  # Exit on any error

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TERRAFORM_DIR="$PROJECT_ROOT/terraform"

# Default values
ENVIRONMENT=${ENVIRONMENT:-"dev"}
AWS_REGION=${AWS_REGION:-"us-east-1"}
AUTO_APPROVE=${AUTO_APPROVE:-false}
PLAN_ONLY=${PLAN_ONLY:-false}
DESTROY=${DESTROY:-false}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_debug() {
    echo -e "${PURPLE}[DEBUG]${NC} $1"
}

# Function to display usage
show_help() {
    cat << EOF
AWS Serverless Infrastructure Deployment Script

Usage: $0 [OPTIONS]

Options:
    -e, --environment ENV    Environment to deploy (dev, staging, prod) [default: dev]
    -r, --region REGION      AWS region [default: us-east-1]
    -a, --auto-approve       Auto approve Terraform changes (non-interactive)
    -p, --plan-only         Only run terraform plan, don't apply
    -d, --destroy           Destroy infrastructure instead of creating
    -h, --help              Show this help message

Environment Variables:
    ENVIRONMENT             Environment name (dev, staging, prod)
    AWS_REGION              AWS region for deployment
    AUTO_APPROVE            Set to 'true' for non-interactive mode
    PLAN_ONLY               Set to 'true' to only run plan
    DESTROY                 Set to 'true' to destroy infrastructure

Examples:
    $0                                          # Deploy dev environment
    $0 -e staging -r us-west-2                 # Deploy staging in us-west-2
    $0 -e prod --auto-approve                  # Deploy prod non-interactively
    $0 --plan-only                             # Just show the plan
    $0 --destroy -e dev                        # Destroy dev environment

EOF
}

# Function to check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if Terraform is installed
    if ! command -v terraform &> /dev/null; then
        log_error "Terraform is not installed or not in PATH"
        exit 1
    fi
    
    # Check if AWS CLI is installed
    if ! command -v aws &> /dev/null; then
        log_error "AWS CLI is not installed or not in PATH"
        exit 1
    fi
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        log_error "AWS credentials not configured or invalid"
        exit 1
    fi
    
    # Check if tfvars file exists
    TFVARS_FILE="$TERRAFORM_DIR/environments/$ENVIRONMENT.tfvars"
    if [[ ! -f "$TFVARS_FILE" ]]; then
        log_error "Environment file not found: $TFVARS_FILE"
        log_info "Available environments:"
        ls "$TERRAFORM_DIR/environments/"*.tfvars 2>/dev/null | xargs -n 1 basename | sed 's/\.tfvars$//' || echo "No environment files found"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Function to initialize Terraform
terraform_init() {
    log_info "Initializing Terraform..."
    cd "$TERRAFORM_DIR"
    
    # Create backend configuration
    BACKEND_CONFIG="backend-$ENVIRONMENT.hcl"
    cat > "$BACKEND_CONFIG" << EOF
bucket = "terraform-state-$ENVIRONMENT-$(aws sts get-caller-identity --query Account --output text)"
key    = "serverless-infrastructure/$ENVIRONMENT/terraform.tfstate"
region = "$AWS_REGION"
EOF
    
    terraform init -backend-config="$BACKEND_CONFIG" -reconfigure
    log_success "Terraform initialized"
}

# Function to validate Terraform configuration
terraform_validate() {
    log_info "Validating Terraform configuration..."
    cd "$TERRAFORM_DIR"
    
    terraform validate
    log_success "Terraform configuration is valid"
}

# Function to plan Terraform deployment
terraform_plan() {
    log_info "Creating Terraform plan for $ENVIRONMENT environment..."
    cd "$TERRAFORM_DIR"
    
    local plan_file="plans/terraform-$ENVIRONMENT.plan"
    mkdir -p plans
    
    terraform plan \
        -var-file="environments/$ENVIRONMENT.tfvars" \
        -var="environment=$ENVIRONMENT" \
        -var="aws_region=$AWS_REGION" \
        -out="$plan_file"
    
    log_success "Terraform plan created: $plan_file"
    
    # Show plan summary
    log_info "Plan Summary:"
    terraform show -no-color "$plan_file" | grep -E "Plan:|No changes"
}

# Function to apply Terraform configuration
terraform_apply() {
    log_info "Applying Terraform configuration for $ENVIRONMENT environment..."
    cd "$TERRAFORM_DIR"
    
    local plan_file="plans/terraform-$ENVIRONMENT.plan"
    
    if [[ "$AUTO_APPROVE" == "true" ]]; then
        terraform apply -auto-approve "$plan_file"
    else
        terraform apply "$plan_file"
    fi
    
    log_success "Terraform apply completed"
}

# Function to destroy infrastructure
terraform_destroy() {
    log_warning "Destroying infrastructure for $ENVIRONMENT environment..."
    cd "$TERRAFORM_DIR"
    
    if [[ "$AUTO_APPROVE" == "true" ]]; then
        terraform destroy \
            -var-file="environments/$ENVIRONMENT.tfvars" \
            -var="environment=$ENVIRONMENT" \
            -var="aws_region=$AWS_REGION" \
            -auto-approve
    else
        log_warning "This will DESTROY all infrastructure in $ENVIRONMENT environment!"
        read -p "Are you sure? Type 'yes' to continue: " confirmation
        if [[ "$confirmation" == "yes" ]]; then
            terraform destroy \
                -var-file="environments/$ENVIRONMENT.tfvars" \
                -var="environment=$ENVIRONMENT" \
                -var="aws_region=$AWS_REGION"
        else
            log_info "Destroy cancelled"
            exit 0
        fi
    fi
    
    log_success "Infrastructure destroyed"
}

# Function to show deployment outputs
show_outputs() {
    log_info "Deployment outputs:"
    cd "$TERRAFORM_DIR"
    
    terraform output -json | jq -r 'to_entries[] | "\(.key): \(.value.value)"'
}

# Function to run post-deployment tests
run_tests() {
    log_info "Running post-deployment tests..."
    
    # Test API Gateway endpoint if available
    local api_url
    api_url=$(cd "$TERRAFORM_DIR" && terraform output -raw api_gateway_url 2>/dev/null || echo "")
    
    if [[ -n "$api_url" ]]; then
        log_info "Testing API Gateway endpoint: $api_url"
        if curl -s -f "$api_url/health" > /dev/null; then
            log_success "API Gateway health check passed"
        else
            log_warning "API Gateway health check failed"
        fi
    fi
    
    # Add more tests as needed
    log_success "Post-deployment tests completed"
}

# Main function
main() {
    log_info "Starting AWS Serverless Infrastructure Deployment"
    log_info "Environment: $ENVIRONMENT"
    log_info "AWS Region: $AWS_REGION"
    log_info "Project Root: $PROJECT_ROOT"
    
    check_prerequisites
    terraform_init
    terraform_validate
    
    if [[ "$DESTROY" == "true" ]]; then
        terraform_destroy
        exit 0
    fi
    
    terraform_plan
    
    if [[ "$PLAN_ONLY" == "true" ]]; then
        log_info "Plan-only mode: skipping apply"
        exit 0
    fi
    
    terraform_apply
    show_outputs
    run_tests
    
    log_success "Deployment completed successfully!"
    log_info "Environment: $ENVIRONMENT"
    log_info "Region: $AWS_REGION"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -e|--environment)
            ENVIRONMENT="$2"
            shift 2
            ;;
        -r|--region)
            AWS_REGION="$2"
            shift 2
            ;;
        -a|--auto-approve)
            AUTO_APPROVE=true
            shift
            ;;
        -p|--plan-only)
            PLAN_ONLY=true
            shift
            ;;
        -d|--destroy)
            DESTROY=true
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Validate environment
case $ENVIRONMENT in
    dev|staging|prod)
        ;;
    *)
        log_error "Invalid environment: $ENVIRONMENT"
        log_error "Supported environments: dev, staging, prod"
        exit 1
        ;;
esac

# Run main function
main