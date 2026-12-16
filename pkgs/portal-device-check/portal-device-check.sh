#!/usr/bin/env bash
# Portal endpoint checklist (cms docs/security/policies/acceptable-use-endpoint.md):
# read-only check of this Mac. Changes nothing. Send the output to Nick.

pass() { printf '  PASS  %s\n' "$1"; }
fail() { printf '  FIX   %s\n        -> %s\n' "$1" "$2"; }
pref() { defaults read "$1" "$2" 2>/dev/null; }

echo "Portal device check  $(date '+%Y-%m-%d %H:%M')"
echo "  Model:   $(system_profiler SPHardwareDataType 2>/dev/null | awk -F': ' '/Model Name/{n=$2} /Model Identifier/{i=$2} END{print n" ("i")"}')"
echo "  Serial:  $(system_profiler SPHardwareDataType 2>/dev/null | awk -F': ' '/Serial Number/{print $2}')"
echo "  macOS:   $(sw_vers -productVersion) ($(sw_vers -buildVersion))"
echo "  User:    $(id -un)"
echo

# 1. Disk encryption
if fdesetup status 2>/dev/null | grep -q 'FileVault is On'; then pass "FileVault on"
else fail "FileVault off" "System Settings > Privacy & Security > FileVault > Turn On"; fi

# 2. Screen lock: display sleeps within 5 min, password required immediately
ds=$(pmset -g custom 2>/dev/null | awk '/displaysleep/{print $2}' | sort -n | tail -1)
if [ -n "$ds" ] && [ "$ds" -gt 0 ] && [ "$ds" -le 5 ]; then pass "Display sleeps after ${ds} min"
else fail "Display sleep is '${ds:-unknown}' min (needs 1-5)" "System Settings > Lock Screen > 'Turn display off when inactive' = 5 minutes or less (battery and power adapter)"; fi
sl=$(sysadminctl -screenLock status 2>&1 | grep -io 'screenLock.*')
if echo "$sl" | grep -qiE 'immediate|delay is 0 '; then pass "Password required immediately ($sl)"
else fail "Lock delay: ${sl:-unknown}" "System Settings > Lock Screen > 'Require password after screen saver begins or display is turned off' = Immediately"; fi

# 3. Firewall
if /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate 2>/dev/null | grep -qiE 'enabled|State = [12]'; then pass "Firewall on"
else fail "Firewall off" "System Settings > Network > Firewall > On"; fi

# 4. Updates: background security fixes automatic, macOS installs by hand
SU=/Library/Preferences/com.apple.SoftwareUpdate
chk() { [ "$(pref $SU "$1")" = "${3:-1}" ] && pass "$2" || fail "$2 is not set" "System Settings > General > Software Update > (i) next to Automatic Updates"; }
v=$(pref $SU AutomaticCheckEnabled); [ "${v:-1}" = 1 ] && pass "Check for updates" || fail "Check for updates off" "System Settings > General > Software Update > (i) next to Automatic Updates"
chk AutomaticDownload "Download new updates when available"
chk CriticalUpdateInstall "Install Security Responses and system files"
[ "$(pref /Library/Preferences/com.apple.commerce AutoUpdate)" = 1 ] && pass "App Store app updates" \
  || fail "App Store app updates off" "Same screen: 'Install application updates from the App Store' on"
echo "        (Leave 'Install macOS updates' OFF; install those by hand: critical within 7 days, high 30, others 90.)"
echo "        Pending updates:"
softwareupdate -l 2>&1 | grep -E '^\s*(\*|Label|Title)' | sed 's/^/          /' || true

# 5. Malware protection
spctl --status 2>/dev/null | grep -q 'assessments enabled' && pass "Gatekeeper on" \
  || fail "Gatekeeper off" "Terminal: sudo spctl --master-enable"

# 6. Find My Mac
nvram -x -p 2>/dev/null | grep -q 'fmm-mobileme-token-FMM' && pass "Find My Mac on" \
  || fail "Find My Mac off" "System Settings > [your name] > iCloud > Find My Mac > On"

echo
echo "Also answer: is this Mac company-owned or personal?"
