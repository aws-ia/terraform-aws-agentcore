mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{}"
    }
  }
}

mock_provider "awscc" {}

run "plan_gateway_interceptor_iam" {
  command = plan

  variables {
    gateways = {
      "with-interceptors" = {
        interceptor_configurations = [
          {
            interception_points = ["REQUEST"]
            interceptor = {
              lambda = {
                arn = "arn:aws:lambda:us-east-1:123456789012:function:request-interceptor"
              }
            }
          },
          {
            interception_points = ["RESPONSE"]
            interceptor = {
              lambda = {
                arn = "arn:aws:lambda:us-east-1:123456789012:function:response-interceptor"
              }
            }
          }
        ]
      }
      "without-interceptors" = {}
      "external-role" = {
        role_arn = "arn:aws:iam::123456789012:role/external-gateway"
        interceptor_configurations = [
          {
            interception_points = ["REQUEST"]
            interceptor = {
              lambda = {
                arn = "arn:aws:lambda:us-east-1:123456789012:function:external-interceptor"
              }
            }
          }
        ]
      }
    }
  }

  assert {
    condition = [
      for s in data.aws_iam_policy_document.gateway_policy["with-interceptors"].statement : sort(s.resources)
      if s.effect == "Allow" && contains(s.actions, "lambda:InvokeFunction")
      ] == [
      tolist([
        "arn:aws:lambda:us-east-1:123456789012:function:request-interceptor",
        "arn:aws:lambda:us-east-1:123456789012:function:response-interceptor"
      ])
    ]
    error_message = "Should grant lambda:InvokeFunction scoped to the gateway's interceptor Lambda ARNs"
  }

  assert {
    condition = alltrue([
      for s in data.aws_iam_policy_document.gateway_policy["without-interceptors"].statement :
      !contains(s.actions, "lambda:InvokeFunction")
    ])
    error_message = "Should not grant lambda:InvokeFunction to a gateway without interceptors"
  }

  assert {
    condition     = !contains(keys(data.aws_iam_policy_document.gateway_policy), "external-role")
    error_message = "Should not create a policy for a gateway with a user-managed role"
  }
}
