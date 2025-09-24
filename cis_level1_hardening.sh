#!/bin/bash

# CIS Level 1 Hardening Script for Ubuntu 24.04 LTS
# This script implements CIS Level 1 benchmarks for Ubuntu 24.04 LTS
# Run with sudo privileges: sudo ./cis_level1_hardening.sh

# Run in strict mode by failing immediately and explicitly when an error occurs
set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging
LOG_FILE="/var/log/cis_hardening_$(date +%Y%m%d_%H%M%S).log"
BACKUP_DIR="/root/cis_hardening_backup_$(date +%Y%m%d_%H%M%S)"

log () {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1" | tee -a "$LOG_FILE"
}

warn() {
    echo -e "${YELLOW}[WARNING]${NC} $1" | tee -a "$LOG_FILE"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE"
}

info() {
    echo -e "${BLUE}[INFO]${NC} $1" | tee -a "$LOG_FILE"
}

# Check if running as root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "This script must be run as root (use sudo)"
        exit 1
    fi
}

# Create backup directory
create_backup_dir() {
    mkdir -p "$BACKUP_DIR"
    log "Created backup directory: $BACKUP_DIR"
}

# Backup file before modification
backup_file() {
    local file="$1"
    if [[ -f "$file" ]]; then
        cp "$file" "$BACKUP_DIR/$(basename "$file").backup"
        log "Backed up $file"
fi
}

# 1. Initial Setup
initial_setup() {
    log "Starting CIS Level 1 hardening for Ubuntu 24.04 LTS"
    
    # Update package lists
    apt update

    # Install required packages
    apt install -y auditd audispd-plugins aide libpam-pwquality cracklib-runtime
    
    log "Initial setup completed"
}

# 2. Filesystem Configuration
configure_filesystem() {
    log "Configuring filesystem security..."
    
    # 1.1.1.1 Ensure mounting of cramfs filesystems is disabled
    echo "install cramfs /bin/true" > /etc/modprobe.d/cramfs.conf

    # 1.1.1.2 Ensure mounting of freevxfs filesystems is disabled
    echo "install freevxfs /bin/true" > /etc/modprobe.d/freevxfs.conf

    # 1.1.1.3 Ensure mounting of jffs2 filesystems is disabled
    echo "install jffs2 /bin/true" > /etc/modprobe.d/jffs2.conf

    # 1.1.1.4 Ensure mounting of hfs filesystems is disabled
    echo "install hfs /bin/true" > /etc/modprobe.d/hfs.conf

    # 1.1.1.5 Ensure mounting of hfsplus filesystems is disabled
    echo "install hfsplus /bin/true" > /etc/modprobe.d/hfsplus.conf

    # 1.1.1.6 Ensure mounting of squashfs filesystems is disabled
    echo "install squashfs /bin/true" > /etc/modprobe.d/squashfs.conf

    # 1.1.1.7 Ensure mounting of udf filesystems is disabled
    echo "install udf /bin/true" > /etc/modprobe.d/udf.conf

    # 1.1.1.8 Ensure mounting of FAT filesystems is limited
    echo "install vfat /bin/true" > /etc/modprobe.d/vfat.conf

    log "Filesystem configuration completed"
}

# 3. Configure /tmp
configure_tmp() {
    log "Configuring /tmp partition..."
    
    backup_file "/etc/fstab"
    
    # Create systemd mount unit for /tmp
    cat > /etc/systemd/system/tmp.mount << 'EOF'
[Unit]
Description=Temporary Directory (/tmp)
ConditionPathIsSymbolicLink=!/tmp
DefaultDependencies=no
Conflicts=umount.target
Before=local-fs.target umount.target
After=swap.target

[Mount]
What=tmpfs
Where=/tmp
Type=tmpfs
Options=mode=1777,strictatime,noexec,nodev,nosuid,size=2G

[Install]
WantedBy=local-fs.target
EOF

    systemctl enable tmp.mount

    log "/tmp configuration completed"
}

# 4. Configure /var/tmp
configure_var_tmp() {
    log "Configuring /var/tmp..."
    
    backup_file "/etc/fstab"

    # Create systemd mount unit for /var/tmp
    cat > /etc/systemd/system/var-tmp.mount << 'EOF'
[Unit]
Description=Bind Mount /var/tmp to /tmp
BindsTo=tmp.mount
After=tmp.mount

[Mount]
What=/tmp
Where=/var/tmp
Type=none
Options=bind

[Install]
WantedBy=local-fs.target
EOF

    systemctl enable var-tmp.mount
    
    log "/var/tmp configuration completed"
}

