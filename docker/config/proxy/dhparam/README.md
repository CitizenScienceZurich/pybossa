### Diffie-Hellman parameters for nginx TLS

Only needed when the HTTPS block in `docker/config/proxy/templates/nginx.conf.template` is enabled. From the repo root:

``` shell
openssl dhparam -out docker/config/proxy/dhparam/dhparam-2048.pem 2048
```

The file is gitignored.
