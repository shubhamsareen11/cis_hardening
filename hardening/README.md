# CIS Level 1 Hardening for Ubuntu 24.04 LTS

This repository contains a modular hardening script `cis_level1_hardening.sh` that applies key CIS Level 1 recommendations for Ubuntu 24.04 LTS. It creates backups of modified files and logs all actions for auditing.

## Important Warnings
- The firewall defaults to deny all outgoing traffic. You must explicitly allow required egress for your workloads (e.g., package mirrors, APIs).
- SSH is configured for IPv4 only by default. Adjust if you need IPv6 access.
- GRUB bootloader gains a password set to a known placeholder. Change it immediately after running.
- Some changes (mounts, kernel params) require a reboot to fully take effect.

### Enabling/Disabling Exceptions
To customize these exceptions:
1. **Enable an exception**: Uncomment the relevant lines in the script
2. **Disable an exception**: Comment out the relevant lines
3. **Modify values**: Adjust the parameters as needed for your environment

## Prerequisites
- Run as root: `sudo -i` or prefix with `sudo`
- Fresh backups or snapshots recommended
- Internet access for package installation

## Usage
```bash
sudo ./cis_level1_hardening.sh
```
The script will:
- Create a timestamped backup directory at `/root/cis_hardening_backup_<timestamp>`
- Write logs to `/var/log/cis_hardening_<timestamp>.log`

## Module-by-Module Changes

1) Initial Setup
- Updates APT package lists
- Installs required tools: `auditd`, `audispd-plugins`, `aide`, `libpam-pwquality`, `cracklib-runtime`

2) Filesystem Configuration
- Blacklists legacy/unused filesystems via `modprobe.d`: `cramfs`, `freevxfs`, `jffs2`, `hfs`, `hfsplus`, `squashfs`, `udf`, and limits `vfat`

3) /tmp Partition
- Creates a `systemd` mount unit to mount `/tmp` as `tmpfs` with `mode=1777,strictatime,noexec,nodev,nosuid`

4) /var/tmp Handling
- Bind-mounts `/var/tmp` to `/tmp` for consistent protections

5) /dev/shm Options
- Ensures `/dev/shm` is mounted with `noexec,nodev,nosuid` in `/etc/fstab`

6) USB Storage
- Disables `usb-storage` module to prevent mass storage mounting

7) Automatic Security Updates
- Installs and configures `unattended-upgrades`
- Allowed origins include distro security and updates channels
- Enables daily unattended upgrades

8) Sudo Configuration
- Ensures sudo actions are logged to `/var/log/sudo.log`
- Keeps secure defaults like `!visiblepw` and `env_reset`

9) AIDE (File Integrity)
- **Utility Server Exception**: AIDE database initialization is commented out by default for performance
- Sets a weekly check in `/etc/cron.weekly/aide` instead of daily

10) Bootloader (GRUB)
- Creates a GRUB superuser (`root`) and sets a password (placeholder)
- Runs `update-grub`
  - Action required: Change the GRUB password immediately after hardening

11) Process Hardening
- Disables setuid core dumps: `fs.suid_dumpable=0`
- Enables ASLR: `kernel.randomize_va_space=2`

12) Network Kernel Parameters
- Disables IPv4 source routing, ICMP redirects, and enforces reverse path filtering
- Logs martians, enables TCP SYN cookies
- **Utility Server Exception**: IPv6 Router Advertisements are enabled (`accept_ra = 1`) for better connectivity

13) Firewall (UFW)
- Resets to defaults and sets:
  - `deny incoming`, `deny outgoing`, `deny routed`
- Allows essential egress:
  - DNS `53/udp` and `53/tcp`, HTTP `80/tcp`, HTTPS `443/tcp`, NTP `123/udp`
- **Utility Server Exception**: Additional egress ports for email, Git, FTP, web services, and databases
- Allows SSH ingress on `22/tcp` (adjust as needed)

14) Logging and Auditing
- Backs up and prepares `rsyslog` for optional remote forwarding (commented example)
- Sets restrictive permissions on common log files
- Configures `auditd` rotation and actions
- Installs a comprehensive CIS-aligned `auditd` rule set under `/etc/audit/rules.d/cis.rules`
- **Utility Server Exception**: File access monitoring rules are commented out for performance

15) SSH Hardening
- Protocol 2, strong ciphers/MACs/KEXs
- **Utility Server Exception**: `AddressFamily any` (supports both IPv4 and IPv6), `MaxSessions 20`, enables `AllowAgentForwarding` and `AllowTcpForwarding`
- Disables root login, password auth, empty passwords, and unused auth methods
- Tightens idle/keepalive settings
- Sets a login banner at `/etc/issue.net`

16) systemd-journald
- Configures persistent storage, compression, sealing, size/rotation limits, rate limiting
- **Utility Server Exception**: Reduced storage limits (SystemMaxUse: 500M, MaxRetentionSec: 1week) for storage-constrained systems
- Forwards to syslog, sets directory and file permissions, restarts and validates service

17) PAM and Password Policies
- **Utility Server Exception**: Relaxed password requirements (minlen: 8, minclass: 2, maxrepeat: 3, difok: 4) for utility accounts
- Moves from deprecated `pam_tally2` to `pam_faillock` with preauth/authfail rules (deny=5, unlock=900s)

18) Users and Groups
- Sets password aging in `login.defs` (max 365, min 1, warn 7)
- Sets default `UMASK 027`
- Enforces shell inactivity timeout `TMOUT=900`
- Restricts home directory permissions to `750`

19) File Permissions
- Applies ownership and mode on sensitive account files (`/etc/passwd`, `shadow`, `group`, `gshadow` and backups)
- Secures cron directories and files
- Removes world-writable on files across local filesystem

20) Services
- Disables a set of non-essential network services if enabled (e.g., `avahi-daemon`, `cups`, `bind9`, `vsftpd`, etc.)
- Ensures essential services start at boot: `auditd`, `rsyslog`, `cron`, `ufw`

21) Final Configuration
- Updates `mlocate` database (if present)
- Regenerates SSH host keys and sets correct permissions
- Restarts key services: `rsyslog`, `auditd`, `sshd`

## Backups and Rollback
- Backups are stored in: `/root/cis_hardening_backup_<timestamp>`
- Modified original files are copied prior to changes; restore manually if needed

## Post-Run Checklist
- Reboot the system to ensure mount and kernel parameters are fully applied
- Change GRUB password (set by script to a known placeholder)
- Verify SSH access before ending the session; adjust port and IPv6 settings if required
- Review and adjust UFW egress rules for your environment (package mirrors, APIs, mail, Git, etc.)
- **For Utility Servers**: Review commented exceptions and enable/disable as needed for your specific use case

## Compatibility Notes
- Service names may vary by flavor; validate presence (e.g., `nfs-server` vs `nfs-kernel-server`)
- If you require IPv6 SSH access, change `AddressFamily` or add a v6 rule in your firewall

## Logs
- Script log: `/var/log/cis_hardening_<timestamp>.log`
- Sudo log: `/var/log/sudo.log`
- Audit logs: `/var/log/audit/`

## License
See `LICENSE` for details.