# 5. Configure /dev/shm
configure_dev_shm() {
    log "Configuring /dev/shm..."

    backup_file "/etc/fstab"

    # Update /dev/shm mount options
    if grep -q "tmpfs /dev/shm" /etc/fstab; then
        sed -i 's|tmpfs /dev/shm tmpfs.*|tmpfs /dev/shm tmpfs defaults,noexec,nodev,nosuid 0 0|' /etc/fstab
    else
        echo "tmpfs /dev/shm tmpfs defaults,noexec,nodev,nosuid 0 0" >> /etc/fstab
    fi
    
    log "/dev/shm configuration completed"
}

# 6. Disable USB Storage
disable_usb_storage() {
    log "Disabling USB storage..."

    echo "install usb-storage /bin/true" > /etc/modprobe.d/usb-storage.conf
    
    log "USB storage disabled"
}

# 7. Software Updates
configure_software_updates () {
    log "Configuring automatic security updates..."
    
    # Install unattended-upgrades
    apt install -y unattended-upgrades

    backup_file "/etc/apt/apt.conf.d/50unattended-upgrades"

    # Configure unattended-upgrades
    cat > /etc/apt/apt.conf.d/50unattended-upgrades << 'EOF'
Unattended-Upgrade::Allowed-Origins {
    "${distro_id}:${distro_codename}";
    "${distro_id}:${distro_codename}-security";
    "${distro_id}:${distro_codename}-updates";
};

Unattended-Upgrade::Package-Blacklist {
};

Unattended-Upgrade::DevRelease "false";
Unattended-Upgrade::Remove-Unused-Kernel-Packages "true";
Unattended-Upgrade::Remove-New-Unused-Dependencies "true";
Unattended-Upgrade::Remove-Unused-Dependencies "false";
Unattended-Upgrade::Automatic-Reboot "false";
EOF
    
    # Enable automatic updates
    cat > /etc/apt/apt.conf.d/20auto-upgrades << 'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF
    
    log "Software updates configuration completed"
}

# 8. Configure sudo
configure_sudo() {
    log "Configuring sudo..."
    
    backup_file "/etc/sudoers"
    
    # Ensure sudo log file exists
    touch /var/log/sudo.log
    
    # Configure sudo logging
    if ! grep -q "Defaults logfile" /etc/sudoers; then
        echo 'Defaults logfile="/var/log/sudo.log"' >> /etc/sudoers
    fi
    
    # Disables visual feedback when providing password
    if ! grep -q "Defaults !visiblepw" /etc/sudoers; then
        echo 'Defaults !visiblepw' >> /etc/sudoers
    fi
    
    # Set sudo timeout
    if ! grep -q "Defaults env_reset" /etc/sudoers; then
        echo 'Defaults env_reset' >> /etc/sudoers
    fi
    
    log "Sudo configuration completed"
}

# 9. Configure AIDE (Advanced Intrusion Detection Environment)
configure_aide() {
    log "Configuring AIDE..."
    
    # UTILITY SERVER EXCEPTION - Skip AIDE for performance-critical systems
    # Uncomment the following lines if file integrity monitoring is required
    # Initialize AIDE database
    # aideinit
    # if [[ -f /var/lib/aide/aide.db.new.gz ]]; then
    #     gunzip -f /var/lib/aide/aide.db.new.gz
    # fi
    # mv /var/lib/aide/aide.db.new /var/lib/aide/aide.db
    
    # Create cron job for AIDE (weekly instead of daily for utility servers)
    cat > /etc/cron.weekly/aide << 'EOF'
#!/bin/bash
# UTILITY SERVER EXCEPTION - Weekly AIDE check instead of daily
/usr/bin/aide --check
EOF
    chmod +x /etc/cron.weekly/aide
    
    log "AIDE configuration completed"
}

# UTILITY SERVER EXCEPTION - Skip GRUB Bootloader on AWS EC2 System
# 10. Configure boot loader
# configure_bootloader() {
#     log "Configuring bootloader security..."
    
#     backup_file "/etc/default/grub"
    
