# Interactsh Server Docker Setup

This project runs a self-hosted Interactsh server using Docker and Docker Compose. It includes options for a basic deployment or an experimental deployment with an Nginx reverse proxy.

## Version

The image builds Interactsh `v1.4.1` by default. To build another version, pass the tag as a build argument. Tags older than 1.4 do not work with the current Dockerfile, because `-smb` and `-responder` no longer depend on the Python/impacket packages it drops:

```bash
docker compose build --build-arg INTERACTSH_VERSION=<tag>
```

## Prerequisites

- Docker and Docker Compose installed.
- A public server with a static IP address.
- A registered domain name.

## DNS Configuration

1. Create an A Record - This points a nameserver subdomain to your server's IP.

    - Type: A
    - Name: ns1 (creates ns1.your-domain.com)
    - Value: YOUR_SERVER_IP
    - Proxy/CDN: Must be disabled (DNS Only).

2. Create an NS Record - This delegates your Interactsh subdomain to the nameserver.

    - Type: NS
    - Name: oast (creates oast.your-domain.com)
    - Value: ns1.your-domain.com

## Server Configuration

1. Create the Environment File:
    - Copy the example file: `cp example.env .env`

2. Edit the .env File:
    - `IP` - Set to your server's public IP address.
    - `DOMAIN` - Set to your Interactsh subdomain (e.g., oast.your-domain.com). Use a comma-separated list for several domains.
    - `TOKEN` - Set a long, random, secret string for authentication.

## Environment Variables

The following environment variables can be set in the `.env` file. Lines starting with `#` in `example.env` are optional and commented out.

### Required

- `DOMAIN` The domain for the Interactsh server. Comma-separated for multiple domains.
- `IP` The public IP address of the server.
- `TOKEN`/`AUTH` Set `TOKEN` to a secret value or set `AUTH=true` to generate a random token. The server will not start without one.

### SSL Configuration

- `CERT_PATH` Path inside the container to a custom certificate file (e.g., `/certs/fullchain.pem`). Requires `PRIVKEY_PATH`.
- `PRIVKEY_PATH` Path inside the container to the private key file (e.g., `/certs/privkey.pem`). Requires `CERT_PATH`.
- `SKIP_ACME` Set to true to skip ACME certificate registration.

Mount the directory holding the certificate files at `/certs` (the commented `custom-certs` line in the compose files).

### Storage

- `DISK_STORAGE` Set to true to enable persistent storage for interactions.
- `DISK_STORAGE_PATH` The path inside the container for storing data (e.g., /data).
- `NO_EVICTION` Set to true to prevent the automatic deletion of old interactions.
- `EVICTION_DAYS` The number of days to keep interaction data. Defaults to 30.
- `EVICTION_STRATEGY` `sliding` (default) or `fixed`.
- `REDIS_URL` Redis connection URL. Enables shared state for multi-instance deployments.
- `REDIS_PREFIX` Redis key prefix. Defaults to `interactsh:`.

### File Upload

- `UPLOAD` Set to true to enable file upload and hosting. Self-hosted servers only, see below.
- `UPLOAD_DIRECTORY` Directory for uploaded files. Use `/uploads` and mount the `./interactsh-uploads:/uploads` volume so files persist. Temporary if unset.
- `UPLOAD_MAX_FILE_SIZE` Maximum size of a single file. Defaults to `1mb`.
- `UPLOAD_MAX_FILES` Maximum number of files per session. Defaults to 5.
- `UPLOAD_MAX_TOTAL_SIZE` Maximum total size of all uploaded files on the server. Defaults to `1gb`.
- `UPLOAD_TTL` Maximum lifetime of uploaded files. Defaults to `24h`.

### OPSEC & Customization

