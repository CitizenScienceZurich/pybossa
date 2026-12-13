# docker/postgres/

PostgreSQL data, init and backup for the [single-host Docker stack](../README.md). The setup is the same as the standalone DB repo [csz-pybossa-database](https://github.com/CitizenScienceCenter/pybossa-postgresql). Its README explains the concepts in more detail. Only the paths differ:

| What | Here (relative to repo root) |
|---|---|
| Init script (runs once on an empty data dir, creates user + DB `pybossa`, **no tables**) | `docker/postgres/initdb/init-user-db.sh` |
| Data dir (bind mount, gitignored) | `docker/postgres/pgdata/` |
| Backups (bind mount, gitignored) | `docker/postgres/pgbackup/` |
| Passwords (Compose secrets) | `docker/config/env/secrets/{postgres,pybossa,pgadmin}_pw.txt` |
| pgAdmin login e-mail | `docker/config/env/.env.pgadmin` |
| Postgres / pgAdmin config | `docker/config/postgresql/`, `docker/config/pgadmin/servers.json` |

The PyBossa tables are created by the `pybossa-worker` container on its first start.

## Backup & restore

```shell
docker/postgres/backup-db.sh     # pg_dumpall → docker/postgres/pgbackup/pybossa_pgbackup_YYYYMMDD.sql
docker compose stop pybossa-server pybossa-worker pybossa-scheduler
docker exec -i postgres psql -U postgres -f /var/lib/postgresql/backup/pybossa_pgbackup_YYYYMMDD.sql
docker compose start pybossa-server pybossa-worker pybossa-scheduler
```
To run the backup daily, add it to cron: `0 3 * * * cd /path/to/pybossa && docker/postgres/backup-db.sh`.

To re-initialise: `docker compose down && rm -rf docker/postgres/pgdata` (**deletes all data**).
