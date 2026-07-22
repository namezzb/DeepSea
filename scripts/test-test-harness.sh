#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

printf '%s' '{"features":{"TEST":{"runtime":{"requiredTexts":["READY"],"motionProbe":{"pattern":"TICKS (\\d+)","group":1},"rangeProbes":[{"label":"测试范围","pattern":"RANGE \\[([0-9.]+),([0-9.]+)\\]","lowerGroup":1,"upperGroup":2,"minimumSpread":0.15}],"forbiddenLogPatterns":["FATAL"]}}}}' > "$TMP/manifest.json"
printf '%s' '{"text":"READY TICKS 7"}' > "$TMP/before.json"
printf '%s' '{"text":"READY TICKS 7"}' > "$TMP/static.json"
printf '%s' '{"text":"READY TICKS 9"}' > "$TMP/after.json"
printf '%s' 'all clear RANGE [0.8,1.0]' > "$TMP/clean.log"
printf '%s' 'all clear RANGE [0.97,1.0]' > "$TMP/static-range.log"
printf '%s' 'FATAL renderer RANGE [0.8,1.0]' > "$TMP/fatal.log"

if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/manifest.json" TEST "$TMP/before.json" "$TMP/static.json" "$TMP/clean.log" >/dev/null 2>&1; then
  echo "错误：运行门禁接受了静止探针" >&2
  exit 1
fi
node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/manifest.json" TEST "$TMP/before.json" "$TMP/after.json" "$TMP/clean.log" >/dev/null
if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/manifest.json" TEST "$TMP/before.json" "$TMP/after.json" "$TMP/fatal.log" >/dev/null 2>&1; then
  echo "错误：运行门禁接受了 fatal 日志" >&2
  exit 1
fi
if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/manifest.json" TEST "$TMP/before.json" "$TMP/after.json" "$TMP/static-range.log" >/dev/null 2>&1; then
  echo "错误：运行门禁接受了未展开的范围探针" >&2
  exit 1
fi

echo "测试 harness 受控故障验证通过：静止探针、未展开范围与 fatal 日志均被拒绝"

printf '%s' '{"features":{"ECOLOGY":{"runtime":{"requiredTexts":["READY"],"motionProbe":null,"requiredLogPatterns":["ECOLOGY_READY"],"forbiddenLogPatterns":["FATAL"],"ecologyEvidence":{"minimumVisibleFrames":12,"presentationPattern":"ECOLOGY_PRESENTED visit=([0-9]+) target=([a-z0-9.-]+) visible=([0-9]+) view=([0-9]+)->([0-9]+) selections=([0-9]+)->([0-9]+) cameraWrites=([0-9]+) autoSelections=([0-9]+) heroRouteWrites=([0-9]+)","reentryPattern":"ECOLOGY_ENTRY visit=([0-9]+) routeVariant=([a-z0-9.-]+)"}}}}}' > "$TMP/ecology-manifest.json"
printf '%s\n' \
  'ECOLOGY_READY' \
  'ECOLOGY_ENTRY visit=1 routeVariant=light-shallows.route.visit-1.seed-8231' \
  'ECOLOGY_ENTRY visit=2 routeVariant=light-shallows.route.visit-2.seed-16496' \
  'ECOLOGY_PRESENTED visit=1 target=light-shallows.school.european-anchovy visible=12 view=3->3 selections=0->0 cameraWrites=0 autoSelections=0 heroRouteWrites=0' \
  > "$TMP/ecology-good.log"
printf '%s\n' \
  'ECOLOGY_READY' \
  'ECOLOGY_ENTRY visit=1 routeVariant=light-shallows.route.visit-1.seed-8231' \
  'ECOLOGY_ENTRY visit=2 routeVariant=light-shallows.route.visit-2.seed-16496' \
  'ECOLOGY_PRESENTED visit=1 target=light-shallows.school.european-anchovy visible=12 view=3->3 selections=0->0 cameraWrites=1 autoSelections=0 heroRouteWrites=0' \
  > "$TMP/ecology-forced.log"
node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/ecology-manifest.json" ECOLOGY \
  "$TMP/before.json" "$TMP/after.json" "$TMP/ecology-good.log" >/dev/null
if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/ecology-manifest.json" ECOLOGY \
    "$TMP/before.json" "$TMP/after.json" "$TMP/ecology-forced.log" >/dev/null 2>&1; then
  echo "错误：生态门禁接受了相机写入" >&2
  exit 1
