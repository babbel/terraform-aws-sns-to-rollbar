# The boundary is set only in an account that publishes it under /iam/permissions-boundaries.
mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }

  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
}

variables {
  name = "example"

  rollbar_project_access_token = {
    access_token = "some-token"
  }

  environment = "test"
  level       = "debug"

  iam_role_permissions_boundary_name = "example-boundary"
}

run "boundary_where_the_account_publishes_it" {
  command = plan

  override_data {
    target = data.aws_ssm_parameters_by_path.permissions-boundary[0]
    values = { names = ["/iam/permissions-boundaries/example-boundary"] }
  }

  assert {
    condition     = endswith(aws_iam_role.pipes-pipe.permissions_boundary, ":policy/example-boundary")
    error_message = "the pipe's role should get the boundary its account publishes"
  }

  assert {
    condition     = endswith(aws_iam_role.sfn-state-machine.permissions_boundary, ":policy/example-boundary")
    error_message = "the state machine's role should get the boundary its account publishes"
  }
}

run "no_boundary_where_the_account_does_not_publish_it" {
  command = plan

  override_data {
    target = data.aws_ssm_parameters_by_path.permissions-boundary[0]
    values = { names = ["/iam/permissions-boundaries/something-else"] }
  }

  assert {
    condition     = aws_iam_role.pipes-pipe.permissions_boundary == null
    error_message = "the pipe's role should get no boundary in an account that doesn't publish it"
  }

  assert {
    condition     = aws_iam_role.sfn-state-machine.permissions_boundary == null
    error_message = "the state machine's role should get no boundary in an account that doesn't publish it"
  }
}

run "no_boundary_when_the_name_is_null" {
  command = plan

  variables {
    iam_role_permissions_boundary_name = null
  }

  assert {
    condition     = aws_iam_role.pipes-pipe.permissions_boundary == null
    error_message = "a null name should set no boundary on the pipe's role"
  }

  assert {
    condition     = aws_iam_role.sfn-state-machine.permissions_boundary == null
    error_message = "a null name should set no boundary on the state machine's role"
  }
}
