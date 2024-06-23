# Full Docker Orchestration for PyBossa

## Motivation
This container ties together all services required by PyBossa and provides them from behind a single proxy. The main intentions are the following:
- fully automated orchestration without supervisord
- ssl-termination
- flexible scaling with future applications and domains (e.g. load balancing)

The docker orchestration is split into dev and deploy environments. The dev environment is intended for local development whereas the deploy environment serves for deploying test, staging and prod environments on servers.


## Configuration

## PostgreSQL for pybossa
The database setup is based on postgresql-pgadmin by [awesome-compose](https://github.com/docker/awesome-compose/tree/master/postgresql-pgadmin).  
It includes the following features:
- creation of permanent database with automatic initialization of pybossa user and database. Pybossa specific tables are **_not_** created. These tables are created by the pybossa worker container.
- backup script for (daily) backups of pybossa database inside docker container, which can be added as cronjob
- pgAdmin web interface available at port 80 (e.g. http://localhost:80).

### .env
Before deploying this setup, you need to create docker secrets for POSTGRES_PW, PYBOSSA_PW and PGADMIN_PW. This can either be done by 
1. creating the secrets manually via docker on the host and linking them as external secrets in [_compose.yaml_](../compose.yaml) (recommended for production)
2. create and configure the following text files in the [_secrets_](config/env/secrets/) folder and docker compose creates the secrets (default & sufficient dev / test)
- pgadmin_pw.txt: password for pgadmin user
- postgres_pw.txt: password for default postgres user
- pybossa_pw.txt: relevant for initialization script – password for created user pybossa

This should be just the plain text password and look something like the following:
```
<password>
```
Please replace each placeholder <password> by a unique password.


### Data Persistance for Database (Volume Mounts)
There are three volume mounts defined in [_compose.yaml_](../compose.yaml) 
1. [initdb](postgres/initdb) hold the initialization scripts that are only executed on first container run
2. **pgdata** is the permanent store for the postgresql database on the host system and created on first container run. If the dir exists already and contains a functioning database then that database will be used and the initialization script will be skipped
3. **pgbackup** is the directory for all backups created by [_backup-db.sh_](postgres/backup-db.sh). This could considered to be a mount point for an external disk on the host system to keep backups on a seperate physical drive and avoid filling the instance storage, in case [_backup-db.sh_](postgres/backup-db.sh) is configured to run as cronjob.


## Initial Setup Steps for all remaining Containers
Create .env.* files  – refer to [_config/env/README.md_](config/env/README.md)
    - .env.secrets
    - .env.mail
    - .env.dev
    - .env.deploy

The main difference between the dev and deploy environment is that the deploy environmant uses uwsgi and a webserver that accesses the provided PyBossa UnNIX socket.
Why use UNIX socket instead of TCP socket within Docker? Performance as outlined here: UNIX vs. TCP sockets: https://blog.myhro.info/2017/01/benchmarking-ip-and-unix-domain-sockets-for-real

Kudos to the following tutorials:
- https://www.digitalocean.com/community/tutorials/how-to-secure-a-containerized-node-js-application-with-nginx-let-s-encrypt-and-docker-compose
- https://blog.devgenius.io/how-to-dockerize-a-production-ready-django-application-django-nginx-uwsgi-a908d3e4d8f8


## Hosts
The reverse proxy connects to two services
1. PyBossa backend
3. database pgadmin

## Dev Env
### Initial Setup Steps:

1. Create .env.* files  – refer to [_config/env/README.md_](config/env/README.md)
    - .env.dev

```
    docker compose build
    docker compose up -d
```

## Deploy Env
### Initial Setup Steps:
1. Create Diffie-Hellmann key – refer to [_config/nginx/dhparam/README.md_](config/nginx/dhparam/README.md)
2. Create .env.* files  – refer to [_config/env/README.md_](config/env/README.md)
    - .env.deploy
3. Docker volumes with certificates for ssl networking do not exist at first startup. Hence the ssl virtual server block must be commented / removed for initial startup and should be uncommented / added after the first certificates have been successfully added.

```
    docker compose -f compose.yml -f compose.deploy.yml build
    docker compose -f compose.yml -f compose.deploy.yml up -d
```




