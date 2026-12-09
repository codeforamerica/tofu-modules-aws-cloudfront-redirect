mock_provider "aws" {
  override_resource {
    target = aws_cloudfront_function.this
    values = {
      arn = "arn:aws:cloudfront::123456789012:function/mock"
    }
  }

  override_resource {
    target = aws_acm_certificate.this
    values = {
      arn = "arn:aws:acm:us-east-1:123456789012:certificate/mock-validated"
    }
  }
}

run "creates_own_certificate_by_default" {
  command = plan

  variables {
    source_domain  = "example.com"
    destination    = "https://www.example.com"
    logging_bucket = "logs-bucket"
  }

  assert {
    condition     = length(aws_acm_certificate.this) == 1
    error_message = "Should create its own certificate when certificate_arn is not set."
  }

  assert {
    condition     = length(aws_acm_certificate_validation.this) == 1
    error_message = "Should validate its own certificate by default."
  }
}

run "uses_provided_certificate_arn" {
  command = plan

  variables {
    source_domain   = "example.com"
    destination     = "https://www.example.com"
    logging_bucket  = "logs-bucket"
    certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/already-validated"
  }

  assert {
    condition     = length(aws_acm_certificate.this) == 0
    error_message = "Should not create its own certificate when certificate_arn is set."
  }

  assert {
    condition     = length(aws_acm_certificate_validation.this) == 0
    error_message = "Should not validate a certificate it didn't create."
  }

  assert {
    condition     = output.certificate_arn == "arn:aws:acm:us-east-1:123456789012:certificate/already-validated"
    error_message = "Should pass through the provided certificate_arn as its own output."
  }
}
