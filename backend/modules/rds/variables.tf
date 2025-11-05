variable "tags" {
  description = "A map of tags to assign to resources"
  type        = map(string)
}

variable "db_subnet_ids" {
  type        = list(string)
  description = "List of private subnet IDs"
}

variable "db_sg_id" {
  type        = string
  description = "The ID of the security group assigned to the database layer (e.g., RDS instance)."
}

variable "db_settings" {
  description = "Database configuration settings for RDS instance"
  type = object({
    username            = string
    name                = string
    engine              = string
    engine_version      = string
    instance_class      = string
    storage_type        = string
    allocated_storage   = number
    identifier_name     = string
    multi_az_deployment = bool
  })
}