locals {
  fqdn      = join(".", compact([var.source_subdomain, var.source_domain]))
  path_slug = var.path != null ? "-${replace(trim(var.path, "/"), "/", "-")}" : ""
  name      = "redirect-${replace(local.fqdn, ".", "-")}${local.path_slug}"
  tags      = merge(var.tags, { use : "redirect" })
  # create_records implies validation — can't skip verifying records this module owns.
  validate_certificate = var.create_records || var.validate_certificate

  # Matches the for_each conditions on aws_acm_certificate/_validation above,
  # so referencing ["this"] here is always safe.
  acm_certificate_arn = (
    !var.create_certificate
    ? var.certificate_arn
    : (local.validate_certificate
      ? aws_acm_certificate_validation.this["this"].certificate_arn
      : aws_acm_certificate.this["this"].arn
    )
  )
}