#     # Set bootloader password (you should change this)
#     GRUB_PASSWORD_HASH=$(echo -e "password\npassword" | grub-mkpasswd-pbkdf2 | grep "grub.pbkdf2" | cut -d' ' -f7)
    
#     # Create grub user configuration
#     cat > /etc/grub.d/01_users << EOF
# #!/bin/sh
# cat << 'GRUB_EOF'
# set superusers="root"
# password_pbkdf2 root $GRUB_PASSWORD_HASH
# GRUB_EOF
# EOF
#     chmod +x /etc/grub.d/01_users
    
#     # Update GRUB configuration
#     update-grub
    
#     warn "GRUB bootloader password set to 'password' - CHANGE THIS IMMEDIATELY!"
    
#     log "Bootloader configuration completed"
# }

# 11. Process Hardening
configure_process_hardening() {
    log "Configuring process hardening..."
    
    backup_file "/etc/security/limits.conf"
    
    # Configure core dumps
    echo "* hard core 0" >> /etc/security/limits.conf
    
    # Configure sysctl parameters
    backup_file "/etc/sysctl.conf"
    
    cat >> /etc/sysctl.conf << 'EOF'

# CIS Hardening - Process Hardening
fs.suid_dumpable = 0
kernel.randomize_va_space = 2
EOF
    
    # Immediately apply the new kernel parameters from /etc/sysctl.conf without needing to reboot the system
    sysctl -p
    
    log "Process hardening completed"
}

# 12. Network Configuration
configure_network() {
    log "Configuring network security..."
    
    backup_file "/etc/sysctl.conf"
    
    # Configure persistent network-related kernel settings that are to be applied at boot time
    cat >> /etc/sysctl.conf << 'EOF'
    
# CIS Hardening - Network Configuration
# UTILITY SERVER EXCEPTION - IP forwarding is currently disabled, but can be allowed if machine needs to act as router/gateway
net.ipv4.ip_forward = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.default.send_redirects = 0
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv4.conf.all.secure_redirects = 0
net.ipv4.conf.default.secure_redirects = 0
net.ipv4.conf.all.log_martians = 1
net.ipv4.conf.default.log_martians = 1
net.ipv4.icmp_echo_ignore_broadcasts = 1
net.ipv4.icmp_ignore_bogus_error_responses = 1
# UTILITY SERVER EXCEPTIONS - Relaxed RP Filter restrictions for AWS EC2
net.ipv4.conf.all.rp_filter = 0
net.ipv4.conf.default.rp_filter = 0
net.ipv4.tcp_syncookies = 1
# UTILITY SERVER EXCEPTIONS - Relaxed IPv6 restrictions for utility operations
net.ipv6.conf.all.accept_ra = 1
net.ipv6.conf.default.accept_ra = 1
net.ipv6.conf.all.accept_redirects = 0
net.ipv6.conf.default.accept_redirects = 0
net.ipv6.conf.all.accept_source_route = 0
net.ipv6.conf.default.accept_source_route = 0
## IPv6 remains enabled; do not disable globally by default
EOF
    
    # Immediately apply the new kernel parameters from /etc/sysctl.conf without needing to reboot the system
    sysctl -p
    
    log "Network configuration completed"
}

# 13. Configure Firewall (UFW)
configure_firewall() {
    log "Configuring firewall..."
    
    # Install and enable UFW
    apt install -y ufw

    # Reset UFW to defaults
    ufw --force reset
    
    # Set default policies
    ufw default deny incoming
    ufw default allow outgoing # AWS Hypervisor ARP requests
    ufw default deny routed

    # Allow essential outgoing connections
    ufw allow out 53/udp # DNS (UDP)
    ufw allow out 53/tcp # DNS (TCP)
    ufw allow out 80/tcp # HTTP
    ufw allow out 443/tcp # HTTPS
    ufw allow out 123/udp # NTP
    ufw allow out 67/udp # DHCP client (required on EC2)

    # UTILITY SERVER EXCEPTIONS - Additional egress ports for utility operations
    ufw allow out 25/tcp    # SMTP (email sending)
    ufw allow out 587/tcp   # SMTP submission (secure email)
    ufw allow out 465/tcp   # SMTPS (secure SMTP)
    ufw allow out 993/tcp   # IMAPS (secure IMAP)
    ufw allow out 995/tcp   # POP3S (secure POP3)
    ufw allow out 9418/tcp  # Git over SSH
    ufw allow out 22/tcp    # SSH (for git clones, rsync, remote operations)
    ufw allow out 21/tcp    # FTP (if needed for file transfers)
    ufw allow out 20/tcp    # FTP data channel
    ufw allow out 8080/tcp  # Common utility web ports
    ufw allow out 8443/tcp  # HTTPS alternative port
    ufw allow out 3306/tcp  # MySQL (if connecting to remote databases)
    ufw allow out 5432/tcp  # PostgreSQL
    ufw allow out 6379/tcp  # Redis
    ufw allow out 11211/tcp # Memcached

    # Allow SSH (port can ne modified as needed)
    ufw allow in 22/tcp

    # Allow traffic to OpenObserve UI
    ufw allow in 5080/tcp

    # Allow DHCP server (required on EC2)
    ufw allow in 68/udp
    
    # Enable UFW
    ufw --force enable
    
    log "Firewall configuration completed"
}

