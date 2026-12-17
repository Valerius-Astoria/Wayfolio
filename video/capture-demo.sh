#!/bin/bash
set -euo pipefail

video_dir="$(cd "$(dirname "$0")" && pwd)"
device="${SIMULATOR_ID:-booted}"
app_dir="${1:?传入已构建的 Debug 模拟器 Wayfolio.app 路径}"
bundle_id="com.Yiming.Wayfolio"

xcrun simctl install "$device" "$app_dir"
data_dir="$(xcrun simctl get_app_container "$device" "$bundle_id" data)"
mkdir -p "$data_dir/Documents/WayfolioPromo" "$video_dir/screenshots"
cp "$video_dir/assets/lin-avatar.png" "$video_dir/assets/yuyuan-cover.jpg" "$data_dir/Documents/WayfolioPromo/"

capture_demo_screen() {
    local screen="$1"
    local output="$2"
    SIMCTL_CHILD_WAYFOLIO_PROMO_SCREEN="$screen" xcrun simctl launch \
        --terminate-running-process "$device" "$bundle_id" \
        -AppleLanguages '(zh-Hans)' -wayfolio.language zh-Hans -wayfolio.darkMode NO
    sleep "${CAPTURE_SETTLE_SECONDS:-5}"
    xcrun simctl io "$device" screenshot "$video_dir/screenshots/$output.png"
}

capture_demo_screen explore 01-explore
capture_demo_screen adventure 02-adventure
capture_demo_screen route 03-route
capture_demo_screen clue 04-clue
capture_demo_screen profile 05-profile
