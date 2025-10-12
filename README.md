# OntoPortal docker
OntoPortal Docker is a comprehensive collection of scripts and Docker assets that make it easy to run, test, and deploy an OntoPortal appliance with persistent storage and repeatable configuration.

With this project, you can quickly spin up a fully functional OntoPortal instance with minimal setup by leveraging Docker’s containerization technology. All writable paths are bind-mounted to your host so ontologies, Solr collections, and logs persist across container restarts, and the bootstrap admin account can be customised from a single `.env` file.

## Features
- Start ontoportal instance (with or without parsing ontology)
- Start specific services (API/UI)
- Build docker image for this project and push it to your repository 
- Deploy the instance to server

## Project architecture
- **bin**: directory contains essential scripts for deploying and running various components of the ontoPortal system
- **config**: contains deployment configuration (e.g. Kamal) and compose overrides used by helper scripts
- **test**: testing-related files and scripts using bats testing framework
- **utils**: utility and additional scripts for various purposes
- **.env.sample**: sample configuration for the OntoPortal instance (copy to `.env` and adjust before starting the stack)
- **docker-compose.yml**: unified compose file that starts the entire OntoPortal stack with persistent bind mounts
- **Dockerfile**: defines configurations to build the docker image for the project
- **ontoportal**: the main script to run the ontoportal, it includes the entry point and main execution logic for the ontoPortal services
- **run**: This file is used to set up environment for tests (it will be deleted).
## Prerequisites
- [git](https://git-scm.com/downloads)
- [Docker](https://docs.docker.com/engine/install/)
- [Docker Compose](https://docs.docker.com/compose/install/)
- [Kamal deploy tool](https://kamal-deploy.org/docs/installation/) (if you plan to use the deploy feature)

## Installation
```bash
git clone https://github.com/ontoportal-lirmm/ontoportal_docker.git
cd ontoportal_docker
cp .env.sample .env
# edit .env to match your environment (API URL, admin credentials, etc.)
```

## Usage
### Start the stack with Docker Compose
```bash
docker compose --env-file .env up -d
```

What happens on first boot:
- Writable paths inside each container are bind-mounted to `${DATA_DIR:-./data}` on the host so ontologies, Solr collections, Redis data, and logs persist across restarts.
- If `ADMIN_USERNAME`, `ADMIN_EMAIL`, and `ADMIN_PASSWORD` are present in `.env`, the cron container seeds that account (once per data directory) and grants it administrator privileges.
- The API and cron services wait for Solr to become healthy before starting Unicorn/Ncbo Cron, avoiding “CoreContainer is either not initialized” errors on slower disks.

Stop the stack while keeping your data with:
```bash
docker compose down
```

### General Command Structure
```
./ontoportal <command> [arguments]
```
### Commands
- **Start**
    - start ontoportal instance
    ```
    ./ontoportal start [--no-provision]
    ```
    - start specific services (API or UI)
    ```
    ./ontoportal start [api|ui] [--no-provision]
    ```
    - `--no-provision`: Start the appliance without any data (an empty appliance).

- **Deploy**
    - build and push image to repository (by default docker hub)
    ```
    ./ontoportal deploy push
    ```
    - Deploy ontoportal instance to server (or just specific services mentioned in the arguments)
    ```
    ./ontoportal deploy [api|ui]
    ```
- **Stop**: stop the OntoPortal API and UI services.
    ```
    ./ontoportal stop [api|ui]
    ```
- **Clean**: clean up the server. This removes all data, Docker Compose files, and containers
    ```
    ./ontoportal clean [-f]
    ```
    - `-f` : for force clean

- **Help**: display the help message.
    ```
    ./ontoportal help
    ```

### Additional Notes
- `.env` is ignored by Git – copy `.env.sample`, keep your real credentials there, and never commit it. The key sections are:
  - **General configuration**: `DATA_DIR`, `ORGANIZATION_NAME`, and compose paths consumed by the helper scripts.
  - **API / UI / Cron configuration**: Redis hosts, starter ontology, feature toggles, and the bootstrap admin settings (`ADMIN_USERNAME`, `ADMIN_EMAIL`, `ADMIN_PASSWORD`).
  - **Kamal configuration**: optional deployment parameters used by `./ontoportal deploy`.
- All stateful services write into `${DATA_DIR:-./data}`. If you want a clean appliance, stop the stack and delete that directory; otherwise keep it out of version control (already handled in `.gitignore`).
- To reseed the admin account after changing credentials, delete `data/cron/.admin_seeded`, update `.env`, and restart the cron container.
- The cron container can still run provisioning tasks manually, for example:
  ```bash
  docker compose exec ncbo_cron bundle exec rake "user:create[admin,admin@example.org,password]"
  docker compose exec ncbo_cron bundle exec bin/ncbo_ontology_import --admin-user admin --ontologies STY --from-apikey "$OP_APIKEY" --from "$OP_API_URL"
  ```

### Troubleshooting
- **Solr health checks fail (`Cannot write to data directory /data/stores/solr/zoo_data/...`)**  
  Fix host permissions and restart Solr:
  ```bash
  docker compose stop solr-ut
  docker run --rm -u root -v "$(pwd)/data/stores/solr:/solrdata" alpine sh -c 'chown -R 8983:8983 /solrdata'
  docker compose start solr-ut
  ```
- **Admin login doesn’t match new credentials**  
  Remove the sentinel file (`rm data/cron/.admin_seeded`), update `ADMIN_*` in `.env`, then run `docker compose up -d ncbo_cron` so the bootstrap task runs again.
- **Need to inspect persistent data safely**  
  Mount the relevant subdirectory read-only into a temporary container, e.g.  
  `docker run --rm -v "$(pwd)/data:/data:ro" alpine ls /data`.
