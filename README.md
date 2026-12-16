# FinCore Systems – Puppet Enterprise Capstone

## Enterprise Configuration Management and Infrastructure Automation

This repository contains the Puppet control-repository code developed for the **FinCore Systems** Puppet Enterprise capstone. The project demonstrates centralized Linux configuration management, Git-based code deployment, Hiera data separation, encrypted configuration data, database and web-tier automation, HAProxy configuration, PuppetDB exported resources, custom facts, and repeatable catalog application.

> **Lab scope:** The implementation was built and validated using two virtual machines. The Ubuntu agent is a combined application host running PostgreSQL, Apache HTTP Server, and HAProxy. This is a lab demonstration, not a multi-node production topology.

---

## 1. Project objectives

- Manage Linux configuration centrally with Puppet Enterprise.
- Store Puppet code in Git and deploy the `development` environment using Code Manager.
- Separate configuration data from manifests using Hiera v5.
- Protect sensitive Hiera values using `hiera-eyaml`.
- Automate PostgreSQL-related configuration and scheduled database backups.
- Configure Apache and deploy a FinCore virtual host using an EPP template.
- Configure HAProxy to forward HTTP traffic to Apache.
- Demonstrate PuppetDB storage and querying of an exported HAProxy backend resource.
- Use a custom Facter fact and a roles-and-profiles structure.
- Validate Puppet syntax and demonstrate repeat-run idempotency.

## 2. Lab architecture

| Component | Host / address | Operating system | Responsibility |
|---|---|---|---|
| Puppet Primary | `puppet.fincore.internal` / `10.0.0.4` | Rocky Linux 9 | Puppet Enterprise 2026.0.3, Puppet Server, PuppetDB, Code Manager and control-repository deployment |
| Managed application host | `ubuntu-agent-01.fincore.internal` / `10.0.0.5` | Ubuntu 22.04 | Puppet agent, PostgreSQL, Apache and HAProxy |

### Application request flow

```text
Client
  |
  | HTTP :8080
  v
HAProxy (10.0.0.5:8080)
  |
  | forwards to :80
  v
Apache HTTP Server (Ubuntu agent)
  |
  v
FinCore application page
```

The Puppet agent requests its catalog from the Puppet Primary over TCP port `8140`.

**Topology limitation:** HAProxy and Apache run on the same Ubuntu VM. The lab verifies proxy-to-web-server routing, but it does not demonstrate load distribution across multiple independent web servers.

## 3. Repository structure

The repository includes the control-repository components used by this implementation. Confirm the current branch contents for the authoritative file list.

```text
fincore-puppet-control/
├── Puppetfile
├── site.pp
├── hiera.yaml
├── data/
│   ├── common.yaml
│   └── nodes/
│       └── ubuntu-agent-01.fincore.internal.eyaml
└── site/
    ├── profile/
    │   ├── manifests/
    │   │   ├── base.pp
    │   │   ├── database.pp
    │   │   ├── webserver.pp
    │   │   └── loadbalancer.pp
    │   ├── files/
    │   │   └── fincore-postgres-backup.sh
    │   ├── templates/
    │   │   └── vhost.conf.epp
    │   └── lib/
    │       └── facter/
    │           └── fincore_role.rb
    └── role/
        └── manifests/
            ├── web_server.pp
            ├── db_server.pp
            ├── load_balancer.pp
            └── fincore_stack.pp
```

The tree above is a guide to the implementation discussed in the project documentation. The checked-in repository is the source of truth; some files or directories may differ as the project evolves.

## 4. Technologies used

- Puppet Enterprise 2026.0.3
- Puppet Agent
- PuppetDB
- Code Manager and File Sync
- Git and a `development` branch
- Hiera v5
- `hiera-eyaml`
- Puppet DSL and EPP templates
- PostgreSQL
- Apache HTTP Server
- HAProxy
- Ruby / Facter
- Bash and cron

## 5. Implemented capabilities

### 5.1 Puppet Enterprise and agent management

- Provisioned a Rocky Linux 9 Puppet Primary.
- Installed Puppet Enterprise 2026.0.3.
- Enrolled an Ubuntu 22.04 Puppet agent.
- Configured and used the `development` environment.
- Applied catalogs from the Puppet Primary.

Agent command:

```bash
sudo /opt/puppetlabs/bin/puppet agent -t --environment development
```

### 5.2 Git-based code deployment

Puppet code is maintained in the `fincore-puppet-control` Git repository. Code Manager deploys the development environment.

```bash
cd ~/fincore-puppet-control
git status
git add <changed-files>
git commit -m "Describe the Puppet change"
git push origin development
sudo /opt/puppetlabs/bin/puppet code deploy development --wait
```

Replace `<changed-files>` with the actual paths being committed.

### 5.3 Hiera and encrypted data

- Configured a Hiera v5 hierarchy for common, environment, operating-system and node-specific data.
- Used an EYAML node data file for the application database password.
- Configured EYAML PKCS#7 key files on the Puppet Primary.

Sensitive data and private keys must not be committed in plaintext. Never publish the EYAML private key, Puppet Access tokens, or decrypted credentials.

### 5.4 Base configuration and SSH hardening

The base configuration work includes common operating-system settings such as timezone, NTP, MOTD and SSH hardening. The SSH baseline included disabling root login and password authentication, enabling public-key authentication, disabling empty passwords and X11 forwarding, and reducing `MaxAuthTries`.

### 5.5 PostgreSQL and backups

The existing PostgreSQL installation and `fincore` database were preserved. Puppet manages database-related resources, application role configuration, backup directory, backup script and a daily cron schedule.

