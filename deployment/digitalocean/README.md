# DigitalOcean Strategy for Amber Benchmarking

This deployment plan is for running Amber benchmarks on real hosted hardware in
DigitalOcean while keeping the setup close to TechEmpower's multi-host model.

## Goals

- Compare Amber `1.4` against Amber `v2-beta` on dedicated hardware.
- Separate the benchmark roles so load generation does not steal CPU from the
  app server.
- Keep Docker's remote API private to the VPC instead of exposing it publicly.
- Make the first pass reproducible and inexpensive enough to iterate on.

## Recommended Topology

For TechEmpower-style runs, use three Droplets in the same region and VPC:

1. `client`
   Runs the `tfb` toolset and the load generator containers.
2. `server`
   Runs the Amber application containers.
3. `database`
   Runs PostgreSQL / MySQL containers for the DB-oriented test types.

This lines up with the FrameworkBenchmarks multi-host path, which switches to
remote Docker daemons when `--network-mode host` is enabled.

## Recommended Sizes

### Baseline

This is the best first pass for apples-to-apples Amber work:

- `client`: `c-4`
- `server`: `c-8`
- `database`: `g-4vcpu-16gb`
- `region`: `nyc1`

Why:

- `client` and `server` are CPU-heavy roles, so dedicated CPU-optimized
  Droplets are the right fit.
- `database` benefits from more RAM per vCPU, so general purpose is a better
  first choice than pure CPU-optimized.
- `nyc1` has broad size availability and is a good default for the premium
  follow-up run.

### Premium Cross-Check

Once the baseline is stable, rerun on the Premium Intel variants:

- `client`: `c5-4vcpu-8gb-intel`
- `server`: `c5-8vcpu-16gb-intel`
- `database`: `g-4vcpu-16gb-intel`
- `region`: `nyc1` or `nyc3`

Use this run to see whether Amber changes are being hidden by the lower-tier
 VM hardware instead of the framework itself.

## Why Not a Load-Balanced App Cluster First

For benchmark credibility, start with the simple three-host baseline.

A two-app-node cluster behind HAProxy or a DigitalOcean Load Balancer is useful
later for "production-ish" experiments, but it changes the test shape and makes
the results less comparable to TechEmpower's single-implementation baseline.

Recommended order:

1. Three-node TFB baseline.
2. Amber `1.4` vs Amber `v2-beta` on the same hardware.
3. Optional scale-out experiment with two Amber app nodes behind a proxy.

## Safety Checks

Before applying anything, verify the active DigitalOcean account:

```sh
doctl auth list
doctl account get
```

The provisioning script defaults to dry-run mode. It only creates resources
when `APPLY=1` is set.

## Provisioning

Pick the SSH key that should be installed on the Droplets:

```sh
doctl compute ssh-key list
```

Then dry-run the cluster plan:

```sh
cd FrameworkBenchmarks
DO_SSH_KEY_NAME="Seths primary SSH key" \
deployment/digitalocean/provision_tfb_cluster.sh
```

Apply it when the plan looks right:

```sh
cd FrameworkBenchmarks
APPLY=1 \
DO_SSH_KEY_NAME="Seths primary SSH key" \
deployment/digitalocean/provision_tfb_cluster.sh
```

The script writes an inventory JSON file with the public and private IPs of the
client, server, and database hosts.

## Running TechEmpower

SSH into the `client` host, clone `FrameworkBenchmarks`, then run `tfb` with
the private VPC addresses:

```sh
./tfb --mode benchmark \
  --network-mode host \
  --client-host <client-private-ip> \
  --server-host <server-private-ip> \
  --database-host <database-private-ip> \
  --test amber
```

For a first Amber pass, I would start with:

```sh
./tfb --mode verify \
  --network-mode host \
  --client-host <client-private-ip> \
  --server-host <server-private-ip> \
  --database-host <database-private-ip> \
  --test amber
```

Then graduate to:

```sh
./tfb --mode benchmark \
  --type json plaintext db query update fortune \
  --network-mode host \
  --client-host <client-private-ip> \
  --server-host <server-private-ip> \
  --database-host <database-private-ip> \
  --test amber
```

## Tear Down

To avoid leaving billable infrastructure running:

```sh
cd FrameworkBenchmarks
deployment/digitalocean/destroy_tfb_cluster.sh
```

If you used a custom prefix:

```sh
PREFIX=amber-tfb deployment/digitalocean/destroy_tfb_cluster.sh
```
