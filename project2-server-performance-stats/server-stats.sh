#!/bin/bash

# ==============================================================================
# Server Performance Stats (server-stats.sh)
# ==============================================================================
# Description:
#   Collects and displays basic and extended Linux server performance metrics:
#     - OS Version, Kernel, System Uptime, Load Average
#     - Total CPU Usage (%)
#     - Total Memory Usage (Total, Used, Free, Available with Percentages)
#     - Total Disk Usage (Total, Used, Free with Percentages)
#     - Top 5 Processes by CPU Usage
#     - Top 5 Processes by Memory Usage
#     - Logged-in Users & Failed Login Attempts
# ==============================================================================

# Formatting Colors (disabled if non-interactive)
BOLD="\033[1m"
GREEN="\033[32m"
CYAN="\033[36m"
YELLOW="\033[33m"
RESET="\033[0m"

echo -e "${BOLD}${CYAN}======================================================${RESET}"
echo -e "${BOLD}${CYAN}            SERVER PERFORMANCE STATS REPORT           ${RESET}"
echo -e "${BOLD}${CYAN}======================================================${RESET}"
echo -e "Report Generated: $(date '+%Y-%m-%d %H:%M:%S %Z')"
echo -e "Hostname        : $(hostname)"
echo ""

# ------------------------------------------------------------------------------
# 1. System Information & Stretch Goals (OS, Uptime, Load Average)
# ------------------------------------------------------------------------------
echo -e "${BOLD}${YELLOW}--- [System Overview] ---${RESET}"

# OS Version
if [ -f /etc/os-release ]; then
  OS_NAME=$(grep -E '^PRETTY_NAME=' /etc/os-release | cut -d= -f2 | tr -d '"')
else
  OS_NAME=$(uname -s -r)
fi
echo -e "  ${BOLD}OS Version:${RESET}      $OS_NAME"

# Kernel
echo -e "  ${BOLD}Kernel:${RESET}          $(uname -r)"

# Uptime
if command -v uptime >/dev/null 2>&1; then
  if uptime -p >/dev/null 2>&1; then
    UPTIME_INFO=$(uptime -p)
  else
    UPTIME_INFO=$(uptime | awk -F',  ' '{print $1}')
  fi
  echo -e "  ${BOLD}Uptime:${RESET}          $UPTIME_INFO"
fi

# Load Average (1m, 5m, 15m)
if [ -f /proc/loadavg ]; then
  LOAD_AVG=$(awk '{printf "1m: %s | 5m: %s | 15m: %s", $1, $2, $3}' /proc/loadavg)
  echo -e "  ${BOLD}Load Average:${RESET}    $LOAD_AVG"
fi

# Logged In Users
USER_COUNT=$(who 2>/dev/null | wc -l)
LOGGED_USERS=$(who 2>/dev/null | awk '{print $1}' | sort -u | tr '\n' ' ')
echo -e "  ${BOLD}Active Users:${RESET}    $USER_COUNT logged in ${LOGGED_USERS:+($LOGGED_USERS)}"

# Failed Login Attempts
FAILED_LOGINS=0
if [ -r /var/log/auth.log ]; then
  FAILED_LOGINS=$(grep -c "Failed password" /var/log/auth.log 2>/dev/null | tail -1)
elif [ -r /var/log/secure ]; then
  FAILED_LOGINS=$(grep -E -c "Failed password|authentication failure" /var/log/secure 2>/dev/null | tail -1)
elif command -v journalctl >/dev/null 2>&1; then
  FAILED_LOGINS=$(journalctl _SYSTEMD_UNIT=ssh.service 2>/dev/null | grep -c "Failed password" | tail -1)
fi
FAILED_LOGINS=${FAILED_LOGINS:-0}
echo -e "  ${BOLD}Failed Logins:${RESET}   $FAILED_LOGINS failed SSH/login attempt(s) recorded"
echo ""

# ------------------------------------------------------------------------------
# 2. Total CPU Usage
# ------------------------------------------------------------------------------
echo -e "${BOLD}${YELLOW}--- [Total CPU Usage] ---${RESET}"
# Extract idle percentage from top and compute used = 100 - idle
if command -v top >/dev/null 2>&1; then
  CPU_IDLE=$(top -bn1 | grep -i "Cpu(s)" | awk '{for(i=1;i<=NF;i++) if($i ~ /id/) print $(i-1)}' | tr -d '%' | head -n 1)
  if [ -n "$CPU_IDLE" ]; then
    CPU_USAGE=$(awk -v idle="$CPU_IDLE" 'BEGIN {printf "%.2f", 100 - idle}')
    echo -e "  ${BOLD}CPU Usage:${RESET}       ${CPU_USAGE}% (Idle: ${CPU_IDLE}%)"
  fi
