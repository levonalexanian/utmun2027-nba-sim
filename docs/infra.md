# Hosting and operations

## Selected design

Cloudflare Free terminates HTTPS, handles DDoS traffic and opens an outbound Tunnel to `127.0.0.1:8080` on one on-demand `t4g.micro` in Oregon. EC2 has a private IPv4 address for VPC and link-local services and reaches the internet over IPv6. The security group has no ingress and the route table has no IPv4 internet route, NAT or load balancer. SSM Agent and the AWS CLI use dual-stack service endpoints, Litestream uses the S3 dual-stack endpoint, and `cloudflared` connects over IPv6. Browsers can use IPv4 or IPv6 to reach Cloudflare. [AWS SSM over IPv6](https://docs.aws.amazon.com/systems-manager/latest/userguide/patch-manager-server-patching-iPv6-tutorial.html), [Cloudflare Tunnel parameters](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/configure-tunnels/run-parameters/)

Monthly estimates as of 2026-12-11.

| Selected line item | Monthly estimate |
| --- | --- |
| EC2 `t4g.micro` and two encrypted gp3 volumes (8 GiB each) | $6.13 + $1.28 = $7.41. The SQLite volume is separately attached and Terraform protects it from destruction. |
| IPv6 and Cloudflare Free | $0 for the address, Tunnel, CDN, DDoS mitigation, one rate rule and Bot Fight Mode. Use an existing domain. [Cloudflare WAF](https://developers.cloudflare.com/waf/), [Cloudflare Tunnel pricing](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/) |
| S3 nightly snapshots, releases and replication | At 10 MB/night, 90 days costs about $0.021/month for nightly objects, plus a week of noncurrent versions (about $0.002). Allow $0.10–$0.30 for sparse writes and a few releases. Every 10,000 S3 Standard PUT/LIST requests adds about $0.05. A PUT every five seconds during all 72 conference hours would cost about $0.26 before compaction, GETs and storage. Measure the real request mix and LTX sizes after rehearsal. [S3 pricing](https://aws.amazon.com/s3/pricing/), [Litestream configuration](https://litestream.io/reference/config/) |
| CloudWatch and transfer | One custom backup metric is ~$0.30/month before free allowances. Two optional standard alarms total ~$0.20/month. Egress uses the shared 100 GB/month allowance. As an upper bound, 100 readers polling a 10 KB response every five seconds for 72 hours would generate ~52 GB with zero cache hits. At an 80% edge hit rate that is ~10 GB at the origin. [CloudWatch pricing](https://aws.amazon.com/cloudwatch/pricing/), [EC2 transfer pricing](https://aws.amazon.com/ec2/pricing/on-demand/) |
| **Typical total** | **About $7.80–$8.20/month** before shared transfer overages, surplus CPU and taxes. |

### Traffic and CPU

The cache rules admit anonymous, query-free reads of `/api/teams`. Public, fingerprinted Vite files under `/assets/` use a cache key without the query string, which prevents cache-busting query variants from forcing file transfers from the origin. Responses carry their own TTLs. Public teams JSON gets a 30-second cache in the process and five seconds at the edge. Concurrent reads for the same cache key share one database read. An ETag lets browsers revalidate with a 304. A successful write invalidates the process cache. The edge can retain the previous response for up to five seconds. Vite fingerprints allow a one-year asset TTL. HTML revalidates. Health, admin, and API requests with queries or credentials bypass the shared cache. Add new anonymous read routes to this allowlist only once their cache keys and freshness requirements are clear. [Cloudflare origin TTL settings](https://developers.cloudflare.com/cache/how-to/cache-rules/settings/), [Free cache key options](https://developers.cloudflare.com/cache/how-to/cache-keys/)

The Free rate rule allows 300 requests to `/api/admin/*` per 10 seconds per IP per edge location. It matches that path across the zone because the Free plan cannot scope the rule by hostname. See the API guide for origin rate limits, error handling, and polling intervals. Bot Fight Mode and DDoS mitigation sit in front of the origin. Failed auth and held snapshots return before another database operation. Snapshot compression is not in the HTTP request path. [Free rate rule fields and limits](https://developers.cloudflare.com/waf/rate-limiting-rules/), [Bot Fight Mode](https://developers.cloudflare.com/bots/get-started/bot-fight-mode/), [API polling and limits](api.md#auth-errors-and-polling)

T4g micro earns 12 credits/hour across two vCPUs. The zero-credit baseline is 0.2 vCPU aggregate. Unlimited mode preserves burst performance if credits run down and bills net surplus at $0.04/vCPU-hour. Saturating both vCPUs for the full conference would add up to about $5.18 in credits before accounting for credits saved ahead of time. Watch `CPUCreditBalance`, `CPUSurplusCreditsCharged` and Cloudflare’s origin request and cache hit rates during rehearsal. Low credits after basic cache hygiene are a reason to resize before the event. The League Office serializes writes and runs at most one simulation job at a time. Benchmark simulation writes with the actual conference workload on Graviton during rehearsal. [T4g credit pricing](https://aws.amazon.com/ec2/pricing/on-demand/)

## Provision and deploy

Use an active Cloudflare Free zone with the domain delegated to it. Use the zone apex or a first-level hostname covered by its Universal SSL certificate. The Free rate rule and Bot Fight Mode cover the entire zone, so use a zone dedicated to this app. If the zone already has cache, rate or redirect rules, reconcile or import its existing phase rulesets and preserve their rules before applying. Scope the Cloudflare API token to the tunnel account and zone with write access for Cloudflare Tunnel, DNS, Cache Settings, Zone WAF, Dynamic URL Redirects and Bot Management. The token also needs to retrieve the connector token. AWS auth uses an existing operator identity. Keep the environment and admin-token file under project-level `local/secrets/` with permissions `0600`. `infra/terraform/.env.example` lists the settings `make` expects.

For a future authorized provisioning, use the state bootstrap only if the state bucket does not already exist. Review each plan before applying. Run `make install-terraform` to initialize Terraform providers and TFLint plugins, then run `make tf-validate` to check both modules locally without cloud credentials. Docker Buildx is used only on the build machine and must be able to run `linux/arm64`. On an x86 Linux machine without native Arm support, select a Buildx `docker-container` builder with its bundled emulation. On that setup, run `docker buildx create --driver docker-container --name nba-arm` once and use `BUILDX_BUILDER=nba-arm make release`. Docker Desktop can build Arm bundles directly.

```sh
make tf-state-init && make tf-state-plan  # optional state bootstrap
make tf-state-apply                       # optional, after review
make tf-init && make tf-plan
make tf-apply                    # after review
make configure-secrets
make release
session_dir=../local/conversations/nba-initial-deploy
mkdir -p "$session_dir"
league_db="$(realpath "$session_dir")/league.db"
make db-fresh DB_PATH="$league_db" SEED_CHECK_MODE=full
make deploy RESTORE_DB="$league_db"
make backup
```

For an existing deployment under the previous Terraform, capture an admin dump before reviewing any plan that replaces EC2. Before a planned replacement of the new origin, stop the tunnel and writer, flush replication, and verify a standalone snapshot through SSM before detaching the EBS volume. Verify the copy and send it into the first deploy with `RESTORE_DB` below. For a first deploy, allow time for SSM to register. Use the seeded file shown above for a new league. Use the full seed check when preparing a league to deploy. Use partial checks for work-in-progress seed reviews. `INIT_DB=1` is for a blank database, such as a smoke environment. Confirm the SNS email subscription if `TF_VAR_alert_email` is set.

`make configure-secrets` uses the Cloudflare API to look up the connector token and pipes both tokens into AWS Parameter Store as SecureStrings. They go to systemd credential files on the host. Terraform state, instance user data, SSM command parameters and release archives carry no token values. The root-run deployment helper reads only the two named parameters using the instance role. The application itself runs unprivileged with network access limited to loopback. Rotate credentials by running `make configure-secrets` followed by a deploy with the current bundle.

For later releases, use `make release && make deploy`. S3 stages the checksummed bundle and SSM installs it without SSH. The rollout pauses the tunnel, stops the writer and flushes Litestream, and snapshots the last database to S3. Migrations run against a clone with a new replication epoch. The prior release and database are kept on the host. The new release must serve teams JSON and HTML, verify a restore from the replica, and upload a standalone snapshot before restarting the tunnel. Check that the tunnel is ready before accepting the active epoch in SSM output. If the tunnel fails after cutover, inspect the active dataset in SSM and restore connectivity before resuming league writes. Expect a short origin outage during this single-instance rollout. Large database copies, slow downloads or migrations lengthen it. Upgrade the AL2023 packages during a maintenance window using SSM; the Terraform AMI lookup is used at first boot or deliberate replacement.

First-live checks include SSM registration, Cloudflare Tunnel readiness at `http://127.0.0.1:20241/ready` from the host, repeated browser GETs for `CF-Cache-Status: HIT` on JS and teams within five seconds, conditional teams GET yielding 304, and an authorized admin dump with `Cache-Control: private, no-store`. Run and restore an S3 backup before opening to delegates. Bot Fight Mode may challenge command-line clients, so use a real browser for CDN checks. Review credits and the venue’s shared egress IP behavior with the actual frontend before conference day.

## Backup and recovery

SQLite uses WAL and is stored on its own encrypted, persistent EBS volume. Litestream streams changes to the private, versioned S3 bucket every five seconds. The target disk-loss RPO is seconds while replication is healthy. If replication is offline, the last independently verified S3 snapshot is the fallback. A nightly systemd timer takes a consistent online `.backup`, runs SQLite `quick_check` and uploads it, with 90 days of retention by default (`backup_retention_days`). Releases expire after seven days and noncurrent object versions after seven days. The origin cannot delete snapshots or prior object versions. Litestream manages its own compaction and seven-day snapshot retention while active. Keep earlier replica prefixes for the conference, then remove retired prefixes after verifying current restore points. An optional CloudWatch alarm monitors missing successful nightly uploads, and a second alarm tracks low CPU credits. S3 standalone snapshots and Litestream replicas restore league state and audit records. League Office checkpoint files live outside SQLite and need their own backup.

```sh
make backup
make restore OUT=/absolute/project/local/secrets/recovered.db
make restore BACKUP=snapshots/EXACT-KEY.db OUT=/absolute/project/local/secrets/older.db
```

The default restore chooses the most recently uploaded snapshot, including predeploy checkpoints. It writes a new file, checks its integrity and requires the `Team` table. To recover onto the host, deploy a bundle containing at least the migrations already present in the snapshot. Use a standalone backup or a closed, checkpointed SQLite file for `RESTORE_DB`. Stop conference writes before a recovery to a prior point in time. Capture the current state if it is still readable.

```sh
make deploy RESTORE_DB=/absolute/project/local/secrets/recovered.db
make deploy RESTORE_REPLICA=EPOCH-UUID
```

Use the replica epoch reported by the last good deployment if the host or disk is lost. Find epochs in S3 under `replica/` if the deploy log is unavailable. For a rewind of a still-active epoch, first make a backup and restore from a separately downloaded Litestream copy or select a known snapshot. The restored database is cut over as a new epoch, preserving older recovery points. If only the EC2 instance is lost, replace it in the existing AZ and run `make deploy` with the retained volume attached.

### Availability Zone outage

The SQLite volume is tied to its original Availability Zone. Changing `availability_zone` in the production state would propose replacing that volume, and Terraform's `prevent_destroy` blocks the plan. Keep the original stack, state, and volume intact. [EBS attachment requirements](https://docs.aws.amazon.com/ebs/latest/userguide/ebs-attaching-volume.html), [Terraform lifecycle protection](https://developer.hashicorp.com/terraform/language/meta-arguments/lifecycle#prevent_destroy)

1. Use the original stack's operator configuration to retrieve and verify a standalone S3 snapshot, or restore the known-good replica epoch to a standalone file. Keep that file in project-level `local/secrets/`.
2. In a separate checkout, provision a recovery stack with its own state key, environment, and Availability Zone so it creates a new encrypted data volume. Use a staging hostname in a separate Cloudflare zone for the rehearsal. The app stack manages zone-wide Cloudflare rules, so keep ownership of those rules in the original production state.
3. Configure secrets for the recovery origin, then deploy the recovered database with `RESTORE_DB`. Restore any required checkpoint files. Verify the league status, team and static responses, connector readiness, and independent restore from the new replica epoch before allowing writes.
4. Stop the original writer if it becomes reachable. Configure the production hostname on the recovery tunnel, switch its DNS after verification, and reconcile the production tunnel and DNS configuration in Terraform before the next plan. Preserve the original volume as a recovery point and verify the production hostname before resuming committee work.

Measure recovery time in rehearsal.

Inspect failures with `journalctl -u nba-app -u nba-tunnel -u nba-replica -u nba-backup` through SSM. `readlink /var/lib/nba-sim/live` locates the current dataset. The current deployment retains older datasets and staged releases for recovery. Keep an eye on disk use and remove old local copies after verifying off-instance restore points. A persistent `deploying` file means a rollout stopped partway through. Retry `make deploy` or run with a validated restore file. The tunnel stays closed while the marker is present.

### League Office checkpoints

Keep a private archive of the app's checkpoint files when the committee needs Undo and Rollback after a release or an off-host recovery. The host normally stores these files under `/var/lib/nba-sim/live/db/.nba-snapshots/`. If `SNAPSHOT_DIR` is set, use that directory. A copy-only rollout moves the database and its checkpoint references while the files stay in the old dataset.

1. Pause League Office writes and take a verified standalone backup. Record its S3 key. Read the non-null `LeagueTransaction.snapshotFile` keys from that same database copy.
2. With writes still paused, use SSM to collect the corresponding regular files from the active dataset. Run SQLite `quick_check` on the copies and record their checksums alongside the database backup key. Store the files under their existing basenames in an access-controlled, encrypted backup location for the operator. Keep the archive private because checkpoints contain full league state.
3. Restore the standalone database or replica first. Before resuming writes, stop the app and install the referenced files into the restored dataset's checkpoint directory with directory mode `0700`, file mode `0600`, and ownership `nba-sim:nba-sim`. Verify the checksums and restart the app.
4. Query `GET /api/admin/snapshots/:id` for a recovered entry with the Office credential. On an isolated copy of the recovered dataset, run an explicit rollback to that checkpoint and verify the resulting league state. A preview verifies the audit reference, while the rollback also checks that the file can be read.

## Local verification

On a Ryzen AI 5 340 x86-64 development machine, the origin ran under a systemd cgroup with a 20% single-core CPU quota and 640 MiB memory ceiling. A disposable WAL database used the rebased league schema, 32 seeded teams and 1,312 fixture games, including 16 unrevealed finals. The app served the built Vite health-screen frontend. Requests went directly to the origin.

| 2026-12-11 test | Result |
| --- | --- |
| 25 s mixed workload with 100 clients browsing teams, HTML and JS at ~1 req/s each, plus 60 bot clients at ~4 req/s each | 2,500/2,500 public responses were 200. Public p50/p95/p99 were 4.59/17.97/109.13 ms. 6,000 bot requests produced 2,000 public 200s on query variants, 2,000 unknown-route 404s, 1,970 rate-limited 429s and 30 bad-auth 401s. Origin CPU time was 0.78 s over 25 s, about 0.031 vCPU, and peak cgroup memory was ~28 MiB. |
| ApacheBench, `ab -k -c 100 -t 15 -n 1000000` against `/api/teams` | 89,519 completed, zero failures, 5,962 req/s, p95 68 ms and p99 76 ms. The server closed HTTP/1.0 connections, so the test also exercised connection churn. |

The origin smoke test verified the public win count excluded all 16 unrevealed finals. It also checked ETag revalidation, the static cache headers, both admin rate limits and SQLite integrity of the HTTP dump. Litestream forced a live WAL sync to a local S3-compatible server, restored at transaction 2 and matched all 32 teams including a write after replication started. The x86-64 release bundle also started in an Amazon Linux 2023 container and served the built frontend and API. A local rollout harness exercised first deployment, a normal update, rollback after a migration error, standalone database recovery, and the nightly backup command with a distinct unprivileged app user. The harness did not exercise a League Office checkpoint after cutover. The database and WAL sidecars remained writable by that app user. It used the real backend and Litestream with a local S3-compatible store and simulated SSM, mounts, and systemd.

This is a constrained local measurement of the current read endpoints on x86-64. Benchmark Graviton and simulation writes during the conference rehearsal. The AWS and Cloudflare plan was checked locally without provisioning either service. Live endpoint reachability, cache hit rate, backup upload and actual conference data scale require verification on the deployed stack.

## Appendix · 2026-12-11 infrastructure audit

### Original Terraform design

US West (Oregon), USD, 730 hours per month. Estimates exclude taxes, domain registration and introductory credits. S3 storage assumes a 10 MB SQLite snapshot and a fully populated retention window.

| Line item | Monthly estimate |
| --- | --- |
| On-demand Linux `t4g.micro` | 730 × $0.0084 = $6.13. [Oregon EC2 rates](https://aws-pricing.com/us-west-2.html) |
| Root EBS (`gp3`, 16 GiB) | 16 × $0.08 = $1.28 at baseline IOPS and throughput. [EBS pricing](https://aws.amazon.com/ebs/pricing/) |
| Elastic IP | 730 × $0.005 = $3.65 ($3.60 in a 30-day month). Automatic public IPv4 costs the same as an Elastic IP. [VPC pricing](https://aws.amazon.com/vpc/pricing/) |
| Internet egress | $0 within the first 100 GB/month shared across the account’s eligible services. Then approximately $0.09/GB in the first Oregon tier. Internet ingress and same-region transfer to S3 are free. [EC2 transfer pricing](https://aws.amazon.com/ec2/pricing/on-demand/) |
| S3 Standard snapshot storage | 96/day × 90 days × 10 MB = 86.4 GB, or about $1.99/month at $0.023/GB. [S3 pricing](https://aws.amazon.com/s3/pricing/) |
| S3 requests | 2,880 monthly PUTs × $0.005/1,000 = $0.0144. List, restore reads and state storage add fractions of a cent at this scale. [S3 pricing](https://aws.amazon.com/s3/pricing/) |
| **Total** | **$11.06 fixed, about $13.07 with example snapshots**, before excess transfer or CPU credit charges. |

The instance used the default VPC and admitted IPv4 traffic on 80 and 443 from anywhere. Nothing installed a TLS listener, proxy, certificate or origin access restriction. IMDSv2, encrypted EBS and SSM access without SSH were already in place. The backup bucket blocked public access and used S3-managed encryption. The instance role could only upload backups, but without versioning a key collision or overwrite could destroy a recovery point. A 15-minute timer took a consistent SQLite `.backup`; a missed upload, absent database, or failed service had no alert. Instance replacement could remove the root disk and cost up to 15 minutes of writes even when every backup worked. A clean snapshot existed only after the operator put a database at `/data/nba.db`.

Terraform installed Docker and the timer on first boot and ignored subsequent user-data and AMI changes. There was no image, app unit, release upload, startup configuration, or restore workflow. An operator would have had to build and transfer the app, mount `/data`, provide env vars and expose the app through an HTTP listener. The configuration assumed an existing S3 state bucket and did not establish a deployment path to a working hostname.

### Alternatives considered

| Also considered | Decision |
| --- | --- |
| EC2 `t4g.nano` | $3.07 plus $1.28 for disk. The 512 MiB box and 0.1 vCPU aggregate baseline leave less room for the tunnel, SSM, backup compaction and future simulations. The micro doubles both. [Graviton baselines](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/burstable-credits-baseline-concepts.html) |
| Spot or Savings Plans | Sample Oregon micro Spot rates around $0.0031/hour would save about $3.87/month if capacity lasted; interruption is a site outage with one writer. A one-year micro commitment around $0.0053/hour costs ~$46 over the term, versus ~$18 for three months of on-demand compute. [Oregon EC2 rates](https://aws-pricing.com/us-west-2.html), [AWS Savings Plans](https://aws.amazon.com/savingsplans/), [AWS Spot interruptions](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/spot-instance-termination-notices.html) |
| Lightsail | IPv6-only is $3.50 for 512 MB or $5 for 1 GB. With IPv4 the corresponding tiers are $5 and $7, with disk and 1–2 TB of transfer included. This can save about $2.40/month on a 1 GB IPv6 box. EC2 earns the premium here with its scoped instance role, SSM-only deployment and independent Terraform-managed EBS volume. [Lightsail bundles](https://docs.aws.amazon.com/lightsail/latest/userguide/amazon-lightsail-bundles.html) |
| Oracle Always Free Arm | $0 when capacity is available. Oracle can reclaim idle instances during the quiet period before the conference. [OCI Always Free limits](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm) |
| Fly.io or Render | Fly starts around $4.39 for a shared 512 MB machine and charges $0.15/GB-month for volumes in addition to transfer. Render Starter is about $7 for 512 MB, plus disk. Local single-host volumes still need a remote copy. EC2 gives the app 1 GiB and keeps the offsite database on the same instance identity. [Fly pricing](https://fly.io/pricing/), [Render pricing](https://render.com/pricing) |
| Cloudflare Pages plus API | Pages can host the frontend for $0. The API and SQLite still need their own origin. Vite files already get CDN hits and shipping one same-origin bundle keeps the API and frontend on the same release. [Pages Free limits](https://developers.cloudflare.com/pages/platform/limits/) |
| Litestream to Cloudflare R2 | R2 includes 10 GB-month and free egress, with operation allowances. S3 costs pennies at this write rate, has a tested AWS permissions model and accepts EC2’s short-lived instance credentials. R2 would add a separate credential for the origin. [R2 pricing](https://developers.cloudflare.com/r2/pricing/), [Litestream S3](https://litestream.io/guides/s3/) |
