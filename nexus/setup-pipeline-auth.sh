#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
AUTH_DIR="$ROOT_DIR/traefik/auth"

if [[ -e "$AUTH_DIR/users/integration-users" || -e "$AUTH_DIR/pipeline-password" ]]; then
	printf 'Pipeline credentials already exist; refusing to overwrite them.\n' >&2
	exit 1
fi

umask 077
mkdir -p "$AUTH_DIR/users"
docker pull httpd:2.4-alpine >/dev/null
trap 'rm -f -- "$AUTH_DIR/pipeline-password" "$AUTH_DIR/users/integration-users.tmp"' ERR
openssl rand -base64 36 > "$AUTH_DIR/pipeline-password"
docker run --rm -i --network none --entrypoint htpasswd httpd:2.4-alpine \
	-niB -C 12 pipeline < "$AUTH_DIR/pipeline-password" > "$AUTH_DIR/users/integration-users.tmp"
mv "$AUTH_DIR/users/integration-users.tmp" "$AUTH_DIR/users/integration-users"
trap - ERR

printf 'Created Basic Auth user: pipeline\n'
printf 'Store the password from %s in an Azure DevOps secret variable; do not commit it.\n' \
	"$AUTH_DIR/pipeline-password"
