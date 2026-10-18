#!/usr/bin/env python3
"""
Cowrie Honeypot Log & Threat Intelligence Analyzer
Parses structured JSON logs and produces executive telemetry summaries.
"""

import json
from collections import Counter
from pathlib import Path

LOG_FILE = Path(__file__).parent / "logs" / "cowrie.json"


def analyze():
    if not LOG_FILE.exists():
        print(f"Log file {LOG_FILE} not found!")
        return

    sessions = set()
    logins_failed = Counter()
    logins_success = Counter()
    commands = []
    downloads = []
    ssh_versions = Counter()
    src_ips = Counter()

    with LOG_FILE.open("r", encoding="utf-8") as f:
        for line in f:
            try:
                event = json.loads(line.strip())
            except json.JSONDecodeError:
                continue

            session = event.get("session")
            if session:
                sessions.add(session)

            eventid = event.get("eventid")
            src_ip = event.get("src_ip")
            if src_ip:
                src_ips[src_ip] += 1

            if eventid == "cowrie.client.version":
                version = event.get("version")
                if version:
                    ssh_versions[version] += 1

            elif eventid == "cowrie.login.failed":
                u = event.get("username", "unknown")
                p = event.get("password", "unknown")
                logins_failed[f"{u}:{p}"] += 1

            elif eventid == "cowrie.login.success":
                u = event.get("username", "unknown")
                p = event.get("password", "unknown")
                logins_success[f"{u}:{p}"] += 1

            elif eventid == "cowrie.command.input":
                cmd = event.get("input", "").strip()
                if cmd:
                    commands.append(cmd)

            elif eventid == "cowrie.session.file_download":
                url = event.get("url", event.get("destfile", "unknown"))
                sha = event.get("shasum", "unknown")
                downloads.append({"target": url, "sha256": sha})

    print("=" * 65)
    print("       COWRIE HONEYPOT THREAT INTELLIGENCE REPORT")
    print("=" * 65)
    print(f"[*] Total Unique Attacker Sessions : {len(sessions)}")
    print(f"[*] Total Attacking Source IPs     : {len(src_ips)}")
    print(f"[*] Failed Login Trials Recorded   : {sum(logins_failed.values())}")
    print(f"[*] Successful Logins Allowed      : {sum(logins_success.values())}")
    print(f"[*] Total Post-Compromise Commands : {len(commands)}")
    print(f"[*] Intercepted Payloads/Downloads : {len(downloads)}")
    print("-" * 65)

    print("\n[+] Top Failed Credentials Tested (Username:Password):")
    for cred, count in logins_failed.most_common(5):
        print(f"    - {cred:<25} ({count} attempts)")

    print("\n[+] Successful Logins (Allowed Access):")
    for cred, count in logins_success.most_common(5):
        print(f"    - {cred:<25} ({count} sessions)")

    print("\n[+] Top Post-Breach Attacker Commands Executed:")
    # clean commands display
    flat_cmds = []
    for c in commands:
        for sub_c in c.split(";"):
            cleaned = sub_c.strip()
            if cleaned:
                flat_cmds.append(cleaned)
    for cmd, count in Counter(flat_cmds).most_common(8):
        print(f"    $ {cmd:<35} (executed {count}x)")

    if downloads:
        print("\n[+] Intercepted Malware Payloads & Staged Scripts:")
        for dl in downloads:
            print(f"    - Target : {dl['target']}")
            print(f"      SHA256 : {dl['sha256']}")

    print("\n" + "=" * 65)


if __name__ == "__main__":
    analyze()
