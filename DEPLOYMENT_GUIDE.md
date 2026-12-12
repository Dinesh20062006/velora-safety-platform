# VELORA – Complete Free Cloud Deployment Guide

This guide covers two complete free cloud paths so anyone can access VELORA from a single public HTTPS URL with zero dependency on your laptop:
* **Option A (Single Cloud VM + Docker Compose):** Best for 24/7 uptime with no sleep (Oracle Cloud Always Free or Azure for Students VM).
* **Option B (No Credit Card Required — Vercel + TiDB Cloud Starter + Render):** Zero card needed, using managed MySQL (`TiDB Cloud`) + `Render` Blueprint + `Vercel`.

---

## Option B: Free Deployment Without Any Credit Card (Vercel + TiDB Cloud + Render)

### Step 1: Create Free Cloud MySQL Database (TiDB Cloud Starter)
1. Sign up at **https://tidbcloud.com** (no credit card required).
2. Click **Create Cluster** → choose **Starter (Free)** (`5 GiB` storage, `50M RUs/month`), select region **Singapore (ap-southeast-1)** (matches `render.yaml` region for low latency).
3. Click **Connect** → choose **Java / JDBC**, generate a password, and create database `velora_db`.
4. Note your JDBC URL (in the form `jdbc:mysql://<HOST>:4000/velora_db?sslMode=VERIFY_IDENTITY&useSSL=true&enabledTLSProtocols=TLSv1.2,TLSv1.3`), username, and password.

### Step 2: Deploy Backend + ML on Render via Blueprint (`render.yaml`)
1. Push your latest code (`render.yaml` + updated `application-prod.properties`) to GitHub:
   ```powershell
   git add .
   git commit -m "Add Render Blueprint and production configurations"
   git push origin main
   ```
2. Sign up / sign in at **https://dashboard.render.com** with GitHub (no credit card required).
3. Click **New + → Blueprint** → connect `Dinesh20062006/velora-safety-platform` → `render.yaml` is detected automatically.
4. In the shared environment group **`velora-shared-env`**, enter:
   * `DB_URL` = your TiDB Cloud JDBC URL
   * `DB_USERNAME` = your TiDB Cloud username
   * `DB_PASSWORD` = your TiDB Cloud password
   * `CORS_ALLOWED_ORIGINS` = `https://velora-safety-platform.vercel.app` *(update after Step 3 if Vercel gives a different URL)*
   * `PUBLIC_GATEWAY_URL` = temporary `https://placeholder.onrender.com` (you will update this right after `velora-api-gateway` gets its live `.onrender.com` URL)
   * `GEMINI_API_KEY` = optional Gemini API key
5. Click **Apply** and wait for all 10 services to build and turn **Live**.
6. Copy the live HTTPS URL of **`velora-api-gateway`** (e.g. `https://velora-api-gateway-xxxx.onrender.com`) and update `PUBLIC_GATEWAY_URL` in **`velora-shared-env`** (also set `COMPLAINT_UPLOAD_BASE_URL=https://velora-api-gateway-xxxx.onrender.com/uploads` on `velora-complient-service`).

> **Note on Render Free Tier Behavior:**
> Free web services sleep after 15 minutes of inactivity (~30–60s cold start on first wake-up) and share **750 free hours/month** per workspace. If a downstream service is asleep when Gateway calls it via `hostport`, hit the Gateway once or wake the specific service URL (`https://<service>.onrender.com`) during demos.

### Step 3: Deploy Frontend on Vercel
1. Go to **https://vercel.com/new** → import `Dinesh20062006/velora-safety-platform`.
2. Set **Root Directory** = `velora-frontend`, **Framework** = `Vite`, **Build Command** = `npm run build`, **Output Directory** = `dist`.
3. Set Environment Variables:
   * `VITE_API_BASE_URL` = `https://<your-render-gateway-url>/api/v1`
   * `VITE_ML_SERVICE_URL` = `https://<your-render-gateway-url>`
   * `VITE_GOOGLE_MAPS_API_KEY` = `<your-google-maps-key>`
4. Click **Deploy**, copy your live Vercel URL, and make sure `CORS_ALLOWED_ORIGINS` in Render's `velora-shared-env` matches it cleanly.

