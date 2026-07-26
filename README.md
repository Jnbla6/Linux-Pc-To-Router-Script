<div align="center">

# PC-TO-ROUTER LINUX SCRIPT
### *Interactive Network Router & MTU Troubleshooting Suite*

[![Bash Shell](https://img.shields.io/badge/Language-Bash-4EAA25?style=for-the-badge&logo=gnu-bash&logoColor=white)](https://www.gnu.org/software/bash/)
[![Linux OS](https://img.shields.io/badge/Platform-Linux-FCC624?style=for-the-badge&logo=linux&logoColor=black)](https://www.kernel.org/)

*An elite, interactive CLI tool engineered by Badr to transform a Linux PC into a fully-managed network routing node with advanced packet inspection, MTU control, and automated subnet routing.*

</div>

---

## Overview

**PC-to-Router** is a high-reliability, production-grade Bash automation utility built for systems engineers, network administrators, and researchers. It bridges the gap between complex network troubleshooting and clean user experience by providing a dynamic interactive dashboard, robust regex-driven input validation, and real-time kernel packet telemetry.

Whether you're building a physical lab topology, dissecting IP fragmentation black holes, or managing dual-interface routing, this tool gives you absolute control right from your terminal.

---

## Core Features

*   **📊 Live Status Dashboard:** Real-time system monitoring displaying kernel IP forwarding states, active network interfaces, IP addresses, and routing tables.
*   **🛡️ Bulletproof Input Validation:** Strict Readline-enabled inputs backed by regular expressions to prevent bad interface names, invalid CIDR formats, or out-of-range MTU values.
*   **⚙️ Core Routing Engine:** Instant reconfiguration of WAN/LAN interfaces, dynamic IP flushing, and default gateway manipulation.
*   **🔍 Advanced Packet Monitor:** Integrated `tcpdump` telemetry capturing live IP fragmentation flags (`More Fragments`) to diagnose network bottlenecks.
*   **🔧 Granular MTU Control:** Modify interface MTUs on the fly (supporting standard frames up to 9000-byte Jumbo frames).
*   **☢️ Reset Subsystem:** A safe, confirmed cleanup routine that flushes all active IP configurations, resets MTUs to standard defaults, and safely disables IP forwarding.

---

## 🎛️ Interactive Dashboard Preview

```text
==================================================================================================================
    [WAN]     ██████╗   ██████╗   ████████╗ ██████╗     ██████╗  ██████╗ ██╗   ██╗████████╗███████╗██████╗ 
      ║       ██╔══██╗ ██╔════╝      ██║   ██║   ██║    ██╔══██╗██╔═══██╗██║   ██║╚══██╔══╝██╔════╝██╔══██╗
  ╔═══╩═══╗   ██████╔╝ ██║           ██║   ██║   ██║    ██████╔╝██║   ██║██║   ██║   ██║   █████╗  ██████╔╝
  ║ ■ ■ ■ ║   ██╔═══╝  ██║           ██║   ██║   ██║    ██╔══██╗██║   ██║██║   ██║   ██║   ██╔══╝  ██╔══██╗
  ╚═══╦═══╝   ██║      ╚██████╗      ██║   ╚██████╔╝    ██║  ██║╚██████╔╝╚██████╔╝   ██║   ███████╗██║  ██║
     ╔╩╗      ╚═╝       ╚═════╝      ╚═╝    ╚═════╝     ╚═╝  ╚═╝ ╚═════╝  ╚═════╝    ╚═╝   ╚══════╝╚═╝  ╚═╝
     LAN                                         S C R I P T by Badr                                  
==================================================================================================================
[System State] Uptime: up 2 hours, 15 minutes
IP Forwarding: 1

[Network Interfaces]
 eth0            UP         192.168.1.1/24
 eth1            UP         192.168.2.1/24

[Routing Table]
  default via 192.168.1.1 dev eth0
  192.168.1.0/24 dev eth0 proto kernel scope link src 192.168.1.1
  192.168.2.0/24 dev eth1 proto kernel scope link src 192.168.2.1
==================================================================================================================
  1) Configure as Router    3) Set Interface MTU
  2) Monitor Traffic        4) Factory Reset Network
  5) Exit
------------------------------------------------------------------------------------------------------------------
Select an operation (1-5):
```

## 🛠️ Installation & Usage
Clone or Download the repository to your Linux system:
```
Bash
git clone https://github.com/JNBLA6/linux-pc-to-router-script.git
cd pc-to-router.sh
```

Grant Execution Permissions:
```
Bash
chmod u+x pc-to-router.sh
```

Run as Root (Required for kernel-level networking changes):
```
Bash
sudo ./pc-to-router.sh
```

## 💡 How It Works Under the Hood
IP Forwarding (net.ipv4.ip_forward=1): Temporarily or persistently alters the Linux kernel runtime parameters to allow packet routing between isolated subnets.

Interface Flushing & Binding: Safely wipes stale configurations (ip addr flush) before applying new CIDR blocks to prevent routing table pollution.

MTU Black Hole Detection: By adjusting interface MTU limits below standard link layers, it forces local packet fragmentation and logs low-level state changes using raw socket filters via tcpdump.

## By @Badr