# 14. Configure Logging and Auditing
configure_logging() {
    log "Configuring logging and auditing..."

    # Configure rsyslog
    backup_file "/etc/rsyslog.conf"
    
    # rsyslog can be configured to send logs to remote server (optional)
    # echo "*.* @@logserver.example.com:514" >> /etc/rsyslog.conf

    # Configure log file permissions
    chmod 640 /var/log/messages 2>/dev/null || true
    chmod 640 /var/log/secure 2>/dev/null || true
    chmod 640 /var/log/maillog 2>/dev/null || true
    chmod 640 /var/log/cron 2>/dev/null || true
    chmod 640 /var/log/boot.log 2>/dev/null || true

    # Configure auditd
    backup_file "/etc/audit/auditd.conf"

    # Set audit log file size and rotation
    sed -i 's/^max_log_file = .*/max_log_file = 100/' /etc/audit/auditd.conf
    sed -i 's/^max_log_file_action = .*/max_log_file_action = keep_logs/' /etc/audit/auditd.conf
    sed -i 's/space_left_action = .*/space_left_action = email/' /etc/audit/auditd.conf
    # sed -i 's/^admin_space_left_action = .*/admin_space_left_action = halt/' /etc/audit/auditd.conf
    # **Utility Server Exception**: System availability is more important than the integrity of the audit trail, so admin_space_left_action is set to email instead of halt.
    sed -i 's/^admin_space_left_action = .*/admin_space_left_action = email/' /etc/audit/auditd.conf
    
    # Configure audit rules
    backup_file "/etc/audit/rules.d/audit.rules"
    
    cat > /etc/audit/rules.d/cis.rules << 'EOF'
# CIS Audit Rules

# Delete all existing rules
-D

# Buffer Size
-b 8192

# Failure Mode
-f 1

# Audit the audit logs
-w /var/log/audit/ -p wa -k auditlog

# Audit the configuration files
-w /etc/audit/ -p wa -k auditconfig
-w /etc/libaudit.conf -p wa -k auditconfig
-w /etc/audisp/ -p wa -k audispconfig

# Monitor for use of audit management tools
-w /sbin/auditctl -p x -k audittools
-w /sbin/auditd -p x -k audittools

# Special Rules
-a always,exit -F arch=b64 -S adjtimex -S settimeofday -k time-change
-a always,exit -F arch=b32 -S adjtimex -S settimeofday -S stime -k time-change
-a always,exit -F arch=b64 -S clock_settime -k time-change
-a always,exit -F arch=b32 -S clock_settime -k time-change
-w /etc/localtime -p wa -k time-change

# Record Events That Modify User/Group Information
-w /etc/group -p wa -k identity
-w /etc/passwd -p wa -k identity
-w /etc/gshadow -p wa -k identity
-w /etc/shadow -p wa -k identity
-w /etc/security/opasswd -p wa -k identity

# Record Events That Modify the System's Network Environment
-a always,exit -F arch=b64 -S sethostname -S setdomainname -k system-locale
-a always,exit -F arch=b32 -S sethostname -S setdomainname -k system-locale
-w /etc/issue -p wa -k system-locale
-w /etc/issue.net -p wa -k system-locale
-w /etc/hosts -p wa -k system-locale
-w /etc/network -p wa -k system-locale

# Record Events That Modify the System's Mandatory Access Controls
-w /etc/selinux/ -p wa -k MAC-policy
-w /usr/share/selinux/ -p wa -k MAC-policy

# Collect Login and Logout Events
-w /var/log/faillog -p wa -k logins
-w /var/log/lastlog -p wa -k logins
-w /var/log/tallylog -p wa -k logins

# Collect Session Initiation Information
-w /var/run/utmp -p wa -k session
-w /var/log/wtmp -p wa -k logins
-w /var/log/btmp -p wa -k logins

# Collect Discretionary Access Control Permission Modification Events
-a always,exit -F arch=b64 -S chmod -S fchmod -S fchmodat -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b32 -S chmod -S fchmod -S fchmodat -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b64 -S chown -S fchown -S fchownat -S lchown -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b32 -S chown -S fchown -S fchownat -S lchown -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b64 -S setxattr -S lsetxattr -S fsetxattr -S removexattr -S lremovexattr -S fremovexattr -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b32 -S setxattr -S lsetxattr -S fsetxattr -S removexattr -S lremovexattr -S fremovexattr -F auid>=1000 -F auid!=4294967295 -k perm_mod

# UTILITY SERVER EXCEPTION - Comment out file access monitoring for performance
# Collect Unsuccessful Unauthorized Access Attempts to Files
# -a always,exit -F arch=b64 -S creat -S open -S openat -S truncate -S ftruncate -F exit=-EACCES -F auid>=1000 -F auid!=4294967295 -k access
# -a always,exit -F arch=b32 -S creat -S open -S openat -S truncate -S ftruncate -F exit=-EACCES -F auid>=1000 -F auid!=4294967295 -k access
# -a always,exit -F arch=b64 -S creat -S open -S openat -S truncate -S ftruncate -F exit=-EPERM -F auid>=1000 -F auid!=4294967295 -k access
# -a always,exit -F arch=b32 -S creat -S open -S openat -S truncate -S ftruncate -F exit=-EPERM -F auid>=1000 -F auid!=4294967295 -k access

# Collect Use of Privileged Commands
-a always,exit -F path=/usr/bin/wall -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/bin/chfn -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/bin/chsh -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/bin/umount -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/bin/write -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/bin/chage -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/bin/gpasswd -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/bin/newgrp -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/bin/mount -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/bin/chcon -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/bin/ssh-agent -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/bin/passwd -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/sbin/unix_chkpwd -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/sbin/netreport -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/sbin/usernetctl -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/sbin/postdrop -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/sbin/postqueue -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/lib/openssh/ssh-keysign -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged

# Collect Successful File System Mounts
-a always,exit -F arch=b64 -S mount -F auid>=1000 -F auid!=4294967295 -k mounts
-a always,exit -F arch=b32 -S mount -F auid>=1000 -F auid!=4294967295 -k mounts

# Collect File Deletion Events by User
-a always,exit -F arch=b64 -S unlink -S unlinkat -S rename -S renameat -F auid>=1000 -F auid!=4294967295 -k delete
-a always,exit -F arch=b32 -S unlink -S unlinkat -S rename -S renameat -F auid>=1000 -F auid!=4294967295 -k delete

# Collect Changes to System Administration Scope
-w /etc/sudoers -p wa -k scope
-w /etc/sudoers.d/ -p wa -k scope

# Collect System Administrator Actions
-w /var/log/sudo.log -p wa -k actions

# Collect Kernel Module Loading and Unloading
-w /sbin/insmod -p x -k modules
-w /sbin/rmmod -p x -k modules
-w /sbin/modprobe -p x -k modules
-a always,exit -F arch=b64 -S init_module -S delete_module -k modules

# Make the configuration immutable
-e 2
EOF

    # Restart auditd
    systemctl restart auditd

    log "Logging and auditing configuration completed"
}

