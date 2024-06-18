# Citizen Science Reverse Proxy 

## Motivation
This container ties together the project builder service provided by Citizen Science Zurich under a single domain. The main intentions are the following:
- backend-frontend separation without CORS (same domain)
- ssl-termination
- flexible scaling with future applications and domains (e.g. load balancing)

The docker orchestration is split into dev and deploy environments. The dev environment is intended for local development whereas the deploy environment serves for deploying test, staging and prod environments on servers.

## Hosts
The reverse proxy connects to three services
1. pybossa backend
2. spa frontend
3. database pgadmin

## Dev Env
### Initial Setup Steps:
1. Create .env.* files  – refer to [_config/env/README.md_](config/env/README.md)
    - .env.dev

## Deploy Env
### Initial Setup Steps:
1. Create Diffie-Hellmann key – refer to [_config/nginx/dhparam/README.md_](config/nginx/dhparam/README.md)
2. Running in OpenStack Cloud? Modify (or create – if it does not exist) the Docker daemon configuration file at /etc/docker/daemon.json and explicitly set the correct MTU size (accounting for the packet overhead). [_Details / Source_](https://platform9.com/kb/openstack/no-connectivity-to-docker-containers-within-instance)
```
{ "mtu": 1450}
```
3. Create .env.* files  – refer to [_config/env/README.md_](config/env/README.md)
    - .env.deploy
4. Docker volumes with certificates for ssl networking do not exist at first startup. Hence the ssl virtual server block must be commented / removed for initial startup and should be uncommented / added after the first certificates have been successfully added.




