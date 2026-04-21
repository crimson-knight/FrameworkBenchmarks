# Amber v2

This is the Amber v2 beta target for the Crystal portion of the TechEmpower
Framework Benchmarks.

The initial hosted comparison focuses on the `json` and `plaintext` tests so we
can measure Amber `1.4.1` against the current Amber v2 router branch on the
same hardware before expanding the target to the DB-oriented test set.

This target does not consume a published `amber_router` shard. Amber v2
internalizes the router under `src/amber/router`, and the benchmark depends on a
vendored Amber snapshot at `vendor/amber`.

To refresh the benchmark against the latest local router work, run
`./sync_local_amber.sh`. The synced snapshot records its source branch, commit,
and router location in `vendor/amber/SOURCE_COMMIT.txt`.
