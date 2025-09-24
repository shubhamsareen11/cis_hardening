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
cd /home/ubuntu
vi cis_level1_hardening.sh
sudo chmod 700 cis_level1_hardening.sh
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
- Prevents loading of the above mentioned kernel mmodules, by instead running the command `/bin/true` via the `modprobe` utility

3) /tmp Partition
- Creates a `systemd` mount unit to mount `/tmp` as `tmpfs` filesystem with `mode=1777,strictatime,noexec,nodev,nosuid`
- Configuration for `/tmp` directory in written at the mount point `/etc/systemd/system/tmp.mount`
- `What=tmpfs`: Specifies that the filesystem type is tmpfs, which means it will exist in RAM (volatile memory) instead of on the physical hard drive.
- `Where=/tmp`: Sets the mount point to the /tmp directory.
- `mode=1777`: Sets standard permissions for /tmp, including the "sticky bit" (1), which prevents users from deleting files they don't own.
- `strictatime`: Enforces accurate tracking of file access times.
- `noexec`: Prevents any program from being executed from within `/tmp`. This serves as a security enhancement to stop an attack where a malicious bainary could be placed here and executed by an attacker.
- `nodev`: Prevents the creation of device files, which could be used maliciously to try and access system hardware.
- `nosuid`: Prevents SUID/SGID bits from taking effect, stopping programs from gaining elevated (root) privileges.
- `size=2G`: Limits the size of the RAM-based filesystem to 2 GB, preventing it from consuming all available system memory.

4) /var/tmp Handling
- Bind-mounts `/var/tmp` to `/tmp` for consistent protections
- Both locations share the same underlying storage and security standards, so any security rules applied to `/tmp` are also enforced on any files written to `/var/tmp`
- `systemd` mount unit is being used to mount `/var/tmp`

5) /dev/shm Options
- Ensures that the `/dev/shm` shared memory filesystem is mounted with `noexec,nodev,nosuid` in `/etc/fstab`.
- This filesystem can be used by different processes to exchange data quickly through RAM. Since it's often world-writable (any user can write to it), it can be a target for attackers.

6) USB Storage
- Disables `usb-storage` module to prevent mass storage mounting

7) Automatic Security Updates
- Installs and configures `unattended-upgrades` which is a tool that enables the system to upgrade itself automatically
- Allowed origins include official and trusted sources, such as the main distro security and updates channels
- Enables daily unattended upgrades
- Refresh the list of available packages once every day and also run the unattended upgrade process once every day

8) Sudo Configuration
- Ensures sudo actions are logged to `/var/log/sudo.log`
- Keeps secure defaults like `!visiblepw` (password should be required for sudo and no visual feedback like asterisks should be given) and `env_reset` (resets the user's env variables to a safe, minimal set before running a command, to prevent potentially malicious variables from the user's session from influencing the privileged command's execution)

9) AIDE (File Integrity)
- AIDE is a Host-based Intrusion Detection System (HIDS).
- It creates a "snapshot" or a baseline database of the system's critical files, recording details like permissions, modification times, and cryptographic hashes (like SHA256).
- It can then periodically compare the current state of the files against this trusted baseline.
- If any file has been changed, added, or deleted, AIDE will report it.
- This is crucial for detecting rootkits, trojans, or unauthorized modifications.
- **Utility Server Exception**: AIDE database initialization is commented out by default for performance
- Sets a weekly check in `/etc/cron.weekly/aide` instead of daily

10) Bootloader (GRUB)
- **Utility Server Exception**:
  - The entire GRUB Bootloader step is skipped on the AWS EC2 instance because it uses a paravirtualized boot process where the hypervisor loads the kernel
  - This process is designed to protect a physical machine from someone with a keyboard and monitor
  - In the headless EC2 environment, these settings conflict with the hypervisor's automated boot process, causing the boot to fail silently
- Creates a GRUB superuser (`root`) and sets a password (placeholder)
- Runs `update-grub`
  - Action required: Change the GRUB password immediately after hardening
- Without a bootloader password, anyone who can restart the server can:
  - Edit Boot Entries by modifying the kernel boot parameters.
  - Gain Root Access: Add `init=/bin/bash` to the kernel parameters to boot directly into a root shell without a password, giving them complete control over the system.
  - Access GRUB Command Line: This can be used to inspect the disk and boot alternative operating systems.

