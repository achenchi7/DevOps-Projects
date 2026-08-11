# Server Performance Stats Analyser

A lightweight, portable Bash shell script to analyze and report essential Linux server performance and system health statistics without external dependencies.

---

## Overview

Monitoring system resources is a fundamental DevOps responsibility. This script provides an instant, unified terminal overview of real-time server health, resource utilization, and top resource-consuming processes.

---

## Features

### Core Performance Metrics
- **Total CPU Usage**: Displays total CPU utilization percentage and idle percentage.
- **Memory Usage**: Reports Total, Used, Free, and Available RAM (in MB) with exact utilization percentages.
- **Disk Usage**: Summarizes storage usage for the root filesystem (`/`) and total physical disk mounts with used/free capacity and percentage.
- **Top 5 Processes by CPU Usage**: Identifies the highest CPU-consuming processes (PID, User, %CPU, %MEM, Command).
- **Top 5 Processes by Memory Usage**: Identifies the most memory-intensive processes (PID, User, %CPU, %MEM, Command).

### Additional System Insights (Stretch Goals)
- **Operating System & Kernel Version**: Detects Linux distribution details and active kernel.
- **System Uptime**: Shows duration since the last system boot.
- **Load Average**: Reports 1-minute, 5-minute, and 15-minute system load metrics.
- **Logged-in Users**: Displays total active users and their usernames.
- **Failed Login Attempts**: Audits system auth logs (`/var/log/auth.log` or `/var/log/secure`) to count failed SSH/authentication attempts.

---

## Prerequisites & Compatibility

- **OS**: Any standard Linux distribution (Ubuntu, Debian, CentOS, RHEL, Amazon Linux, Rocky Linux, Alpine, or WSL).
- **Shell**: `bash` (version 4.0+).
- **Required Tools**: Built-in POSIX utilities (`awk`, `ps`, `top`, `df`, `free`, `grep`, `uptime`, `who`).

---

## Installation & Usage

### 1. Make the Script Executable
```bash
chmod +x server-stats.sh
```

### 2. Run the Script
```bash
./server-stats.sh
```

*(Optional: Run with `sudo` if you want to inspect restricted security logs for failed login attempts on certain distros).*

---

## Sample Output

```text
======================================================
            SERVER PERFORMANCE STATS REPORT           
======================================================
Report Generated: 2026-08-11 14:30:11 EAT
Hostname        : prod-web-server-01

--- [System Overview] ---
  OS Version:      Ubuntu 24.04.1 LTS
  Kernel:          6.6.114.1-microsoft-standard-WSL2
  Uptime:          up 5 days, 1 hour, 19 minutes
  Load Average:    1m: 0.21 | 5m: 0.12 | 15m: 0.03
  Active Users:    1 logged in (admin)
  Failed Logins:   0 failed SSH/login attempt(s) recorded

--- [Total CPU Usage] ---
  CPU Usage:       4.20% (Idle: 95.8%)

--- [Total Memory Usage] ---
  Total Memory :     3690 MB
  Used Memory  :     2569 MB (69.62%)
  Free Memory  :      805 MB (21.82%)
  Available    :     1120 MB (30.35%)

--- [Total Disk Usage] ---
  Root Filesystem (/):
    Total Size :    1007G
    Used Space :      31G (4%)
    Free Space :     926G

  All Mounted Storage (Total):
    Total Size :     1.7T
    Used Space :     568G (35%)
    Free Space :     1.1T

--- [Top 5 Processes by CPU Usage] ---
  PID      USER         %CPU     %MEM     COMMAND
  --------------------------------------------------------
  94856    admin        11.1     0.0      bash
  250      jenkins      1.7      21.3     java
  1267     admin        1.6      24.6     java
  416      mysql        1.0      10.5     mysqld
  430      root         0.3      2.2      dockerd

--- [Top 5 Processes by Memory Usage] ---
  PID      USER         %CPU     %MEM     COMMAND
  --------------------------------------------------------
  1267     admin        1.6      24.6     java
  250      jenkins      1.7      21.3     java
  416      mysql        1.0      10.5     mysqld
  430      root         0.3      2.2      dockerd
  310      root         0.3      1.3      containerd

======================================================
                   End of Report                      
======================================================
```
