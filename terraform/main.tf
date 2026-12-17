# Creates the network, the volume and the three Ghosted containers on local Docker.

terraform {
  required_version = ">= 1.5"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 4.7"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.9"
    }
  }
}

provider "docker" {}

# Terraform invents the database password, so nobody has to write it down.
# It is saved in terraform.tfstate, which is why Git ignores that file.
resource "random_password" "db" {
  length  = 24
  special = false
}

resource "docker_network" "ghosted" {
  name = "${var.prefix}-network"
}

resource "docker_volume" "db_data" {
  name = "${var.prefix}-db-data"
}

resource "docker_image" "postgres" {
  name         = "postgres:17-alpine"
  keep_locally = true # "destroy" does not delete the image from the laptop
}

# These two images are built beforehand with: docker compose build
data "docker_image" "backend" {
  name = "ghosted-backend:${var.app_version}"
}

data "docker_image" "frontend" {
  name = "ghosted-frontend:${var.app_version}"
}

locals {
  db_settings = [
    "POSTGRES_DB=ghosted",
    "POSTGRES_USER=ghosted",
    "POSTGRES_PASSWORD=${random_password.db.result}",
  ]
}

resource "docker_container" "db" {
  name    = "${var.prefix}-db"
  image   = docker_image.postgres.image_id
  env     = local.db_settings
  restart = "unless-stopped"
  wait    = true # continue only when the health check passes

  networks_advanced {
    name    = docker_network.ghosted.name
    aliases = ["db"]
  }

  volumes {
    volume_name    = docker_volume.db_data.name
    container_path = "/var/lib/postgresql/data"
  }

  # Copies the table definition into the container.
  upload {
    file    = "/docker-entrypoint-initdb.d/init.sql"
    content = file("${path.module}/../db/init.sql")
  }

  healthcheck {
    test     = ["CMD-SHELL", "pg_isready -h 127.0.0.1 -U ghosted -d ghosted"]
    interval = "5s"
    timeout  = "3s"
    retries  = 10
  }
}

resource "docker_container" "backend" {
  name       = "${var.prefix}-backend"
  image      = data.docker_image.backend.id
  restart    = "unless-stopped"
  wait       = true
  depends_on = [docker_container.db]

  env = concat(local.db_settings, [
    "DB_HOST=db",
    "GHOST_AFTER_DAYS=${var.ghost_after_days}",
  ])

  networks_advanced {
    name    = docker_network.ghosted.name
    aliases = ["backend"]
  }

  healthcheck {
    test     = ["CMD", "python", "-c", "import urllib.request as u; u.urlopen('http://localhost:5000/api/ready')"]
    interval = "5s"
    timeout  = "8s"
    retries  = 10
  }
}

resource "docker_container" "frontend" {
  name       = "${var.prefix}-frontend"
  image      = data.docker_image.frontend.id
  restart    = "unless-stopped"
  depends_on = [docker_container.backend]

  networks_advanced {
    name = docker_network.ghosted.name
  }

  ports {
    ip       = "127.0.0.1"
    internal = 80
    external = var.frontend_port
  }
}
