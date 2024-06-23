#!/usr/bin/env bash
set -e

echo -e "Pybossa requires a seperated postgres database and user \nInitialize pybossa database and user..."
psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname "${POSTGRES_DB}" <<-EOSQL
	CREATE USER pybossa WITH CREATEDB NOSUPERUSER PASSWORD '$(cat ${PYBOSSA_PASSWORD_FILE})';
	CREATE DATABASE pybossa WITH OWNER pybossa TEMPLATE template0;
EOSQL
echo -e "Initialization successfull \nInitialize pybossa test database and user..."
psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname "${POSTGRES_DB}" <<-EOSQL
	CREATE USER rtester WITH CREATEDB NOSUPERUSER PASSWORD 'rtester';
	CREATE DATABASE pybossa_test WITH OWNER rtester TEMPLATE template0;
EOSQL
echo -e "Initialization successfull"

# psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname "${POSTGRES_DB}" <<-EOSQL
# 	CREATE USER replicator WITH REPLICATION ENCRYPTED PASSWORD 'testpassword' LOGIN;
# EOSQL

#'$(cat ${PYBOSSA_PASSWORD_FILE})'

