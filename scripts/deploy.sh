#!/bin/bash

# Deploy GaliciaLocal using Fly.io's own remote builder
# Usage: ./scripts/deploy.sh
#
# --depot=false is required: Fly's Depot integration fails for this organization
# with "Depot could not find the builder project".

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

APP_NAME="galicia-local"

echo -e "${GREEN}🐚 Deploying GaliciaLocal${NC}"

if ! command -v fly &> /dev/null; then
    echo -e "${RED}❌ Fly CLI not found${NC}"
    exit 1
fi

echo -e "${GREEN}🚁 Building and deploying to Fly.io...${NC}"
fly deploy \
    --app "$APP_NAME" \
    --remote-only \
    --depot=false \
    --strategy immediate

echo -e "${GREEN}🔍 Waiting for deploy...${NC}"
sleep 15

URL="https://galicia-local.fly.dev"
if curl -sf "$URL" > /dev/null; then
    echo -e "${GREEN}✅ App is live at $URL${NC}"
else
    echo -e "${YELLOW}⚠️  App may still be starting - check: $URL${NC}"
    echo "Logs: fly logs -a $APP_NAME"
fi

# Worker VPS deployment DISABLED (2026-02-20) — paused to reduce costs.
# The worker VPS (89.167.60.204) should be fully stopped.
# To re-enable, uncomment the block below and restore worker.exs Oban config.
#
# WORKER_HOST="deploy@89.167.60.204"
# echo ""
# echo -e "${GREEN}🔧 Deploying Content Worker...${NC}"
#
# if ssh -o ConnectTimeout=5 "$WORKER_HOST" "true" 2>/dev/null; then
#     ssh "$WORKER_HOST" 'export PATH="$HOME/.asdf/bin:$HOME/.asdf/shims:$PATH" && cd /opt/galicia-local && git pull origin master && MIX_ENV=worker mix deps.get && MIX_ENV=worker mix compile --force'
#     ssh "$WORKER_HOST" 'sudo systemctl restart galicia-worker'
#     sleep 5
#     if ssh "$WORKER_HOST" 'curl -sf http://localhost:4001/health' > /dev/null; then
#         echo -e "${GREEN}✅ Worker is healthy${NC}"
#     else
#         echo -e "${YELLOW}⚠️  Worker health check failed - check: ssh $WORKER_HOST journalctl -u galicia-worker -f${NC}"
#     fi
# else
#     echo -e "${YELLOW}⚠️  Cannot reach worker VPS ($WORKER_HOST), skipping worker deploy${NC}"
# fi

echo -e "${GREEN}🎉 Deployment complete!${NC}"
