# Developer Documentation — Inception

This document describes how a developer can set up, build, manage, and troubleshoot the **Inception** infrastructure from scratch.

---

## 1. Environment Setup from Scratch

### Prerequisites

Install the following tools inside the Linux Virtual Machine:

- **Docker Engine** and **Docker Compose** plugin (`docker compose`)
- **GNU Make**
- **Git** and **curl**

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

Create the required local files (never commit them to Git — both are ignored by `.gitignore`):

1. **`srcs/.env`**: Define non-sensitive domain, database, WordPress, and FTP variables:
   - `DOMAIN_NAME` (e.g., `febraga.42.fr`)
   - `MYSQL_DATABASE`, `MYSQL_USER`
   - `WP_TITLE`, `WP_ADMIN_USER`, `WP_ADMIN_EMAIL`, `WP_USER`, `WP_USER_EMAIL`
   - `FTP_USER` (e.g., `febraga_ftp`)
2. **`secrets/`**: Create the secret text files at the repository root referenced in `srcs/docker-compose.yml` (mounted read-only at `/run/secrets/<secret_name>` inside the respective containers):
   - `secrets/db_password.txt`
   - `secrets/db_root_password.txt`
   - `secrets/wp_admin_password.txt`
   - `secrets/wp_user_password.txt`
   - `secrets/ftp_password.txt`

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
make build       # Builds all 8 custom Docker images without starting containers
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
# Build all custom Dockerfiles and start all 8 containers in detached mode
docker compose -f srcs/docker-compose.yml up -d --build

# Rebuild a single service without affecting the others
docker compose -f srcs/docker-compose.yml up -d --build nginx
docker compose -f srcs/docker-compose.yml up -d --build ftp
```

---

## 3. Architecture & Service Breakdown

All 8 containers are built from **`debian:bookworm`** and communicate over the isolated **`inception`** bridge network:

### Mandatory Services (`srcs/requirements/`)
- **`mariadb`**: Initializes the database and users using `/run/secrets/db_password` and `/run/secrets/db_root_password`, listening on internal port `3306`.
- **`wordpress`**: Runs `php-fpm` in the foreground on internal port `9000`. Its entrypoint waits for MariaDB, installs WordPress via WP-CLI, creates the admin and regular users, and configures the `redis-cache` plugin pointing to `redis:6379`.
- **`nginx`**: Terminates TLS (`TLSv1.2`/`TLSv1.3`) on port `443`, serves static WordPress assets from `wp_data` (`:ro`), and proxies `.php` requests to `wordpress:9000`.

### Bonus Services (`srcs/requirements/bonus/`)
- **`redis`**: Runs `redis-server` in the foreground (`--daemonize no`, `maxmemory 256mb`, `allkeys-lru`) on internal port `6379`.
- **`ftp`**: Runs `vsftpd` on port `21` (and passive ports `30000-30009`), creates `$FTP_USER` using `/run/secrets/ftp_password`, adds the user to `www-data`, and chroots into the shared WordPress volume (`/var/www/html`).
- **`static_site`**: Serves a standalone HTML/CSS page (no PHP) via NGINX on port `8081:80`.
- **`adminer`**: Serves `adminer.php` using PHP's built-in server (`php -S 0.0.0.0:8080`) on port `8080:8080`.
- **`cadvisor`**: Runs the official Google cAdvisor binary on port `8082:8080` with `privileged: true`, `/dev/kmsg`, and read-only host mounts (`/`, `/var/run`, `/sys`, `/var/lib/docker`, `/dev/disk`) to collect live container metrics.

---

## 4. Managing Containers, Logs, and Volumes

### Individual Container Control

```bash
# Start, stop, or restart any specific container
docker start <nginx|wordpress|mariadb|redis|ftp|static_site|adminer|cadvisor>
docker stop <nginx|wordpress|mariadb|redis|ftp|static_site|adminer|cadvisor>
docker restart <nginx|wordpress|mariadb|redis|ftp|static_site|adminer|cadvisor>

# Open an interactive shell inside a running container for debugging
docker exec -it nginx bash
docker exec -it wordpress bash
docker exec -it mariadb bash
docker exec -it ftp bash
```

### Logs & Diagnostics

```bash
# Follow live logs for all services
make logs-follow

# Follow live logs for a single container
docker logs -f wordpress
docker logs -f ftp

# Verify Redis connectivity from WordPress
docker exec redis redis-cli ping
docker exec wordpress wp redis status --allow-root --path=/var/www/html

# Inspect network and container configuration
docker network ls
docker network inspect srcs_inception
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

## 5. Data Storage and Persistence

All persistent project data is stored using **Docker named volumes** configured with the `local` driver (`o: bind`) pointing to `/home/febraga-/data` on the VM host:

- **MariaDB database volume (`db_data`):** Persists all database tables, WordPress posts, and user accounts inside `/home/febraga-/data/mariadb` (mounted at `mariadb:/var/lib/mysql`).
- **WordPress files volume (`wp_data`):** Persists WordPress core files, themes, plugins, and uploads inside `/home/febraga-/data/wordpress` (mounted at `wordpress:/var/www/html`, `nginx:/var/www/html:ro`, and `ftp:/var/www/html`).

Because named volumes are decoupled from the container lifecycle:

- Running `make down`, `make clean`, `make fclean`, or `make re` **preserves** all website content and database records.
- Data is only wiped if the Docker volumes and host folders under `/home/febraga-/data` are explicitly removed (e.g., `make fclean && sudo rm -rf /home/febraga-/data`).