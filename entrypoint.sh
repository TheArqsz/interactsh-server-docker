#!/usr/bin/env sh
# See all CMD options for interactsh-server: https://github.com/projectdiscovery/interactsh?tab=readme-ov-file#usage-1

set -e

CMD="interactsh-server"

if [ -z "$DOMAIN" ]; then
	echo "Error: The DOMAIN environment variable is not set." >&2
	exit 1
else
	for d in $(echo $DOMAIN | sed "s/,/ /g"); do
		CMD="$CMD -d $d"
	done
fi

if [ -z "$IP" ]; then
	echo "Error: The IP environment variable is not set." >&2
	exit 1
else
	CMD="$CMD -ip $IP"
fi

if [ -n "$TOKEN" ]; then
	CMD="$CMD -token $TOKEN"
elif [ "$AUTH" = "true" ]; then
	CMD="$CMD -a"
else
	echo "Error: Authentication is required. Please set the TOKEN environment variable or set AUTH=true." >&2
	exit 1
fi

if [ "$DISK_STORAGE" = "true" ]; then
	CMD="$CMD -ds"
	if [ -n "$DISK_STORAGE_PATH" ]; then
		CMD="$CMD -dsp $DISK_STORAGE_PATH"
	fi
fi

if [ "$NO_EVICTION" = "true" ]; then
	CMD="$CMD -ne"
elif [ -n "$EVICTION_DAYS" ]; then
	CMD="$CMD -e $EVICTION_DAYS"
fi

if [ -n "$HTTP_DIRECTORY" ]; then
	CMD="$CMD -http-directory $HTTP_DIRECTORY"
fi

if [ -n "$CUSTOM_SERVER_HEADER" ]; then
	CMD="$CMD -csh $CUSTOM_SERVER_HEADER"
fi

if [ "$DISABLE_VERSION" = "true" ]; then
	CMD="$CMD -dv"
fi

if [ "$DYNAMIC_RESP" = "true" ]; then
	CMD="$CMD -dr"
fi

if [ -n "$ORIGIN_IP_HEADER" ]; then
	CMD="$CMD -oih $ORIGIN_IP_HEADER"
fi

if [ -n "$CERT_PATH" ] && [ -n "$PRIVKEY_PATH" ]; then
	CMD="$CMD -cert $CERT_PATH -privkey $PRIVKEY_PATH"
elif [ -n "$CERT_PATH" ] || [ -n "$PRIVKEY_PATH" ]; then
	echo "Error: Both CERT_PATH and PRIVKEY_PATH must be set to use custom SSL certificates." >&2
	exit 1
fi

if [ "$LDAP_ENABLED" = "true" ]; then
	CMD="$CMD -ldap"
fi
if [ "$SMB_ENABLED" = "true" ]; then
	CMD="$CMD -smb"
fi
if [ "$FTP_ENABLED" = "true" ]; then
	CMD="$CMD -ftp"
fi
if [ "$WILDCARD_ENABLED" = "true" ]; then
	CMD="$CMD -wc"
fi

if [ "$DEBUG" = "true" ]; then
	CMD="$CMD -debug"
fi
if [ "$VERBOSE" = "true" ]; then
	CMD="$CMD -v"
fi

if [ $# -gt 0 ]; then
	CMD="$CMD $*"
fi

echo "Starting Interactsh server with command: $CMD"
eval exec $CMD
