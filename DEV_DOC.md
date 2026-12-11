# Developer Documentation — Inception

This document describes how a developer can set up, build, manage, and troubleshoot the **Inception** infrastructure from scratch.

---

## 1. Environment Setup from Scratch

### Prerequisites

Install the following tools inside the Linux Virtual Machine:

* **Docker Engine** and **Docker Compose** plugin (`docker compose`)
* **GNU Make**
* **Git** and **curl**

Ensure your user belongs to the `docker` group so you can run Docker commands without `sudo`:

```bash
sudo usermod -aG docker $USER
```

You can verify that Docker and Docker Compose are ready using:

```bash
make check
```

### Local Domain Configuration

Map the project domain to localhost inside the VM's `/etc/hosts`:

```bash
echo "127.0.0.1 febraga.42.fr" | sudo tee -a /etc/hosts
```

### Configuration Files & Secrets

Create the required local files (never commit them to Git):

1. **`srcs/.env`**: Define domain, database, and WordPress variables (`DOMAIN_NAME`, `MYSQL_DATABASE`, `MYSQL_USER`, WordPress admin and regular user variables, etc.).
2. **`secrets/`** *(if using Docker secrets)*: Create the secret text files referenced in `srcs/docker-compose.yml` (e.g., `db_password.txt`, `db_root_password.txt`, `credentials.txt`).

### Persistent Data Directories

The `Makefile` automatically creates the host directories via `make dirs`, or you can create them manually:

```bash
mkdir -p /home/febraga-/data/mariadb /home/febraga-/data/wordpress
```

---

## 2. Building and Launching the Project

From the root of the repository:

### Available Makefile Targets

```bash
make             # Same as 'make up': checks Docker, creates data dirs, builds and starts the stack
make check       # Verifies Docker, Docker Compose, and Docker daemon availability
make dirs        # Creates /home/febraga-/data/mariadb and /home/febraga-/data/wordpress
make build       # Builds all custom Docker images without starting containers
make up          # Runs check, dirs, and starts all services in detached mode (--build)
make down        # Stops and removes containers and the Docker network
make clean       # Alias for 'make down'
make fclean      # Stops and removes containers, network, and all service images (--rmi all)
make re          # Runs 'fclean' followed by 'all'
make ps          # Displays container status via Docker Compose
make logs        # Prints logs for all services
make logs-follow # Follows live logs for all services
```

### Using Docker Compose Directly

```bash
# Build all custom Dockerfiles and start containers in detached mode
docker compose -f srcs/docker-compose.yml up -d --build

# Rebuild a single service without affecting the others
docker compose -f srcs/docker-compose.yml up -d --build nginx
```

---

## 3. Managing Containers, Logs, and Volumes

### Individual Container Control

```bash
# Start, stop, or restart a specific container
docker start <nginx|wordpress|mariadb>
docker stop <nginx|wordpress|mariadb>
docker restart <nginx|wordpress|mariadb>

# Open an interactive shell inside a running container for debugging
docker exec -it nginx sh
docker exec -it wordpress sh
docker exec -it mariadb sh
```

### Logs & Diagnostics

```bash
# Follow live logs for all services
make logs-follow

# Follow live logs for a single container
docker logs -f wordpress

# Inspect network and container configuration
docker network ls
docker ps -a
```

### Volume Management

```bash
# List Docker named volumes
docker volume ls

# Inspect where a volume stores its data on the host
docker volume inspect <volume_name>

# Remove unused volumes (warning: deletes persisted database/site data)
docker volume prune
```

---

## 4. Data Storage and Persistence

All persistent project data is stored using **Docker named volumes** configured to point to `/home/febraga-/data` on the VM host:

* **MariaDB database volume:** Persists all database tables, WordPress posts, and user accounts inside `/home/febraga-/data/mariadb`.
* **WordPress files volume:** Persists WordPress core files, themes, plugins, and uploads inside `/home/febraga-/data/wordpress`.

Because named volumes are decoupled from the container lifecycle:

* Running `make down`, `make clean`, `make fclean`, or `make re` **preserves** all website content and database records.
* Data is only wiped if the Docker volumes and host folders under `/home/febraga-/data` are explicitly removed.