fi

echo "生态观赏门禁受控故障验证通过：强制相机写入被拒绝"

printf '%s' '{"features":{"FOCUS":{"runtime":{"requiredTexts":["READY"],"motionProbe":null,"requiredLogPatterns":["FOCUS_STARTED","FOCUS_COMPLETED"],"forbiddenLogPatterns":["FATAL"],"observationFocusEvidence":{"targetId":"light-shallows.hero.caribbean-reef-shark","minimumZoomGestures":1,"completionReason":"elapsed","completionPattern":"FOCUS_COMPLETED target=([a-z0-9.-]+) kind=(hero|group|phenomenon) zoomGestures=([0-9]+) automaticPoseWrites=([0-9]+) controlReturned=(true|false) cardRequested=([0-9]+) reason=([a-z-]+)"}}}}}' > "$TMP/focus-manifest.json"
printf '%s\n' \
  'FOCUS_STARTED' \
  'FOCUS_COMPLETED target=light-shallows.hero.caribbean-reef-shark kind=hero zoomGestures=1 automaticPoseWrites=0 controlReturned=true cardRequested=0 reason=elapsed' \
  > "$TMP/focus-good.log"
printf '%s\n' \
  'FOCUS_STARTED' \
  'FOCUS_COMPLETED target=light-shallows.hero.caribbean-reef-shark kind=hero zoomGestures=1 automaticPoseWrites=1 controlReturned=true cardRequested=0 reason=elapsed' \
  > "$TMP/focus-forced-pose.log"
printf '%s\n' \
  'FOCUS_STARTED' \
  'FOCUS_COMPLETED target=light-shallows.hero.caribbean-reef-shark kind=hero zoomGestures=1 automaticPoseWrites=0 controlReturned=true cardRequested=1 reason=elapsed' \
  > "$TMP/focus-card.log"
printf '%s\n' \
  'FOCUS_STARTED' \
  'FOCUS_COMPLETED target=light-shallows.hero.caribbean-reef-shark kind=hero zoomGestures=1 automaticPoseWrites=0 controlReturned=true cardRequested=0 reason=user-drag' \
  > "$TMP/focus-interrupted.log"
node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/focus-manifest.json" FOCUS \
  "$TMP/before.json" "$TMP/after.json" "$TMP/focus-good.log" >/dev/null
if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/focus-manifest.json" FOCUS \
    "$TMP/before.json" "$TMP/after.json" "$TMP/focus-forced-pose.log" >/dev/null 2>&1; then
  echo "错误：观察聚焦门禁接受了自动姿态写入" >&2
  exit 1
fi
if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/focus-manifest.json" FOCUS \
    "$TMP/before.json" "$TMP/after.json" "$TMP/focus-card.log" >/dev/null 2>&1; then
  echo "错误：观察聚焦门禁接受了提前观察卡请求" >&2
  exit 1
fi
if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/focus-manifest.json" FOCUS \
    "$TMP/before.json" "$TMP/after.json" "$TMP/focus-interrupted.log" >/dev/null 2>&1; then
  echo "错误：观察聚焦门禁接受了被拖动中断的 pinch" >&2
  exit 1
fi

echo "观察聚焦门禁受控故障验证通过：自动姿态写入、提前观察卡与拖动中断均被拒绝"

printf '%s' '{"features":{"CARD":{"runtime":{"requiredTexts":["READY"],"motionProbe":null,"requiredLogPatterns":["CARD_PRESENTED","CARD_DISMISSED"],"forbiddenLogPatterns":["FATAL"],"observationCardEvidence":{"targetId":"light-shallows.hero.caribbean-reef-shark","minimumDismissals":2,"presentationPattern":"CARD_PRESENTED target=([a-z0-9.-]+) kind=(hero|group|phenomenon) card=([a-z0-9.-]+) name=([0-9]+) environment=([0-9]+) feature=([0-9]+) science=([0-9]+) question=([0-9]+) unobscured=(true|false)","dismissalPattern":"CARD_DISMISSED target=([a-z0-9.-]+) card=([a-z0-9.-]+) dismissal=(blank-tap|swipe-down) view=([0-9]+)->([0-9]+) visible=(true|false)"}}}}}' > "$TMP/card-manifest.json"
printf '%s\n' \
  'CARD_PRESENTED target=light-shallows.hero.caribbean-reef-shark kind=hero card=observation-card.selection-card-1 name=1 environment=1 feature=1 science=1 question=1 unobscured=true' \
  'CARD_DISMISSED target=light-shallows.hero.caribbean-reef-shark card=observation-card.selection-card-1 dismissal=swipe-down view=5->5 visible=false' \
  'CARD_PRESENTED target=light-shallows.hero.caribbean-reef-shark kind=hero card=observation-card.selection-card-2 name=1 environment=1 feature=1 science=1 question=1 unobscured=true' \
  'CARD_DISMISSED target=light-shallows.hero.caribbean-reef-shark card=observation-card.selection-card-2 dismissal=blank-tap view=5->5 visible=false' \
  > "$TMP/card-good.log"
