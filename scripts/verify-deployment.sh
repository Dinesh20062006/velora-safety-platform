#!/usr/bin/env bash
# ==============================================================================
# VELORA Post-Deployment Verification Script (Run on Cloud VM)
# Tests Docker health, MySQL persistence readiness, API Gateway, and ML endpoint.
# ==============================================================================
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -f "${PROJECT_DIR}/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "${PROJECT_DIR}/.env"
  set +a
fi

BASE_URL="${PUBLIC_GATEWAY_URL:-http://127.0.0.1:8080}"

echo "=== 1. Docker Container Health ==="
docker compose -f "${PROJECT_DIR}/docker-compose.yml" ps

echo ""
echo "=== 2. API Gateway Health (${BASE_URL}/actuator/health) ==="
curl -fsS "${BASE_URL}/actuator/health"
echo ""

echo ""
echo "=== 3. ML Service Prediction Test (${BASE_URL}/api/v1/ml/predict-safety) ==="
curl -fsS -X POST "${BASE_URL}/api/v1/ml/predict-safety" \
  -H "Content-Type: application/json" \
  -d '{"latitude":13.0827,"longitude":80.2707,"hourOfDay":22}'
echo ""

echo ""
echo "=== 4. Auth Enforcement Check (Expect 401 without JWT on /api/v1/admin/users) ==="
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${BASE_URL}/api/v1/admin/users")
echo "HTTP status without token: ${HTTP_CODE}"
if [[ "${HTTP_CODE}" != "401" ]]; then
  echo "WARNING: Expected 401 when VELORA_ENFORCE_JWT=true!"
  exit 1
fi

echo ""
echo "=== 5. Private Port Check (MySQL 3306 should NOT be listening on host) ==="
if ss -tulpn 2>/dev/null | grep -q ":3306 "; then
  echo "WARNING: Port 3306 is bound on host!"
  exit 1
else
  echo "OK: MySQL port 3306 is private inside velora-network."
fi

echo ""
echo "ALL AUTOMATED CHECKS PASSED."
