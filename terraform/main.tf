terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 2.24.0"
    }
  }
}

provider "docker" {}

resource "docker_network" "app" {
  name = "ecommerce-network"
}

resource "docker_image" "backend" {
  name = "ecommerce-backend"
  build {
    path       = "../backend"
    dockerfile = "Dockerfile"
  }
}

resource "docker_container" "backend" {
  name  = "ecommerce-backend"
  image = docker_image.backend.image_id

  ports {
    internal = 5000
    external = var.backend_port
  }

  env = [
    "NODE_ENV=production",
    "PORT=5000",
    "MONGO_URI=${var.mongo_uri}",
    "JWT_SECRET=${var.jwt_secret}"
  ]

  networks_advanced {
    name = docker_network.app.name
  }
}

resource "docker_image" "frontend" {
  name = "ecommerce-frontend"
  build {
    path       = "../frontend"
    dockerfile = "Dockerfile"
  }
}

resource "docker_container" "frontend" {
  name  = "ecommerce-frontend"
  image = docker_image.frontend.image_id

  ports {
    internal = 80
    external = var.frontend_port
  }

  env = ["BACKEND_URL=http://ecommerce-backend:5000"]

  networks_advanced {
    name = docker_network.app.name
  }

  depends_on = [docker_container.backend]
}
