*This project has been created as part of the 42 curriculum by febraga-.*

# Inception

## Description

**Inception** is a System Administration project from the 42 curriculum focused on building and orchestrating a small, containerized web infrastructure using **Docker** and **Docker Compose** inside a Virtual Machine.

The goal of the project is to automate the build, configuration, and deployment of three mandatory isolated services — **NGINX**, **WordPress with PHP-FPM**, and **MariaDB** — along with five bonus services (**Redis**, **FTP**, **Static Website**, **Adminer**, and **cAdvisor**), each built from custom `Dockerfile`s, connected through a dedicated Docker network, and backed by persistent Docker named volumes.

## Project Description

### Architecture & Sources

The entire infrastructure is managed by a root `Makefile` that validates Docker availability (`check`), prepares the required host directories (`dirs`), and invokes `docker compose` using the configuration located in `srcs/`:

**Mandatory Services:**
- **NGINX (`srcs/requirements/nginx/`)**: Acts as the sole entrypoint into the core web stack on port `443` using `TLSv1.2` / `TLSv1.3` only, forwarding PHP requests to WordPress via FastCGI.
- **WordPress + PHP-FPM (`srcs/requirements/wordpress/`)**: Runs WordPress and `php-fpm` without NGINX, configured automatically at startup via `entrypoint.sh` and WP-CLI (including Redis object cache integration).
- **MariaDB (`srcs/requirements/mariadb/`)**: Runs the relational database service in its own isolated container, initialized via `entrypoint.sh`.

**Bonus Services:**
- **Redis (`srcs/requirements/bonus/redis/`)**: In-memory object cache (`maxmemory 256mb`, `allkeys-lru`) connected to WordPress over the internal Docker network on port `6379`.
- **FTP Server (`srcs/requirements/bonus/ftp/`)**: `vsftpd` server exposing port `21` and passive ports `30000-30009`, pointing directly to the shared WordPress volume (`wp_data`) and authenticated via Docker Secrets.
- **Static Website (`srcs/requirements/bonus/static_site/`)**: Lightweight HTML/CSS showcase website (no PHP) served by NGINX on port `8081`.
- **Adminer (`srcs/requirements/bonus/adminer/`)**: Single-file web interface for managing MariaDB, served via PHP's built-in server on port `8080`.
- **cAdvisor (`srcs/requirements/bonus/cadvisor/`)**: Real-time container resource monitoring dashboard (CPU, memory, disk, and network usage) exposed on port `8082`.

**Orchestration:**
- **Orchestration (`Makefile` & `srcs/docker-compose.yml`)**: Automates building all 8 images from scratch (using `debian:bookworm`), wiring the custom bridge network (`inception`), mounting named volumes to `/home/febraga-/data`, injecting Docker Secrets, and enforcing container restart policies.

### Technical Comparisons

#### Virtual Machines vs Docker

- **Virtual Machines (VMs)** virtualize an entire hardware stack and run a full guest operating system per instance. They provide strong hardware-level isolation, but consume significant RAM, disk space, and CPU overhead, making it heavy to run multiple VMs simultaneously.
- **Docker containers** share the host operating system's kernel and isolate only the application processes, filesystems, and networks. Because they do not boot a full OS, containers are much lighter, start faster, and allow running one dedicated service per container efficiently.

#### Secrets vs Environment Variables

- **Environment Variables** (such as those loaded from `srcs/.env`) are convenient for non-sensitive configuration like domain names or database names. However, they are accessible to all processes inside the container and can be exposed via `docker inspect` or accidental debug logs.
- **Docker Secrets** are designed specifically for sensitive data (passwords, keys, credentials). They are granted explicitly on a per-service basis, mounted as files under `/run/secrets/<secret_name>`, and are not exposed in `docker inspect`, reducing the risk of credential leaks.

#### Docker Network vs Host Network

- **Docker Network (Bridge)** creates an isolated virtual network where containers communicate securely using their service/container names through Docker's built-in DNS, without needing hardcoded IP addresses. Only explicitly published ports (such as `443` on NGINX and the bonus service ports) are exposed to the host.
- **Host Network** removes network isolation between the container and the host machine, making the container share the host's network stack directly. Port mapping is ignored and service-name DNS resolution is unavailable, which weakens isolation and is forbidden in this project.

#### Docker Volumes vs Bind Mounts

- **Docker Volumes** are persistent storage units created and managed by Docker. They decouple data from the container lifecycle (data persists even if containers are removed), are easier to back up or migrate, and are isolated from the host's core filesystem structure.
- **Bind Mounts** map an arbitrary file or directory from the host machine directly into a container. While useful in development for editing source code live, they depend on the host's directory layout and allow container processes to directly modify host files, reducing portability and isolation.

## Instructions

### Prerequisites

- A Linux Virtual Machine with **Docker**, **Docker Compose**, and **Make** installed.
- Local domain resolution configured in `/etc/hosts` inside the VM:
  ```text
  127.0.0.1 febraga.42.fr
  ```
- Local configuration files (`srcs/.env` and required password files in `secrets/`, including `db_password.txt`, `db_root_password.txt`, `wp_admin_password.txt`, `wp_user_password.txt`, and `ftp_password.txt`) created locally and excluded from Git.

### Build & Run

From the root of the repository:

```bash
# Check environment, create data directories, build images, and start all services
make

# Stop and remove containers and network (preserves persistent data)
make down

# Stop and remove containers, network, and all built images
make fclean

# Rebuild and restart the entire stack from scratch
make re

# Check container status or view logs
make ps
make logs
```

Once running:
- **WordPress Website**: `[https://febraga.42.fr](https://febraga.42.fr)`
- **WordPress Admin Panel**: `[https://febraga.42.fr/wp-admin](https://febraga.42.fr/wp-admin)`
- **Adminer**: `http://<VM_IP>:8080`
- **Static Website**: `http://<VM_IP>:8081`
- **cAdvisor**: `http://<VM_IP>:8082`
- **FTP Server**: `ftp://<VM_IP>:21` (passive ports `30000-30009`)

## Resources

### Official Documentation

- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [Docker Networking Overview & Drivers](https://docs.docker.com/engine/network/)
- [Docker Volumes & Storage](https://docs.docker.com/engine/storage/volumes/)
- [Manage Secrets in Docker Compose](https://docs.docker.com/compose/how-tos/use-secrets/)
- [NGINX HTTPS Server Configuration](https://nginx.org/en/docs/http/configuring_https_servers.html)
- [WP-CLI Official Documentation](https://wp-cli.org/)
- [Redis Documentation](https://redis.io/docs/latest/)
- [vsftpd Official Site](https://security.appspot.com/vsftpd.html)
- [Adminer Official Site](https://www.adminer.org/)
- [Google cAdvisor Repository](https://github.com/google/cadvisor)

### AI Usage

AI tools were used during this project for:

- **Brainstorming and conceptual research**: Exploring Docker architecture, networking, volume persistence, bonus service integration, and best practices.
- **Documentation**: Assisting in structuring, refining, and translating the project documentation (`README.md`, `USER_DOC.md`, and `DEV_DOC.md`) into clear technical English.