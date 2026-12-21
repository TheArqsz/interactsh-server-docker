FROM golang:1.26-alpine AS builder

ARG INTERACTSH_VERSION=v1.4.1

RUN apk add --no-cache git

RUN git clone --depth 1 --branch "$INTERACTSH_VERSION" https://github.com/projectdiscovery/interactsh.git /interactsh

WORKDIR /interactsh
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/interactsh-server ./cmd/interactsh-server && \
    CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/interactsh-client ./cmd/interactsh-client

FROM alpine:3.22

RUN apk add --no-cache ca-certificates && \
    mkdir /data /uploads && \
    chmod a+rw /data /uploads

COPY --from=builder /out/interactsh-server /usr/local/bin/interactsh-server
COPY --from=builder /out/interactsh-client /usr/local/bin/interactsh-client
COPY entrypoint.sh /entrypoint.sh

RUN chmod +x /entrypoint.sh

VOLUME /data

EXPOSE 80 443 53 25 389 445 139 21 587 465 990

ENTRYPOINT ["/entrypoint.sh"]
