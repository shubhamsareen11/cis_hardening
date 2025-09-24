## Utility Server Exceptions
This script includes **utility server exceptions** that relax certain CIS recommendations for operational flexibility while maintaining core security. These exceptions are clearly marked in the script with `# UTILITY SERVER EXCEPTION` comments.

### AIDE Exceptions
- **Database initialization**: Commented out by default
- **Check frequency**: Changed from daily to weekly
  - **Rationale**: File integrity monitoring can be resource-intensive; weekly checks provide balance

### Bootloader (GRUB) Exceptions
- The entire GRUB Bootloader step is skipped on the AWS EC2 instance because it uses a paravirtualized boot process where the hypervisor loads the kernel
- This process is designed to protect a physical machine from someone with a keyboard and monitor
- In the headless EC2 environment, these settings conflict with the hypervisor's automated boot process, causing the boot to fail silently

### Network Parameter Exceptions
- **IPv6 Router Advertisements**: Enabled (`accept_ra = 1`)
  - **Rationale**: Utility servers may need IPv6 connectivity and routing capabilities
- **IP Forwarding**: Commented option to enable if acting as router/gateway. If required, `ip_forward` option can be enabled
- **Relaxed RP Filter restrictions**: Disabled (`net.ipv4.conf.all.rp_filter = 0`) as in AWS EC2, a legitimate reply from the network (like a DHCP response) might not follow a path that the instance's kernel considers "correct."
  - **Rationale**: The strict `rp_filter` can then incorrectly identify this legitimate traffic as spoofed and drop the packet, preventing the instance from getting its IP address.

### Firewall Exceptions
- **Additional egress ports**: SMTP (25, 587, 465), IMAPS (993), POP3S (995), Git SSH (9418), FTP (20, 21), web ports (8080, 8443), databases (MySQL 3306, PostgreSQL 5432, Redis 6379, Memcached 11211)
  - **Rationale**: Utility servers often need to connect to external services for email, version control, file transfers, and database operations hence these ports have been opened to give that flexibility.
- **Default Egress Traffic**: Alows all outgoing traffic required for AWS EC2 Hypervisor ARP requests `default allow outgoing`
- **SSH Traffic**: Allows SSH ingress on `22/tcp` for login and server maintenance
- **Openobserve Traffic**: Allows ingress traffic to OpenObserve UI on `5080/tcp`
- **DHCP Traffic**: Allows DHCP Client egress and ingress traffic required for AWS EC2 on `out 67/udp` and `in 68/udp`

### Audit Rules Exceptions
- **File access monitoring**: Commented out for performance
- **AuditD Admin Space Left Action**: System availability is prioritized over the integrity of the audit trail, so admin_space_left_action is set to `email` instead of `halt`.
  - **Rationale**: Reduces audit log volume and system overhead for performance-critical utility servers

### SSH Configuration Exceptions
- **AddressFamily**: Changed from `inet` to `any` (supports both IPv4 and IPv6)
- **MaxSessions**: Increased from 10 to 20 for multiple concurrent connections
- **Forwarding**: Enabled `AllowAgentForwarding` and `AllowTcpForwarding` for remote operations
  - **Rationale**: Utility servers often require SSH tunneling and multiple concurrent sessions

### Journald Storage Exceptions
- **SystemMaxUse**: Reduced from 1G to 500M
- **SystemKeepFree**: Reduced from 2G to 1G
- **MaxRetentionSec**: Reduced from 1month to 1week
- **MaxFileSec**: Reduced from 1week to 3days
  - **Rationale**: Storage-constrained utility servers need more conservative log retention

### Password Policy Relaxation
- **minlen**: Reduced from 14 to 8 characters
- **minclass**: Reduced from 4 to 2 character types
- **maxrepeat**: Increased from 2 to 3 consecutive characters
- **difok**: Reduced from 8 to 4 different characters from previous password
  - **Rationale**: Utility accounts often need simpler passwords for automation and service accounts

### Service Exceptions
- **Skip Disabling DHCPD on EC2**: `dhcpd`
  - **Rationale**: Disabling the DHCP client on an EC2 instance will fail to configure its network at boot, making it unreachable.