# 15. Configure SSH
configure_ssh() {
    log "Configuring SSH security..."
    
    backup_file "/etc/ssh/sshd_config"
    
    # SSH Configuration
    cat > /etc/ssh/sshd_config << 'EOF'
# CIS Hardened SSH Configuration

# Protocol and Encryption
Protocol 2
Port 22
# UTILITY SERVER EXCEPTION - Allow both IPv4 and IPv6 for flexibility
AddressFamily any
# AddressFamily inet

# Host Keys
HostKey /etc/ssh/ssh_host_rsa_key
HostKey /etc/ssh/ssh_host_ecdsa_key
HostKey /etc/ssh/ssh_host_ed25519_key

# Ciphers and MACs
Ciphers chacha20-poly1305@openssh.com,aes256-gcm@openssh.com,aes128-gcm@openssh.com,aes256-ctr,aes192-ctr,aes128-ctr
MACs hmac-sha2-256-etm@openssh.com,hmac-sha2-512-etm@openssh.com,hmac-sha2-256,hmac-sha2-512
KexAlgorithms curve25519-sha256,curve25519-sha256@libssh.org,diffie-hellman-group16-sha512,diffie-hellman-group18-sha512,diffie-hellman-group-exchange-sha256

# Authentication
LoginGraceTime 60
PermitRootLogin no
StrictModes yes
MaxAuthTries 4
# UTILITY SERVER EXCEPTION - Increase session limit for multiple connections
MaxSessions 20
PubkeyAuthentication yes
AuthorizedKeysFile .ssh/authorized_keys
PasswordAuthentication no
PermitEmptyPasswords no
ChallengeResponseAuthentication no
UsePAM yes

# Disable unused authentication methods
KerberosAuthentication no
GSSAPIAuthentication no
HostbasedAuthentication no
IgnoreUserKnownHosts yes
IgnoreRhosts yes

# Network and Connection Settings
X11Forwarding no
X11UseLocalhost yes
PermitTTY yes
PrintMotd no
PrintLastLog yes
TCPKeepAlive yes
Compression delayed
ClientAliveInterval 300
ClientAliveCountMax 2
UseDNS no
PidFile /var/run/sshd.pid
MaxStartups 10:30:100
PermitTunnel no
# UTILITY SERVER EXCEPTIONS - Enable forwarding for remote operations
AllowAgentForwarding yes
AllowTcpForwarding yes
GatewayPorts no
PermitUserEnvironment no

# Logging
SyslogFacility AUTHPRIV
LogLevel INFO

# Banner
Banner /etc/issue.net
EOF

    # Create SSH banner
    cat > /etc/issue.net << 'EOF'
***************************************************************************
                            NOTICE TO USERS
***************************************************************************

This computer system is the private property of its owner, whether
individual, corporate or government. It is for authorized use only.
Users (authorized or unauthorized) have no explicit or implicit
expectation of privacy.

Any or all uses of this system and all files on this system may be
intercepted, monitored, recorded, copied, audited, inspected, and
disclosed to your employer, to authorized site, government, and law
enforcement personnel, as well as authorized officials of government
agencies, both domestic and foreign.

By using this system, the user consents to such interception, monitoring,
recording, copying, auditing, inspection, and disclosure at the
discretion of such personnel or officials. Unauthorized or improper use
of this system may result in civil and criminal penalties and
administrative or disciplinary action, as appropriate. By continuing to
use this system you indicate your awareness of and consent to these terms
and conditions of use. LOG OFF IMMEDIATELY if you do not agree to the
conditions stated in this warning.

***************************************************************************
EOF
    
    # Set proper permissions
    chmod 644 /etc/ssh/sshd_config
    chmod 644 /etc/issue.net
    
    # Restart SSH service (Ubuntu uses 'ssh' unit)
    systemctl restart ssh

    log "SSH configuration completed"
}

