# Printed at the end of "terraform apply".

output "app_url" {
  description = "Open this in the browser"
  value       = "http://localhost:${var.frontend_port}"
}

output "containers" {
  description = "Containers managed by Terraform"
  value = [
    docker_container.db.name,
    docker_container.backend.name,
    docker_container.frontend.name,
  ]
}
