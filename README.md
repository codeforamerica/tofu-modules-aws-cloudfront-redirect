# AWS CloudFront Redirect Module

[![GitHub Release][badge-release]][latest-release]

This module creates a CloudFront function to perform a simple redirect. By
default it also creates a CloudFront distribution to serve the function.

By default, the distribution enforces HTTPS and rejects plain HTTP requests.
To redirect HTTP to HTTPS, set `viewer_protocol_policy = "redirect-to-https"`.

When redirecting a portion of an existing distribution (e.g. a specific path),
set `create_distribution = false` and attach the function to your distribution
using the `function_arn` output. In that case, `viewer_protocol_policy` has no
effect — configure the viewer protocol policy on your existing distribution's
cache behavior directly.

> [!NOTE]
> The CloudFront distribution created by this module is not protected by a Web
> Application Firewall (WAF). It's _strongly_ recommended that your destination
> have a WAF in place.

## Usage

Add this module to your `main.tf` (or appropriate) file and configure the inputs
to match your desired configuration. For example:

```hcl
module "redirect" {
  source = "github.com/codeforamerica/tofu-modules-aws-cloudfront-redirect?ref=1.0.0"

  source_domain  = "my-project.org"
  destination    = "https://www.my-project.org"
  logging_bucket = module.logging.bucket
}
```
To attach the redirect function to an existing distribution instead:

```hcl
module "redirect" {
  source = "github.com/codeforamerica/tofu-modules-aws-cloudfront-redirect?ref=1.0.0"

  create_distribution = false
  source_domain       = "my-project.org"
  destination         = "https://www.my-project.org/new-path"
}

resource "aws_cloudfront_distribution" "existing" {
  # ... your existing configuration ...

  ordered_cache_behavior {
    path_pattern = "/old-path/*"
    # ... other required settings ...

    function_association {
      event_type   = "viewer-request"
      function_arn = module.redirect.function_arn
    }
  }
}
```

Make sure you re-run `tofu init` after adding the module to your configuration.

```bash
tofu init
tofu plan
```

### Externally managed DNS

If the hosted zone for `source_domain` lives in another account, set
`create_records = false` so this module doesn't try to create records it can't
reach. Something else (e.g. the `redirect-dns` module) needs to create the
ACM validation CNAME and the CloudFront A/AAAA aliases from the
`certificate_validation_records` and `cloudfront_dns` outputs. By default the
module still waits for that certificate to validate, so a single apply works
once those records exist:

```hcl
module "redirect" {
  source = "github.com/codeforamerica/tofu-modules-aws-cloudfront-redirect?ref=1.0.0"

  create_records = false
  source_domain  = "my-project.org"
  destination    = "https://www.my-project.org"
  logging_bucket = module.logging.bucket
}
```

For a staged apply, set `validate_certificate = false` too so the first apply
succeeds before any DNS exists and you can read `certificate_validation_records`.
Re-apply with it back at the default once those records are in place:

```hcl
module "redirect" {
  source = "github.com/codeforamerica/tofu-modules-aws-cloudfront-redirect?ref=1.0.0"

  create_records        = false
  validate_certificate  = false
  source_domain         = "my-project.org"
  destination           = "https://www.my-project.org"
  logging_bucket        = module.logging.bucket
}
```

## Inputs

| Name             | Description                                                                                                                                     | Type          | Default | Required |
| ---------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- | ------------- | ------- | -------- |
| destination      | Destination for redirects, including scheme (e.g. https://my.domain.com).                                                                       | `string`      | n/a     | yes      |
| logging_bucket   | The S3 bucket used for logging. Required when `create_distribution` is `true`.                                                                  | `string`      | `null`  | no       |
| source_domain    | Domain to redirect from. This should match the hosted zone when creating verification records.                                                  | `string`      | n/a     | yes      |
| certificate_arn  | ARN of an existing, validated ACM certificate to use for the distribution instead of creating one. Required when `create_certificate` is `false`; ignored otherwise. | `string` | `null` | no |
| create_certificate | Create and validate this module's own ACM certificate. Set to `false` when an already-validated `certificate_arn` is provided instead. | `bool` | `true` | no |
| create_distribution | Create a new CloudFront distribution. Set to `false` to only create the redirect function and attach it to an existing distribution via the `function_arn` output. | `bool` | `true` | no |
| create_records   | Create DNS records using Route 53. A hosted zone matching the source domain must exist. If `false`, validation records must be created some other way; see `validate_certificate`. Only applies when `create_distribution` is `true`. | `bool`        | `true`  | no       |
| forward_query    | Forward the incoming request's query string to the destination.                                                                                 | `bool`        | `true`  | no       |
| path             | Optional path to match for the redirect. When set, only requests where the URI starts with this path are redirected. When `null`, all requests are redirected. | `string` | `null` | no |
| source_subdomain | Optional subdomain for the source redirect. Required if the fully qualified domain name (FQDN) is a subdomain of the hosted zone domain.        | `string`      | `null`  | no       |
| static           | Redirect to the destination without passing the path.                                                                                           | `bool`        | `false` | no       |
| status_code      | HTTP status code for the redirect. Must be either 301 (permanent) or 302 (temporary).                                                           | `number`      | `301`   | no       |
| tags             | Tags to apply to all resources.                                                                                                                 | `map(string)` | `{}`    | no       |
| track_referrer   | Capture the incoming `Referer` header and forward it to the destination as a `ref` query parameter.                                             | `bool`        | `false` | no       |
| track_source     | Append the configured `source_domain` to the destination URL as a `source` query parameter, for per-source attribution across multiple redirect domains that share a destination. Requires `status_code = 302`. | `bool`        | `false` | no       |
| validate_certificate | Wait for the ACM certificate to validate before the distribution is created or updated. Always `true` when `create_records` is `true`.     | `bool`        | `true`  | no       |
| viewer_protocol_policy | Viewer protocol policy for the CloudFront distribution. `https-only` rejects plain HTTP requests; `redirect-to-https` upgrades them to HTTPS instead. Only applies when `create_distribution` is `true`. | `string` | `"https-only"` | no |

## Outputs

| Name                           | Description                                                                   | Type          |
| ------------------------------ | ----------------------------------------------------------------------------- | ------------- |
| certificate_arn                | The ARN of the ACM certificate. Only populated when `create_distribution` is `true`. | `string` |
| certificate_validation_records | The DNS records required to validate the ACM certificate. Only populated when `create_distribution` and `create_certificate` are both `true`. | `map(string)`      |
| cloudfront_dns                 | DNS information for the CloudFront distribution needed to create DNS records. Only populated when `create_distribution` is `true`.  | `map(string)` |
| function_arn                   | The ARN of the CloudFront redirect function.                                                                   | `string`      |
| url                            | The fully qualified URL for the redirect.                                     | `string`      |


## Contributing

Follow the [contributing guidelines][contributing] to contribute to this
repository.

[badge-release]: https://img.shields.io/github/v/release/codeforamerica/tofu-modules-aws-cloudfront-redirect?logo=github&label=Latest%20Release
[contributing]: CONTRIBUTING.md
[latest-release]: https://github.com/codeforamerica/tofu-modules-aws-cloudfront-redirect/releases/latest