# 16. Configure systemd-journald
configure_journald() {
    log "Configuring systemd-journald security..."
    
    backup_file "/etc/systemd/journald.conf"

    # Configure journald for security and compliance
    cat > /etc/systemd/journald.conf << 'EOF'
# CIS Hardened journald Configuration

[Journal]
# Storage configuration
Storage=persistent
Compress=yes
Seal=yes

# UTILITY SERVER EXCEPTIONS - Reduced limits for storage-constrained systems
# Size and rotation limits
# SystemMaxUse=1G
# SystemKeepFree=2G
# SystemMaxFileSize=100M
# SystemMaxFiles=100
SystemMaxUse=500M
SystemKeepFree=1G
SystemMaxFileSize=50M
SystemMaxFiles=50

# Runtime journal limits
# RuntimeMaxUse=100M
# RuntimeKeepFree=100M
# RuntimeMaxFileSize=10M
# RuntimeMaxFiles=10
RuntimeMaxUse=50M
RuntimeKeepFree=50M
RuntimeMaxFileSize=5M
RuntimeMaxFiles=5

# Time-based rotation
# MaxRetentionSec=1month
# MaxFileSec=1week
MaxRetentionSec=1week
MaxFileSec=3days

# Rate limiting to prevent log flooding
RateLimitIntervalSec=30s
RateLimitBurst=10000

# Forward to syslog for centralized logging
ForwardToSyslog=yes
ForwardToKMsg=no
ForwardToConsole=no
ForwardToWall=yes

# Security settings
SplitMode=uid
SyncIntervalSec=5m
MaxLevelStore=info
MaxLevelSyslog=info
MaxLevelKMsg=notice
MaxLevelConsole=info
MaxLevelWall=emerg

# Audit and compliance
Audit=yes
EOF
    
    # Set proper permissions on journal directory
    mkdir -p /var/log/journal
    chmod 755 /var/log/journal
    chown root:systemd-journal /var/log/journal
    
    # Set permissions on journald configuration
    chmod 644 /etc/systemd/journald.conf
    chown root:root /etc/systemd/journald.conf
    
    # Create journal directory with proper permissions if it doesn't exist
    if [[ ! -d /var/log/journal/$(cat /etc/machine-id) ]]; then
        systemd-tmpfiles --create --prefix /var/log/journal
    fi
    
    # Set proper permissions on existing journal files
    find /var/log/journal -type f -name "*.journal*" -exec chmod 640 {} \;
    find /var/log/journal -type f -name "*.journal*" -exec chown root:systemd-journal {} \;
    
    # Restart journald to apply changes
    systemctl restart systemd-journald
    
    # Verify journal is working
    if systemctl is-active systemd-journald >/dev/null 2>&1; then
        log "systemd-journald configuration completed and service is active"
    else
        error "systemd-journald service failed to start"
    fi
}

