#!/bin/sh
# Fails if the app's or the keyboard's own code starts using the network or iCloud.
# Known exceptions: the speech model download (App/DictationService.swift, through FluidAudio) and
# the web view that records in the keyboard (Keyboard/KeyboardDictation.swift; its page's policy
# blocks every request).
set -e
cd "$(dirname "$0")/.."

pattern='URLSession|URLRequest|NWConnection|NWListener|NWBrowser|CFSocket|CFStream|CFHTTP|getaddrinfo|socket\(|CloudKit|CKContainer|NSUbiquitous|MultipeerConnectivity|WebSocket|XMLHttpRequest|fetch\(|sendBeacon|curl_'
sources='App Keyboard Shared Sources/KeyboardEngine Sources/LatinCore/bridge Sources/LatinCore/include Sources/LatinLM'
if grep -rnE "$pattern" $sources; then
  echo "Network code found (see above)." >&2
  exit 1
fi
if grep -rln 'WKWebView' $sources | grep -v '^Keyboard/KeyboardDictation.swift$'; then
  echo "Web view outside the recorder (see above)." >&2
  exit 1
fi
if ! grep -q "default-src 'none'; script-src 'unsafe-inline'" Keyboard/KeyboardDictation.swift; then
  echo "The recorder page has lost its content policy." >&2
  exit 1
fi
echo "No network code."