- `CUSTOM_SERVER_HEADER` Sets a custom Server HTTP header to hide the server's signature.
- `DISABLE_VERSION` Set to true to remove the Interactsh version from response headers.
- `DYNAMIC_RESP` Set to true to enable dynamic HTTP response support.
- `ORIGIN_IP_HEADER` The HTTP header containing the client's real IP, for use behind the nginx reverse proxy. Set it to `X-Real-IP`, which nginx sets from `$remote_addr`. Leave it unset when the server is exposed directly, because any client can set this header.
- `HTTP_DIRECTORY` A directory with files to serve with the HTTP server.
- `HTTP_INDEX` A custom index file for the HTTP server.
- `DEFAULT_HTTP_RESPONSE` A file to serve for all HTTP requests. Takes priority over other HTTP options.
- `CUSTOM_RECORDS` A YAML file with custom DNS records.
- `RESOLVERS` DNS resolvers to use, as a comma-separated list or a file path.
- `LISTEN_IP` The public IP address to listen on. Defaults to `0.0.0.0`.
- `SCAN_EVERYWHERE` Set to true to scan for canary tokens everywhere.

### Services

- `LDAP_ENABLED` Set to true to enable the LDAP server.
- `SMB_ENABLED` Set to true to enable the SMB agent.
- `RESPONDER` Set to true to enable the in-process responder agent. It captures NetNTLMv2 hashes on TCP 445 and 139. It requires authentication and needs no Docker or Python. LLMNR, NBT-NS, and MDNS poisoning are not included. It cannot be combined with `SMB_ENABLED`, because both bind 445, and the server refuses to start with both set.
- `FTP_ENABLED` Set to true to enable the FTP agent.
- `FTP_DIR` FTP root directory. Temporary if unset.
- `WILDCARD_ENABLED` Set to true to enable wildcard interaction support.
- `METRICS` Set to true to enable the metrics endpoint.

SMB and responder run inside the Interactsh server process. No extra container or package is needed. Publish port 139 in the compose file when using `RESPONDER`.

### Debugging

- `DEBUG` Set to true to start the server in debug mode.
- `VERBOSE` Set to true to display verbose interaction details.

## File Hosting

Upload support lets an authenticated client host files on your server. It is meant for self-hosted servers only. Do not enable it on a shared or public instance you do not control.

- Set `UPLOAD=true`, `UPLOAD_DIRECTORY=/uploads`, and uncomment the `./interactsh-uploads:/uploads` volume in the compose file.
- Uploaded files are served at `https://<id>.<domain>/f/<name>`.
- With `FTP_ENABLED=true`, uploaded files are served over FTP under `/.interactsh-user-uploads/<id>/<name>` only if `FTP_DIR` is unset or points to the same directory as `UPLOAD_DIRECTORY`. Otherwise the server logs a warning and does not serve uploads over FTP.
- Files are removed after `UPLOAD_TTL`. Size and count limits are set by the `UPLOAD_MAX_*` variables.

## Deployment

Choose one of the following deployment methods.

### Option A - Basic Deployment (Without Nginx)

This method exposes the Interactsh server directly.

1. Use `docker-compose.yml`
2. Start the server:

```bash
docker compose up -d --build
```

Ports 25, 53, 80, 443, and 389 are published by default. Uncomment 445, 139, 21, 587, 465, and 990 in the compose file to publish SMB, NetBIOS (responder), FTP, SMTPS, SMTP AutoTLS, and FTPS.

### Option B - Reverse Proxy Deployment (With Nginx)

This method uses Nginx to handle web traffic and SSL.

> This option hasn't been thoroughly tested. Exposing the Interactsh server directly (Option A) is the better-tested path.

1. Place SSL Certificates
    - Create a directory: `mkdir -p ./nginx/certs`
    - Place your SSL certificate (`fullchain.pem`) and private key (`privkey.pem`) inside the `./nginx/certs` directory.
2. Review Nginx Configuration
    - Check `./nginx/http_proxy.conf` and ensure the `server_name` matches your domain.
3. Set `ORIGIN_IP_HEADER=X-Real-IP` in `.env`.
4. Start the services:

```bash
docker compose -f docker-compose-nginx.yml up -d --build
```

Only ports 80 and 443 go through Nginx. The DNS, SMTP, LDAP, SMB, and FTP ports are published on the Interactsh server container. The `stream` block in `nginx/nginx.conf` is not used by the compose setup, because Nginx does not publish those ports. The SMTPS, SMTP AutoTLS, FTPS, and NetBIOS (139) ports are commented out in this file and need to be uncommented to be reachable.
