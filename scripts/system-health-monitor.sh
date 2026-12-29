#!/bin/bash

set -euo pipefail

# Configurable thresholds
CPU_THRESHOLD=${CPU_THRESHOLD:-80}
MEMORY_THRESHOLD=${MEMORY_THRESHOLD:-80}
DISK_THRESHOLD=${DISK_THRESHOLD:-80}
PROCESS_THRESHOLD=${PROCESS_THRESHOLD:-500}

LOG_FILE="$(dirname "$0")/system-health.log"

# Calculate CPU utilization over one second
read -r cpu user nice system idle iowait irq softirq steal rest < /proc/stat

TOTAL1=$((user + nice + system + idle + iowait + irq + softirq + steal))
IDLE1=$((idle + iowait))

sleep 1

read -r cpu user nice system idle iowait irq softirq steal rest < /proc/stat

TOTAL2=$((user + nice + system + idle + iowait + irq + softirq + steal))
IDLE2=$((idle + iowait))

CPU_USAGE=$(awk -v total="$((TOTAL2 - TOTAL1))" \
    -v idle="$((IDLE2 - IDLE1))" \
    'BEGIN {printf "%.0f", (total > 0 ? 100 * (total-idle)/total : 0)}')

# Calculate memory utilization
MEMORY_USAGE=$(free | awk '/^Mem:/ {printf "%.0f", ($2-$7)/$2*100}')

# Calculate root filesystem utilization
DISK_USAGE=$(df -P / | awk 'NR==2 {gsub(/%/,"",$5); print $5}')

# Count system processes
PROCESS_COUNT=$(ps -e --no-headers | awk 'END {print NR}')

# Check resource thresholds
check_resource() {
    local resource="$1"
    local usage="$2"
    local threshold="$3"
    local unit="$4"

    if (( usage >= threshold )); then
        echo "[ALERT] $resource: ${usage}${unit} - Threshold: ${threshold}${unit}"
    else
        echo "[OK] $resource: ${usage}${unit} - Threshold: ${threshold}${unit}"
    fi
}

# Display and save monitoring report
{
    echo "========================================"
    echo "       SYSTEM HEALTH MONITORING"
    echo "========================================"
    echo "Timestamp: $(date)"
    echo "Hostname: $HOSTNAME"
    echo "----------------------------------------"

    check_resource "CPU Usage" "$CPU_USAGE" "$CPU_THRESHOLD" "%"
    check_resource "Memory Usage" "$MEMORY_USAGE" "$MEMORY_THRESHOLD" "%"
    check_resource "Disk Usage" "$DISK_USAGE" "$DISK_THRESHOLD" "%"
    check_resource "Process Count" "$PROCESS_COUNT" "$PROCESS_THRESHOLD" ""

    echo "========================================"
    echo
} | tee -a "$LOG_FILE"
