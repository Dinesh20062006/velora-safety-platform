# VELORA – MySQL Deployment & Database Migration Guide

VELORA uses **MySQL 8.0** with a single shared schema (`velora_db`) across all 8 data-backed Spring Boot microservices (`velora-api-gateway` does not connect to MySQL).

---

## 1. Verified Schema & Table Inventory (`velora_db`)

All services currently run with `spring.flyway.enabled=false` and `spring.jpa.hibernate.ddl-auto=update`. On first startup against an empty `velora_db`, Hibernate creates all tables automatically without overwriting existing data.

| Microservice | Tables Managed | Key Relationships & Notes |
| :--- | :--- | :--- |
| `velora-auth-service` | `roles`, `users`, `otps`, `refresh_tokens` | `users.role_id -> roles.id`; `otps.user_id -> users.id`; `refresh_tokens.user_id -> users.id`. `DataInitializer` seeds `ROLE_USER`, `ROLE_POLICE`, `ROLE_ADMIN` and demo accounts. |
| `velora-user-service` | `user_profiles`, `emergency_contacts`, `preferences` | `emergency_contacts.user_id -> user_profiles.user_id` (`ON DELETE CASCADE`). |
| `velora-safety-service` | `incidents`, `incident_images`, `safe_zones`, `risk_zones`, `route_history` | `incident_images.incident_id -> incidents.id` (`@ElementCollection`). |
| `velora-ai-service` | `ai_chat_history`, `risk_predictions` | Stores AI chat logs & coordinate risk evaluations. |
| `velora-notification-service` | `notifications` | Indexed on `user_id` (`idx_notifications_user`) and `is_read` (`idx_notifications_read`). |
| `velora-police-service` | `sos_alerts`, `police_units`, `assignments` | Indexed on `sos_alerts.status` (`idx_sos_status`). |
| `velora-admin-service` | `admin_logs`, `system_settings` | Admin audit trail & runtime key-value settings. |
| `velora-complient-service` | `complaints`, `notifications` | Also maps `@Table(name = "notifications")` in `velora_db`. |

> **Important Security Note (`DataInitializer.java`):**
> `velora-auth-service` seeds `user@velora.app`, `police@velora.app`, and `admin@velora.app` with default demo credentials on startup and resets their password if those emails already exist. Change or remove demo seeding in `DataInitializer.java` (or delete/disable demo accounts after creating real production accounts) before opening the app to untrusted users.

---

## 2. Production MySQL Architecture (`docker-compose.yml`)

* **Private Network Only:** `mysql` uses `expose: ["3306"]` on `velora-network` and has **no `ports:` binding**. Port `3306` is never exposed to the public internet or host NIC.
* **Persistent Storage:** Data is stored in the named Docker volume `mysql_data` mounted at `/var/lib/mysql`. Container restarts, image rebuilds, and `docker compose up -d --build` preserve all records.
* **Least-Privilege Application User:** Services connect as `${DB_USERNAME}` (`velora_app`) rather than `root`, using `${DB_PASSWORD}` from `.env`.
* **Memory Tuning:** Configured with `--innodb-buffer-pool-size=256M --max-connections=100 --performance-schema=OFF`, and each microservice caps HikariCP at `5` connections (`8 x 5 = 40` max connections).

---

## 3. Migrating Existing Local MySQL Data to Cloud VM

If you already have users, complaints, safe zones, or SOS records in your local MySQL `velora_db` and want to migrate them without data loss:

### Step A: Export From Your Local Windows Machine
Run in PowerShell on your laptop (replace `root` if needed; you will be prompted securely for your local password):

```powershell
mysqldump -u root -p --single-transaction --routines --triggers --set-gtid-purged=OFF velora_db > velora_db_export.sql
```

### Step B: Copy the Dump Securely to Your Cloud VM
```powershell
scp velora_db_export.sql ubuntu@<YOUR_VM_IP>:~/velora-safety-platform/
```

### Step C: Start Only MySQL on the Cloud VM & Import
```bash
cd ~/velora-safety-platform

# 1. Start MySQL first and wait until healthy
docker compose up -d mysql
docker compose ps mysql

# 2. Import the dump into velora_db (uses MYSQL_ROOT_PASSWORD from .env without echoing to history)
source .env
docker exec -i -e MYSQL_PWD="$MYSQL_ROOT_PASSWORD" velora-mysql \
  mysql -u root "$DB_NAME" < velora_db_export.sql

# 3. Grant the app user full privileges on migrated tables
docker exec -i -e MYSQL_PWD="$MYSQL_ROOT_PASSWORD" velora-mysql \
  mysql -u root -e "GRANT ALL PRIVILEGES ON ${DB_NAME}.* TO '${DB_USERNAME}'@'%'; FLUSH PRIVILEGES;"

# 4. Securely remove the plaintext SQL dump once verified
rm -f velora_db_export.sql

# 5. Start all backend services (ddl-auto=update preserves existing rows)
docker compose up -d
```

---

## 4. Automated Daily Backups & Restore

An automated backup script is provided at `scripts/backup-mysql.sh`.

### Enable Daily 02:00 UTC Backups via Cron (on Cloud VM)
```bash
chmod +x ~/velora-safety-platform/scripts/backup-mysql.sh

# Add daily cron job
(crontab -l 2>/dev/null; echo "0 2 * * * /home/ubuntu/velora-safety-platform/scripts/backup-mysql.sh >> /home/ubuntu/velora-backup.log 2>&1") | crontab -
```
Backups are written as gzipped SQL dumps in `backups/mysql/` with `7`-day automatic retention.

### Manual Backup Test
```bash
./scripts/backup-mysql.sh
ls -lh backups/mysql/
```

### Restore From Backup
```bash
source .env
gunzip -c backups/mysql/velora_db_<TIMESTAMP>.sql.gz | \
  docker exec -i -e MYSQL_PWD="$MYSQL_ROOT_PASSWORD" velora-mysql mysql -u root
```

---

## 5. Persistence & Schema Verification

After starting the stack, verify tables and persistence across restarts:

```bash
source .env
docker exec -e MYSQL_PWD="$MYSQL_ROOT_PASSWORD" velora-mysql \
  mysql -u root -e "USE ${DB_NAME}; SHOW TABLES; SELECT id, email, role_id FROM users;"

# Restart MySQL and confirm rows persist
docker compose restart mysql
docker exec -e MYSQL_PWD="$MYSQL_ROOT_PASSWORD" velora-mysql \
  mysql -u root -e "USE ${DB_NAME}; SELECT COUNT(*) AS user_count FROM users;"
```
