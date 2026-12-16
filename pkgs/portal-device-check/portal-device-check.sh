#!/usr/bin/env bash
# Portal endpoint checklist (cms docs/security/policies/acceptable-use-endpoint.md):
# read-only check of this Mac. Changes nothing. Send the output to Nick.

# Colour only on a terminal, and never when NO_COLOR is set (no-color.org).
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  B=$'\e[1m' D=$'\e[2m' G=$'\e[32m' R=$'\e[31m' Y=$'\e[33m' C=$'\e[36m' X=$'\e[0m'
else
  B= D= G= R= Y= C= X=
fi
npass=0 nfix=0
pass() { npass=$((npass + 1)); printf '  %s✓ PASS%s  %s\n' "$G$B" "$X" "$1"; }
fail() { nfix=$((nfix + 1)); printf '  %s✗ FIX%s   %s%s%s\n          %s→ %s%s\n' "$R$B" "$X" "$B" "$1" "$X" "$Y" "$2" "$X"; }
section() { printf '\n%s%s%s\n' "$C$B" "$1" "$X"; }
pref() { defaults read "$1" "$2" 2>/dev/null; }

printf '%sPortal device check%s  %s%s%s\n' "$B" "$X" "$D" "$(date '+%Y-%m-%d %H:%M')" "$X"
echo "  ${D}Model:${X}   $(system_profiler SPHardwareDataType 2>/dev/null | awk -F': ' '/Model Name/{n=$2} /Model Identifier/{i=$2} END{print n" ("i")"}')"
echo "  ${D}Serial:${X}  $(system_profiler SPHardwareDataType 2>/dev/null | awk -F': ' '/Serial Number/{print $2}')"
echo "  ${D}macOS:${X}   $(sw_vers -productVersion) ($(sw_vers -buildVersion))"
echo "  ${D}User:${X}    $(id -un)"

section "Disk encryption"
if fdesetup status 2>/dev/null | grep -q 'FileVault is On'; then pass "FileVault on"
else fail "FileVault off" "System Settings > Privacy & Security > FileVault > Turn On"; fi

section "Screen lock"
ds=$(pmset -g custom 2>/dev/null | awk '/displaysleep/{print $2}' | sort -n | tail -1)
if [ -n "$ds" ] && [ "$ds" -gt 0 ] && [ "$ds" -le 5 ]; then pass "Display sleeps after ${ds} min"
else fail "Display sleep is '${ds:-unknown}' min (needs 1-5)" "System Settings > Lock Screen > 'Turn display off when inactive' = 5 minutes or less (battery and power adapter)"; fi
sl=$(sysadminctl -screenLock status 2>&1 | grep -io 'screenLock.*')
if echo "$sl" | grep -qiE 'immediate|delay is 0 '; then pass "Password required immediately ($sl)"
else fail "Lock delay: ${sl:-unknown}" "System Settings > Lock Screen > 'Require password after screen saver begins or display is turned off' = Immediately"; fi

section "Network exposure"
# Remote access is over Tailscale only (its ACLs are code). On Wi-Fi or LAN,
# nothing may listen. Allowed: loopback, Tailscale addresses, Tailscale itself,
# Apple's device handoff (rapportd) and AirPlay Receiver (ControlCenter), which
# should be limited to the user's own devices (noted below, not failed).
exposed=$(netstat -anv -p tcp 2>/dev/null | awk '
  /LISTEN/ {
    addr = $4; proc = ""
    for (i = 11; i <= NF; i++) { proc = proc (proc == "" ? "" : " ") $i; if ($i ~ /:[0-9]+$/) break }
    sub(/:[0-9]+$/, "", proc)
    port = addr; sub(/.*\./, "", port)
    host = addr; sub(/\.[0-9]+$/, "", host)
    if (host ~ /^(127\.|::1$|localhost)/) next
    if (host ~ /^100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\./ || host ~ /^fd7a:115c:a1e0/) next
    if (proc ~ /^ControlCenter/) { print "AIRPLAY"; next }
    if (proc ~ /^(io\.tailscale|tailscaled|rapportd)/) next
    if (host == "*") host = "all interfaces"
    print proc " on port " port " (" host ")"
  }' | sort -u)
if printf '%s\n' "$exposed" | grep -qx AIRPLAY; then
  airplay=1
  exposed=$(printf '%s\n' "$exposed" | grep -vx AIRPLAY)
fi
if [ -z "$exposed" ]; then
  pass "Nothing listening on Wi-Fi/LAN"
else
  while IFS= read -r line; do
    case "$line" in
      screensharingd*|ARDAgent*) fail "Screen Sharing: $line" "System Settings > General > Sharing > Screen Sharing / Remote Management > Off" ;;
      smbd*|netbiosd*) fail "File Sharing: $line" "System Settings > General > Sharing > File Sharing > Off" ;;
      sshd*|launchd*) fail "Remote Login: $line" "System Settings > General > Sharing > Remote Login > Off (use Tailscale SSH)" ;;
      *) fail "Exposed: $line" "Make it listen on 127.0.0.1 (or the Tailscale address), or stop it" ;;
    esac
  done <<< "$exposed"
