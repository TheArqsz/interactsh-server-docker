FROM golang:1.25-alpine AS builder

RUN apk add --no-cache \
    git build-base python3 py3-impacket

RUN git clone https://github.com/projectdiscovery/interactsh.git /interactsh

WORKDIR /interactsh/cmd/interactsh-client
RUN go build .
WORKDIR /interactsh/cmd/interactsh-server
RUN go build .

FROM alpine:latest

COPY --from=builder /interactsh/cmd/interactsh-server/interactsh-server /usr/local/bin/interactsh-server
COPY --from=builder /interactsh/cmd/interactsh-client/interactsh-client /usr/local/bin/interactsh-client
COPY entrypoint.sh /entrypoint.sh

RUN chmod +x /entrypoint.sh && \
    mkdir /data && \
    chmod a+rw /data

VOLUME /data

EXPOSE 80 443 53 25 389 445 21 587 465 990

ENTRYPOINT ["/entrypoint.sh"]
