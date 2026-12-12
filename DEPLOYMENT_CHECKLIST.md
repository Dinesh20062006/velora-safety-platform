# VELORA – Deployment Verification Checklist

Use this checklist after deploying to your Cloud VM + Vercel. Do not mark a check `PASS` until directly verified.

## Pre-Deployment Local Checks
| Check | Command / Verification | Status |
| :--- | :--- | :---: |
| Frontend lint passes | `cd velora-frontend && npm run lint` (0 errors) | PASS |
| Frontend production build passes | `cd velora-frontend && npm run build` (`dist/` generated) | PASS |
| Backend all 9 modules compile | `mvn -o -f velora-backend/pom.xml -q test-compile` (exit 0) | PASS |
| ML model & dataset load cleanly | `python -c "import app.main"` (`RandomForestRegressor` loaded) | PASS |
| No secrets in Git-tracked files | `.env` ignored; hardcoded API keys removed from source | PASS |

---

## Cloud Infrastructure & Database Checks (Run on Cloud VM)
| Check | Verification Command | Result (`PASS` / `FAIL`) |
| :--- | :--- | :---: |
| All 11 Docker containers healthy | `docker compose ps` (all `Up (healthy)`) | PENDING |
| MySQL port `3306` not publicly exposed | `ss -tulpn \| grep 3306` (no host `0.0.0.0:3306` listener) | PENDING |
| Internal microservices (`8081`–`8088`, `8000`) private | `ss -tulpn \| grep -E '8000\|808[1-8]'` (empty on host) | PENDING |
| UFW firewall active (`22`, `80`, `443` only) | `sudo ufw status` | PENDING |
| HTTPS TLS certificate valid | `curl -I https://<API_DOMAIN>/actuator/health` (`HTTP/2 200`) | PENDING |
| MySQL tables created & persistent across restart | `docker compose restart mysql` + row count check | PENDING |
| Automated MySQL backup works | `./scripts/backup-mysql.sh` creates `.sql.gz` | PENDING |

---

## End-to-End Functional Checks (Run From Another Device / Mobile Network with Laptop Off)
| Component | Test Action | Result (`PASS` / `FAIL`) |
| :--- | :--- | :---: |
| **Frontend Load** | Open `https://<your-app>.vercel.app` on mobile/external browser | PENDING |
| **SPA Refresh** | Refresh `/dashboard`, `/safe-route`, `/admin/dashboard` (no `404`) | PENDING |
| **Auth Service** | Register a new user, log in, verify JWT token & protected route enforcement | PENDING |
| **User Service** | Load/update user profile and add an emergency contact | PENDING |
| **Safety Service** | View Safe Zones map and verify data persists on refresh | PENDING |
| **Complaint Service** | Submit an incident report with evidence upload & view image via HTTPS | PENDING |
| **Police Service** | Log in as `ROLE_POLICE`, view SOS alerts and incident cases | PENDING |
| **Admin Service** | Log in as `ROLE_ADMIN`, check dashboard stats & System Health | PENDING |
| **Notification Service** | Load notifications and mark as read | PENDING |
| **AI & ML Service** | Open AI Safety Analysis; verify ML safety score & route prediction respond | PENDING |
| **Laptop-Off Independence** | Power off local laptop completely and reload + test full flow from phone | PENDING |