fi
if [ -n "${airplay:-}" ]; then
  printf '  %si NOTE%s  AirPlay Receiver is on: allowed if limited to your own devices.\n          %s→ System Settings > General > AirDrop & Handoff > Allow AirPlay for = Current User%s\n' "$C$B" "$X" "$Y" "$X"
fi

section "Software updates"
SU=/Library/Preferences/com.apple.SoftwareUpdate
chk() { [ "$(pref $SU "$1")" = "${3:-1}" ] && pass "$2" || fail "$2 is not set" "System Settings > General > Software Update > (i) next to Automatic Updates"; }
v=$(pref $SU AutomaticCheckEnabled); [ "${v:-1}" = 1 ] && pass "Check for updates" || fail "Check for updates off" "System Settings > General > Software Update > (i) next to Automatic Updates"
chk AutomaticDownload "Download new updates when available"
chk CriticalUpdateInstall "Install Security Responses and system files"
[ "$(pref /Library/Preferences/com.apple.commerce AutoUpdate)" = 1 ] && pass "App Store app updates" \
  || fail "App Store app updates off" "Same screen: 'Install application updates from the App Store' on"
printf '  %sLeave "Install macOS updates" OFF; install those by hand: critical within 7 days, high 30, others 90.%s\n' "$D" "$X"
pending=$(softwareupdate -l 2>&1 | sed -n 's/^[[:space:]]*Title: \([^,]*\),.*/\1/p')
if [ -n "$pending" ]; then
  printf '  %sPending updates:%s\n' "$B" "$X"
  printf '%s\n' "$pending" | while IFS= read -r u; do printf '    %s•%s %s\n' "$Y" "$X" "$u"; done
else
  printf '  %sNo pending updates.%s\n' "$D" "$X"
fi

section "Malware protection"
spctl --status 2>/dev/null | grep -q 'assessments enabled' && pass "Gatekeeper on" \
  || fail "Gatekeeper off" "Terminal: sudo spctl --master-enable"

section "Find My Mac"
# macOS 26 records it in /Library/Preferences/com.apple.FindMyMac (FMMEnabled);
# older releases set an NVRAM token instead.
if [ "$(pref /Library/Preferences/com.apple.FindMyMac FMMEnabled)" = 1 ] \
  || nvram -x -p 2>/dev/null | grep -q 'fmm-mobileme-token-FMM'; then
  pass "Find My Mac on"
else
  fail "Find My Mac off" "System Settings > [your name] > Devices: this Mac > Find My Mac > On"
fi

echo
if [ "$nfix" -eq 0 ]; then
  printf '%s%s✓ All %d checks pass.%s\n' "$G" "$B" "$npass" "$X"
else
  printf '%s%d to fix%s, %s%d pass%s. Fix the %s✗%s items, then run this again.\n' "$R$B" "$nfix" "$X" "$G" "$npass" "$X" "$R" "$X"
fi
printf '%sAlso tell Nick: is this Mac company-owned or personal?%s\n' "$D" "$X"
