# Command Outputs

This file contains settings and security configurations for different services on an Ubuntu 24.04 LTS server post CIS Level 1 Hardening.

## UFW Firewall Settings
```
$ sudo ufw status verbose

Status: active
Logging: on (low)
Default: deny (incoming), allow (outgoing), disabled (routed)
New profiles: skip

To                         Action      From
--                         ------      ----
22/tcp                     ALLOW IN    Anywhere                  
5080/tcp                   ALLOW IN    Anywhere                  
68/udp                     ALLOW IN    Anywhere                  
22/tcp (v6)                ALLOW IN    Anywhere (v6)             
5080/tcp (v6)              ALLOW IN    Anywhere (v6)             
68/udp (v6)                ALLOW IN    Anywhere (v6)             

53/udp                     ALLOW OUT   Anywhere                  
53/tcp                     ALLOW OUT   Anywhere                  
80/tcp                     ALLOW OUT   Anywhere                  
443/tcp                    ALLOW OUT   Anywhere                  
123/udp                    ALLOW OUT   Anywhere                  
67/udp                     ALLOW OUT   Anywhere                  
25/tcp                     ALLOW OUT   Anywhere                  
587/tcp                    ALLOW OUT   Anywhere                  
465/tcp                    ALLOW OUT   Anywhere                  
993/tcp                    ALLOW OUT   Anywhere                  
995/tcp                    ALLOW OUT   Anywhere                  
9418/tcp                   ALLOW OUT   Anywhere                  
22/tcp                     ALLOW OUT   Anywhere                  
21/tcp                     ALLOW OUT   Anywhere                  
20/tcp                     ALLOW OUT   Anywhere                  
8080/tcp                   ALLOW OUT   Anywhere                  
8443/tcp                   ALLOW OUT   Anywhere                  
3306/tcp                   ALLOW OUT   Anywhere                  
5432/tcp                   ALLOW OUT   Anywhere                  
6379/tcp                   ALLOW OUT   Anywhere                  
11211/tcp                  ALLOW OUT   Anywhere                  
53/udp (v6)                ALLOW OUT   Anywhere (v6)             
53/tcp (v6)                ALLOW OUT   Anywhere (v6)             
80/tcp (v6)                ALLOW OUT   Anywhere (v6)             
443/tcp (v6)               ALLOW OUT   Anywhere (v6)             
123/udp (v6)               ALLOW OUT   Anywhere (v6)             
67/udp (v6)                ALLOW OUT   Anywhere (v6)             
25/tcp (v6)                ALLOW OUT   Anywhere (v6)             
587/tcp (v6)               ALLOW OUT   Anywhere (v6)             
465/tcp (v6)               ALLOW OUT   Anywhere (v6)             
993/tcp (v6)               ALLOW OUT   Anywhere (v6)             
995/tcp (v6)               ALLOW OUT   Anywhere (v6)             
9418/tcp (v6)              ALLOW OUT   Anywhere (v6)             
22/tcp (v6)                ALLOW OUT   Anywhere (v6)             
21/tcp (v6)                ALLOW OUT   Anywhere (v6)             
20/tcp (v6)                ALLOW OUT   Anywhere (v6)             
8080/tcp (v6)              ALLOW OUT   Anywhere (v6)             
8443/tcp (v6)              ALLOW OUT   Anywhere (v6)             
3306/tcp (v6)              ALLOW OUT   Anywhere (v6)             
5432/tcp (v6)              ALLOW OUT   Anywhere (v6)             
6379/tcp (v6)              ALLOW OUT   Anywhere (v6)             
11211/tcp (v6)             ALLOW OUT   Anywhere (v6)
```

## SSHD Settings
```
$ sudo sshd -T | egrep '^(permitrootlogin|maxauthtries|passwordauthentication|kexalgorithms|ciphers)'

maxauthtries 4
permitrootlogin no
passwordauthentication no
ciphers chacha20-poly1305@openssh.com,aes256-gcm@openssh.com,aes128-gcm@openssh.com,aes256-ctr,aes192-ctr,aes128-ctr
kexalgorithms curve25519-sha256,curve25519-sha256@libssh.org,diffie-hellman-group16-sha512,diffie-hellman-group18-sha512,diffie-hellman-group-exchange-sha256
```

