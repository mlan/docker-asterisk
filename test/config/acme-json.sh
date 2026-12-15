#!/bin/sh
#
# acme-json.sh
#
# Used in test (14). Writes a Traefik (v2) acme.json file, holding an account
# key and, for each domain given, a self-signed certificate and its key.
#
# Usage: acme-json.sh <acme.json> <domain> [<domain> ...]
#
set -e
file=$1
shift
tmp=$(mktemp -d)
openssl genrsa -out $tmp/account.pem 2048 2>/dev/null
account=$(openssl rsa -in $tmp/account.pem -traditional -outform DER 2>/dev/null \
	| base64 | tr -d '\n')
certs=
for domain in "$@"; do
	openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=$domain" \
		-keyout $tmp/$domain.key -out $tmp/$domain.crt 2>/dev/null
	crt=$(base64 < $tmp/$domain.crt | tr -d '\n')
	key=$(base64 < $tmp/$domain.key | tr -d '\n')
	certs="$certs${certs:+,}{\"domain\":{\"main\":\"$domain\"},\"certificate\":\"$crt\",\"key\":\"$key\",\"Store\":\"default\"}"
done
printf '{"le":{"Account":{"Email":"test@example.com","PrivateKey":"%s"},"Certificates":[%s]}}\n' \
	"$account" "$certs" > $tmp/acme.json
# write in place, as Traefik does, so that the inotify watch sees the change
cat $tmp/acme.json > $file
rm -r $tmp
