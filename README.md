# SSH Honeypot: Deception Engineering & Threat Intelligence

[![Docker](https://img.shields.io/badge/docker-container-2496ED?logo=docker&logoColor=white)](https://www.docker.com/)
[![Python](https://img.shields.io/badge/python-3.11-3776AB?logo=python&logoColor=white)](https://www.python.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

An interactive, containerized SSH honeypot deployment utilizing Cowrie on Debian Bookworm. Designed for adversary deception, intrusion telemetry capture, and threat intelligence collection in monitored environments.

---

## Overview

Traditional perimeter controls (firewalls, IDS/IPS) drop or block malicious probes, which prevents visibility into adversary tooling, target credential dictionaries, and post-authentication behaviors.

This project implements a medium-to-high interaction decoy SSH service configured with a synthetic filesystem and command interpreter. The deployment captures:

- **Authentication Attempts**: Brute-force velocity, credential stuffing patterns, and targeted accounts (`cowrie.login.failed`, `cowrie.login.success`).
- **Cryptographic Fingerprints**: Client SSH banners, key exchange algorithms, and HASSH fingerprints.
- **Post-Compromise Activity**: Full command history, file creation, privilege escalation, and anti-forensics tactics.
- **Payload Interception**: Automatic isolation and SHA-256 hashing of files retrieved via `wget` and `curl`.
- **TTY Session Recordings**: Microsecond-accurate pseudo-terminal stream capture for replay and behavioral analysis.

---

## Architecture

```mermaid
flowchart LR
    A["Attacker / Scanner"] -->|"SSH Connection (Port 2222)"| B["Cowrie Honeypot Container"]
    A -.->|"Isolated from"| C["Production Infrastructure"]
    
    subgraph "Honeypot Decoy Environment"
        B --> D["JSON Telemetry (cowrie.json)"]
        B --> E["Terminal Replays (TTY)"]
        B --> F["Quarantined Payloads"]
    end
    
    D & E & F --> G["Log Parser / SIEM Pipeline"]
```

The operational workflow follows four stages:

1. **Listener Emulation**: Exposes a decoy SSH daemon masquerading as `OpenSSH 8.9p1 Ubuntu-3ubuntu0.6`.
2. **Environment Simulation**: Serves an emulated Linux userland (`prod-srv01`) with common system utilities.
3. **Data Collection**: Records all inbound network negotiations, credentials, and shell interactions.
4. **Analysis**: Parses structured JSON event logs to extract Indicators of Compromise (IoCs).

---

## Project Structure

```text
SSH-Honeypot/
├── Dockerfile              # Container build definition (Python 3.11 / Debian Bookworm)
├── docker-compose.yml      # Service specification with persistent volume mounts
├── build.sh                # Container image build script
├── run.sh                  # Container startup script with process management
├── simulate_attack.sh      # Automated multi-phase attack simulation script
├── analyze_logs.py         # Python log parser and report generator
├── etc/
│   └── cowrie.cfg          # Honeypot daemon and logging configuration
├── logs/
│   ├── cowrie.json         # Structured JSON event log
│   └── cowrie.log          # Standard plaintext operational log
├── downloads/              # Quarantined payloads and scripts (SHA-256 named)
├── tty/                    # Binary session recordings for playback
└── docs/
    └── SSH-Honeypot-Project-Report.pdf
```

---

## Technical Specifications

| Layer | Implementation | Details |
| :--- | :--- | :--- |
| **Daemon** | Cowrie | Medium-to-high interaction SSH emulation engine |
| **Containerization** | Docker | Non-root daemon container with volume isolation |
| **Runtime** | Python 3.11 | Twisted Conch asynchronous network event loop |
| **Cryptography** | OpenSSL (`libssl`), `cffi` (`libffi`) | Protocol handshakes, host keys, and cipher suites |
| **Telemetry Format** | JSON Lines (JSONL) | Structured schema compatible with Elastic, Splunk, and custom parsers |

---

## Deployment

### Prerequisites
- Docker Engine $\ge 20.10$ or Podman $\ge 4.0$
- Bash shell environment

### Build and Run

1. Clone repository:
   ```bash
   git clone https://github.com/abdelkafi007/SSH-Honeypot.git
   cd SSH-Honeypot
   ```

2. Make helper scripts executable:
   ```bash
   chmod +x build.sh run.sh simulate_attack.sh
   ```

3. Build the container image:
   ```bash
   ./build.sh
   ```

4. Start the honeypot:
   ```bash
   ./run.sh
   ```

The daemon binds to `0.0.0.0:2222` on the host. To stream container logs in real time:
```bash
docker logs -f cowrie-honeypot
```

---

## Attack Simulation

A simulation script ([`simulate_attack.sh`](simulate_attack.sh)) is provided to generate reproducible telemetry for validation and testing:

```bash
./simulate_attack.sh
```

The script executes four testing phases:
- **Phase 1: Credential Stuffing**: Brute-force pass over common accounts (`root`, `admin`, `postgres`, `oracle`, `ubuntu`, `test`).
- **Phase 2: System Enumeration**: Authenticated session running baseline recon (`uname -a`, `id`, `cat /etc/passwd`, `lscpu`, `crontab -l`).
- **Phase 3: Payload Delivery**: Staging and execution of synthetic droppers via `wget`/`curl`.
- **Phase 4: Persistence**: Backdoor key injection into `/root/.ssh/authorized_keys` followed by command history clearance (`history -c`).

---

## Telemetry and Log Analysis

Structured event data is written to [`logs/cowrie.json`](logs/cowrie.json). Use [`analyze_logs.py`](analyze_logs.py) to generate an executive threat intelligence summary:

```bash
python3 analyze_logs.py
```

### Output Example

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

## Session Playback

Cowrie logs raw terminal interactions to the `tty/` directory. Recorded sessions can be replayed inside the container:

```bash
docker exec -it cowrie-honeypot playlog /home/cowrie/cowrie-git/var/lib/cowrie/tty/<session_file>
```

---

## MITRE ATT&CK Mapping

| Tactic | Technique ID | Observed Behavior |
| :--- | :--- | :--- |
| **Credential Access** | [T1110.001](https://attack.mitre.org/techniques/T1110/001/) | Password Guessing / Dictionary attacks against SSH listener |
| **Discovery** | [T1082](https://attack.mitre.org/techniques/T1082/) | System Information Discovery (`uname -a`, `lscpu`, `/etc/issue`) |
| **Discovery** | [T1087.001](https://attack.mitre.org/techniques/T1087/001/) | Local Account Enumeration (`cat /etc/passwd`) |
| **Persistence** | [T1098.004](https://attack.mitre.org/techniques/T1098/004/) | SSH Authorized Keys injection |
| **Defense Evasion** | [T1070.003](https://attack.mitre.org/techniques/T1070/003/) | Clear Command History (`history -c`) |

---

## Security Considerations

- **Least Privilege**: The container runs under an unprivileged `cowrie` user account (UID 1000).
- **Network Segmentation**: Production SSH should never share a port or host network namespace with honeypot instances.
- **Egress Filtering**: In internet-facing deployments, outbound network access from the container should be blocked or strictly throttled to prevent the node from participating in distributed denial-of-service (DDoS) campaigns or lateral exploitation.

---

## License

This project is released under the [MIT License](LICENSE).
