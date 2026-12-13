# PyBossa in Docker (CSZ fork)

This fork of [Scifabric/pybossa](https://github.com/Scifabric/pybossa) adds a **self-contained Docker Compose setup**. It runs PyBossa and everything PyBossa needs (PostgreSQL, Redis, workers, nginx) on one host, using the local source code. No supervisord, no Vagrant. Everything outside `docker/` and the `compose*.yml` files is upstream PyBossa. For PyBossa itself, see the [upstream docs](https://docs.pybossa.com).

## Platform overview

The CSZ Lab (`lab.citizenscience.ch`) is a citizen-science project builder: a Vue single-page app on top of PyBossa. Each role lives in its own repo and runs as its own Compose stack. In deploy, each stack runs on its own VM. In local dev, all stacks run side by side on one machine.

```
                         Internet (HTTPS)
                                │
                     csz-internal-proxy          nginx · TLS · Let's Encrypt
          ┌─────────────────────┼──────────────────────┐
          │ /                   │ /pybossa             │ /pgadmin4/
          ▼                     ▼                      ▼
  csz-lab-orchestra    csz-pybossa-orchestra ──► csz-pybossa-database
  nginx serving        nginx → uWSGI → PyBossa   PostgreSQL 16 + pgAdmin
  csz-lab-app (Vue)    rq worker · scheduler
                       Redis master/replica/sentinel

  VMs share the private network 192.168.0.0/24; hostnames *.csz.internal come from csz-internal-dns.
  The browser loads the SPA from / and calls the PyBossa API on the same origin under /pybossa, so there is no CORS.
```

| Repo | Role |
|---|---|
| [csz-internal-proxy](https://github.com/CitizenScienceCenter/csz-internal-proxy) | Public entry point: TLS termination and path routing |
| [csz-lab-orchestra](https://github.com/CitizenScienceCenter/csz-lab-orchestra) | Frontend stack that builds and serves `csz-lab-app` |
| [csz-lab-app](https://github.com/CitizenScienceCenter/csz-lab-app) | Vue 2 SPA, the project builder UI (submodule of csz-lab-orchestra) |
| [csz-pybossa-orchestra](https://github.com/CitizenScienceCenter/csz-pybossa-orchestra) | Backend stack: PyBossa, workers, Redis |
| [pybossa-postgresql](https://github.com/CitizenScienceCenter/pybossa-postgresql) (`csz-pybossa-database`) | PostgreSQL + pgAdmin, backups |
| [c3s-internal-dns](https://github.com/CitizenScienceCenter/c3s-internal-dns) (`csz-internal-dns`) | bind9 DNS for `*.csz.internal` |
| [task-presenter-projects](https://github.com/CitizenScienceCenter/task-presenter-projects) | Task presenter code for individual citizen-science projects |
| **[pybossa](https://github.com/CitizenScienceCenter/pybossa)** | **This fork: branch `prod` is built by csz-pybossa-orchestra, branch `docker` contains this single-host stack** |

**This stack vs. the platform repos.** Here, all backend services run on one host and are built from the local checkout. Use it to develop and test PyBossa code, or to run PyBossa without the Lab frontend (PyBossa is mounted at `/`). The production Lab uses the split repos above instead: DB, backend and proxy each on their own VM. The Dockerfile, entrypoint, Redis setup and DB init are the same in both.

## Services

| Service | Dev | Deploy | Role |
|---|---|---|---|
| `postgres` | ✓ | ✓ | PostgreSQL 16. Initialises user + DB `pybossa` on first start (`docker/postgres/initdb/`) |
| `pgadmin` | ✓ | ✓ | pgAdmin on :8080, behind the proxy at `/pgadmin4/` |
| `redis-master` / `redis-replica` / `redis-sentinel` | ✓ | ✓ | Cache + rq queues. PyBossa connects through the sentinel (`mymaster`) |
| `pybossa-worker` | ✓ | ✓ | rq worker. Its entrypoint creates the PyBossa tables if the DB is empty (`cli.py db_create`) |
| `pybossa-scheduler` | ✓ | ✓ | rqscheduler |
| `pybossa-server` | target `pybossa-server-dev`: Flask dev server :5000 (debug, auto-reload) | target `pybossa-server`: uWSGI on unix socket | The web app |
| `webserver` | – | ✓ | nginx → uWSGI socket, serves `/static` from a shared volume |
| `proxy` | ✓ → `pybossa-server:5000` | ✓ → `webserver:80` | nginx on host port **80**: `/` → PyBossa, `/pgadmin4/` → pgAdmin |

The Dockerfile `docker/pybossa/Dockerfile` has these stages: `base` (python 3.8-slim + system libs, user `pybossa`) → `dependencies` (venv, `requirements.txt`, pins `SQLAlchemy==1.4.11`, **copies the local repo**, adds `settings_local.py`/`settings_test.py`) → `pybossa-scheduler` | `pybossa-worker` | `pybossa-server-dev` | `pybossa-server`.

## Layout (additions to upstream)

```
compose.yml               all shared services
compose.override.yml      dev (auto-loaded): server-dev target, uploads mount, .env.dev
compose.deploy.yml        deploy: uWSGI server, webserver, .env.deploy
.dockerignore
docker/
  pybossa/                Dockerfile, entrypoint.sh (alembic.ini rendering + DB init)
  redis/                  Dockerfile (replica, sentinel targets)
  postgres/               initdb/, backup-db.sh, pgdata/ + pgbackup/ (gitignored), see postgres/README.md
  config/
    env/                  env files + secrets (gitignored, see below)
    pybossa/              settings_local.py (gitignored, create it), settings_test.py
    uwsgi/                pybossa.ini (gitignored, create it)
    alembic/ nginx/ proxy/ postgresql/ pgadmin/ redis-*/   service configs
```

## Configuration

`docker/config/env/`, `docker/config/pybossa/settings_local.py` and `docker/config/uwsgi/` are **gitignored**. Create them before the first build:

| File | Content |
|---|---|
| `env/secrets/postgres_pw.txt`, `pybossa_pw.txt`, `pgadmin_pw.txt` | One password per file (superuser, app user `pybossa`, pgAdmin login) |
| `env/.env.pgadmin` | `PGADMIN_DEFAULT_EMAIL=<login e-mail>` |
| `env/.env.secrets` | `FLASK_SESSIONS_SECRET`, `FLASK_SESSIONS_SECRET_KEY`, `CRYPTOPAN_KEY`, `ITSDANGEROUSKEY` (random 32 chars each), `FLICKR_API_KEY`, `FLICKR_SHARED_SECRET`, `DROPBOX_APP_KEY`, `TWITTER_CONSUMER_KEY`, `TWITTER_CONSUMER_SECRET` (dummy values allowed) |
| `env/.env.mail` | `MAIL_SERVER`, `MAIL_PORT`, `MAIL_USERNAME`, `MAIL_PW`, `MAIL_DEFAULT_SENDER` |
| `env/.env.dev`, `env/.env.deploy` | `POSTGRES_PASSWORD` (= `pybossa_pw.txt`), `POSTGRES_HOST=postgres`, `POSTGRES_URL=postgresql://pybossa:${POSTGRES_PASSWORD}@${POSTGRES_HOST}/pybossa`, `HOST_NAME` (e.g. `localhost.localdomain`), `ADMIN_EMAIL` |
| `pybossa/settings_local.py` | Start from [`settings_local.py.tmpl`](../settings_local.py.tmpl). Read the values above with `from os import environ as env`, and set `REDIS_SENTINEL = [('redis-sentinel', 26379)]`, `REDIS_MASTER = 'mymaster'`, `UPLOAD_FOLDER = '/app/uploads'`. csz-pybossa-orchestra's [`config/pybossa/settings_local.py`](https://github.com/CitizenScienceCenter/csz-pybossa-orchestra/blob/main/config/pybossa/settings_local.py) is a complete example |
| `uwsgi/pybossa.ini` | Copy csz-pybossa-orchestra's [`config/uwsgi/pybossa.ini`](https://github.com/CitizenScienceCenter/csz-pybossa-orchestra/blob/main/config/uwsgi/pybossa.ini) and change `mount = /pybossa=run.py` to `mount = /=run.py` |

The settings file and `pybossa.ini` are copied into the image, so rebuild after changing them.

## Dev

```shell
docker compose build
docker compose up -d
docker compose logs -f pybossa-worker     # first start: DB schema creation
```
Open `http://localhost` (PyBossa) and `http://localhost/pgadmin4/`. Only `./uploads` is bind-mounted. The source code is baked into the images, so rebuild (`docker compose up -d --build`) after code changes.

Tests: `docker compose exec pybossa-server nosetests test/` (uses `settings_test.py`).

## Deploy

```shell
docker compose -f compose.yml -f compose.deploy.yml build
docker compose -f compose.yml -f compose.deploy.yml up -d
```
Runs uWSGI behind `webserver`, with the proxy on :80. **TLS is not active.** The HTTPS block in `docker/config/proxy/templates/nginx.conf.template` is commented out. For HTTPS, put the stack behind [csz-internal-proxy](https://github.com/CitizenScienceCenter/csz-internal-proxy), or enable the block after generating `docker/config/proxy/dhparam/` ([README](config/proxy/dhparam/README.md)) and obtaining certificates.

On OpenStack, first set `{ "mtu": 1450 }` in `/etc/docker/daemon.json` ([details](https://platform9.com/kb/openstack/no-connectivity-to-docker-containers-within-instance)).

## Operations

- DB backup/restore: [`postgres/README.md`](postgres/README.md)
- Migrations: `docker compose exec pybossa-worker alembic upgrade head` (not run automatically)
- Reset the DB: `docker compose down && rm -rf docker/postgres/pgdata` (**deletes all data**)

## Known issues

- The `postgresql.conf`/`pg_hba.conf` files are mounted but not loaded, because `postgres` has no `-c config_file=…` command.
- `docker/config/proxy/templates/nginx.conf.template.dev` is mid-change: it contains an empty `upstream` block, so the dev proxy does not start, and it now routes only `/pybossa`, while the Flask dev server serves at `/`.
- `settings_local.py` and `uwsgi/pybossa.ini` are required by the Dockerfile but gitignored, so a fresh clone does not build until they are created.