printf '%s\n' \
  'CARD_PRESENTED target=light-shallows.hero.caribbean-reef-shark kind=hero card=observation-card.selection-card-1 name=1 environment=1 feature=1 science=1 question=1 unobscured=true' \
  'CARD_DISMISSED target=light-shallows.hero.caribbean-reef-shark card=observation-card.selection-card-1 dismissal=swipe-down view=5->6 visible=false' \
  'CARD_PRESENTED target=light-shallows.hero.caribbean-reef-shark kind=hero card=observation-card.selection-card-2 name=1 environment=1 feature=1 science=1 question=1 unobscured=true' \
  'CARD_DISMISSED target=light-shallows.hero.caribbean-reef-shark card=observation-card.selection-card-2 dismissal=blank-tap view=5->5 visible=false' \
  > "$TMP/card-revised-view.log"
node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/card-manifest.json" CARD \
  "$TMP/before.json" "$TMP/after.json" "$TMP/card-good.log" >/dev/null
if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/card-manifest.json" CARD \
    "$TMP/before.json" "$TMP/after.json" "$TMP/card-revised-view.log" >/dev/null 2>&1; then
  echo "错误：观察卡门禁接受了改写观察视角后的收起" >&2
  exit 1
fi

echo "观察卡门禁受控故障验证通过：内容、入口、主体无遮挡与原处收起均被校验"

printf '%s' '{"features":{"SCIENCE":{"runtime":{"requiredTexts":["READY"],"motionProbe":null,"requiredLogPatterns":["SHEET_PRESENTED","SOURCE_LINK","SHEET_DISMISSED"],"forbiddenLogPatterns":["FATAL"],"scienceSheetEvidence":{"targetId":"light-shallows.hero.caribbean-reef-shark","contentId":"species.carcharhinus-perezi","sourceId":"source.fishbase.carcharhinus-perezi-depth","sourceUrl":"https://www.fishbase.se/summary/Carcharhinus-perezi.html","reviewStatus":"internal-only","presentationPattern":"SHEET_PRESENTED target=([a-z0-9.-]+) card=([a-z0-9.-]+) sheet=([a-z0-9.-]+) content=([a-z0-9.-]+) scientificName=([0-9]+) typicalDepth=([0-9]+) source=([0-9]+) updated=([0-9]+) review=([a-z-]+) editorial=([0-9]+) cardVisible=(true|false) sheetVisible=(true|false) view=([0-9]+)","sourcePattern":"SOURCE_LINK target=([a-z0-9.-]+) card=([a-z0-9.-]+) sheet=([a-z0-9.-]+) source=([a-z0-9.-]+) url=(https://[^\\s]+)","dismissalPattern":"SHEET_DISMISSED target=([a-z0-9.-]+) card=([a-z0-9.-]+) sheet=([a-z0-9.-]+) view=([0-9]+)->([0-9]+) cardVisible=(true|false) sheetVisible=(true|false)"}}}}}' > "$TMP/science-manifest.json"
printf '%s\n' \
  'SHEET_PRESENTED target=light-shallows.hero.caribbean-reef-shark card=observation-card.selection-card-1 sheet=science-sheet.observation-card.selection-card-1 content=species.carcharhinus-perezi scientificName=1 typicalDepth=1 source=1 updated=1 review=internal-only editorial=1 cardVisible=true sheetVisible=true view=5' \
  'SOURCE_LINK target=light-shallows.hero.caribbean-reef-shark card=observation-card.selection-card-1 sheet=science-sheet.observation-card.selection-card-1 source=source.fishbase.carcharhinus-perezi-depth url=https://www.fishbase.se/summary/Carcharhinus-perezi.html' \
  'SHEET_DISMISSED target=light-shallows.hero.caribbean-reef-shark card=observation-card.selection-card-1 sheet=science-sheet.observation-card.selection-card-1 view=5->5 cardVisible=true sheetVisible=false' \
  > "$TMP/science-good.log"
