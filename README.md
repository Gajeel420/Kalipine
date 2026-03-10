# Kalipine

A lightweight **Kali Linux Live ISO** for mobile devices, combining:

- **Sxmo** (Simple X Mobile) — minimal, touch-friendly Wayland UI
- **Kali NetHunter** meta packages — mobile pentesting toolkit
- **ARM64** target — PinePhone, PinePhone Pro, and similar hardware

---

## How It Works

This repository is a build-config overlay on top of the official Kali
[live-build-config](https://gitlab.com/kalilinux/build-scripts/live-build-config).
`build.sh` clones the upstream framework, injects the `variant-sxmo` configuration,
and invokes the standard Kali build pipeline.

```
build.sh
  ├── Installs: live-build, cdebootstrap, debootstrap, etc.
  ├── Clones:   kalilinux/live-build-config → /tmp/kali-live-build
  ├── Overlays: kali-config/variant-sxmo + kali-config/common
  └── Runs:     ./build.sh --variant sxmo --arch arm64 --verbose
```

---

## Prerequisites

Build on a **Kali Linux** host (recommended) or Debian-based system.

```bash
sudo apt update
sudo apt install -y git live-build simple-cdd cdebootstrap curl
```

For cross-compiling on an x86 host targeting ARM64, also install:

```bash
sudo apt install -y qemu-user-static binfmt-support
```

---

## Building

```bash
git clone https://github.com/Gajeel420/Kalipine.git
cd Kalipine
chmod +x build.sh
./build.sh
```

The resulting ISO is copied to `./images/` when the build succeeds:

```
images/kali-linux-rolling-live-arm64.iso
```

### Build options

You can pass extra flags directly to the upstream `build.sh`:

```bash
# Use a local apt-cacher-ng proxy to speed up repeated builds
echo "http://192.168.0.101:3142/kali/" > .mirror
./build.sh

# More verbose output
./build.sh --debug

# Skip clean between runs (faster iteration)
./build.sh --no-clean
```

---

## What's Included

### Desktop Environment
| Package | Purpose |
|---|---|
| `sxmo-utils` | Sxmo core — gesture-based mobile shell |
| `sway` | Wayland compositor (Sxmo backend) |
| `foot` | Minimal GPU terminal emulator |
| `mako` | Lightweight Wayland notification daemon |
| `bemenu` | Touch-friendly dynamic menu |

### NetHunter Pentesting
| Metapackage | Purpose |
|---|---|
| `kali-nethunter-core` | Core NetHunter base |
| `kali-tools-wireless` | Wi-Fi, Bluetooth, RFID, SDR |
| `kali-tools-exploitation` | Exploit frameworks (Metasploit, etc.) |
| `kali-tools-information-gathering` | Recon & OSINT |
| `kali-tools-sniffing-spoofing` | MITM & network interception |

### Connectivity & Hardware
- NetworkManager, BlueZ, ModemManager, PulseAudio
- Brightness control, IIO sensor support, UPower

---

## Testing the ISO

### QEMU (ARM64)

```bash
# Install QEMU
sudo apt install -y qemu-system-arm qemu-efi-aarch64

# Create a test disk
qemu-img create -f qcow2 /tmp/kali-mobile-test.img 8G

# Boot the live image
qemu-system-aarch64 \
  -M virt \
  -cpu cortex-a57 \
  -m 2G \
  -drive if=virtio,format=qcow2,file=/tmp/kali-mobile-test.img \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -cdrom images/kali-linux-rolling-live-arm64.iso \
  -boot once=d \
  -nographic
```

### Flash to SD card (real device)

```bash
# Replace /dev/sdX with your SD card device — double-check before running!
sudo dd \
  if=images/kali-linux-rolling-live-arm64.iso \
  of=/dev/sdX \
  bs=4M status=progress conv=fsync
```

---

## Verification

After booting, confirm key components are present:

```bash
# NetHunter core
dpkg -l | grep nethunter

# Sxmo
dpkg -l | grep sxmo
which sxmo_init.sh

# Wireless tools
airmon-ng --help
```

---

## Repository Layout

```
Kalipine/
├── build.sh                                   # Top-level build entry point
├── kali-config/
│   ├── variant-sxmo/
│   │   └── package-lists/
│   │       └── kali.list.chroot               # Package list for the sxmo variant
│   └── common/
│       ├── hooks/
│       │   └── live/
│       │       ├── 0010-sxmo-repo.hook.chroot # Adds Debian sid for sxmo-utils
│       │       └── 0020-sxmo-configure.hook.chroot  # System & UI config
│       └── includes.chroot/
│           └── etc/apt/preferences.d/
│               └── 10-kali-priority           # APT pinning (Kali > Debian sid)
└── README.md
```
