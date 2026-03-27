
# 🧩 Home DNS Server Setup (macOS + QEMU + Debian + Pi-hole + Unbound)

---

# 🎯 Goal

Build a minimal, reliable DNS server:

- macOS host (Intel Mac)
- QEMU VM (Debian)
- Pi-hole (DNS filtering)
- Unbound (recursive DNS)
- Static IP: **192.168.2.201**
- Accessible from all devices in LAN

---

# 🏗️ Phase 1 — Host Setup (macOS)

## Install QEMU (MacPorts)

```bash
sudo port install qemu
qemu-system-x86_64 --version
````

---

## Download Debian ISO

```bash
curl -LO https://cdimage.debian.org/debian-cd/current/amd64/iso-cd/debian-12.5.0-amd64-netinst.iso
```

---

## Create VM Disk

```bash
qemu-img create -f qcow2 debian-vm.qcow2 8G
```

---

# 🖥️ Phase 2 — Install Debian

```bash
qemu-system-x86_64 \
  -m 2048 \
  -smp 4 \
  -drive file=debian-vm.qcow2,format=qcow2 \
  -cdrom debian-12.12.0-amd64-netinst.iso \
  -boot d \
  -netdev user,id=n1 \
  -device e1000,netdev=n1
```

---

## Add user to sudo

```bash
su root
/usr/sbin/usermod -aG sudo rashed
exit
```

---

# ⚙️ Phase 3 — Shell Setup

## Extend PATH

```bash
nano ~/.bashrc.local
```

```bash
export PATH="$PATH:/usr/sbin:/sbin"
```

```bash
nano ~/.bashrc
```

Add:

```bash
[ -f ~/.bashrc.local ] && . ~/.bashrc.local
```

---

# 🖧 Phase 4 — Enable Headless Mode

```bash
sudo nano /etc/default/grub
```

Change:

```bash
GRUB_CMDLINE_LINUX_DEFAULT=""
GRUB_CMDLINE_LINUX="console=tty0 console=ttyS0,115200n8"
```

Apply:

```bash
sudo update-grub
sudo systemctl enable serial-getty@ttyS0.service
sudo shutdown now
```

---

# 🔌 Phase 5 — Run VM (Bridged Networking)

```bash
sudo qemu-system-x86_64 \
  -accel hvf \
  -m 2048 \
  -smp 4 \
  -cpu host \
  -drive file=debian-vm.qcow2,format=qcow2 \
  -nic vmnet-bridged,ifname=en0,model=e1000 \
  -nographic \
  -serial mon:stdio
```

---

# 📦 Phase 6 — Base Packages

```bash
sudo apt install -y \
sudo \
vim \
nano \
curl \
wget \
git \
htop \
tmux \
tree \
rsync \
unzip \
zip \
bash-completion \
dnsutils \
net-tools \
iproute2 \
iftop \
iotop \
ncdu \
lsof \
ufw \
fail2ban
```

---

# 🔐 Phase 7 — Firewall

```bash
sudo ufw allow 22/tcp
sudo ufw allow 53/tcp
sudo ufw allow 53/udp
sudo ufw allow 80/udp

sudo ufw enable
sudo ufw status
```

---

# 🌐 Phase 8 — Static IP Configuration

```bash
sudo nano /etc/network/interfaces
```

```bash
# loopback
auto lo
iface lo inet loopback

# primary interface
auto ens3
iface ens3 inet static
    address 192.168.2.201
    netmask 255.255.255.0
    gateway 192.168.2.1
    dns-nameservers 127.0.0.1
