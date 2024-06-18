### Diffie-Hellmann key for nginx ssl configuration

Run the following command to create a Diffie-Hellmann key for the ssl certificate in [_config/nginx/dhparam_](config/nginx/dhparam)

``` shell
$ sudo openssl dhparam -out <czs-proxy-path>/config/nginx/dhparam/dhparam-2048.pem 2048
```
