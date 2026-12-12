# VELORA – Deployment Troubleshooting Guide

## 1. Oracle Cloud VM Shows "Out of Host Capacity" for Ampere A1
* **Cause:** Free-tier ARM capacity in a specific availability domain (AD) is temporarily full.
* **Fix:** Switch Availability Domain (AD-1 / AD-2 / AD-3) during instance creation, reduce shape to `2 OCPUs / 12 GB RAM` (still runs all 11 containers comfortably), or provision in an alternate region / Ubuntu 22.04+ VPS with `>= 4 GB RAM`.

## 2. Public HTTPS URL Times Out (Even Though UFW Allows 80/443)
* **Cause:** Oracle Cloud Ubuntu images ship with a default `iptables` `REJECT` rule before UFW, OR OCI VCN Ingress Rules for `80`/`443` were not added.
* **Fix:**
  1. In OCI Console → **VCN → Subnet → Security List**, confirm Ingress rules for TCP `80` and `443` (`0.0.0.0/0`).
  2. On the VM, verify Caddy is listening and re-run the `iptables` allow rules:
     ```bash
     sudo iptables -L INPUT -n --line-numbers
     sudo iptables -I INPUT 6 -m state --state NEW -p tcp --dport 80 -j ACCEPT
     sudo iptables -I INPUT 6 -m state --state NEW -p tcp --dport 443 -j ACCEPT
     sudo netfilter-persistent save || true
     ```

## 3. Caddy Fails to Issue SSL Certificate
* **Cause:** DNS for `API_DOMAIN` (e.g., DuckDNS) hasn't propagated to your VM's IP, or port `80` is blocked.
* **Fix:**
  ```bash
  dig +short velora-api.duckdns.org
  sudo journalctl -u caddy -n 50 --no-pager
  ```
  Ensure `dig +short` returns your VM's exact public IP, then `sudo systemctl restart caddy`.

## 4. CORS Errors in Browser Console on Vercel
* **Cause:** `CORS_ALLOWED_ORIGINS` in `.env` does not exactly match your Vercel origin (including `https://`, no trailing slash).
* **Fix:** Update `CORS_ALLOWED_ORIGINS` and `FRONTEND_URL` in `.env` on the VM (e.g. `https://velora-safety-platform.vercel.app`), then recreate Gateway and ML containers:
  ```bash
  docker compose up -d velora-api-gateway velora-ml-service
  ```

## 5. `401 Unauthorized` on API Calls After Login
* **Cause:** `JWT_SECRET` differs across services, or `JWT_SECRET` is shorter than 32 characters (HMAC-SHA256 key requirement in `jjwt`).
* **Fix:** Ensure all services share the exact same `JWT_SECRET` (at least 32 characters) in `.env`, then restart:
  ```bash
  docker compose up -d
  ```

## 6. Page Refresh Returns `404 NOT_FOUND` on Vercel
* **Cause:** Vercel project Root Directory wasn't set to `velora-frontend`, so `velora-frontend/vercel.json` wasn't picked up.
* **Fix:** In Vercel → **Project Settings → General → Root Directory**, set `velora-frontend` and redeploy.

## 7. Container Keeps Restarting (`OOMKilled` / Exit Code `137`)
* **Cause:** Insufficient RAM/swap on the VM.
* **Fix:** Check `dmesg -T | grep -i oom` and `free -h`. Ensure the 4 GB `/swapfile` from `scripts/setup-vm.sh` is active (`swapon --show`), and keep `JAVA_OPTS` at `-Xms96m -Xmx224m` and MySQL `--innodb-buffer-pool-size=256M`.

## 8. Evidence Images Upload Successfully But Fail to Render
* **Cause:** `PUBLIC_GATEWAY_URL` in `.env` was left as `localhost` or `yourdomain`.
* **Fix:** Set `PUBLIC_GATEWAY_URL=https://velora-api.duckdns.org` in `.env` and restart `velora-complient-service`:
  ```bash
  docker compose up -d velora-complient-service
  ```