```

Apply:

```bash
sudo systemctl restart networking
hostname -I
```

---

# 🧱 Phase 9 — Pi-hole Installation

```bash
curl -sSL https://install.pi-hole.net | bash
```

---

# 🔁 Phase 10 — Unbound Installation

```bash
sudo apt install unbound -y
```

## Root hints

```bash
sudo wget -O /var/lib/unbound/root.hints https://www.internic.net/domain/named.cache
```

---

## Unbound Configuration

```bash
sudo nano /etc/unbound/unbound.conf.d/pihole.conf
```

Paste:

```bash
server:
    verbosity: 0
    interface: 127.0.0.1
    port: 5335
    do-ip4: yes
    do-udp: yes
    do-tcp: yes

    # Root hints
    root-hints: "/var/lib/unbound/root.hints"

    # Hardening
    harden-glue: yes
    harden-dnssec-stripped: yes
    harden-below-nxdomain: yes
    use-caps-for-id: yes
    hide-identity: yes
    hide-version: yes

    # DNSSEC validation — THIS is what was missing
    val-permissive-mode: no

    # Performance
    edns-buffer-size: 1232
    prefetch: yes
    prefetch-key: yes
    num-threads: 1

    # Fix so-rcvbuf warning
    so-rcvbuf: 4m

    # Private ranges
    private-address: 192.168.0.0/16
    private-address: 10.0.0.0/8
    private-address: 172.16.0.0/12
    private-address: 169.254.0.0/16
```

---

## Enable Unbound

```bash
sudo systemctl enable unbound
sudo systemctl restart unbound
```

---

---

# 🔗 Phase 11 — Configure Pi-hole to Use Unbound

## 1. Open Pi-hole Web Interface

Open in browser:

```
http://192.168.2.201/admin
```

---

## 2. Go to DNS Settings

Navigate:

```
Settings → DNS
```

---

## 3. Disable External DNS Providers

❌ Uncheck ALL of these:

* Google
* Cloudflare
* Quad9
* OpenDNS
* Any other upstream provider

---

## 4. Add Custom Upstream DNS

In **Custom 1 (IPv4)** add:

```
127.0.0.1#5335
```

---

## 5. Enable DNSSEC (IMPORTANT)

✔ Enable:

```
Use DNSSEC
```

Reason:

* Works together with Unbound for validation
* Ensures authenticity of DNS responses

---

## 6. Save Settings

Click:

```
Save
```

---

## 7. Restart DNS Resolver (Recommended)

```bash
pihole restartdns
```

---

## 8. Verify Setup

Run inside VM:

```bash
dig google.com @127.0.0.1 -p 5335
```

Expected:

* Status: **NOERROR**
* Fast response

---

## 9. Test from Another Device

On your laptop/phone:

Set DNS manually to:

```
192.168.2.201
```

Then test:

```bash
nslookup google.com
```

---

# 🚫 Phase 12 — Disable IPv6 (Optional)

```bash
sudo nano /etc/sysctl.conf
```

```bash
net.ipv6.conf.all.disable_ipv6=1
net.ipv6.conf.default.disable_ipv6=1
```

```bash
sudo sysctl -p
```

---

# 📸 Phase 13 — Snapshots

## Create

```bash
qemu-img snapshot -c clean_install debian-vm.qcow2
```

## List

```bash
qemu-img snapshot -l debian-vm.qcow2
```

## Restore

```bash
qemu-img snapshot -a clean_install debian-vm.qcow2
```

## Delete

```bash
qemu-img snapshot -d clean_install debian-vm.qcow2
```

---

# 🧪 Verification

## Check IP

```bash
hostname -I
```

## Test DNS

```bash
dig google.com @127.0.0.1 -p 5335
```

---

# 🧠 Architecture

```
Devices (TV / Laptop / Phone)
        ↓
    Pi-hole (192.168.2.201)
        ↓
    Unbound (127.0.0.1:5335)
        ↓
    Root DNS servers
```

---

# 🔁 Minimal Fresh Setup

1. Install QEMU (port)
2. Create disk + install Debian
3. Add sudo user
4. Enable serial console
5. Run VM bridged
6. Set static IP (192.168.2.201)
7. Install packages + firewall
8. Install Pi-hole
9. Install Unbound
10. Link Pi-hole → Unbound
11. Snapshot

---

# 🚨 Common Pitfalls

* Wrong interface name (ens3)
* DNS misconfigured → no internet
* Firewall blocking port 53
* Bridged mode missing
* Not using static IP