11) Process Hardening
- Sets size of core dump file to `0` for all users.
  - Disabling this prevents potentially sensitive information (like passwords or keys) from being written to disk, as part of the memory snapshot file created for a program when it crashes.
- Disables setuid core dumps: `fs.suid_dumpable=0`, which prevents programs running with elevated privileges (setuid programs) from creating a core dump
- Enables ASLR (Address Space Layout Randomization): `kernel.randomize_va_space=2`.
  - ASLR randomly arranges the memory address locations of key areas of a process, such as the executable, stack, and heap.
  - This can help thwart exploits like buffer overflows.

12) Network Kernel Parameters
- Disables IPv4 source routing, ICMP redirects, and enforces RP (Reverse Path) filtering which serves as an anti-spoofing measure, where the kernel checks if a packet received on an interface could have originated from its source IP address.
- Logs martians (packets with impossible or unroutable source addresses)
- Ignore ICMP Broadcasts to prevent the server from responding to broadcast pings, which stops it from being used as an amplifier in a Smurf DDoS attack
- Enables TCP SYN cookies to prevent SYN flood attacks, where an attacker could overwhelm a server with connection requests
- **Utility Server Exception**:
  - IPv6 Router Advertisements are enabled (`accept_ra = 1`) for better connectivity
  - Relaxed RP Filter restrictions (`net.ipv4.conf.all.rp_filter = 0`) as in AWS EC2, a legitimate reply from the network (like a DHCP response) might not follow a path that the instance's kernel considers "correct."
  - The strict `rp_filter` can then incorrectly identify this legitimate traffic as spoofed and drop the packet, preventing the instance from getting its IP address.

13) Uncomplicated Firewall (UFW)
- Resets to defaults and sets:
  - `deny incoming`, `deny outgoing`, `deny routed`
- Allows essential egress:
  - DNS `53/udp` and `53/tcp`, HTTP `80/tcp`, HTTPS `443/tcp`, NTP `123/udp`
- Performs egress filtering to:
  - Prevent a compromised machine from connecting to a C2 server
  - Lateral movement of malware to other machines in the local network
  - Exfiltrating stolen data to an attacker's machine
- **Utility Server Exception**: Additional egress ports for email, Git, FTP, web services, and databases
  - Alows all outgoing traffic required for AWS EC2 Hypervisor ARP requests `default allow outgoing`
  - Allows SSH ingress on `22/tcp` for login and server maintenance
  - Allows ingress traffic to OpenObserve UI on `5080/tcp`
  - Allows DHCP Client egress and ingress traffic required for AWS EC2 on `out 67/udp` and `in 68/udp`
  
14) Logging and Auditing
- Backs up and prepares `rsyslog` for optional remote forwarding (commented example)
- Sets restrictive permissions on common log files like `var/log/messages`, `var/log/secure` etc. allowing only the root user and members of the adm group to read the logs, preventing regular users from accessing potentially sensitive information.
- Configures `auditd` rotation and actions:
  - `max_log_file = 100`: Rotates audit logs after they reach 100 MB.
  - `max_log_file_action = keep_logs`: Ensures old log files are kept, preserving the audit trail.
  - `space_left_action = email`: Notifies an administrator via email if disk space for logs is running low.
  - `admin_space_left_action = email`: If the disk becomes critically low on space, the administrator will be notified via email. 
  - **Utility Server Exception**: System availability is prioritized over the integrity of the audit trail, so admin_space_left_action is set to `email` instead of `halt`.
- Installs a comprehensive CIS-aligned `auditd` rule set under `/etc/audit/rules.d/cis.rules`
- Audit rules have been configured to record a wide range of actions including:
  - **Changes to System Time**: Detects if someone is trying to alter timestamps to cover their tracks.
  - **Changes to User/Group Info**: Logs any modification to files like /etc/passwd and /etc/shadow.
  - **Changes to Network Configuration**: Watches for modifications to /etc/hosts or the system's hostname.
  - **Login/Logout Events**: Records all successful and failed login attempts.
  - **Permission Changes**: Logs every use of chmod (permission change) and chown (ownership change) by users.
  - **Use of Privileged Commands**: Creates an entry every time a user runs a sensitive command (e.g., mount, passwd, chsh).
  - **Kernel Module Changes**: Records when kernel modules are loaded (insmod) or unloaded (rmmod).
  - **Immutable Rules**: This rule `-e 2`, makes the audit configuration immutable, i.e. The rules cannot be changed or disabled until the system is rebooted, preventing an attacker from turning off the auditing.