printf '%s\n' \
  'SHEET_PRESENTED target=light-shallows.hero.caribbean-reef-shark card=observation-card.selection-card-1 sheet=science-sheet.observation-card.selection-card-1 content=species.carcharhinus-perezi scientificName=1 typicalDepth=1 source=1 updated=1 review=internal-only editorial=1 cardVisible=true sheetVisible=true view=5' \
  'SOURCE_LINK target=light-shallows.hero.caribbean-reef-shark card=observation-card.selection-card-1 sheet=science-sheet.observation-card.selection-card-1 source=source.fishbase.carcharhinus-perezi-depth url=https://www.fishbase.se/summary/Carcharhinus-perezi.html' \
  'SHEET_DISMISSED target=light-shallows.hero.caribbean-reef-shark card=observation-card.selection-card-1 sheet=science-sheet.observation-card.selection-card-1 view=5->6 cardVisible=true sheetVisible=false' \
  > "$TMP/science-revised-view.log"
node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/science-manifest.json" SCIENCE \
  "$TMP/before.json" "$TMP/after.json" "$TMP/science-good.log" >/dev/null
if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/science-manifest.json" SCIENCE \
    "$TMP/before.json" "$TMP/after.json" "$TMP/science-revised-view.log" >/dev/null 2>&1; then
  echo "错误：科学展开门禁接受了改写观察视角后的返回" >&2
  exit 1
fi

echo "科学展开门禁受控故障验证通过：事实、出处链接与原卡原处返回均被校验"

printf '%s' '{"features":{"FRAME":{"runtime":{"backgroundMotionProbe":{"region":[0,0,1,1],"pixelDelta":12,"minChangedRatio":0.1,"minPassingComparisons":1,"maxShiftPx":4}}}}}' \
  > "$TMP/frame-manifest.json"
node - "$TMP/frame-a.bmp" "$TMP/frame-static.bmp" "$TMP/frame-dynamic.bmp" <<'NODE'
const fs = require('node:fs');
const [beforePath, staticPath, dynamicPath] = process.argv.slice(2);
const width = 64;
const height = 64;
const stride = Math.ceil((width * 3) / 4) * 4;
function writeBmp(path, dynamic) {
  const offset = 54;
  const buffer = Buffer.alloc(offset + stride * height);
  buffer.write('BM', 0, 'ascii');
  buffer.writeUInt32LE(buffer.length, 2);
  buffer.writeUInt32LE(offset, 10);
  buffer.writeUInt32LE(40, 14);
  buffer.writeInt32LE(width, 18);
  buffer.writeInt32LE(height, 22);
  buffer.writeUInt16LE(1, 26);
  buffer.writeUInt16LE(24, 28);
  for (let y = 0; y < height; y += 1) {
    for (let x = 0; x < width; x += 1) {
      const changed = dynamic && (x + y) % 3 === 0;
      const value = changed ? 74 : 40;
      const pixel = offset + (height - 1 - y) * stride + x * 3;
      buffer[pixel] = value;
      buffer[pixel + 1] = value;
      buffer[pixel + 2] = value;
    }
  }
  fs.writeFileSync(path, buffer);
}
writeBmp(beforePath, false);
writeBmp(staticPath, false);
writeBmp(dynamicPath, true);
NODE
if node "$ROOT/scripts/verify-frame-motion.mjs" "$TMP/frame-manifest.json" FRAME \
    "$TMP/frame-a.bmp" "$TMP/frame-static.bmp" >/dev/null 2>&1; then
  echo "错误：背景运动门禁接受了静止帧" >&2
  exit 1
fi
node "$ROOT/scripts/verify-frame-motion.mjs" "$TMP/frame-manifest.json" FRAME \
  "$TMP/frame-a.bmp" "$TMP/frame-dynamic.bmp" >/dev/null

echo "背景运动门禁受控故障验证通过：静止帧被拒绝，动态帧被接受"
