# User Documentation — Inception

This document explains how an end user or administrator can operate, access, and verify the **Inception** web stack.

---

## 1. Services Provided by the Stack

The infrastructure runs **eight isolated Docker containers** (3 mandatory + 5 bonus) connected through a private Docker bridge network:

### Mandatory Services
- **NGINX (`nginx`)**: Reverse proxy and web server acting as the sole entrypoint for the core web stack on HTTPS port `443` (`TLSv1.2` / `TLSv1.3`).
- **WordPress + PHP-FPM (`wordpress`)**: Content Management System serving the website and administration panel, connected to MariaDB and Redis (internal port `9000`).
- **MariaDB (`mariadb`)**: Relational database storing all WordPress content, settings, and user accounts (internal port `3306`).

### Bonus Services
- **Redis (`redis`)**: In-memory object cache (`maxmemory 256mb`, `allkeys-lru`) accelerating WordPress database queries over the internal network (internal port `6379`).
- **FTP Server (`ftp`)**: `vsftpd` server providing file transfer access directly to the shared WordPress volume (`wp_data`) on port `21` (with passive ports `30000-30009`).
- **Static Website (`static_site`)**: Standalone HTML/CSS showcase site served by NGINX without PHP on port `8081`.
- **Adminer (`adminer`)**: Lightweight web-based database management interface for MariaDB on port `8080`.
- **cAdvisor (`cadvisor`)**: Real-time container monitoring dashboard displaying CPU, memory, disk, and network metrics for all containers on port `8082`.

---

## 2. Starting and Stopping the Project

All commands below should be executed from the root of the repository inside the Virtual Machine (`~/inception`).

### Using the Makefile (Recommended)
```bash
# Check Docker, create data directories, build images, and start all services
make
# (equivalent to: make up)

# Stop and remove containers and network (data persists in volumes)
make down
# (equivalent to: make clean)

# Stop and remove containers, network, and all built images (data still persists)
make fclean

# Full rebuild and restart
make re
```

### Using Docker Compose Directly
```bash
# Start all services in the background
docker compose -f srcs/docker-compose.yml up -d

# Stop all services without removing containers
docker compose -f srcs/docker-compose.yml stop

# Start previously stopped services
docker compose -f srcs/docker-compose.yml start

# Stop and remove containers and network (volumes remain intact)
docker compose -f srcs/docker-compose.yml down
```

### Managing Individual Containers
You can start, stop, or restart any single service (`nginx`, `wordpress`, `mariadb`, `redis`, `ftp`, `static_site`, `adminer`, or `cadvisor`) independently:

```bash
# Stop a single container
docker stop nginx
docker stop wordpress
docker stop mariadb
docker stop redis

# Start a single container
docker start mariadb
docker start redis
docker start wordpress
docker start nginx

# Restart a single container
docker restart nginx
```

---

## 3. Accessing the Website, Administration Panel, and Bonus Services

### Standard Access (Inside the VM)
Once `/etc/hosts` inside the VM maps `127.0.0.1 febraga.42.fr`, open a browser and visit:

- **Website:** `https://febraga.42.fr`
- **WordPress Admin Panel:** `https://febraga.42.fr/wp-admin`

> **Note:** Because the stack uses a self-signed TLS certificate, accept the browser security warning to proceed.

### Access from a Host Machine Without `sudo` (Chrome)
If the VM has no graphical interface and you do not have `sudo` privileges on the host machine to edit `/etc/hosts`, launch an isolated Google Chrome instance pointing `febraga.42.fr` directly to the VM's IP address (replace `<VM_IP>` with your VM IP, e.g., `10.12.247.125`):

```bash
google-chrome \
    --user-data-dir="$(mktemp -d /tmp/inception-browser.XXXXXX)" \
    --no-first-run \
    --no-default-browser-check \
    --ignore-certificate-errors \
    --host-resolver-rules="MAP febraga.42.fr <VM_IP>" \
    [https://febraga.42.fr/wp-admin](https://febraga.42.fr/wp-admin)
```

What each flag does:
- `--user-data-dir`: Creates a temporary, isolated browser profile without affecting your main browser.
- `--no-first-run` / `--no-default-browser-check`: Skips Chrome's initial setup prompts.
- `--ignore-certificate-errors`: Bypasses the self-signed certificate warning for local testing.
- `--host-resolver-rules`: Maps `febraga.42.fr` to `<VM_IP>` inside this Chrome session only.

### Accessing Bonus Services
Replace `<VM_IP>` with your Virtual Machine's IP address (or `127.0.0.1` when accessing from inside the VM):

- **Static Website:** Open