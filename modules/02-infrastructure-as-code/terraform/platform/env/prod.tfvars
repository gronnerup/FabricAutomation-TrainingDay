# prod: what differs per environment. Your personal values (prefix, capacity_admins) live in
# terraform.tfvars locally, or come from TF_VAR_* in the pipelines.
environment  = "prod"
capacity_sku = "F2" # a real production platform would size this up, e.g. F64
