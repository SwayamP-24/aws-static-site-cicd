# Static Website Hosting & Automated CI/CD Pipeline (AWS)

![Deploy to AWS](https://github.com/SwayamP-24/aws-static-site-cicd/actions/workflows/deploy.yml/badge.svg)

**Live site:** <https://d2s6u7dnfc6y59.cloudfront.net>

A static portfolio that deploys itself to AWS on every push to `main`: no manual uploads, full history, one-step rollback.

## Architecture

```mermaid
flowchart LR
  Dev[Developer] -->|push| GH[GitHub repo]
  GH -->|triggers| GA[GitHub Actions]
  GA -->|OIDC token| IAM[IAM role]
  GA -->|sync| S3[(S3: private, versioned)]
  GA -->|invalidate| CF[CloudFront]
  S3 -->|OAC read| CF
  CF -->|HTTPS| V[Visitor]
```

| Layer | Technology |
|---|---|
| Source control | GitHub |
| CI/CD | GitHub Actions (OIDC, no stored AWS keys) |
| Hosting | Amazon S3, private bucket, versioning on |
| CDN / HTTPS | Amazon CloudFront with Origin Access Control |
| Infrastructure as code | Terraform (`infra/`) |

## Repository layout

- `src/` – the website source
- `build.js` – copies `src/` to `dist/` and stamps the commit and build time
- `infra/` – Terraform for S3, CloudFront and the GitHub OIDC deploy role
- `.github/workflows/deploy.yml` – the pipeline

## Pipeline

On every push to `main`: checkout → `npm run build` → assume AWS role via OIDC → `aws s3 sync dist --delete` → CloudFront invalidation (`/*`).

## Rollback

```bash
aws s3api list-object-versions --bucket <bucket> --prefix index.html
aws s3api copy-object --bucket <bucket> --copy-source "<bucket>/index.html?versionId=<id>" --key index.html
aws cloudfront create-invalidation --distribution-id <id> --paths "/*"
```

## Results

| KPI | Result |
|---|---|
| Deployment frequency | 7 successful deploys in the first 2 days |
| Lead time | about 29 s average pipeline run |
| Cache hit ratio | 95% (19 of 20 requests) |
| Uptime | 100% over 24 h |

## Cleanup

`cd infra && terraform destroy` removes every AWS resource created here.