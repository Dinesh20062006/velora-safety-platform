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

## Cloud Infrastructure & Database Checks (Verified Live on Render + TiDB Cloud + Vercel)
| Check | Verification Result | Status |
| :--- | :--- | :---: |
| Vercel Frontend Load & SPA Refresh | `https://velora-safety-platform.vercel.app` & `/dashboard` → `HTTP 200` | PASS |
| API Gateway Health | `https://velora-api-gateway.onrender.com/actuator/health` → `UP` | PASS |
| CORS Allowlist | Preflight for `https://velora-safety-platform.vercel.app` → `HTTP 200` | PASS |
| JWT Security Enforcement | `/api/v1/admin/users` without token → `HTTP 401` | PASS |
| Auth Service + TiDB Cloud | `POST /api/v1/auth/login` → `success=True`, JWT issued | PASS |
| User Service + TiDB Cloud | `GET /api/v1/users/profile` via Gateway → `success=True` | PASS |
| Safety Service + TiDB Cloud | `GET /api/v1/safety/safe-zones` via Gateway → `success=True` | PASS |
| ML Service (`velora-ml-service`) | `POST /api/v1/ml/predict-safety` via Gateway → `success=True` | PASS |
| Complaint Service + TiDB Cloud | `GET /api/v1/complaints` via Gateway → `Object[]` | PASS |
| Notification Service + TiDB Cloud | `GET /api/v1/notifications` via Gateway → `success=True` | PASS |
| Police Service + TiDB Cloud | `GET /api/v1/police/sos-alerts` via Gateway → `success=True` | PASS |
| Admin Service + TiDB Cloud | `GET /api/v1/admin/dashboard/stats` via Gateway → `totalUsers=3` | PASS |
| AI Service (`velora-ai-service`) | `POST /api/v1/ai/safe-route` & `/api/v1/ai/chat` via Gateway → `success=True` | PASS |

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