- **Utility Server Exception**: File access monitoring rules are commented out for performance

15) SSH Hardening
- Protocol 2, strong ciphers/MACs/KEXs
- Use of strong encryption standards is enforced using the Ciphers, MACs, and KexAlgorithms lines which specify a list of modern, secure cryptographic algorithms. This prevents clients from negotiating a connection using older, vulnerable encryption methods.
- **Utility Server Exception**: `AddressFamily any` (supports both IPv4 and IPv6), `MaxSessions 20`, enables `AllowAgentForwarding` and `AllowTcpForwarding`
- Disables root login, password based authentication, empty passwords, and unused authentication methods
- Access is only possible using public key authentication
- Limits login attempts by setting `MaxAuthTries 4`, which slows down brute-force attacks by limiting the number of login attempts per connection
- Tightens idle/keepalive settings
- Sets a login banner at `/etc/issue.net`

16) systemd-journald
- Configures persistent storage ensuring logs survive machine reboots, compression to save disk space, sealing to cryptographically sign log entries there maiking them tamper-evident, size/rotation limits, rate limiting
- **Utility Server Exception**: Reduced storage limits (SystemMaxUse: 500M, MaxRetentionSec: 1week) for storage-constrained systems
- Applies rate limits to prevent DoS attacks where a faulty or malicous process might flood the logs system
- Forwards to syslog, sets directory and file permissions, restarts and validates service

17) PAM and Password Policies
- `libpam-pwquality` package is installed, which provides the tools to check password strength
- **Utility Server Exception**: Relaxed password requirements (minlen: 8, minclass: 2, maxrepeat: 3, difok: 4) for utility accounts
- `retry=3` gives the user 3 chances to enter a password which meets the set requirements, after which it will fail
- `remember=5` option is added which tells the system to remember the user's last 5 passwords and prevents them from being reused
- Uses `pam_faillock` with auth failure rules (deny=5 which gives 5 attempts to the user to provide the correct password after which it locks the account, unlock=900s which defines how long the account will stay locked for)

18) Users and Groups
- Sets password aging in `login.defs` (max 365, min 1, warn 7)
- Sets default `UMASK 027` sets the default "user mask" for newly created files and directories. A umask of 027 means that by default:
  - Files will have 640 permissions (-rw-r-----).
  - Directories will have 750 permissions (drwxr-x---).
- This effectively prevents users in the "other" category (not the owner and not in the file's group) from having any access to newly created files.
- Enforces shell inactivity/idle timeout `TMOUT=900` i.e. 15 minutes
- Restricts home directory permissions to `750`

19) File Permissions
- Applies ownership and mode on sensitive account files (`/etc/passwd`, `shadow`, `group`, `gshadow` and backups)
- Secures cron directories and files so that only the `root` user can view, create, or modify system-wide scheduled tasks
- Removes world-writable on files across local filesystem

20) Services
- Disables (to prevent starting on next boot), stops (if its currently running) and masks (prevents the service from starting even as a dependency) a set of non-essential network services if enabled (e.g., `avahi-daemon`, `cups`, `bind9`, `vsftpd`, etc.)
- Ensures essential services start at boot: `auditd`, `rsyslog`, `cron`, `ufw`
- **Utility Server Exception**:
  - Skip disabling `dhcpd` on AWS EC2 System.
  - An EC2 instance must use a DHCP client to request and obtain its private IP address, DNS servers, and routing information from the AWS network.
  - Disabling the DHCP client on an instance will fail to configure its network at boot, making it unreachable.

21) Final Configuration
- Updates `mlocate` database (if present). This ensures that the file index is current after all the configuration changes are made by this script.
- Regenerates SSH host keys for all supported protocols (RSA, ECDSA, ED25519) and sets correct permissions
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
