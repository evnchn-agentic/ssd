#!/bin/bash
# SMART reporter for homelab nodes
# Sends disk SMART data to the router-health dashboard
# Install: crontab -e -> 0 */6 * * * /usr/local/bin/smart_report.sh
DASHBOARD_URL="${DASHBOARD_URL:-http://<DASHBOARD_HOST>:8090/api/smart}"
NODE=$(hostname)

json_disks="["
first=true

for dev in $(lsblk -dn -o NAME | grep -v loop); do
    devpath="/dev/$dev"
    info=$(sudo smartctl -i "$devpath" 2>/dev/null)
    attrs=$(sudo smartctl -A "$devpath" 2>/dev/null)
    health_line=$(sudo smartctl -H "$devpath" 2>/dev/null | grep "SMART overall" || echo "")

    model=$(echo "$info" | grep -i "Device Model\|Model Number" | head -1 | sed 's/.*: *//')
    size_bytes=$(lsblk -bdn -o SIZE "$devpath" 2>/dev/null)
    size_gb=$(echo "scale=1; ${size_bytes:-0} / 1073741824" | bc 2>/dev/null)
    health=$(echo "$health_line" | grep -oP '(PASSED|FAILED)' || echo "UNKNOWN")

    # Temperature (SATA or NVMe)
    temp=$(echo "$attrs" | grep -i "^Temperature:" | awk '{print $2}')
    [ -z "$temp" ] && temp=$(echo "$attrs" | grep "194 " | awk '{print $10}')
    [ -z "$temp" ] && temp=$(echo "$attrs" | grep "190 " | awk '{print $10}')
    temp=${temp:-null}

    # Power-on hours
    poh=$(echo "$attrs" | grep "Power On Hours\|Power_On_Hours" | head -1 | grep -oP '\d[\d,]*' | tail -1 | tr -d ',')
    [ -z "$poh" ] && poh=$(echo "$info" | grep "Power On Hours" | grep -oP '\d[\d,]*' | tr -d ',')
    poh=${poh:-null}

    # SATA attributes
    realloc=$(echo "$attrs" | grep "Reallocated_Sector\|Reallocated_NAND" | awk '{print $10}')
    realloc=${realloc:-0}
    uncorr=$(echo "$attrs" | grep -i "Uncorrect" | awk '{print $10}')
    [ -z "$uncorr" ] && uncorr=$(echo "$attrs" | grep "Reported_Uncorrect" | awk '{print $10}')
    uncorr=${uncorr:-0}
    crc=$(echo "$attrs" | grep "CRC_Error" | awk '{print $10}')
    crc=${crc:-0}

    # Wear (SATA)
    wear=$(echo "$attrs" | grep -i "Wear_Leveling\|Media_Wearout" | awk '{print $4}')
    if [ -n "$wear" ] && [ "$wear" != "0" ]; then
        wear_pct=$(echo "100 - $wear" | bc 2>/dev/null)
    else
        wear_pct="null"
    fi

    # NVMe attributes
    nvme_spare=$(echo "$attrs" | grep "Available Spare:" | grep -oP '\d+')
    nvme_used=$(echo "$attrs" | grep "Percentage Used:" | grep -oP '\d+')
    nvme_integrity=$(echo "$attrs" | grep "Media and Data Integrity Errors:" | grep -oP '\d+')
    [ -n "$nvme_integrity" ] && [ "$nvme_integrity" -gt 0 ] && uncorr=$nvme_integrity
    [ -n "$nvme_used" ] && wear_pct=$nvme_used

    spare=${nvme_spare:-null}
    [ "$spare" != "null" ] && spare=$spare || spare="null"

    $first || json_disks+=","
    first=false
    json_disks+="{\"disk\":\"$dev\",\"model\":\"$model\",\"size_gb\":$size_gb,\"smart_health\":\"$health\",\"temp_c\":$temp,\"power_on_hours\":$poh,\"reallocated_sectors\":$realloc,\"uncorrectable_errors\":$uncorr,\"crc_errors\":$crc,\"wear_level_pct\":$wear_pct,\"available_spare_pct\":${spare},\"percentage_used\":${nvme_used:-null}}"
done

json_disks+="]"
payload="{\"node\":\"$NODE\",\"disks\":$json_disks}"

curl -s -X POST "$DASHBOARD_URL" -H "Content-Type: application/json" -d "$payload"
