variable "location" {
  description = "Azure region for the web apps."
  type        = string
  default     = "East US"
}

variable "resource_group_name" {
  type    = string
  default = "ecommerce-rg"
}

variable "app_service_plan_name" {
  type    = string
  default = "ecommerce-plan"
}

variable "app_service_sku" {
  description = "Linux App Service plan SKU. B1 is suitable for a small demo."
  type        = string
  default     = "B1"
}

variable "app_name_prefix" {
  description = "Globally unique, lowercase prefix used for both Azure Web App names."
  type        = string

  validation {
    condition     = length(var.app_name_prefix) >= 2 && length(var.app_name_prefix) <= 56 && can(regex("^[a-z0-9-]+$", var.app_name_prefix))
    error_message = "Use 2–56 lowercase letters, numbers, or hyphens; the resulting app names must be globally unique."
  }
}

variable "acr_name" {
  description = "Name of an existing Azure Container Registry."
  type        = string
}

variable "acr_resource_group_name" {
  description = "Resource group containing the existing Azure Container Registry."
  type        = string
}

variable "mongo_uri" {
  description = "MongoDB connection string. Keep this value in an ignored tfvars file or environment secret."
  type        = string
  sensitive   = true
}

variable "jwt_secret" {
  description = "Secret used to sign authentication tokens."
  type        = string
  sensitive   = true
}
