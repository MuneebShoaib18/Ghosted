# Values you can change without touching main.tf.
# Example: terraform apply -var="frontend_port=8090"

variable "prefix" {
  description = "Start of every resource name, so they are easy to recognise"
  type        = string
  default     = "ghosted-tf"
}

variable "app_version" {
  description = "Tag of the Ghosted images to run"
  type        = string
  default     = "1.0"
}

variable "frontend_port" {
  description = "Port on the laptop where the app opens"
  type        = number
  default     = 8082
}

variable "ghost_after_days" {
  description = "Days without a reply before an application counts as ghosted"
  type        = number
  default     = 21

  validation {
    condition     = var.ghost_after_days > 0
    error_message = "ghost_after_days must be at least 1."
  }
}