## Sysctl Network Settings
```
$ sudo sysctl -a | grep -E 'conf.all.accept_(source_route|redirects)|tcp_syncookies'

net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.tcp_syncookies = 1
net.ipv6.conf.all.accept_redirects = 0
net.ipv6.conf.all.accept_source_route = 0
```

## AppArmor Settings
```
$ sudo aa-status

apparmor module is loaded.
125 profiles are loaded.
28 profiles are in enforce mode.
   /snap/snapd/24792/usr/lib/snapd/snap-confine
   /snap/snapd/24792/usr/lib/snapd/snap-confine//mount-namespace-capture-helper
   /usr/bin/man
   /usr/lib/snapd/snap-confine
   /usr/lib/snapd/snap-confine//mount-namespace-capture-helper
   /usr/sbin/chronyd
   lsb_release
   man_filter
   man_groff
   nvidia_modprobe
   nvidia_modprobe//kmod
   plasmashell
   plasmashell//QtWebEngineProcess
   rsyslogd
   snap-update-ns.amazon-ssm-agent
   tcpdump
   ubuntu_pro_apt_news
   ubuntu_pro_esm_cache
   ubuntu_pro_esm_cache//apt_methods
   ubuntu_pro_esm_cache//apt_methods_gpgv
   ubuntu_pro_esm_cache//cloud_id
   ubuntu_pro_esm_cache//dpkg
   ubuntu_pro_esm_cache//ps
   ubuntu_pro_esm_cache//ubuntu_distro_info
   ubuntu_pro_esm_cache_systemctl
   ubuntu_pro_esm_cache_systemd_detect_virt
   unix-chkpwd
   unprivileged_userns
6 profiles are in complain mode.
   snap.amazon-ssm-agent.amazon-ssm-agent
   snap.amazon-ssm-agent.ssm-cli
   transmission-cli
   transmission-daemon
   transmission-gtk
   transmission-qt
0 profiles are in prompt mode.
0 profiles are in kill mode.
91 profiles are in unconfined mode.
   1password
   Discord
   MongoDB Compass
   QtWebEngineProcess
   balena-etcher
   brave
   buildah
   busybox
   cam
   ch-checkns
   ch-run
   chrome
   crun
   devhelp
   element-desktop
   epiphany
   evolution
   firefox
   flatpak
   foliate
   geary
   github-desktop
   goldendict
   ipa_verify
   kchmviewer
   keybase
   lc-compliance
   libcamerify
   linux-sandbox
   loupe
   lxc-attach
   lxc-create
   lxc-destroy
   lxc-execute
   lxc-stop
   lxc-unshare
   lxc-usernsexec
   mmdebstrap
   msedge
   nautilus
   notepadqq
   obsidian
   opam
   opera
   pageedit
   podman
   polypane
   privacybrowser
   qcam
   qmapshack
   qutebrowser
   rootlesskit
   rpm
   rssguard
   runc
   sbuild
   sbuild-abort
   sbuild-adduser
   sbuild-apt
   sbuild-checkpackages
   sbuild-clean
   sbuild-createchroot
   sbuild-destroychroot
   sbuild-distupgrade
   sbuild-hold
   sbuild-shell
   sbuild-unhold
   sbuild-update
   sbuild-upgrade
   scide
   signal-desktop
   slack
   slirp4netns
   steam
   stress-ng
   surfshark
   systemd-coredump
   thunderbird
   toybox
   trinity
   tup
   tuxedo-control-center
   userbindmount
   uwsgi-core
   vdens
   virtiofsd
   vivaldi-bin
   vpnns
   vscode
   wike
   wpcom
5 processes have profiles defined.
3 processes are in enforce mode.
   /usr/sbin/chronyd (769) 
   /usr/sbin/chronyd (778) 
   /usr/sbin/rsyslogd (746) rsyslogd
2 processes are in complain mode.
   /snap/amazon-ssm-agent/11797/amazon-ssm-agent (647) snap.amazon-ssm-agent.amazon-ssm-agent
   /snap/amazon-ssm-agent/11797/ssm-agent-worker (978) snap.amazon-ssm-agent.amazon-ssm-agent
0 processes are in prompt mode.
0 processes are in kill mode.
0 processes are unconfined but have a profile defined.
0 processes are in mixed mode.
```