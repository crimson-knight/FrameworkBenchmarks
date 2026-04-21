#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_SOURCE="$(cd "${SCRIPT_DIR}/../../../../amber" && pwd)"
AMBER_SOURCE="${AMBER_SOURCE:-${DEFAULT_SOURCE}}"
TARGET_DIR="${SCRIPT_DIR}/vendor/amber"

if [[ ! -d "${AMBER_SOURCE}" ]]; then
  echo "Amber source directory not found: ${AMBER_SOURCE}" >&2
  exit 1
fi

mkdir -p "${TARGET_DIR}"

rsync -a --delete \
  --exclude '.git' \
  --exclude '.DS_Store' \
  --exclude 'lib' \
  --exclude '.shards' \
  --exclude 'benchmarks/results' \
  "${AMBER_SOURCE}/src/" "${TARGET_DIR}/src/"

cp "${AMBER_SOURCE}/shard.yml" "${TARGET_DIR}/shard.yml"

python3 - "${TARGET_DIR}/shard.yml" <<'PY'
from pathlib import Path
import re
import sys

path = Path(sys.argv[1])
text = path.read_text()
text = re.sub(r"^version:\s+([0-9]+\.[0-9]+\.[0-9]+)-[A-Za-z0-9._-]+\s*$",
              r"version: \1",
              text,
              count=1,
              flags=re.MULTILINE)
path.write_text(text)
PY

if [[ -f "${AMBER_SOURCE}/LICENSE" ]]; then
  cp "${AMBER_SOURCE}/LICENSE" "${TARGET_DIR}/LICENSE"
fi

{
  echo "source=${AMBER_SOURCE}"
  git -C "${AMBER_SOURCE}" rev-parse --abbrev-ref HEAD | sed 's/^/branch=/'
  git -C "${AMBER_SOURCE}" rev-parse HEAD | sed 's/^/commit=/'
  echo "router_source=internalized"
  echo "router_path=src/amber/router"
  if [[ -n "$(git -C "${AMBER_SOURCE}" status --short -- src shard.yml LICENSE)" ]]; then
    echo "dirty=true"
  else
    echo "dirty=false"
  fi
  date -u '+synced_at=%Y-%m-%dT%H:%M:%SZ'
} > "${TARGET_DIR}/SOURCE_COMMIT.txt"

echo "Synced Amber from ${AMBER_SOURCE} to ${TARGET_DIR}"
