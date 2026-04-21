#!/usr/bin/env bash

set -euo pipefail

PREFIX="${PREFIX:-amber-tfb}"
REGION="${REGION:-nyc1}"
IMAGE="${IMAGE:-ubuntu-24-04-x64}"
CLIENT_SIZE="${CLIENT_SIZE:-c-4}"
SERVER_SIZE="${SERVER_SIZE:-c-8}"
DATABASE_SIZE="${DATABASE_SIZE:-g-4vcpu-16gb}"
VPC_NAME="${VPC_NAME:-${PREFIX}-vpc}"
SSH_KEY_NAME="${DO_SSH_KEY_NAME:-}"
SSH_KEY_ID="${DO_SSH_KEY_ID:-}"
APPLY="${APPLY:-0}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INVENTORY_PATH="${SCRIPT_DIR}/${PREFIX}-inventory.json"

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "Missing required command: $1" >&2
    exit 1
  }
}

require_cmd doctl
require_cmd ruby
require_cmd curl

if [[ -z "${SSH_KEY_ID}" && -z "${SSH_KEY_NAME}" ]]; then
  echo "Set DO_SSH_KEY_NAME or DO_SSH_KEY_ID before provisioning." >&2
  echo "Example: DO_SSH_KEY_NAME=\"Seths primary SSH key\" ${BASH_SOURCE[0]}" >&2
  exit 1
fi

account_json="$(doctl account get --output json)"
echo "DigitalOcean account check:"
echo "${account_json}"

resolve_ssh_key_id() {
  if [[ -n "${SSH_KEY_ID}" ]]; then
    printf '%s\n' "${SSH_KEY_ID}"
    return 0
  fi

  doctl compute ssh-key list --output json | ruby -rjson -e '
    keys = JSON.parse(STDIN.read)
    wanted = ENV.fetch("SSH_KEY_NAME")
    key = keys.find { |row| row["name"] == wanted }
    abort("Unable to find SSH key named #{wanted.inspect}") unless key
    puts key["id"]
  '
}

SSH_KEY_ID="$(SSH_KEY_NAME="${SSH_KEY_NAME}" resolve_ssh_key_id)"

render_user_data() {
  cat <<'EOF'
#cloud-config
package_update: true
packages:
  - ca-certificates
  - curl
  - docker.io
  - git
  - jq

write_files:
  - path: /usr/local/bin/tfb-configure-docker.sh
    permissions: '0755'
    content: |
      #!/usr/bin/env bash
      set -euo pipefail
      PRIVATE_IP="$(curl -fsS http://169.254.169.254/metadata/v1/interfaces/private/0/ipv4/address)"
      mkdir -p /etc/systemd/system/docker.service.d
      cat > /etc/systemd/system/docker.service.d/10-tfb-remote-api.conf <<EODOCKER
      [Service]
      ExecStart=
      ExecStart=/usr/bin/dockerd -H fd:// --containerd=/run/containerd/containerd.sock -H unix:///var/run/docker.sock -H tcp://${PRIVATE_IP}:2375
      EODOCKER
      systemctl daemon-reload
      systemctl enable docker
      systemctl restart docker
      if id ubuntu >/dev/null 2>&1; then
        usermod -aG docker ubuntu || true
      fi

runcmd:
  - /usr/local/bin/tfb-configure-docker.sh
EOF
}

print_plan() {
  cat <<EOF
Dry-run provisioning plan
-------------------------
prefix:         ${PREFIX}
region:         ${REGION}
image:          ${IMAGE}
vpc:            ${VPC_NAME}
ssh_key_id:     ${SSH_KEY_ID}
client_size:    ${CLIENT_SIZE}
server_size:    ${SERVER_SIZE}
database_size:  ${DATABASE_SIZE}

Droplets:
  - ${PREFIX}-client
  - ${PREFIX}-server
  - ${PREFIX}-database

Inventory file:
  ${INVENTORY_PATH}

To create the cluster, rerun with:
  APPLY=1 ${BASH_SOURCE[0]}
EOF
}

if [[ "${APPLY}" != "1" ]]; then
  print_plan
  exit 0
fi

USER_DATA_FILE="$(mktemp)"
trap 'rm -f "${USER_DATA_FILE}"' EXIT
render_user_data > "${USER_DATA_FILE}"

VPC_UUID="$(
  doctl vpcs list --output json | VPC_NAME="${VPC_NAME}" REGION="${REGION}" ruby -rjson -e '
    vpcs = JSON.parse(STDIN.read)
    name = ENV.fetch("VPC_NAME")
    region = ENV.fetch("REGION")
    vpc = vpcs.find { |row| row["name"] == name && row["region"] == region }
    puts vpc["id"] if vpc
  '
)"

if [[ -z "${VPC_UUID}" ]]; then
  VPC_UUID="$(
    doctl vpcs create --name "${VPC_NAME}" --region "${REGION}" \
      --description "TFB cluster for Amber benchmarking" --output json |
      ruby -rjson -e '
        data = JSON.parse(STDIN.read)
        data = data.fetch(0) if data.is_a?(Array)
        puts data.fetch("id")
      '
  )"
fi

create_droplet() {
  local name="$1"
  local size="$2"
  local role="$3"

  if doctl compute droplet get "${name}" >/dev/null 2>&1; then
    echo "Droplet already exists: ${name}"
    return 0
  fi

  echo "Creating ${name} (${size})"
  doctl compute droplet create "${name}" \
    --size "${size}" \
    --image "${IMAGE}" \
    --region "${REGION}" \
    --vpc-uuid "${VPC_UUID}" \
    --ssh-keys "${SSH_KEY_ID}" \
    --enable-monitoring \
    --tag-names "tfb,${PREFIX},tfb-${role}" \
    --user-data-file "${USER_DATA_FILE}" \
    --wait >/dev/null
}

create_droplet "${PREFIX}-client" "${CLIENT_SIZE}" "client"
create_droplet "${PREFIX}-server" "${SERVER_SIZE}" "server"
create_droplet "${PREFIX}-database" "${DATABASE_SIZE}" "database"

PREFIX="${PREFIX}" INVENTORY_PATH="${INVENTORY_PATH}" ruby -rjson -e '
  require "open3"

  prefix = ENV.fetch("PREFIX")
  names = ["#{prefix}-client", "#{prefix}-server", "#{prefix}-database"]
  inventory = {}

  names.each do |name|
    json, status = Open3.capture2("doctl", "compute", "droplet", "get", name, "--output", "json")
    abort("Unable to fetch droplet #{name}") unless status.success?
    droplet = JSON.parse(json)
    droplet = droplet.fetch(0) if droplet.is_a?(Array)
    public_ip = nil
    private_ip = nil

    Array(droplet.dig("networks", "v4")).each do |network|
      case network["type"]
      when "public"
        public_ip = network["ip_address"]
      when "private"
        private_ip = network["ip_address"]
      end
    end

    inventory[name] = {
      "id" => droplet["id"],
      "public_ip" => public_ip,
      "private_ip" => private_ip,
      "size" => droplet["size_slug"],
      "region" => droplet.dig("region", "slug")
    }
  end

  File.write(ENV.fetch("INVENTORY_PATH"), JSON.pretty_generate(inventory))
'

echo
echo "Cluster created."
echo "Inventory: ${INVENTORY_PATH}"
echo
echo "Next step:"
echo "  ssh root@<${PREFIX}-client-public-ip>"
echo
echo "From the client host, run TFB with the private IPs from the inventory:"
echo "  ./tfb --mode verify --network-mode host --client-host <client-private-ip> --server-host <server-private-ip> --database-host <database-private-ip> --test amber"
