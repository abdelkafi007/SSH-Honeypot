# SSH Honeypot (Cowrie Telemetry Lab)

A containerized [Cowrie](https://github.com/cowrie/cowrie) SSH honeypot running on Debian Bookworm, paired with a reproducible 4-phase attack simulator (`simulate_attack.sh`) and a Python log parser (`analyze_logs.py`) for extracting credentials, post-login commands, and SHA-256 payload hashes.

## What It Captures

Instead of dropping SSH probes at a firewall, the decoy exposes an emulated Linux shell (`prod-srv01`, masquerading as `OpenSSH 8.9p1 Ubuntu-3ubuntu0.6`) on port `2222` and records:

- **Login attempts:** brute-force velocity, targeted usernames/passwords (`cowrie.login.failed`, `cowrie.login.success`)
- **Client fingerprints:** SSH banners, key exchange algorithms, and HASSH fingerprints
- **Post-login commands:** shell history, recon commands, persistence attempts, and history clearing
- **Downloaded files:** files fetched via `wget`/`curl` saved under `downloads/` by SHA-256 hash
- **TTY sessions:** raw terminal streams saved under `tty/` for playback with `playlog`

## Architecture

```mermaid
flowchart LR
    A["Attacker / Simulator"] -->|"SSH (Port 2222)"| B["Cowrie Container"]
    A -.->|"Isolated from"| C["Host / Real Infra"]

    subgraph "Mounted Volumes"
        B --> D["logs/cowrie.json"]
        B --> E["tty/ recordings"]
        B --> F["downloads/ payloads"]
    end

    D --> G["analyze_logs.py"]
```

## Project Structure

```text
SSH-Honeypot/
├── Dockerfile              # Non-root Cowrie image (Python 3.11 / Debian Bookworm)
├── docker-compose.yml      # Service definition with volume mounts
├── build.sh                # Image build helper
├── run.sh                  # Container startup helper
├── simulate_attack.sh      # 4-phase local attack generator
├── analyze_logs.py         # Parses logs/cowrie.json into a readable IoC summary
├── etc/cowrie.cfg          # Cowrie daemon and logging config
├── logs/                   # cowrie.json (JSONL) and cowrie.log
├── downloads/              # Quarantined files (SHA-256 named)
├── tty/                    # Binary terminal session recordings
└── docs/SSH-Honeypot-Project-Report.pdf
```

## Setup & Deployment

### Prerequisites

- Docker >= 20.10 or Podman >= 4.0
- Python 3 (for `analyze_logs.py`)

### Build and Run

```bash
git clone https://github.com/abdelkafi007/SSH-Honeypot.git
cd SSH-Honeypot
chmod +x build.sh run.sh simulate_attack.sh
./build.sh
./run.sh
```

Cowrie listens on `0.0.0.0:2222`. Follow live logs with:

```bash
docker logs -f cowrie-honeypot
```

## Simulating an Attack

Run [`simulate_attack.sh`](simulate_attack.sh) to populate reproducible telemetry locally:

```bash
./simulate_attack.sh
```

It runs four phases against `localhost:2222`:
1. **Credential stuffing:** common accounts (`root`, `admin`, `postgres`, `oracle`, `ubuntu`, `test`)
2. **System recon:** `uname -a`, `id`, `cat /etc/passwd`, `lscpu`, `crontab -l`
3. **Payload staging:** synthetic dropper downloads via `wget`/`curl`
4. **Persistence & cleanup:** appending an SSH key to `/root/.ssh/authorized_keys` and running `history -c`

## Log Analysis

Parse [`logs/cowrie.json`](logs/cowrie.json) with [`analyze_logs.py`](analyze_logs.py):

```bash
python3 analyze_logs.py
```

Example output:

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

## Session Playback

Replay recorded terminal sessions from `tty/` inside the container:

```bash
docker exec -it cowrie-honeypot playlog /home/cowrie/cowrie-git/var/lib/cowrie/tty/<session_file>
```

## MITRE ATT&CK Coverage

| Tactic | Technique | Observed Behavior |
|---|---|---|
| Credential Access | [T1110.001](https://attack.mitre.org/techniques/T1110/001/) | SSH password guessing / brute force |
| Discovery | [T1082](https://attack.mitre.org/techniques/T1082/) | System info enumeration (`uname -a`, `lscpu`, `/etc/issue`) |
| Discovery | [T1087.001](https://attack.mitre.org/techniques/T1087/001/) | Local account discovery (`cat /etc/passwd`) |
| Persistence | [T1098.004](https://attack.mitre.org/techniques/T1098/004/) | SSH `authorized_keys` modification |
| Defense Evasion | [T1070.003](https://attack.mitre.org/techniques/T1070/003/) | Command history clearing (`history -c`) |

## Operational Notes

- The container runs as an unprivileged `cowrie` user (UID 1000).
- Keep honeypot traffic isolated from host SSH and real infrastructure; if exposed externally, restrict container egress to prevent outbound abuse.

## License

[MIT](LICENSE)
