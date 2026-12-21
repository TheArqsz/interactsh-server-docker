#!/bin/sh
# See all CMD options for interactsh-server: https://github.com/projectdiscovery/interactsh?tab=readme-ov-file#usage-1

set -e

if [ -z "$DOMAIN" ]; then
	echo "Error: The DOMAIN environment variable is not set." >&2
	exit 1
fi

if [ -z "$IP" ]; then
	echo "Error: The IP environment variable is not set." >&2
	exit 1
fi

if [ -z "$TOKEN" ] && [ "$AUTH" != "true" ]; then
	echo "Error: Authentication is required. Please set the TOKEN environment variable or set AUTH=true." >&2
	exit 1
fi

if { [ -n "$CERT_PATH" ] || [ -n "$PRIVKEY_PATH" ]; } && { [ -z "$CERT_PATH" ] || [ -z "$PRIVKEY_PATH" ]; }; then
	echo "Error: Both CERT_PATH and PRIVKEY_PATH must be set to use custom SSL certificates." >&2
	exit 1
fi

user_argc=$#

old_ifs=$IFS
IFS=,
set -f
for d in $DOMAIN; do
	d=$(printf '%s' "$d" | tr -d ' \t')
	if [ -n "$d" ]; then
		set -- "$@" -d "$d"
	fi
done
set +f
IFS=$old_ifs

set -- "$@" -ip "$IP"

if [ -n "$TOKEN" ]; then
	set -- "$@" -token "$TOKEN"
else
	set -- "$@" -a
fi

if [ "$DISK_STORAGE" = "true" ]; then
	set -- "$@" -ds
	if [ -n "$DISK_STORAGE_PATH" ]; then
		set -- "$@" -dsp "$DISK_STORAGE_PATH"
	fi
fi

if [ "$NO_EVICTION" = "true" ]; then
	set -- "$@" -ne
elif [ -n "$EVICTION_DAYS" ]; then
	set -- "$@" -e "$EVICTION_DAYS"
fi

if [ -n "$EVICTION_STRATEGY" ]; then
	set -- "$@" -es "$EVICTION_STRATEGY"
fi

if [ -n "$HTTP_DIRECTORY" ]; then
	set -- "$@" -http-directory "$HTTP_DIRECTORY"
fi

if [ -n "$HTTP_INDEX" ]; then
	set -- "$@" -hi "$HTTP_INDEX"
fi

if [ -n "$DEFAULT_HTTP_RESPONSE" ]; then
	set -- "$@" -dhr "$DEFAULT_HTTP_RESPONSE"
fi

if [ -n "$CUSTOM_SERVER_HEADER" ]; then
	set -- "$@" -csh "$CUSTOM_SERVER_HEADER"
fi

if [ "$DISABLE_VERSION" = "true" ]; then
	set -- "$@" -dv
fi

if [ "$DYNAMIC_RESP" = "true" ]; then
	set -- "$@" -dr
fi

if [ -n "$CUSTOM_RECORDS" ]; then
	set -- "$@" -cr "$CUSTOM_RECORDS"
fi

if [ -n "$RESOLVERS" ]; then
	set -- "$@" -r "$RESOLVERS"
fi

if [ -n "$ORIGIN_IP_HEADER" ]; then
	set -- "$@" -oih "$ORIGIN_IP_HEADER"
fi

if [ -n "$LISTEN_IP" ]; then
	set -- "$@" -lip "$LISTEN_IP"
fi

if [ -n "$CERT_PATH" ] && [ -n "$PRIVKEY_PATH" ]; then
	set -- "$@" -cert "$CERT_PATH" -privkey "$PRIVKEY_PATH"
fi

if [ "$SKIP_ACME" = "true" ]; then
	set -- "$@" -sa
fi

if [ "$SCAN_EVERYWHERE" = "true" ]; then
	set -- "$@" -se
fi

if [ "$LDAP_ENABLED" = "true" ]; then
	set -- "$@" -ldap
fi
if [ "$SMB_ENABLED" = "true" ]; then
	set -- "$@" -smb
fi
if [ "$RESPONDER" = "true" ]; then
	set -- "$@" -responder
fi
if [ "$FTP_ENABLED" = "true" ]; then
	set -- "$@" -ftp
fi
if [ -n "$FTP_DIR" ]; then
	set -- "$@" -ftp-dir "$FTP_DIR"
fi
if [ "$WILDCARD_ENABLED" = "true" ]; then
	set -- "$@" -wc
fi
if [ "$METRICS" = "true" ]; then
	set -- "$@" -metrics
fi

if [ "$UPLOAD" = "true" ]; then
	set -- "$@" -upload
fi
if [ -n "$UPLOAD_DIRECTORY" ]; then
	set -- "$@" -ud "$UPLOAD_DIRECTORY"
fi
if [ -n "$UPLOAD_MAX_FILE_SIZE" ]; then
	set -- "$@" -umfs "$UPLOAD_MAX_FILE_SIZE"
fi
if [ -n "$UPLOAD_MAX_FILES" ]; then
	set -- "$@" -umf "$UPLOAD_MAX_FILES"
fi
if [ -n "$UPLOAD_MAX_TOTAL_SIZE" ]; then
	set -- "$@" -umts "$UPLOAD_MAX_TOTAL_SIZE"
fi
if [ -n "$UPLOAD_TTL" ]; then
	set -- "$@" -ut "$UPLOAD_TTL"
fi

if [ -n "$REDIS_URL" ]; then
	set -- "$@" -ru "$REDIS_URL"
fi
if [ -n "$REDIS_PREFIX" ]; then
	set -- "$@" -rp "$REDIS_PREFIX"
fi

if [ "$DEBUG" = "true" ]; then
	set -- "$@" -debug
fi
if [ "$VERBOSE" = "true" ]; then
	set -- "$@" -v
fi

set -- "$@" -duc

i=0
while [ "$i" -lt "$user_argc" ]; do
	set -- "$@" "$1"
	shift
	i=$((i + 1))
done
set -- interactsh-server "$@"

print_argv=""
redact_next=0
for arg in "$@"; do
	if [ "$redact_next" = "1" ]; then
		arg="***"
		redact_next=0
	else
		case "$arg" in
			-token | --token | -t)
				redact_next=1
				;;
			-token=* | --token=* | -t=*)
				arg="${arg%%=*}=***"
				;;
		esac
	fi
	quoted=$(printf '%s' "$arg" | sed "s/'/'\\\\''/g")
	print_argv="$print_argv '$quoted'"
done

echo "Starting Interactsh server with command:$print_argv"
exec "$@"
