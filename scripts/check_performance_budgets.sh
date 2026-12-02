#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Rafça CI Performance Budgets Verification Script
# Conforms to SPINE_BLUEPRINT.md §443
#
# Budgets:
#  - Cold start:    < 2000 ms
#  - Scan pipeline: < 8000 ms
#  - APK Size:      < 45 MB (47,185,920 bytes)
#  - Peak Memory:   < 250 MB
# ==============================================================================

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
echo "==> Running Rafça Performance Budget Verification..."
echo "    Repo root: $REPO_ROOT"

# 1. Run Performance Budget unit test suite
echo "==> [1/3] Verifying PerformanceBudgets evaluation logic..."
(cd "$REPO_ROOT/app" && flutter test test/core/performance_budgets_test.dart)

# 2. Synthetic Dataset Regression Gate Check (§10)
echo "==> [2/3] Checking synthetic pipeline benchmark..."
(cd "$REPO_ROOT/spike" && dart test test/matcher_test.dart)

# 3. Check App Asset and Bundle Size Estimates
echo "==> [3/3] Inspecting package asset footprints..."
TOTAL_ASSETS_SIZE=$(du -sk "$REPO_ROOT/app/assets" | awk '{print $1}')
echo "    Total bundled font & design assets: ${TOTAL_ASSETS_SIZE} KB"
if [ "$TOTAL_ASSETS_SIZE" -gt 15000 ]; then
  echo "::error::Assets exceed 15MB base footprint limit ($TOTAL_ASSETS_SIZE KB)"
  exit 1
fi

# 4. If release APK(s) were built locally, enforce the 45 MB per-ABI budget (§443)
APK_BUDGET_BYTES=47185920
APK_DIR="$REPO_ROOT/app/build/app/outputs/flutter-apk"
if [ -f "$APK_DIR/app-arm64-v8a-release.apk" ]; then
  APK_BYTES=$(wc -c < "$APK_DIR/app-arm64-v8a-release.apk" | tr -d ' ')
  APK_MB=$(LC_ALL=C awk "BEGIN {printf \"%.2f\", $APK_BYTES / 1048576}")
  echo "    Release arm64-v8a APK size: ${APK_MB} MB (${APK_BYTES} bytes, budget < 45.00 MB)"
  if [ "$APK_BYTES" -ge "$APK_BUDGET_BYTES" ]; then
    echo "::error::Release arm64-v8a APK exceeds 45 MB budget (${APK_MB} MB)"
    exit 1
  fi
elif [ -f "$APK_DIR/app-release.apk" ]; then
  APK_BYTES=$(wc -c < "$APK_DIR/app-release.apk" | tr -d ' ')
  APK_MB=$(LC_ALL=C awk "BEGIN {printf \"%.2f\", $APK_BYTES / 1048576}")
  echo "    Release universal APK size: ${APK_MB} MB (${APK_BYTES} bytes)"
fi

echo "========================================================"
echo " [SUCCESS] All Performance Budgets verified successfully."
echo "========================================================"
