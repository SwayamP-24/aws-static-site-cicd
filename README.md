# Static Website Hosting & Automated CI/CD Pipeline (AWS)

![Deploy to AWS](https://github.com/SwayamP-24/aws-static-site-cicd/actions/workflows/deploy.yml/badge.svg)

Live site: https://d2s6u7dnfc6y59.cloudfront.net

Push to `main` → GitHub Actions (OIDC) → build → S3 sync → CloudFront invalidation.

Infrastructure is defined in `infra/` (Terraform).