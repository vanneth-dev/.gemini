#!/usr/bin/env bash
set -euo pipefail

PROJECT_REF="montcrhzhosanoxzcnjp"
BRAIN_API_KEY="${BRAIN_API_KEY:-$(openssl rand -hex 24)}"

echo "==> 1. Linking Supabase project ($PROJECT_REF)..."
npx --yes supabase link --project-ref "$PROJECT_REF"

echo "==> 2. Pushing pgvector migration..."
npx --yes supabase db push --remote

echo "==> 3. Setting BRAIN_API_KEY secret..."
npx --yes supabase secrets set --project-ref "$PROJECT_REF" "BRAIN_API_KEY=$BRAIN_API_KEY"

echo "==> 4. Deploying brain Edge Function..."
npx --yes supabase functions deploy brain --project-ref "$PROJECT_REF" --no-verify-jwt

echo "==> 5. Testing health endpoint..."
curl -sS -X POST "https://${PROJECT_REF}.supabase.co/functions/v1/brain" \
  -H "Content-Type: application/json" \
  -H "x-brain-key: ${BRAIN_API_KEY}" \
  -d '{"action":"health"}'
echo ""
echo ""
echo "Done! Save this BRAIN_API_KEY for all your devices:"
echo "BRAIN_API_KEY=${BRAIN_API_KEY}"
