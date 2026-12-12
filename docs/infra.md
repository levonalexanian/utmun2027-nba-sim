# Hosting and operations

## Selected design

Cloudflare Free terminates HTTPS and handles DDoS traffic. On the on-demand `t4g.micro` in Oregon, `cloudflared` opens outbound Tunnel connections to Cloudflare over IPv6 on port 7844 and forwards requests to `127.0.0.1:8080`. EC2 has a private IPv4 address for VPC and link-local services and reaches the internet over IPv6. The security group has no ingress and the route table has no IPv4 internet route, NAT or load balancer. SSM Agent and the AWS CLI use dual-stack service endpoints, Litestream uses the S3 dual-stack endpoint, and `cloudflared` connects over IPv6. Browsers can use IPv4 or IPv6 to reach Cloudflare. [AWS SSM over IPv6](https://docs.aws.amazon.com/systems-manager/latest/userguide/patch-manager-server-patching-iPv6-tutorial.html), [Cloudflare Tunnel parameters](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/configure-tunnels/run-parameters/)

Monthly estimates as of 2026-12-11.

| Selected line item | Monthly estimate |
| --- | --- |
| EC2 `t4g.micro` and two encrypted gp3 volumes (8 GiB each) | $6.13 + $1.28 = $7.41. The SQLite volume is separately attached and Terraform protects it from destruction. |
| IPv6 and Cloudflare Free | $0 for the address, Tunnel, CDN, DDoS mitigation, one rate rule and Bot Fight Mode. Use an existing domain. [Cloudflare WAF](https://developers.cloudflare.com/waf/), [Cloudflare Tunnel pricing](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/) |
| S3 nightly snapshots, releases and replication | At 10 MB/night, 90 days costs about $0.021/month for nightly objects, plus a week of noncurrent versions (about $0.002). Allow $0.10–$0.30 for sparse writes and a few releases. Every 10,000 S3 Standard PUT/LIST requests adds about $0.05. A PUT every five seconds during all 72 conference hours would cost about $0.26 before compaction, GETs and storage. Measure the real request mix and LTX sizes after rehearsal. [S3 pricing](https://aws.amazon.com/s3/pricing/), [Litestream configuration](https://litestream.io/reference/config/) |
| CloudWatch and transfer | Two custom recovery metrics total ~$0.60/month before free allowances. Three optional standard alarms total ~$0.30/month. Egress uses the shared 100 GB/month allowance. As an upper bound, 100 readers polling a 10 KB response every five seconds for 72 hours would generate ~52 GB with zero cache hits. At an 80% edge hit rate that is ~10 GB at the origin. [CloudWatch pricing](https://aws.amazon.com/cloudwatch/pricing/), [EC2 transfer pricing](https://aws.amazon.com/ec2/pricing/on-demand/) |
| **Typical total** | **About $8.20–$8.60/month** before Undo archives, extra rollout snapshots, shared transfer overages, surplus CPU and taxes. |

Add the compressed Undo archive to each database object when budgeting storage. It can include 16 full recovery points plus the latest reversible change by default. For example, a 40 MB archive alongside each 10 MB database makes 90 nightly pairs about 4.5 GB before noncurrent versions. Include manual, predeploy, rollout and failed-candidate pairs under the same retention policy. Measure both objects during rehearsal.

### Traffic and CPU

The cache rules admit anonymous, query-free teams, standings, status and popularity reads, plus the exact homepage schedule, transaction and leader queries. Each API query keeps its full cache key. Public, fingerprinted Vite files under `/assets/` use a cache key without the query string, which prevents cache-busting query variants from forcing file transfers from the origin. Responses carry their own TTLs. Public teams JSON gets a 30-second cache in the process and five seconds at the edge. Concurrent reads for the same cache key share one database read. An ETag lets browsers revalidate with a 304. A successful write invalidates the process cache. The edge can retain the previous response for up to five seconds. Vite fingerprints allow a one-year asset TTL. HTML revalidates. Health, admin, and API requests with other queries or credentials bypass the shared cache. Add new anonymous read routes to this allowlist only once their cache keys and freshness requirements are clear. [Cloudflare origin TTL settings](https://developers.cloudflare.com/cache/how-to/cache-rules/settings/), [Free cache key options](https://developers.cloudflare.com/cache/how-to/cache-keys/)

The Free rate rule allows 300 requests to `/api/admin/*` per 10 seconds per IP per edge location. It matches that path across the zone because the Free plan cannot scope the rule by hostname. See the API guide for origin rate limits, error handling, and polling intervals. Cloudflare DDoS mitigation sits in front of the origin. Bot Fight Mode defaults to off so operator clients can retrieve authenticated HTTPS dumps. Failed auth and held snapshots return before another database operation. Snapshot compression is not in the HTTP request path. [Free rate rule fields and limits](https://developers.cloudflare.com/waf/rate-limiting-rules/), [Bot Fight Mode](https://developers.cloudflare.com/bots/get-started/bot-fight-mode/), [API polling and limits](api.md#auth-errors-and-polling)

T4g micro earns 12 credits/hour across two vCPUs. The zero-credit baseline is 0.2 vCPU aggregate. Unlimited mode preserves burst performance if credits run down and bills net surplus at $0.04/vCPU-hour. Saturating both vCPUs for the full conference would add up to about $5.18 in credits before accounting for credits saved ahead of time. Watch `CPUCreditBalance`, `CPUSurplusCreditsCharged` and Cloudflare’s origin request and cache hit rates during rehearsal. Low credits after basic cache hygiene are a reason to resize before the event. The League Office serializes writes and runs at most one simulation job at a time. Benchmark simulation writes with the actual conference workload on Graviton during rehearsal. [T4g credit pricing](https://aws.amazon.com/ec2/pricing/on-demand/)

## Provision and deploy

Use an active Cloudflare Free zone with the domain delegated to it. Use the zone apex or a first-level hostname covered by its Universal SSL certificate. The Free rate rule covers the entire zone, so use a zone dedicated to this app. If you enable Bot Fight Mode, it also covers the entire zone. If the zone already has cache, rate or redirect rules, reconcile or import its existing phase rulesets and preserve their rules before applying. Scope the Cloudflare API token to the tunnel account and zone with Zone Read access and write access for Cloudflare Tunnel, DNS, Cache Settings, Zone WAF, Dynamic URL Redirects and Bot Management. The token also needs to retrieve the connector token. AWS auth uses an existing operator identity. Keep the environment and admin-token file under project-level `local/secrets/` with permissions `0600`. Copy `infra/terraform/.env.example` to `../local/secrets/nba-infra.env` (or set `INFRA_ENV` to its absolute path). Set `ADMIN_TOKEN_FILE` to an absolute private path. Use a new random token of at least 32 characters matching `[A-Za-z0-9._~-]` throughout, for example by redirecting `openssl rand -hex 32` into a new file under `umask 077`.

Set `TF_VAR_availability_zone` in that file before applying the app stack. If you let the first plan select a zone, pin the selected zone and plan again. For an existing volume, use its current zone. A change to the default subnet zone can force replacement of the protected volume.

After [first enabling versioning](https://docs.aws.amazon.com/AmazonS3/latest/userguide/manage-versioning-examples.html), let it propagate before Terraform writes state or locks. Keep `TF_STATE_KEY` consistent across stacks. Plan files are private and worktree-specific. Run apply in the same worktree that produced the reviewed plan.

Use the state bootstrap only if the state bucket does not already exist. Review each plan before applying. Run `make install-terraform` to initialize providers and plugins, then run `make tf-validate` to check both modules without cloud credentials. Docker Buildx is used only on the build machine and must be able to run `linux/arm64`. On an x86 Linux machine without native Arm support, select a Buildx `docker-container` builder with its bundled emulation. On that setup, run `docker buildx create --driver docker-container --name nba-arm` once and use `BUILDX_BUILDER=nba-arm make release`. Docker Desktop can build Arm bundles directly.

```sh
make tf-state-init && make tf-state-plan  # optional state bootstrap
make tf-state-apply               # optional, after review
# Wait 15 minutes after first enabling bucket versioning before using the S3 backend.
make tf-init && make tf-plan
make tf-apply                    # after review
make configure-secrets
make release
```

### Initialize a new league

Use a fresh private database only for the first launch. The public fixture seeds make future lottery results reproducible. After validation, replace each season seed once from the OS random source, before any scheduling or draw. Keep the resulting file private and preserve the seeds for retries, upgrades and restores.

```sh
set -eu
umask 077
scratch=$(mktemp -d /tmp/nba-opening.XXXXXXXX)
make db-fresh DB_PATH="$scratch/fixture.db" SEED_CHECK_MODE=full
private=$(mktemp -d "$(realpath ../local/secrets)/league.XXXXXXXX")
league_db="$private/league.db"
python3 - "$scratch/fixture.db" "$league_db" <<'PYTHON'
import secrets, sqlite3, sys
from contextlib import closing

with closing(sqlite3.connect(sys.argv[1])) as fixture, closing(sqlite3.connect(sys.argv[2])) as league:
    fixture.backup(league)
    with league:
        league.create_function("new_seed", 0, lambda: secrets.randbits(53))
        if league.execute("UPDATE SimSeason SET seed = new_seed()").rowcount != 3:
            raise SystemExit("Expected three opening seasons")
PYTHON
make deploy RESTORE_DB="$league_db" EXPECTED_EPOCH=none
make backup
```

Use `EXPECTED_EPOCH=none` only on an empty origin. An optional `make deploy INIT_DB=1` smoke launch creates an isolated live dataset with a real epoch and disables the connector. A keep rollout preserves isolation. To go live after the smoke launch, use the seeded `RESTORE_DB` above with `EXPECTED_EPOCH` set to the current isolated epoch.

### Upgrade and rotate credentials

For an existing deployment under the previous Terraform, capture an admin dump before reviewing any plan that replaces EC2. Rehearse startup on a private copy in a separate directory with the target backend and migrations. Verify 32 teams at `/api/teams`, the expected season at `/api/status`, and the built JS asset. A legacy database containing only team names cannot supply required abbreviations during migration. An empty migrated database also fails readiness. Keep the original origin and dump until a reviewed conversion or an explicitly approved fresh start passes these checks. Apply `stop_instance_before_detaching` in a separate plan before replacing an existing instance. Before a planned replacement of the new origin, stop the tunnel and writer, flush replication, and verify a standalone snapshot through SSM before detaching the EBS volume. Verify the filesystem is unmounted or the instance has stopped before detaching. Verify the copy and send it into the first deploy with `RESTORE_DB` below. For a first deploy, allow time for SSM to register. For a local x86-64 bundle use `make release PLATFORM=linux/amd64`. If `TF_VAR_alert_email` is set, confirm the SNS subscription and run `make check-alerts` after deployment and again after any address change. This takes a real nightly backup and verifies both CloudWatch heartbeats and alarms.

`make configure-secrets` uses the Cloudflare API to look up the connector token and pipes both tokens into AWS Parameter Store as SecureStrings. They go to systemd credential files on the host. Terraform state, instance user data, SSM command parameters and release archives carry no token values. `TF_VAR_aws_account_id` identifies the state bucket account as well as the application account. Each successful apply publishes the desired host environment and secret prefix. Rollouts apply the environment atomically through SSM. Use `make configure-host` after a config-only apply. For a change that a running service reads at startup, follow that command with a rollout to restart the services. The root-run deployment helper reads only the two named parameters using the instance role. The application itself runs unprivileged with network access limited to loopback.

`make configure-secrets` republishes existing values. For rotation, schedule a maintenance window and prepare the current bundle.

1. For admin rotation, generate a new random token into a new private file and update `ADMIN_TOKEN_FILE`. For connector rotation, [rotate the tunnel token at Cloudflare](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/configure-tunnels/remote-tunnel-permissions/). Disconnect existing replicas too if compromise is suspected.
2. Run `make configure-secrets` and deploy the current bundle. If either parameter write fails, rerun the complete synchronization successfully before deploying. Changing Parameter Store alone leaves running services on their prior credentials.
3. Verify connector readiness, successful authentication with the new admin credential and a 401 for the old one after admin rotation. Keep access restricted if cutover fails. Rollback can reactivate an old admin credential, and a revoked connector token can prevent the previous tunnel from reconnecting.

Apply the reviewed Terraform plan once before upgrading an older stack to publish the host settings and install the alarm configuration. For later releases, use `make release && make deploy`. S3 stages the checksummed bundle and SSM installs it without SSH. The rollout pauses the tunnel, stops the writer and flushes Litestream, and snapshots the last database to S3. Migrations run against a clone with a new replication epoch. The rollout verifies the seeded league and its Vite asset, fetches an authenticated loopback dump, and compares a Litestream restore to the candidate database. It uploads a standalone checkpoint and checks the connector’s local readiness. League Office access resumes after the commit record is durable and the active admin credential is loaded. Before the completion receipt is written, recovery attempts to restart the previous dataset, release and credentials if available. After that point it retries the committed candidate. Either path can leave maintenance enabled. Expect a short origin outage during this single-instance rollout. Large database copies, slow downloads or migrations lengthen it. Upgrade the AL2023 packages during a maintenance window using SSM. Terraform uses the latest AMI lookup for deliberate replacement.

First-live checks include SSM registration, Cloudflare Tunnel readiness at `http://127.0.0.1:20241/ready` from the host, repeated browser GETs for `CF-Cache-Status: HIT` on JS and teams within five seconds, conditional teams GET yielding 304, and an authorized admin dump with `Cache-Control: private, no-store`. Run and restore an S3 backup before opening to delegates. If you enable Bot Fight Mode, use an [SSM port-forwarding session](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-sessions-start.html) from a workstation with the Session Manager plugin, and run `make db-dump APP_URL=http://127.0.0.1:18080` in a second shell with the origin's admin token.

```sh
source "${INFRA_ENV:-../local/secrets/nba-infra.env}"
test "$(aws sts get-caller-identity --region "$TF_VAR_aws_region" --query Account --output text)" = "$TF_VAR_aws_account_id" || exit 1
aws ssm start-session --region "$TF_VAR_aws_region" --target "$(terraform -chdir=infra/terraform output -raw instance_id)" \
  --document-name AWS-StartPortForwardingSession --parameters '{"portNumber":["8080"],"localPortNumber":["18080"]}'
```

When changing tunnel egress, refresh both global regions from the [Cloudflare firewall list](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/configure-tunnels/tunnel-with-firewall/) and check readiness over both QUIC and HTTP/2. Verify anonymous homepage cache hits, expiry and freshness after writes. Review credits and the venue’s shared egress IP behavior with the actual frontend before conference day.

## Backup and recovery

SQLite uses WAL and is stored on its own encrypted, persistent EBS volume. Litestream streams changes to the private, versioned S3 bucket every five seconds. The target disk-loss RPO is seconds while replication is healthy. If replication is offline, the last independently verified S3 snapshot is the fallback. A nightly systemd timer takes a consistent online `.backup`, runs SQLite `quick_check` and uploads it, with a 90-day retention policy. Releases expire after seven days and noncurrent object versions after seven days. The origin cannot delete snapshots or prior object versions. Litestream manages its own compaction and seven-day snapshot retention while active. Keep earlier replica prefixes for the conference, then remove retired prefixes after verifying current restore points. CloudWatch can alert on missed nightly uploads, missing successful five-minute replica flush probes, and low CPU credits. The nightly alarm uses hourly buckets and gives an approximate window. Manual uploads leave the nightly heartbeat unchanged.

```sh
make backup
make restore BACKUP=snapshots/EXACT-KEY.db OUT=/absolute/project/local/secrets/recovered.db
```

The default restore writes under `../local/secrets/restores/` and chooses the latest manual, nightly, predeploy or committed checkpoint. Failed, provisional and isolated snapshots require an explicit key. Choose a fresh destination without SQLite sidecars or a prior companion. For incident recovery, choose an explicit known-good key and verify the league state before deploying. SQLite integrity checks alone cannot establish that a candidate served the conference.

Restore verifies the matching archive when available. Keep `recovered.db.undo.tar.gz` alongside `recovered.db`, including the `.db` in both filenames. Check for the archive before cutover if Undo matters. Replica-only restores, admin dumps and standalone snapshots without companions lose links to unavailable checkpoints. Normal updates preserve available Undo files on EBS. To recover onto the host, deploy a bundle containing at least the migrations already present in the snapshot. Use a standalone backup or a closed, checkpointed SQLite file for `RESTORE_DB`. Stop conference writes before a recovery to a prior point in time. Capture the current state if it is still readable.

```sh
make deploy RESTORE_DB=/absolute/project/local/secrets/recovered.db EXPECTED_EPOCH=CURRENT-EPOCH-UUID
make deploy RESTORE_REPLICA=BACKUP-EPOCH-UUID EXPECTED_EPOCH=CURRENT-EPOCH-UUID
```

Use the replica epoch reported by the last good deployment if the host or disk is lost. Find epochs in S3 under `replica/` if the deploy log is unavailable. For a rewind of a still-active epoch, first make a backup and restore from a separately downloaded Litestream copy or select a known snapshot. The restored database is cut over as a new epoch, preserving older recovery points. If only the EC2 instance is lost, replace it in the existing AZ and run `make deploy` with the retained volume attached. For a retained-volume boot, the site recovers the league from the existing database. Use `EXPECTED_EPOCH=none` when restoring onto an empty volume.

If SSM polling is interrupted, use the printed **SSM command** UUID with `get-command-invocation` to check its status. Wait for termination before retrying. Reuse the separate **Deployment ID** UUID as `DEPLOY_ID` with the same bundle, restore source and expected epoch. A successful duplicate returns the original epoch. The expected epoch prevents replaying a historical database over a newer deployment. An interrupted first launch requires the original seed, replica, or isolated init option.

Inspect failures with `journalctl -u nba-app -u nba-tunnel -u nba-replica -u nba-backup -u nba-replica-probe` through SSM. Use `readlink /var/lib/nba-sim/live` to locate the active dataset. A retained `rollout` record signals an incomplete cutover. Check `/var/lib/nba-sim/completed/<deployment-id>` on the host. With a receipt the next deploy first attempts to finish restarting the committed candidate. Without one it attempts rollback. If restart fails, keep the gate closed and inspect service logs. For a failed precommit rollback, an explicit verified restore with the prior epoch can replace the incomplete rollout. Retention keeps the live and previous datasets and deletes older local generations once their off-instance checkpoint is verified. Unreadable datasets and those without a confirmed checkpoint stay available for investigation.

### Expand the retained volume

Take and verify a backup, then increase `data_volume_gb` and apply the reviewed Terraform plan. Wait until AWS reports the volume modification as `optimizing` or `completed`. Run `make resize-data` to verify the mounted volume identity, extend its whole-device ext4 filesystem, and print its new capacity. [AWS EBS resize procedure](https://docs.aws.amazon.com/ebs/latest/userguide/recognize-expanded-volume-linux.html)

### Recover in another Availability Zone

Stop conference writes and confirm the latest recoverable S3 key or epoch. Record the old volume ID, AZ and size from state. In the recovery config, add an `aws_ebs_volume.retained_incident` with those original attributes and `prevent_destroy = true`. Back up the state into `local/secrets/`, then move the old state address to the retained resource with `terraform -chdir=infra/terraform state mv aws_ebs_volume.sqlite aws_ebs_volume.retained_incident`. Keep the `aws_ebs_volume.sqlite` declaration for the new volume. Set `availability_zone` to the recovery AZ. Review a plan that retains the old volume and creates a new origin, volume and attachment in the recovery AZ. If the old origin cannot terminate, first fence it from both public traffic and writes. Preserve its instance, attachment, subnet and route association at separate incident resource addresses. The original subnet occupies the entire IPv4 range. Associate a nonoverlapping secondary IPv4 CIDR with the VPC and assign the recovery subnet addresses from it, with a different IPv6 subnet index. Create a separate route association, instance and attachment. Reject any plan that needs the incident subnet or volume to disappear before recovery.

Apply the reviewed recovery plan, wait for the new origin to register with SSM, and run `make configure-secrets`. Deploy the verified snapshot or replica with `EXPECTED_EPOCH=none`. Check the public connector and a successful `nba-replica-probe`, then create and independently restore a fresh S3 checkpoint. Retire the old infrastructure only after these checks and after confirming the old volume is no longer needed.

## Historical local verification

These measurements were first recorded in `bd1abcc`. The exact tested revision and ApacheBench HTTP status breakdown were not recorded. On a Ryzen AI 5 340 x86-64 development machine, the origin ran under a systemd cgroup with a 20% single-core CPU quota and 640 MiB memory ceiling. A disposable WAL database used the rebased league schema, 32 seeded teams and 1,312 fixture games, including 16 unrevealed finals. The app served the built Vite health-screen frontend. Requests went directly to the origin.

| 2026-12-11 test | Result |
| --- | --- |
| 25 s mixed workload with 100 clients browsing teams, HTML and JS at ~1 req/s each, plus 60 bot clients at ~4 req/s each | 2,500/2,500 public responses were 200. Public p50/p95/p99 were 4.59/17.97/109.13 ms. 6,000 bot requests produced 2,000 public 200s on query variants, 2,000 unknown-route 404s, 1,970 rate-limited 429s and 30 bad-auth 401s. Origin CPU time was 0.78 s over 25 s, about 0.031 vCPU, and peak cgroup memory was ~28 MiB. |
| ApacheBench, `ab -k -c 100 -t 15 -n 1000000` against `/api/teams` | 89,519 completions including possible HTTP errors, 5,962 completions/s, p95 68 ms and p99 76 ms. The server closed HTTP/1.0 connections, so the test also exercised connection churn. |

The origin smoke test verified the public win count excluded all 16 unrevealed finals. It also checked ETag revalidation, the static cache headers, both admin rate limits and SQLite integrity of the HTTP dump. Litestream forced a live WAL sync to a local S3-compatible server, restored at transaction 2 and matched all 32 teams including a write after replication started. The x86-64 release bundle also started in an Amazon Linux 2023 container and served the built frontend and API. A local rollout harness exercised first deployment, a normal update, rollback after a migration error, standalone database recovery, and the nightly backup command with a distinct unprivileged app user. The harness did not exercise a League Office checkpoint after cutover. The database and WAL sidecars remained writable by that app user. It used the real backend and Litestream with a local S3-compatible store and simulated SSM, mounts, and systemd.

The CI fixture in `infra/tests/rollout.sh` exercises connector failure, interrupted rollouts, and HTTP rollback across releases and checkpoint restores with the real app, Litestream, and an S3 emulator.

These results cannot establish current successful read capacity. Rehearse on Graviton using the production site, populated box scores, standings, schedule, draft and projector polling, simulation writes and background traffic over shared venue Wi-Fi. Record the revision, status counts (including 429s), successful request rate and latency percentiles by route. The AWS and Cloudflare plan was checked locally without provisioning either service. Live endpoint reachability, cache hit rate, backup upload and actual conference data scale require verification on the deployed stack.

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
