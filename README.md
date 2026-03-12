Production-ready Django on AWS - scaffold

This repository contains a minimal scaffold for a production-grade Django application intended to be deployed on AWS.

Next steps:
- Configure settings and environment variables
- Create an RDS Postgres instance and update `DATABASE_URL`
- Configure S3 static/media and CloudFront
- Containerize and deploy to ECS Fargate or EKS

Terraform remote state bootstrap
- To create the remote backend (S3 bucket + DynamoDB lock table) run:

```powershell
# from c:\Users\kevin\test
terraform init
terraform apply -target=module.random -auto-approve || true
terraform apply -auto-approve
```

- After `terraform apply` from the bootstrap, note the outputs `state_bucket` and `state_lock_table` and create a `backend.tfvars` file (or pass `-backend-config` values) using `backend.tfvars.example` as a template. Then run:

```powershell
terraform init -backend-config=backend.tfvars
terraform plan
```

