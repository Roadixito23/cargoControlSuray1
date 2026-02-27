#!/usr/bin/env bash
set -euo pipefail

# Deploy Firestore rules and indexes for the current project.
# Usage: ./scripts/deploy_firestore.sh [PROJECT_ID] [REGION]
# If PROJECT_ID is not provided, script will try to use the active firebase project.

PROJECT_ARG=${1:-}
REGION=${2:-us-central1}

if [ -n "$PROJECT_ARG" ]; then
  PROJECT="$PROJECT_ARG"
else
  PROJECT=$(firebase use --show 2>/dev/null || true)
fi

if [ -z "$PROJECT" ]; then
  echo "No Firebase project selected. Run 'firebase use --add' or pass PROJECT_ID as first arg." >&2
  exit 1
fi

echo "Project: $PROJECT"
echo "Region for Firestore DB creation (if needed): $REGION"

if command -v gcloud >/dev/null 2>&1; then
  echo "Attempting to create Firestore database (if it doesn't exist)..."
  set +e
  gcloud firestore databases create --region="$REGION" --project="$PROJECT"
  # ignore errors in case DB already exists
  set -e
else
  echo "gcloud not found — skipping automatic DB creation. Create DB in console or install gcloud." >&2
fi

echo "Deploying Firestore rules and indexes..."
firebase deploy --project="$PROJECT" --only firestore:rules,firestore:indexes

echo "Deployment finished."
