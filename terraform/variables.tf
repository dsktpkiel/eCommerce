variable "backend_port" {
  description = "Host port used for the backend API."
  type        = number
  default     = 5000
}

variable "frontend_port" {
  description = "Host port used for the frontend."
  type        = number
  default     = 8080
}

variable "mongo_uri" {
  description = "MongoDB connection string for the backend container."
  type        = string
  sensitive   = true
}

variable "jwt_secret" {
  description = "Secret used to sign authentication tokens."
  type        = string
  sensitive   = true
}
