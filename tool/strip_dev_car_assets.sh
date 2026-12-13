#!/bin/sh
# Removes the supplied car images (flutter_assets/assets/cars) from a built
# App.framework in Profile and Release builds. They are for development and
# the mockups only (spec 6.6) and must never ship; the app falls back to the
# code-drawn car. Debug builds keep them.
#
# Run from an Xcode build phase after Flutter builds App.framework and before
# it is embedded in the app:
#   tool/strip_dev_car_assets.sh "${BUILT_PRODUCTS_DIR}/App.framework"
set -eu

mode=$(printf '%s' "${FLUTTER_BUILD_MODE:-${CONFIGURATION:-}}" | tr '[:upper:]' '[:lower:]')
case "$mode" in
  *debug*)
    echo "Debug build: keeping development car images."
    exit 0
    ;;
esac

framework="${1:?usage: strip_dev_car_assets.sh <App.framework>}"
if [ ! -d "$framework" ]; then
  echo "No $framework yet: nothing to strip."
  exit 0
fi

cars=$(find "$framework" -type d -path '*/flutter_assets/assets/cars' -prune)
if [ -z "$cars" ]; then
  echo "No development car images in $framework."
  exit 0
fi
find "$framework" -type d -path '*/flutter_assets/assets/cars' -prune -exec rm -rf {} +
echo "Removed development car images from $framework ($mode build)."

# Flutter may already have signed the framework: sign it again so its sealed
# resources match.
if codesign -d "$framework" >/dev/null 2>&1; then
  identity="${EXPANDED_CODE_SIGN_IDENTITY:-}"
  codesign --force --sign "${identity:--}" "$framework"
fi
