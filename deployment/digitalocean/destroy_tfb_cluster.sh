#!/usr/bin/env bash

set -euo pipefail

PREFIX="${PREFIX:-amber-tfb}"
VPC_NAME="${VPC_NAME:-${PREFIX}-vpc}"

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "Missing required command: $1" >&2
    exit 1
  }
}

require_cmd doctl
require_cmd ruby

for name in "${PREFIX}-client" "${PREFIX}-server" "${PREFIX}-database"; do
  if doctl compute droplet get "${name}" >/dev/null 2>&1; then
    echo "Deleting droplet ${name}"
    doctl compute droplet delete --force "${name}"
  else
    echo "Droplet not found, skipping: ${name}"
  fi
done

VPC_UUID="$(
  doctl vpcs list --output json | ruby -rjson -e '
    vpcs = JSON.parse(STDIN.read)
    name = ENV.fetch("VPC_NAME")
    vpc = vpcs.find { |row| row["name"] == name }
    puts vpc["id"] if vpc
  ' VPC_NAME="${VPC_NAME}"
)"

if [[ -n "${VPC_UUID}" ]]; then
  echo "Deleting VPC ${VPC_NAME}"
  doctl vpcs delete --force "${VPC_UUID}"
fi

echo "Destroy complete."