Backup script path:

```text
/usr/local/sbin/fincore-postgres-backup.sh
```

Backup directory:

```text
/var/backups/postgresql
```

The script creates timestamped compressed SQL dumps and removes matching backups older than seven days. The configured daily cron schedule is 02:05.

### 5.6 Apache and EPP virtual host

Puppet manages Apache package/service state, the FinCore document root and application page, and the FinCore virtual-host configuration rendered using an EPP template.

Application endpoint through HAProxy:

```text
http://10.0.0.5:8080
```

Expected page content:

```html
<h1>Welcome to FinCore Systems</h1>
<p>Managed by Puppet Enterprise.</p>
```

The Ubuntu default Apache site was disabled so the FinCore virtual host would serve the tested request.

### 5.7 HAProxy and exported resources

HAProxy listens on `10.0.0.5:8080` and forwards requests to Apache on port `80`. The webserver profile declares an exported `haproxy::balancermember`, and the load-balancer profile collects exported backend resources.

The implementation was verified by querying PuppetDB for the exported resource.

### 5.8 PuppetDB

PuppetDB was enabled as the Puppet Server storeconfigs backend. The following query returned the exported HAProxy backend resource:

```bash
sudo /opt/puppetlabs/bin/puppet query \
'resources[certname, type, title] { type = "Haproxy::Balancermember" }'
```

The returned resource was associated with:

```text
certname: ubuntu-agent-01.fincore.internal
type:     Haproxy::Balancermember
title:    fincore-web-ubuntu-agent-01.fincore.internal
```

### 5.9 Custom Facter fact

A custom Ruby fact named `fincore_role` was added under the profile module's Facter plugin directory. It derives a role label from the node hostname.

Verify it on the agent with:

```bash
sudo /opt/puppetlabs/bin/facter -p fincore_role
```

The Ubuntu agent returned `application`.

### 5.10 Roles and profiles

The repository contains individual role classes for web server, database and load balancer responsibilities. Because the lab uses one combined Ubuntu application host, a `role::fincore_stack` role applies the base, database, webserver and load-balancer profiles to that node.

## 6. Deployment and validation

### Deploy the development environment

Run on the Puppet Primary:

```bash
cd ~/fincore-puppet-control
sudo /opt/puppetlabs/bin/puppet code deploy development --wait
```

### Validate Puppet manifests

Run on the Puppet Primary from the control repository:

```bash
find site -name '*.pp' -print0 | \
  xargs -0 -n1 sudo /opt/puppetlabs/bin/puppet parser validate

sudo /opt/puppetlabs/bin/puppet parser validate site.pp
```

No output from these parser commands indicates that no parser errors were reported.

### Apply the catalog

Run on the Ubuntu agent:

```bash
sudo /opt/puppetlabs/bin/puppet agent -t --environment development
```

### Validate HAProxy and application response

Run on the Ubuntu agent:

```bash
sudo haproxy -c -f /etc/haproxy/haproxy.cfg
sudo systemctl is-active haproxy
sudo systemctl is-active apache2
curl -i http://10.0.0.5:8080
```

### Recorded validation evidence

The project work record includes:

- Code Manager deployment **#23** completed successfully.
- PuppetDB returned the exported `Haproxy::Balancermember` resource.
- Puppet parser validation completed without reported errors.
- The agent compiled and applied the development catalog.
- A repeat agent run completed in approximately `0.66` seconds without reporting resource changes.
- A request to `http://10.0.0.5:8080` returned HTTP `200 OK` and the FinCore application HTML.
- HAProxy configuration validation reported that the configuration file was valid.
- A manual PostgreSQL backup run generated a compressed backup file.

## 7. Known limitations and future enhancements

This repository documents a two-VM learning lab. The following items were not demonstrated as complete against the full capstone specification and should not be represented as finished:

1. Separate staging and production environments with their own deployment and validation evidence.
2. A reusable `profile::webserver::vhost` defined type creating multiple independent virtual hosts.
3. Explicit demonstrations of Hiera `first`, `unique` and `deep` merge behavior, including `puppet lookup --explain`.
4. A separate external structured fact and a compliance-posture fact.
5. A multi-node test where a newly added web node is automatically registered in a separate load balancer through PuppetDB exported resources.
6. `puppet-lint` validation with zero warnings.
7. Deliberate configuration-drift and stopped-service tests proving automatic remediation.
8. A final review of strict role/profile separation and typed EPP parameters.

The current HAProxy demonstration has one backend on the same Ubuntu VM as Apache. It validates the configuration and request path, but it is not a multi-server load-balancing cluster.

## 8. Security notes

- Do not commit EYAML private keys, access tokens, passwords or decrypted secret values.
- Keep sensitive values encrypted in Hiera and restrict access to the private EYAML key.
- A database application password was exposed in a prior troubleshooting notice during the lab. Rotate that credential before production reuse.
- Redact secrets from screenshots, logs and submitted documentation.
- Review firewall rules and management access restrictions before using this design outside the lab.

## 9. Project summary

The FinCore Systems capstone demonstrates a working Puppet Enterprise configuration-management workflow using a Rocky Linux 9 Puppet Primary and an Ubuntu 22.04 managed application host. The implementation covers Git-based deployment, Hiera and EYAML, base configuration, PostgreSQL automation and backups, Apache/EPP configuration, HAProxy routing, PuppetDB exported resources, a custom Facter fact, roles and profiles, parser validation and repeat-run idempotency.

The implementation is suitable for demonstration as a working two-VM capstone, with the limitations and remaining enhancements above disclosed clearly.
