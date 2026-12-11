#!/usr/bin/env bash
set -euo pipefail

if [ $# -ne 1 ]; then
  echo "Usage: $0 <service-name>"
  exit 1
fi

APP_NAME="$1"

if [[ ! "$APP_NAME" =~ ^[a-z][a-z0-9-]*$ ]]; then
  echo "Error: service-name must be lowercase alphanumeric with hyphens (e.g., orders-api)"
  exit 1
fi

if [ -d "apps/${APP_NAME}" ]; then
  echo "Error: apps/${APP_NAME} already exists"
  exit 1
fi

echo "Scaffolding new IDP service: ${APP_NAME}..."

cp -R apps/sample-api "apps/${APP_NAME}"
cp -R gitops/manifests/sample-api "gitops/manifests/${APP_NAME}"
cp gitops/apps/sample-api.yaml "gitops/apps/${APP_NAME}.yaml"
cp .github/workflows/sample-api.yml ".github/workflows/${APP_NAME}.yml"

sed -i '' "s/sample-api/${APP_NAME}/g" \
  "apps/${APP_NAME}/app/main.py" \
  "apps/${APP_NAME}/tests/test_main.py" \
  "gitops/manifests/${APP_NAME}/deployment.yaml" \
  "gitops/manifests/${APP_NAME}/service.yaml" \
  "gitops/manifests/${APP_NAME}/servicemonitor.yaml" \
  "gitops/apps/${APP_NAME}.yaml" \
  ".github/workflows/${APP_NAME}.yml"

echo "Done! Created:"
echo "  - apps/${APP_NAME}/"
echo "  - gitops/manifests/${APP_NAME}/"
echo "  - gitops/apps/${APP_NAME}.yaml"
echo "  - .github/workflows/${APP_NAME}.yml"
echo ""
echo "Next: git add . && git commit -m 'feat: add ${APP_NAME}' && git push"
