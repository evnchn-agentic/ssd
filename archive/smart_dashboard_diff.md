# SMART Dashboard Changes

Changes made to `<DASHBOARD_HOST>:/home/evnchn/Containerize/router-health/main.py` to add SMART monitoring.

## New DB table

```sql
CREATE TABLE IF NOT EXISTS smart_metrics (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    timestamp TEXT NOT NULL,
    node TEXT NOT NULL,
    disk TEXT NOT NULL,
    model TEXT,
    size_gb REAL,
    smart_health TEXT,
    temp_c REAL,
    power_on_hours INTEGER,
    reallocated_sectors INTEGER,
    uncorrectable_errors INTEGER,
    crc_errors INTEGER,
    wear_level_pct REAL,
    available_spare_pct REAL,
    percentage_used REAL
)
```

## New API endpoints

- `POST /api/smart` — Ingest SMART data from nodes. Payload: `{"node": "hostname", "disks": [...]}`
- `GET /api/smart/latest` — Latest reading per node+disk pair

## New UI page

- `/smart` — Homelab SMART Monitor
  - Summary table with color-coded health (green/yellow/orange/red based on reallocated sectors + uncorrectable errors)
  - Disk temperature history chart (ECharts)
  - Reallocated sectors chart (only shows disks with issues)
  - Time range selector (24h / 3d / 7d / 30d)
  - 5-minute auto-refresh
  - Navigation links between `/` (router) and `/smart`

## Collector

`smart_report.sh` deployed to `/usr/local/bin/smart_report.sh` on all nodes.
Cron: `0 */6 * * *` (every 6 hours, root crontab).

Supports both SATA (`smartctl -A`) and NVMe (`smartctl -A` with NVMe-specific attribute parsing).
Posts JSON to `http://<DASHBOARD_HOST>:8090/api/smart`.
