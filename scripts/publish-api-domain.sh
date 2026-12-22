#!/usr/bin/env bash
# Publish the Kickdog Rust API on Dokploy so native clients can reach the same
# backend as the web app. Reads the API key from the environment and never prints it.
set -euo pipefail

DOKPLOY_URL="${DOKPLOY_URL:-https://vmi3737272.contaboserver.net}"
API_HOST="${KICKDOG_API_HOST:-kickdog-api.92-242-188-203.sslip.io}"
KEY="${DOKPLOY_API_KEY:-${DOKPLY_API_KEY:-${DOKPLOY_KEY:-${DOKPLY_KEY:-}}}}"

if [[ -z "$KEY" ]]; then
  echo "Set DOKPLOY_API_KEY (or DOKPLY_KEY) to the Dokploy API key." >&2
  exit 1
fi

auth=(-H "x-api-key: ${KEY}" -H "accept: application/json" -H "content-type: application/json")

projects="$(curl -fsS "${auth[@]}" "${DOKPLOY_URL}/api/project.all")"
compose_id="$(PROJECTS="$projects" python3 - <<'PY'
import json, os
projects = json.loads(os.environ["PROJECTS"])
for project in projects:
    if project.get("name") != "kickdog":
        continue
    for env in project.get("environments") or []:
        for compose in env.get("compose") or []:
            if compose.get("name") == "kickdog" or compose.get("appName", "").startswith("kickdog"):
                print(compose["composeId"])
                raise SystemExit
raise SystemExit("kickdog compose service not found")
PY
)"

echo "composeId=${compose_id}"

domains="$(curl -fsS "${auth[@]}" "${DOKPLOY_URL}/api/domain.byComposeId?composeId=${compose_id}")"
already="$(DOMAINS="$domains" HOST="$API_HOST" python3 - <<'PY'
import json, os
domains = json.loads(os.environ["DOMAINS"])
host = os.environ["HOST"]
for domain in domains if isinstance(domains, list) else []:
    if domain.get("host") == host:
        print("yes")
        raise SystemExit
print("no")
PY
)"

if [[ "$already" != "yes" ]]; then
  curl -fsS -X POST "${auth[@]}" "${DOKPLOY_URL}/api/domain.create" \
    -d "{\"host\":\"${API_HOST}\",\"composeId\":\"${compose_id}\",\"serviceName\":\"api\",\"port\":8080,\"https\":true,\"certificateType\":\"letsencrypt\",\"domainType\":\"compose\"}"
  echo
  echo "created domain ${API_HOST}"
else
  echo "domain ${API_HOST} already exists"
fi

curl -fsS -X POST "${auth[@]}" "${DOKPLOY_URL}/api/compose.deploy" \
  -d "{\"composeId\":\"${compose_id}\"}"
echo
echo "redeploy requested"