fi

# Fallback to /proc/stat if top calculation was empty
if [ -z "$CPU_USAGE" ] && [ -f /proc/stat ]; then
  eval $(awk '/^cpu / {printf "prev_idle=%d; prev_total=%d;", $5+$6, $2+$3+$4+$5+$6+$7+$8}' /proc/stat)
  sleep 0.5
  eval $(awk '/^cpu / {printf "idle=%d; total=%d;", $5+$6, $2+$3+$4+$5+$6+$7+$8}' /proc/stat)
  DIFF_IDLE=$((idle - prev_idle))
  DIFF_TOTAL=$((total - prev_total))
  CPU_USAGE=$(awk -v idle="$DIFF_IDLE" -v total="$DIFF_TOTAL" 'BEGIN {printf "%.2f", (1 - (idle / total)) * 100}')
  echo -e "  ${BOLD}CPU Usage:${RESET}       ${CPU_USAGE}%"
fi
echo ""

# ------------------------------------------------------------------------------
# 3. Total Memory Usage (Free vs Used with Percentage)
# ------------------------------------------------------------------------------
echo -e "${BOLD}${YELLOW}--- [Total Memory Usage] ---${RESET}"
if command -v free >/dev/null 2>&1; then
  # Extract memory stats in MB
  free -m | awk 'NR==2{
    total=$2;
    used=$3;
    free=$4;
    avail=(NF>=7)?$7:$4;
    used_pct=(total>0)?(used*100/total):0;
    free_pct=(total>0)?(free*100/total):0;
    avail_pct=(total>0)?(avail*100/total):0;
    printf "  Total Memory : %8d MB\n", total;
    printf "  Used Memory  : %8d MB (%5.2f%%)\n", used, used_pct;
    printf "  Free Memory  : %8d MB (%5.2f%%)\n", free, free_pct;
    printf "  Available    : %8d MB (%5.2f%%)\n", avail, avail_pct;
  }'
fi
echo ""

# ------------------------------------------------------------------------------
# 4. Total Disk Usage (Free vs Used with Percentage)
# ------------------------------------------------------------------------------
echo -e "${BOLD}${YELLOW}--- [Total Disk Usage] ---${RESET}"
# Show Root Partition ('/') Usage
echo -e "  ${BOLD}Root Filesystem (/):${RESET}"
df -h / | awk 'NR==2{
  printf "    Total Size : %8s\n", $2;
  printf "    Used Space : %8s (%s)\n", $3, $5;
  printf "    Free Space : %8s\n", $4;
}'

# Show Total Physical Disk Usage (if --total supported)
if df -h --total -x tmpfs -x devtmpfs -x overlay -x squashfs -x snapfuse >/dev/null 2>&1; then
  echo ""
  echo -e "  ${BOLD}All Mounted Storage (Total):${RESET}"
  df -h --total -x tmpfs -x devtmpfs -x overlay -x squashfs -x snapfuse | tail -1 | awk '{
    printf "    Total Size : %8s\n", $2;
    printf "    Used Space : %8s (%s)\n", $3, $5;
    printf "    Free Space : %8s\n", $4;
  }'
fi
echo ""

# ------------------------------------------------------------------------------
# 5. Top 5 Processes by CPU Usage
# ------------------------------------------------------------------------------
echo -e "${BOLD}${YELLOW}--- [Top 5 Processes by CPU Usage] ---${RESET}"
ps -eo pid,user,%cpu,%mem,comm --sort=-%cpu | head -n 6 | awk 'NR==1{
  printf "  %-8s %-12s %-8s %-8s %-s\n", "PID", "USER", "%CPU", "%MEM", "COMMAND";
  print "  --------------------------------------------------------"
} NR>1{
  printf "  %-8s %-12s %-8s %-8s %-s\n", $1, $2, $3, $4, $5
}'
echo ""

# ------------------------------------------------------------------------------
# 6. Top 5 Processes by Memory Usage
# ------------------------------------------------------------------------------
echo -e "${BOLD}${YELLOW}--- [Top 5 Processes by Memory Usage] ---${RESET}"
ps -eo pid,user,%cpu,%mem,comm --sort=-%mem | head -n 6 | awk 'NR==1{
  printf "  %-8s %-12s %-8s %-8s %-s\n", "PID", "USER", "%CPU", "%MEM", "COMMAND";
  print "  --------------------------------------------------------"
} NR>1{
  printf "  %-8s %-12s %-8s %-8s %-s\n", $1, $2, $3, $4, $5
}'
echo ""

echo -e "${BOLD}${CYAN}======================================================${RESET}"
echo -e "${BOLD}${CYAN}                   End of Report                      ${RESET}"
echo -e "${BOLD}${CYAN}======================================================${RESET}"
