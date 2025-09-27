# Interactsh Server Docker Setup

This project runs a self-hosted Interactsh server using Docker and Docker Compose. It includes options for a basic deployment or an experimental deployment with an Nginx reverse proxy.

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
    - Copy the example file: `cp .env.example .env`

2. Edit the .env File:
    - `IP` - Set to your server's public IP address.
    - `DOMAIN` - Set to your Interactsh subdomain (e.g., oast.your-domain.com).
    - `TOKEN` - Set a long, random, secret string for authentication.

## Environment Variables

The following environment variables can be configured in the `.env` file to control the server's behavior.

### Required

- `DOMAIN` The domain for the Interactsh server.
- `IP` The public IP address of the server.
- `TOKEN`/`AUTH` You must set `TOKEN` to a secret value or set `AUTH=true` to generate a random token. The server will not start without one.

### SSL Configuration

- `CERT_PATH` Path to a custom wildcard SSL certificate file. Overrides automatic certificate generation.
- `PRIVKEY_PATH` Path to a custom SSL private key file.

### Storage

- `DISK_STORAGE` Set to true to enable persistent storage for interactions.
- `DISK_STORAGE_PATH` The path inside the container for storing data (e.g., /data).
- `NO_EVICTION` Set to true to prevent the automatic deletion of old interactions.
- `EVICTION_DAYS` The number of days to keep interaction data. Defaults to 30.

### OPSEC & Customization

- `CUSTOM_SERVER_HEADER` Sets a custom Server HTTP header to hide the server's signature.
- `DISABLE_VERSION` Set to true to remove the Interactsh version from response headers.
- `DYNAMIC_RESP` Set to true to enable dynamic HTTP response support.
- `ORIGIN_IP_HEADER` The HTTP header containing the client's real IP, for use behind a reverse proxy (e.g., X-Forwarded-For).
- `HTTP_DIRECTORY` A directory with files to serve with the HTTP server.

### Services

- `LDAP_ENABLED` Set to true to enable the LDAP server.
- `SMB_ENABLED` Set to true to enable the SMB agent.
- `FTP_ENABLED` Set to true to enable the FTP agent.
- `WILDCARD_ENABLED` Set to true to enable wildcard interaction support.

### Debugging

- `DEBUG` Set to true to start the server in debug mode.
- `VERBOSE` Set to true to display verbose interaction details

## Deployment

Choose one of the following deployment methods.

### Option A - Basic Deployment (Without Nginx)

This method exposes the Interactsh server directly.

1. Use `docker-compose.yml`
2. Start the server:

```bash
docker-compose up -d --build
```

### Option B - Reverse Proxy Deployment (With Nginx)

This method uses Nginx to handle web traffic and SSL.

> This option hasn't been thoroughly tested by me. I much prefer exposing the interasctsh directly

1. Place SSL Certificates
    - Create a directory: `mkdir -p ./nginx/certs`
    - Place your SSL certificate (`fullchain.pem`) and private key (`privkey.pem`) inside the `./nginx/certs` directory.
2. Review Nginx Configuration
    - Check `./nginx/http_proxy.conf` and ensure the `server_name` matches your domain.
3. Start the services:

```bash
docker-compose -f docker-compose-nginx.yml up -d --build
```