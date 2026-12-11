# User Documentation — Inception

This document explains how an end user or administrator can operate, access, and verify the **Inception** web stack.

---

## 1. Services Provided by the Stack

The infrastructure runs three isolated Docker containers connected through a private Docker bridge network:

* **NGINX (`nginx`)**: Reverse proxy and web server acting as the sole entrypoint on HTTPS port `443` (`TLSv1.2` / `TLSv1.3`).
* **WordPress + PHP-FPM (`wordpress`)**: Content Management System serving the website and administration panel, connected to MariaDB.
* **MariaDB (`mariadb`)**: Relational database storing all WordPress content, settings, and user accounts.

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
You can start, stop, or restart a single service (`nginx`, `wordpress`, or `mariadb`) independently:

```bash
# Stop a single container
docker stop nginx
docker stop wordpress
docker stop mariadb

# Start a single container
docker start mariadb
docker start wordpress
docker start nginx

# Restart a single container
docker restart nginx
```

---

## 3. Accessing the Website and Administration Panel

### Standard Access (Inside the VM)
Once `/etc/hosts` inside the VM maps `127.0.0.1 febraga.42.fr`, open a browser and visit:

* **Website:** `https://febraga.42.fr`
* **WordPress Admin Panel:** `https://febraga.42.fr/wp-admin`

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
    https://febraga.42.fr/wp-admin
```

What each flag does:
* `--user-data-dir`: Creates a temporary, isolated browser profile without affecting your main browser.
* `--no-first-run` / `--no-default-browser-check`: Skips Chrome's initial setup prompts.
* `--ignore-certificate-errors`: Bypasses the self-signed certificate warning for local testing.
* `--host-resolver-rules`: Maps `febraga.42.fr` to `<VM_IP>` inside this Chrome session only.

---

## 4. Locating and Managing Credentials

Credentials are stored locally and excluded from Git via `.gitignore`:

* **Environment variables:** `srcs/.env` (domain name, database name, non-sensitive usernames, and configuration).
* **Secrets (if configured):** `secrets/` at the root of the repository (passwords and sensitive credentials).

To view the WordPress users currently registered in the database:
```bash
docker exec wordpress wp user list --allow-root --path=/var/www/html
```

> **Note:** If you change passwords in `srcs/.env` or `secrets/` after the first launch, the existing MariaDB volume keeps the previous credentials until the volumes are reset and recreated.

---

## 5. Checking That Services Are Running Correctly

1. **Check container status (all 3 should show `Up`):**
   ```bash
   make ps
   # or: docker ps
   ```
2. **Test HTTPS response from the VM terminal:**
   ```bash
   curl -k -I https://febraga.42.fr/wp-admin/
   ```
   Expected result: `HTTP/1.1 302 Found` (redirecting to `wp-login.php`) or `200 OK`.
3. **Inspect logs if a service fails:**
   ```bash
   make logs          # Print all service logs
   make logs-follow   # Follow logs in real time
   docker logs nginx  # Inspect a single container
   ```