# 17. Configure PAM and Password Policies
configure_pam() {
    log "Configuring PAM and password policies..."
    
    # Install required packages
    apt install -y libpam-pwquality
    
    backup_file "/etc/pam.d/common-password"
    backup_file "/etc/security/pwquality.conf"
    
    # Configure password quality
    cat > /etc/security/pwquality.conf << 'EOF'
# CIS Password Quality Configuration
# UTILITY SERVER EXCEPTIONS - Relaxed password requirements for utility accounts
# minlen = 14
# minclass = 4
# maxrepeat = 2
minlen = 8
minclass = 2
maxrepeat = 3
maxclassrepeat = 2
lcredit = -1
ucredit = -1
dcredit = -1
ocredit = -1
# difok = 4
difok = 4
gecoscheck = 1
dictcheck = 1
usercheck = 1
enforcing = 1
retry = 3
EOF
    
    # Configure PAM password module
    sed -i 's/^password.*pam_pwquality.so.*/password requisite pam_pwquality.so retry=3/' /etc/pam.d/common-password
    
    # Configure password history
    if ! grep -q "remember=5" /etc/pam.d/common-password; then
        sed -i '/pam_unix.so/s/$/ remember=5/' /etc/pam.d/common-password
    fi
    
    # Configure account lockout
    backup_file "/etc/pam.d/common-auth"
    
    # Add account lockout policy (using pam_faillock)
    if ! grep -q "pam_faillock.so" /etc/pam.d/common-auth; then
        sed -i '1i auth required pam_faillock.so preauth silent deny=5 unlock_time=900' /etc/pam.d/common-auth
        sed -i '1i auth [default=die] pam_faillock.so authfail deny=5 unlock_time=900' /etc/pam.d/common-auth
    fi
    
    log "PAM and password policies configuration completed"
}

