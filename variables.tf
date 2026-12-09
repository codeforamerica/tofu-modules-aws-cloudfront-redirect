variable "create_records" {
  type        = bool
  description = <<-EOT
    Create DNS records using Route 53. A hosted zone matching the source domain
    must exist. If `false`, validation records must be created some other way;
    see `validate_certificate`. Only applies when `create_distribution` is
    `true`.
    EOT
  default     = true
}

variable "validate_certificate" {
  type        = bool
  description = <<-EOT
    Wait for the ACM certificate to validate before the distribution is
    created or updated. Always treated as `true` when `create_records` is
    `true`. Set to `false` only for a staged apply where `create_records` is
    `false` and DNS validation records are created out of band — this lets a
    first apply produce `certificate_validation_records` without blocking on
    validation.
    EOT
  default     = true
}

variable "create_certificate" {
  type        = bool
  description = <<-EOT
    Create and validate this module's own ACM certificate. Set to false when
    an already-validated certificate_arn is provided instead. Kept separate
    from certificate_arn itself so this can gate for_each -- certificate_arn's
    value may not be known until apply when it comes from a resource created
    elsewhere.
    EOT
  default     = true
}

variable "certificate_arn" {
  type        = string
  description = <<-EOT
    ARN of an existing, validated ACM certificate to use for the
    distribution instead of creating one. Required when
    `create_certificate` is `false`; ignored otherwise.
    EOT
  default     = null

  validation {
    condition     = var.create_certificate || var.certificate_arn != null
    error_message = "certificate_arn is required when create_certificate is false."
  }
}

variable "destination" {
  type        = string
  description = <<-EOT
    Destination for redirects, including scheme (e.g. https://my.domain.com).
    EOT
}

variable "forward_query" {
  type        = bool
  description = <<-EOT
    Forward the incoming request's query string to the destination. When the
    destination already contains query parameters, the incoming parameters are
    appended (incoming keys can collide with destination keys; browsers will
    typically honor the last occurrence).
    EOT
  default     = true
}

variable "logging_bucket" {
  description = "The S3 bucket used for logging. Required when `create_distribution` is `true`."
  type        = string
  default     = null

  # OpenTofu supports cross-variable validation; enforce logging_bucket
  # is required when create_distribution is true.
  validation {
    condition     = !var.create_distribution || var.logging_bucket != null
    error_message = "logging_bucket is required when create_distribution is true."
  }
}

variable "source_domain" {
  type        = string
  description = <<-EOT
    Domain to redirect from. This should match the hosted zone when creating
    verification records.
    EOT
}

variable "source_subdomain" {
  type        = string
  description = <<-EOT
    Optional subdomain for the source redirect. Required if the fully qualified
    domain name (FQDN) is a subdomain of the hosted zone domain.
    EOT
  default     = null
}

variable "path" {
  type        = string
  description = <<-EOT
    Optional path to match for the redirect. When set, only requests where the
    URI starts with this path are redirected. When `null`, all requests are
    redirected.
    EOT
  default     = null
}

variable "static" {
  type        = bool
  description = "Redirect to the destination without passing the path."
  default     = false
}

variable "status_code" {
  type        = number
  description = <<-EOT
    HTTP status code for the redirect. Must be either 301 (permanent) or 302
    (temporary).
    EOT
  default     = 301

  validation {
    condition     = contains([301, 302], var.status_code)
    error_message = "Status code must be either 301 or 302."
  }
}

variable "track_referrer" {
  type        = bool
  description = <<-EOT
    Capture the incoming `Referer` header and forward it to the destination as
    a `ref` query parameter. Useful for attributing traffic that arrived at the
    redirect domain via a link from an upstream site — that information is
    otherwise lost across the 301/302 hop, because the browser's `Referer` on
    the final request reflects the redirect domain rather than the upstream
    source.

    If the incoming query already contains `ref`, the incoming value is
    preserved and the `Referer` header is not captured.
    EOT
  default     = false

  validation {
    condition     = !var.track_referrer || var.status_code != 301
    error_message = <<-EOT
      track_referrer with status_code=301 will only capture attribution on the
      first visit per browser, since 301s are aggressively cached. Use
      status_code=302.
      EOT
  }
}

variable "track_source" {
  type        = bool
  description = <<-EOT
    Append the configured `source_domain` to the destination URL as a `source`
    query parameter. Useful when multiple source domains redirect to a single
    destination and you need per-source attribution independent of the browser's
    `Referer` header (which can be degraded or lost through the redirect hop).

    If the incoming query already contains a `source` parameter, the module's
    configured value takes precedence and overwrites it.
    EOT
  default     = false

  validation {
    condition     = !var.track_source || var.status_code != 301
    error_message = <<-EOT
      track_source with status_code=301 will only capture attribution on the
      first visit per browser, since 301s are aggressively cached. Use
      status_code=302.
      EOT
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to all resources."
  default     = {}
}

variable "create_distribution" {
  type        = bool
  description = <<-EOT
    Create a new CloudFront distribution. Set to `false` to only create the
    redirect function and attach it to an existing distribution via the
    `function_arn` output.
    EOT
  default     = true
}

variable "viewer_protocol_policy" {
  type        = string
  description = <<-EOT
    Viewer protocol policy for the CloudFront distribution. `https-only`
    rejects plain HTTP requests; `redirect-to-https` upgrades them to HTTPS
    instead. Only applies when `create_distribution` is `true`.
    EOT
  default     = "https-only"

  validation {
    condition     = contains(["https-only", "redirect-to-https"], var.viewer_protocol_policy)
    error_message = "viewer_protocol_policy must be either \"https-only\" or \"redirect-to-https\"."
  }
}