---

## Option A: Single Cloud VM Architecture (Oracle Cloud / Azure for Students)

```text
USER / BROWSER (Anywhere)
       │ HTTPS
       ▼
Vercel Free Tier (React 19 + Vite SPA)
  e.g. https://velora-safety-platform.vercel.app
       │ HTTPS (VITE_API_BASE_URL + VITE_ML_SERVICE_URL)
       ▼
Caddy 2 Reverse Proxy (Let's Encrypt Auto-HTTPS, Ports 80/443)
  e.g. https://velora-api.duckdns.org
       │ HTTP (127.0.0.1:8080)
       ▼
Spring Cloud API Gateway (:8080) ──► velora-network (Private Docker Bridge)
       ├── velora-auth-service (:8081)
       ├── velora-user-service (:8082)
       ├── velora-safety-service (:8083)
       ├── velora-ai-service (:8084)
       ├── velora-notification-service (:8085)
       ├── velora-police-service (:8086)
       ├── velora-admin-service (:8087)
       ├── velora-complient-service (:8088)
       └── velora-ml-service (:8000, FastAPI + RandomForest)
                 │
                 ▼
       MySQL 8.0 (:3306, Private, Volume: mysql_data)
```

---

## 2. Step-by-Step Deployment

### Step 1: Provision a Free Cloud VM (Oracle Cloud Always Free Ampere A1)
1. Sign in to **Oracle Cloud Infrastructure (OCI)** (note: OCI asks for a credit/debit card for identity verification; Always Free resources incur `$0` unless you manually upgrade to Pay-As-You-Go).
2. Create a Compute Instance:
   * **Image:** Ubuntu 22.04 LTS or Ubuntu 24.04 LTS (Canonical)
   * **Shape:** `VM.Standard.A1.Flex` (Ampere ARM64) — allocate **2 to 4 OCPUs** and **8 to 24 GB RAM** (Always Free covers up to 4 OCPUs + 24 GB RAM total).
   * **Boot Volume:** 50–100 GB (Always Free covers up to 200 GB).
   * **SSH Key:** Upload or download your `.key` private key and keep it safe.
3. **OCI Virtual Cloud Network (VCN) Security List:**
   * Open **Ingress Rules** on your public subnet ONLY for:
     * TCP `22` (SSH — restrict Source CIDR to your IP if possible)
     * TCP `80` (`0.0.0.0/0` — needed for Let's Encrypt ACME HTTP-01 & redirect)
     * TCP `443` (`0.0.0.0/0` — public HTTPS API Gateway)
   * **Do NOT** open `3306`, `8000`, or `8080`–`8088` in OCI Security Lists.

*(If Ampere A1 shows "Out of host capacity" in your region, try another Availability Domain in your region, or use another Ubuntu 22.04/24.04 VPS with at least 4 GB RAM.)*

---

### Step 2: Set Up a Free HTTPS Domain (DuckDNS)
Let's Encrypt requires a DNS hostname (raw IP addresses cannot receive standard Let's Encrypt certificates via Caddy).
1. Go to **https://www.duckdns.org** and sign in (GitHub/Google).
2. Create a subdomain, e.g. `velora-api` → `velora-api.duckdns.org`.
3. Set its IPv4 address to your Cloud VM's **Public IP**.

---

### Step 3: Bootstrap the Cloud VM
SSH into your VM and clone your GitHub repo:

```bash
ssh -i /path/to/ssh-key.key ubuntu@<YOUR_VM_IP>

git clone https://github.com/Dinesh20062006/velora-safety-platform.git
cd velora-safety-platform

# Install Docker, Docker Compose, Caddy, 4GB swap, and UFW/iptables rules
sudo bash scripts/setup-vm.sh
```
Log out and SSH back in once so your `ubuntu` user picks up the `docker` group:
```bash
exit
ssh -i /path/to/ssh-key.key ubuntu@<YOUR_VM_IP>
cd ~/velora-safety-platform
```

---

### Step 4: Configure Production Secrets (`.env`)
Copy `.env.example` to `.env` and fill in strong generated secrets:

```bash
cp .env.example .env

# Generate a 64-char JWT secret and DB passwords:
openssl rand -base64 48
openssl rand -base64 24

nano .env
```
Set at minimum:
* `DB_NAME=velora_db`
* `DB_USERNAME=velora_app`
* `DB_PASSWORD=<strong-password>`
* `MYSQL_ROOT_PASSWORD=<strong-root-password>`
* `JWT_SECRET=<generated-48-byte-base64-secret>`
* `VELORA_ENFORCE_JWT=true`
* `API_DOMAIN=velora-api.duckdns.org`
* `PUBLIC_GATEWAY_URL=https://velora-api.duckdns.org`
* `FRONTEND_URL=https://velora-safety-platform.vercel.app` *(update with your exact Vercel URL after Step 7)*
* `CORS_ALLOWED_ORIGINS=https://velora-safety-platform.vercel.app`

Lock down `.env` permissions:
```bash
chmod 600 .env
```

---

### Step 5: Configure Caddy HTTPS Reverse Proxy
```bash
sudo cp deploy/caddy/Caddyfile /etc/caddy/Caddyfile
echo "API_DOMAIN=velora-api.duckdns.org" | sudo tee /etc/caddy/caddy.env > /dev/null
sudo chmod 600 /etc/caddy/caddy.env

# Ensure Caddy systemd service loads /etc/caddy/caddy.env
sudo mkdir -p /etc/systemd/system/caddy.service.d
sudo tee /etc/systemd/system/caddy.service.d/env.conf > /dev/null << 'EOF'
[Service]
EnvironmentFile=/etc/caddy/caddy.env
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now caddy
sudo systemctl status caddy --no-pager
```

---

### Step 6: Build & Start Backend + ML + MySQL Containers
```bash
cd ~/velora-safety-platform

# Build and start all 11 containers (first build compiles Maven JARs and caches images)
docker compose up -d --build

# Watch container health until all 11 show (healthy)
watch -n 3 docker compose ps
```

Verify HTTPS Gateway & ML Service:
```bash
curl -fsS https://velora-api.duckdns.org/actuator/health
curl -fsS https://velora-api.duckdns.org/api/v1/ml/marked-zones
```

Enable daily automated MySQL backups (see `DATABASE_MIGRATION.md` for local DB migration steps):
```bash
chmod +x scripts/backup-mysql.sh
(crontab -l 2>/dev/null; echo "0 2 * * * /home/ubuntu/velora-safety-platform/scripts/backup-mysql.sh >> /home/ubuntu/velora-backup.log 2>&1") | crontab -
```

---

### Step 7: Deploy Frontend on Vercel (Free Hobby Tier)
1. Go to **https://vercel.com/new** and import `Dinesh20062006/velora-safety-platform`.
2. Configure Project Settings:
   * **Root Directory:** `velora-frontend`
   * **Framework Preset:** `Vite`
   * **Build Command:** `npm run build`
   * **Output Directory:** `dist`
3. Add **Environment Variables** in Vercel:
   * `VITE_API_BASE_URL` = `https://velora-api.duckdns.org/api/v1`
   * `VITE_ML_SERVICE_URL` = `https://velora-api.duckdns.org`
   * `VITE_GOOGLE_MAPS_API_KEY` = `<your-google-maps-browser-key>` *(restrict HTTP referrers in Google Cloud Console to `https://*.vercel.app/*`)*
   * `VITE_GEMINI_API_KEY` = `<optional-gemini-key>`
4. Click **Deploy** and note your live Vercel URL (e.g. `https://velora-safety-platform.vercel.app`).
5. **Sync CORS on the VM:** Ensure `FRONTEND_URL` and `CORS_ALLOWED_ORIGINS` in `~/velora-safety-platform/.env` match your exact Vercel URL, then restart Gateway & ML:
   ```bash
   docker compose up -d velora-api-gateway velora-ml-service
   ```

---

### Step 8: Optional Automated Redeploys via GitHub Actions
In your GitHub repository → **Settings → Secrets and variables → Actions**, add:
* `VM_HOST` = `<YOUR_VM_IP>`
* `VM_USER` = `ubuntu`
* `VM_SSH_KEY` = `<private-ssh-key-content>`

Every push to `main` will automatically run CI checks and update your VM containers.
