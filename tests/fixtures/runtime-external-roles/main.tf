terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
    awscc = {
      source = "hashicorp/awscc"
    }
    random = {
      source = "hashicorp/random"
    }
    time = {
      source = "hashicorp/time"
    }
    null = {
      source = "hashicorp/null"
    }
    archive = {
      source = "hashicorp/archive"
    }
    local = {
      source = "hashicorp/local"
    }
  }
}

resource "aws_iam_role" "external" {
  name = "test-external-runtime"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = "sts:AssumeRole"
      Principal = {
        Service = "bedrock-agentcore.amazonaws.com"
      }
    }]
  })
}

module "agentcore" {
  source = "../../.."

  runtimes = {
    external_code = {
      source_type        = "CODE"
      code_s3_bucket     = "test-agent-artifacts"
      code_s3_key        = "source.zip"
      code_entry_point   = ["agent.py"]
      execution_role_arn = aws_iam_role.external.arn
      create_endpoint    = false
    }
    external_container = {
      source_type         = "CONTAINER"
      container_image_uri = format("%012d.dkr.ecr.us-east-1.amazonaws.com/test-agent:latest", 0)
      execution_role_arn  = aws_iam_role.external.arn
      create_endpoint     = false
    }
    managed_code = {
      source_type      = "CODE"
      code_source_path = "../../../examples/basic-code-runtime/src"
      code_entry_point = ["agent.py"]
      create_endpoint  = false
    }
    managed_container = {
      source_type           = "CONTAINER"
      container_source_path = "../../../examples/basic-container-runtime/src"
      create_endpoint       = false
    }
    managed_custom_role = {
      source_type        = "CODE"
      code_source_path   = "../../../examples/basic-code-runtime/src"
      code_entry_point   = ["agent.py"]
      execution_role_arn = format("arn:aws:iam::%012d:role/known-runtime-role", 0)
      create_endpoint    = false
    }
  }
}
