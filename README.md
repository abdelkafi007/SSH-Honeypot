# 🪤 SSH Honeypot (Deception Engineering & Threat Intelligence)

[![Docker](https://img.shields.io/badge/Docker-Ready-blue.svg?logo=docker)](https://www.docker.com/)
[![Python](https://img.shields.io/badge/Python-3.11-green.svg?logo=python)](https://www.python.org/)
[![License](https://img.shields.io/badge/License-MIT-orange.svg)](LICENSE)

An interactive, containerized **SSH Honeypot** built from scratch using **Cowrie** and **Docker**. Designed to divert adversaries away from legitimate infrastructure, safely capture credential brute-force attacks, record post-compromise keystrokes, and produce structured threat intelligence telemetry.

---

## 📌 Executive Summary

Traditional network defenses (such as firewalls and IPS) silently drop malicious probes, leaving defenders blind to emerging attacker tooling, targeted credential dictionaries, and adversary commands.

This project deploys a medium-to-high interaction decoy SSH server configured with a simulated Linux filesystem. It captures:
* **Credential stuffing velocity & dictionary patterns** (`cowrie.login.failed`, `cowrie.login.success`)
* **Cryptographic client fingerprints** (HASSH algorithms & SSH banners)
* **Post-compromise terminal commands** (System reconnaissance, privilege escalation, and anti-forensics)
* **Intercepted malware droppers** (Automated quarantine and SHA-256 calculation for `wget`/`curl` downloads)
* **Full TTY session recordings** (Keystroke-by-keystroke interactive terminal replays)

---

## 🏛️ Architecture & Deception Lifecycle

```mermaid
flowchart LR
    A["Adversary / Botnet"] -->|"Decoy Port 2222 / 22"| B["Containerized Cowrie Honeypot"]
    A -.->|"Hidden / Protected"| C["Legitimate Production Assets"]
    
    subgraph "Honeypot Decoy Sandbox"
        B --> D["Credential Logging (JSON)"]
        B --> E["TTY Keystroke Recordings"]
        B --> F["Quarantined Malware Downloads"]
    end
    
    D & E & F --> G["Threat Intelligence Analyzer (Python / SIEM)"]
```

The deception lifecycle operates across four core phases:
1. **Fake SSH Server:** Exposes a decoy listener emulating standard `OpenSSH 8.9p1 Ubuntu-3ubuntu0.6`.
2. **Simulated Linux Environment:** Presents a synthetic root filesystem (`prod-srv01`) and command interpreter.
3. **Activity Recording:** Silently intercepts authentications, commands, and file transfers.
4. **Threat Analytics:** Ingests structured JSON logs to extract Indicators of Compromise (IoCs).

---

## 📂 Project Structure

```text
SSH-Honeypot/
├── Dockerfile                # Custom Docker build recipe from Debian Bookworm slim
├── docker-compose.yml        # Orchestration with persistent host volume mounts
├── build.sh                  # One-click Docker image build script
├── run.sh                    # Container startup and management utility
├── simulate_attack.sh        # Automated multi-phase attack simulation script
├── analyze_logs.py           # Python parser generating threat intelligence reports
├── etc/
│   └── cowrie.cfg            # Honeypot decoy persona & logging configuration
├── logs/
│   ├── cowrie.json           # Structured JSON telemetry (SIEM-ready)
│   └── cowrie.log            # Human-readable event text log
├── downloads/                # Quarantined payloads & malware droppers (SHA-256)
└── tty/                      # Interactive terminal session playback files
```

---

## 🛠️ Technology Stack

| Component | Technology | Role |
| :--- | :--- | :--- |
| **Daemon** | [Cowrie](https://github.com/cowrie/cowrie) | Medium-to-high interaction SSH honeypot engine |
| **Container Engine** | Docker / Podman | Isolated, rootless process sandboxing |
| **Runtime** | Python 3.11 | Powers Twisted Conch asynchronous SSH event loop |
| **Cryptography** | OpenSSL (`libssl-dev`) & `cffi` (`libffi-dev`) | Handshake negotiation, host keys, and cipher suites |
| **Telemetry** | JSON Lines & Asciinema TTY | Real-time structured event logs and replay streams |

---

## 🚀 Quick Start Guide

### 1. Clone the Repository
```bash
git clone https://github.com/abdelkafi007/SSH-Honeypot.git
cd SSH-Honeypot
```

### 2. Build the Docker Image
```bash
chmod +x build.sh run.sh simulate_attack.sh
./build.sh
```

### 3. Launch the Honeypot
```bash
./run.sh
```
Cowrie will begin listening on `0.0.0.0:2222`.

### 4. Monitor Live Events
```bash
docker logs -f cowrie-honeypot
```

---

## ⚔️ Simulating Attacks & Capturing Telemetry

To test the honeypot and populate telemetry without waiting for internet scanners, run the bundled attack simulator:

```bash
./simulate_attack.sh
```

This script executes a four-phase offensive operation:
* **Phase 1 (Credential Stuffing):** Dictionary brute-force testing common accounts (`postgres`, `oracle`, `admin`, `ubuntu`, `test`).
* **Phase 2 (Breach & Recon):** Successful authentication into `root@prod-srv01` executing system discovery (`uname -a`, `cat /etc/passwd`, `lscpu`, `crontab -l`).
* **Phase 3 (Malware Dropper):** Intercepted `wget`/`curl` payload staging mimicking crypto-miner botnets (`xmrig_miner.sh`).
* **Phase 4 (Persistence & Anti-Forensics):** Injection of adversary SSH authorized keys and history clearing (`history -c`).

---

## 📊 Threat Intelligence Log Analysis

Analyze captured events using [`analyze_logs.py`](analyze_logs.py):

```bash
python3 analyze_logs.py
```

### Sample Output:
```text
=================================================================
       COWRIE HONEYPOT THREAT INTELLIGENCE REPORT
=================================================================
[*] Total Unique Attacker Sessions : 20
[*] Total Attacking Source IPs     : 1
[*] Failed Login Trials Recorded   : 2
[*] Successful Logins Allowed      : 13
[*] Total Post-Compromise Commands : 14
[*] Intercepted Payloads/Downloads : 4
-----------------------------------------------------------------

[+] Top Failed Credentials Tested (Username:Password):
    - root:123456               (2 attempts)

[+] Successful Logins (Allowed Access):
    - root:admin                (4 sessions)
    - admin:admin123            (1 sessions)
    - user:password             (1 sessions)
    - support:support           (1 sessions)
    - postgres:postgres         (1 sessions)

[+] Top Post-Breach Attacker Commands Executed:
    $ whoami                              (executed 2x)
    $ id                                  (executed 2x)
    $ uname -a                            (executed 2x)
    $ cat /etc/issue                      (executed 1x)
    $ cat /etc/passwd                     (executed 1x)

[+] Intercepted Malware Payloads & Staged Scripts:
    - Target : http://example.com/xmrig_miner.sh
      SHA256 : 25ddf2c883e0d1958ea971d279a7e4f0fd446724ee3db7db19dadabd4a62e484
    - Target : /root/.ssh/authorized_keys
      SHA256 : 0b8c44b5298185231efc5d4682928cdcf811cee0a3b3b006a97667c584030777
=================================================================
```

---

## 🎬 Keystroke Session Playback

To watch an interactive replay of an attacker session:
```bash
docker exec -it cowrie-honeypot playlog /home/cowrie/cowrie-git/var/lib/cowrie/tty/<session_file>
```

---

## 🛡️ MITRE ATT&CK Mapping

| Tactic | Technique ID | Description Observed |
| :--- | :--- | :--- |
| **Credential Access** | [T1110.001](https://attack.mitre.org/techniques/T1110/001/) | Password Guessing / Dictionary Brute Force against SSH listener |
| **Discovery** | [T1082](https://attack.mitre.org/techniques/T1082/) | System Information Discovery (`uname -a`, `lscpu`, `/etc/issue`) |
| **Discovery** | [T1087.001](https://attack.mitre.org/techniques/T1087/001/) | Local Account Discovery (`cat /etc/passwd`) |
| **Persistence** | [T1098.004](https://attack.mitre.org/techniques/T1098/004/) | Account Manipulation: SSH Authorized Keys modification |
| **Defense Evasion** | [T1070.003](https://attack.mitre.org/techniques/T1070/003/) | Indicator Removal on Host: Clear Command History (`history -c`) |

---

## 📜 License
This project is open-source and available under the [MIT License](LICENSE).
