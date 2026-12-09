# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## 1.5.0 (2026-12-09)

### Feat

- Accept an already-validated certificate_arn (DEV-448) (#19)

## 1.4.1 (2026-12-08)

### Fix

- Use the full FQDN for CloudFront aliases, the ACM cert, and the origin (DEV-448) (#17)

## 1.4.0 (2026-12-04)

### Feat

- Supporting waiting for certificate validation even when the module isn't creating the records. (DEV-446) (#14)

## 1.3.0 (2026-07-24)

### Feat

- Optionally upgrade HTTP requests to HTTPS when redirecting. TEF-906 (#11)

## 1.2.1 (2026-07-01)

### Fix

- include path in function name when path is set (#8)

## 1.2.0 (2026-07-01)

### Feat

- Forward query strings and capture referer. (#4)

## 1.1.0 (2026-06-29)

### Feat

- Support redirecting from an existing distrbution. (#5)
- Add option for path based redirects. (#7)

## 1.0.0 (2026-02-10)

### Feat

- Create CloudFront redirect. (#1)