# 18. User and Group Configuration
configure_users_groups () {
    log "Configuring user and group settings..."
    
    backup_file "/etc/login.defs"

    # Configure password aging
    sed -i 's/^PASS_MAX_DAYS.*/PASS_MAX_DAYS 365/' /etc/login.defs
    sed -i 's/^PASS_MIN_DAYS.*/PASS_MIN_DAYS 1/' /etc/login.defs
    sed -i 's/^PASS_WARN_AGE.*/PASS_WARN_AGE 7/' /etc/login.defs
    
    # Set default umask
    sed -i 's/^UMASK.*/UMASK 027/' /etc/login.defs
    
    # Configure shell timeout
    echo "TMOUT=900" >> /etc/bash.bashrc
    echo "readonly TMOUT" >> /etc/bash.bashrc
    echo "export TMOUT" >> /etc/bash.bashrc
    
    # Set permissions on user home directories
    chmod 750 /home/* 2>/dev/null || true
    
    log "User and group configuration completed"
}

# 19. File Permissions
configure_file_permissions() {
    log "Configuring file permissions..."

    # Set permissions on critical files
    chmod 600 /etc/passwd- 2>/dev/null || true
    chmod 600 /etc/shadow- 2>/dev/null || true
    chmod 600 /etc/group- 2>/dev/null || true
    chmod 600 /etc/gshadow- 2>/dev/null || true
    chmod 644 /etc/passwd
    chmod 640 /etc/shadow
    chmod 644 /etc/group
    chmod 640 /etc/gshadow

    # Set ownership
    chown root:root /etc/passwd
    chown root:shadow /etc/shadow
    chown root:root /etc/group
    chown root:shadow /etc/gshadow
    
    # Secure cron
    chmod 600 /etc/crontab 2>/dev/null || true
    chmod 700 /etc/cron.d 2>/dev/null || true
    chmod 700 /etc/cron.daily 2>/dev/null || true
    chmod 700 /etc/cron.hourly 2>/dev/null || true
    chmod 700 /etc/cron.monthly 2>/dev/null || true
    chmod 700 /etc/cron.weekly 2>/dev/null || true

    # Remove world-writable files
    find / -xdev -type f -perm -0002 -exec chmod o-w {} \; 2>/dev/null || true
    
    log "File permissions configuration completed"
}

# 20. Service Configuration
configure_services() {
    log "Configuring services..."
    
    # Disable unnecessary services
    # UTILITY SERVER EXCEPTION - Skip dhcpd on AWS EC2 System
    local services_to_disable=(
        "avahi-daemon"
        "cups"
        "slapd"
        "nfs-server"
        "rpcbind"
        "bind9"
        "vsftpd"
        "apache2"
        "dovecot"
        "smbd"
        "squid"
        "snmpd"
        "rsync"
    )
    
    for service in "${services_to_disable[@]}"; do
        # Use systemctl list-units to check if the service exists before trying to disable it
        if systemctl list-units --full -all | grep -q "$service"; then
            # Use mask for a more forceful disable, preventing dependency startups
            systemctl stop "$service" 2>/dev/null || true
            systemctl disable "$service" 2>/dev/null || true
            systemctl mask "$service" 2>/dev/null || true
            log "Masked service: $service"
        fi
    done
    
    # Enable essential services
    systemctl enable auditd
    systemctl enable rsyslog
    systemctl enable cron
    systemctl enable ufw
    
    log "Service configuration completed"
}

# 21. Final System Configuration
final_configuration() {
    log "Applying final configuration..."
    
    # Update file locate database
    updatedb 2>/dev/null || true
    
    # Generate new SSH host keys
    rm -f /etc/ssh/ssh_host_*
    ssh-keygen -A
    
    # Set proper permissions on SSH host keys
    chmod 600 /etc/ssh/ssh_host_*_key
    chmod 644 /etc/ssh/ssh_host_*_key.pub
    
    # Restart essential services
    systemctl restart rsyslog
    systemctl restart auditd
    systemctl restart ssh

    log "Final configuration completed"
}

# Main execution function
main () {
    log "Starting CIS Level 1 hardening process..."
    
    check_root
    create_backup_dir
    
    initial_setup
    configure_filesystem
    configure_tmp
    configure_var_tmp
    configure_dev_shm
    disable_usb_storage
    configure_software_updates
    configure_sudo
    configure_aide
    # UTILITY SERVER EXCEPTION - Skip GRUB Bootloader on AWS EC2 System
    # configure_bootloader
    configure_process_hardening
    configure_network
    configure_firewall
    configure_logging
    configure_ssh
    configure_journald
    configure_pam
    configure_users_groups
    configure_file_permissions
    configure_services
    final_configuration

    log "CIS Level 1 hardening completed successfully!"
    log "Backup files stored in: $BACKUP_DIR"
    log "Log file: $LOG_FILE"
    
    warn "IMPORTANT: Please reboot the system to ensure all changes take effect"
    warn "IMPORTANT: Change the GRUB bootloader password from default 'password'"
    warn "IMPORTANT: Review firewall rules and adjust SSH port if needed"
    warn "IMPORTANT: Test SSH access before closing current session"
}

# Run main function
main "$@"
