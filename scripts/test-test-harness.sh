#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

source "$ROOT/scripts/runtime-evidence-state.sh"
source "$ROOT/scripts/test-target-kind.sh"
source "$ROOT/scripts/hap-selection.sh"

HAP_OUTPUT_ROOT="$TMP/hap-output"
mkdir -p "$HAP_OUTPUT_ROOT/default" "$HAP_OUTPUT_ROOT/ohosTest"
touch "$HAP_OUTPUT_ROOT/default/entry-default-signed.hap" \
  "$HAP_OUTPUT_ROOT/default/entry-default-unsigned.hap" \
  "$HAP_OUTPUT_ROOT/ohosTest/entry-ohosTest-signed.hap" \
  "$HAP_OUTPUT_ROOT/ohosTest/entry-ohosTest-unsigned.hap"
if [[ "$(resolve_hap_selection_kind '127.0.0.1:5555')" != 'simulator' ]] || \
   [[ "$(resolve_hap_selection_kind 'FMRGK24522000171')" != 'physical-device' ]]; then
  echo "错误：HAP 目标类别未正确区分模拟器与实体机" >&2
  exit 1
fi
if [[ "$(select_hap_for_target "$HAP_OUTPUT_ROOT/default" simulator)" != \
      "$HAP_OUTPUT_ROOT/default/entry-default-unsigned.hap" ]] || \
   [[ "$(select_hap_for_target "$HAP_OUTPUT_ROOT/ohosTest" physical-device)" != \
      "$HAP_OUTPUT_ROOT/ohosTest/entry-ohosTest-signed.hap" ]]; then
  echo "错误：HAP 选择没有按目标签名 lineage 排序" >&2
  exit 1
fi
if [[ "$(DEEPSEA_HAP_OUTPUT_ROOT="$HAP_OUTPUT_ROOT" DEEPSEA_HDC_TARGET=127.0.0.1:5555 \
      "$ROOT/scripts/find-hap.sh" app)" != "$HAP_OUTPUT_ROOT/default/entry-default-unsigned.hap" ]] || \
   [[ "$(DEEPSEA_HAP_OUTPUT_ROOT="$HAP_OUTPUT_ROOT" DEEPSEA_HDC_TARGET=FMRGK24522000171 \
      "$ROOT/scripts/find-hap.sh" test)" != "$HAP_OUTPUT_ROOT/ohosTest/entry-ohosTest-signed.hap" ]]; then
  echo "错误：find-hap 没有接入目标感知 HAP 选择" >&2
  exit 1
fi
echo "HAP 选择回归通过：模拟器优先 unsigned，实体机优先 signed。"

if resolve_feature_test_target_kind '127.0.0.1:5555' 0 >/dev/null 2>&1; then
  echo "错误：功能验收默许模拟器回退" >&2
  exit 1
fi
if [[ "$(resolve_feature_test_target_kind '127.0.0.1:5555' 1)" != 'simulator' ]]; then
  echo "错误：显式临时模拟器授权没有产生 simulator 目标类别" >&2
  exit 1
fi
if [[ "$(resolve_feature_test_target_kind 'FMRGK24522000171' 0)" != 'physical-device' ]]; then
  echo "错误：实体 HDC 目标没有保留 physical-device 类别" >&2
  exit 1
fi
if resolve_feature_test_target_kind '127.0.0.1:5555' enabled >/dev/null 2>&1; then
  echo "错误：模拟器临时授权接受了非二元值" >&2
  exit 1
fi
echo "功能目标分类回归通过：默认拒绝模拟器，显式授权会留下 simulator 审计类别。"

# 运行证据在首轮采集后失败时，清理路径不得以第二次采集覆盖原始失败现场；
# 采集尚未开始时才允许补采一次诊断证据。
EVIDENCE_DIR="$TMP/runtime-evidence"
mkdir -p "$EVIDENCE_DIR"
failure_capture_attempts=0
fallback_capture() {
  failure_capture_attempts=$((failure_capture_attempts + 1))
}
failure_cleanup() {
  if runtime_evidence_capture_started "$EVIDENCE_DIR"; then
    return 0
  fi
  fallback_capture
}
failure_cleanup
if [[ "$failure_capture_attempts" -ne 1 ]]; then
  echo "错误：未开始采集时，失败清理没有补采运行证据" >&2
  exit 1
fi
mark_runtime_evidence_capture_started "$EVIDENCE_DIR"
failure_cleanup
if [[ "$failure_capture_attempts" -ne 1 ]] || \
   ! grep -Fq 'capture_started_at_utc=' "$EVIDENCE_DIR/runtime-evidence-capture-started.txt"; then
  echo "错误：首轮运行证据开始后，失败清理仍可能覆盖原始现场" >&2
  exit 1
fi
if ! grep -Fq 'if runtime_evidence_capture_started "$RUN_DIR"; then' "$ROOT/scripts/test.sh" || \
   ! grep -Fq 'mark_runtime_evidence_capture_started "$RUN_DIR"' "$ROOT/scripts/test.sh"; then
  echo "错误：运行器未接入首轮证据保留状态" >&2
  exit 1
fi
echo "失败证据归档回归通过：首轮采集后不会被失败清理覆盖。"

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

printf '%s' '{"features":{"MIDNIGHT":{"runtime":{"requiredTexts":["READY"],"motionProbe":null,"requiredLogPatterns":["MIDNIGHT_READY","MIDNIGHT_SETTLED"],"forbiddenLogPatterns":["FATAL"],"midnightEvidence":{"minimumEntryVerticalDistancePx":96,"maximumEntryHorizontalRatio":0.45,"minimumElapsedMs":4800,"minimumVisibleSpecies":2,"minimumVisibleIndividuals":8,"minimumBioluminescentSubjects":7,"entryPattern":"MIDNIGHT_ENTRY vertical=([0-9]+) horizontal=([0-9]+)","readyPattern":"MIDNIGHT_READY duration=([0-9]+) cameraWrites=([0-9]+) autoSelections=([0-9]+)","descendingPattern":"MIDNIGHT_DESCENDING duration=([0-9]+) cameraWrites=([0-9]+) autoSelections=([0-9]+)","settledPattern":"MIDNIGHT_SETTLED elapsed=([0-9]+) species=([0-9]+) individuals=([0-9]+) bioluminescent=([0-9]+) cameraWrites=([0-9]+) autoSelections=([0-9]+) heroRouteWrites=([0-9]+)"}}}}}' > "$TMP/midnight-manifest.json"
printf '%s\n' \
  'MIDNIGHT_ENTRY vertical=420 horizontal=0' \
  'MIDNIGHT_READY duration=4800 cameraWrites=0 autoSelections=0' \
  'MIDNIGHT_DESCENDING duration=4800 cameraWrites=0 autoSelections=0' \
  'MIDNIGHT_SETTLED elapsed=4800 species=2 individuals=8 bioluminescent=7 cameraWrites=0 autoSelections=0 heroRouteWrites=0' \
  > "$TMP/midnight-good.log"
printf '%s\n' \
  'MIDNIGHT_ENTRY vertical=420 horizontal=0' \
  'MIDNIGHT_READY duration=4800 cameraWrites=0 autoSelections=0' \
  'MIDNIGHT_DESCENDING duration=4800 cameraWrites=0 autoSelections=0' \
  'MIDNIGHT_SETTLED elapsed=4800 species=2 individuals=8 bioluminescent=7 cameraWrites=1 autoSelections=0 heroRouteWrites=0' \
  > "$TMP/midnight-forced.log"
node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/midnight-manifest.json" MIDNIGHT \
  "$TMP/before.json" "$TMP/after.json" "$TMP/midnight-good.log" >/dev/null
if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/midnight-manifest.json" MIDNIGHT \
    "$TMP/before.json" "$TMP/after.json" "$TMP/midnight-forced.log" >/dev/null 2>&1; then
  echo "错误：午夜流域门禁接受了强制相机写入" >&2
  exit 1
fi

echo "午夜流域门禁受控故障验证通过：第三次主动下潜、分层发光与零强制控制均被校验"

printf '%s' '{"features":{"ABYSSAL":{"runtime":{"requiredTexts":["READY"],"motionProbe":null,"requiredLogPatterns":["ABYSSAL_READY","ABYSSAL_SETTLED"],"forbiddenLogPatterns":["FATAL"],"abyssalEvidence":{"minimumEntryVerticalDistancePx":96,"maximumEntryHorizontalRatio":0.45,"minimumElapsedMs":5600,"minimumVisibleSpecies":2,"minimumVisibleIndividuals":3,"minimumTerrainSubjects":6,"entryPattern":"ABYSSAL_ENTRY vertical=([0-9]+) horizontal=([0-9]+)","readyPattern":"ABYSSAL_READY duration=([0-9]+) cameraWrites=([0-9]+) autoSelections=([0-9]+)","descendingPattern":"ABYSSAL_DESCENDING duration=([0-9]+) cameraWrites=([0-9]+) autoSelections=([0-9]+)","settledPattern":"ABYSSAL_SETTLED elapsed=([0-9]+) species=([0-9]+) individuals=([0-9]+) terrainSubjects=([0-9]+) cameraWrites=([0-9]+) autoSelections=([0-9]+) heroRouteWrites=([0-9]+)"}}}}}' > "$TMP/abyssal-manifest.json"
printf '%s\n' \
  'ABYSSAL_ENTRY vertical=420 horizontal=0' \
  'ABYSSAL_READY duration=5600 cameraWrites=0 autoSelections=0' \
  'ABYSSAL_DESCENDING duration=5600 cameraWrites=0 autoSelections=0' \
  'ABYSSAL_SETTLED elapsed=5600 species=2 individuals=3 terrainSubjects=6 cameraWrites=0 autoSelections=0 heroRouteWrites=0' \
  > "$TMP/abyssal-good.log"
printf '%s\n' \
  'ABYSSAL_ENTRY vertical=420 horizontal=0' \
  'ABYSSAL_READY duration=5600 cameraWrites=0 autoSelections=0' \
  'ABYSSAL_DESCENDING duration=5600 cameraWrites=0 autoSelections=0' \
  'ABYSSAL_SETTLED elapsed=5600 species=2 individuals=3 terrainSubjects=6 cameraWrites=1 autoSelections=0 heroRouteWrites=0' \
  > "$TMP/abyssal-forced-control.log"
printf '%s\n' \
  'ABYSSAL_ENTRY vertical=420 horizontal=0' \
  'ABYSSAL_READY duration=5600 cameraWrites=0 autoSelections=0' \
  'ABYSSAL_DESCENDING duration=5600 cameraWrites=0 autoSelections=0' \
  'ABYSSAL_SETTLED elapsed=5600 species=2 individuals=3 terrainSubjects=5 cameraWrites=0 autoSelections=0 heroRouteWrites=0' \
  > "$TMP/abyssal-forced-terrain.log"
node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/abyssal-manifest.json" ABYSSAL \
  "$TMP/before.json" "$TMP/after.json" "$TMP/abyssal-good.log" >/dev/null
if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/abyssal-manifest.json" ABYSSAL \
    "$TMP/before.json" "$TMP/after.json" "$TMP/abyssal-forced-control.log" >/dev/null 2>&1; then
  echo "错误：深渊静域门禁接受了强制相机写入" >&2
  exit 1
fi
if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/abyssal-manifest.json" ABYSSAL \
    "$TMP/before.json" "$TMP/after.json" "$TMP/abyssal-forced-terrain.log" >/dev/null 2>&1; then
  echo "错误：深渊静域门禁接受了不足的地形对象" >&2
  exit 1
fi

echo "深渊静域门禁受控故障验证通过：第四次主动下潜、地形数量与零强制控制均被校验"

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

printf '%s' '{"features":{"F-050":{"runtime":{"requiredTexts":["READY"],"motionProbe":null,"requiredLogPatterns":["PROBE","DEEPSEA_F050_MODEL_COPY","DEEPSEA_F050_GENERATION_TURN"],"forbiddenLogPatterns":["FATAL"],"contextualQaSpikeEvidence":{"targetContentId":"species.carcharhinus-perezi","modelRawfile":"g1/assets/models/qwen2.5-0.5b-instruct-q4_k_m.gguf","modelBytes":491400032,"minimumTurns":3,"minimumAnswerCharacters":12,"platformPattern":"PROBE natural=(true|false) local=(true|false) cann=(true|false) generate=(true|false) initialized=(true|false) q=([0-9]+) f1=([0-9]+) f2=([0-9]+) elapsed=([0-9]+) failure=([a-z-]+)","copyPattern":"DEEPSEA_F050_MODEL_COPY object=([a-z0-9.-]+) rawfile=([^\\s]+) bytes=([0-9]+) elapsedMs=([0-9]+) reused=(true|false)","turnPattern":"DEEPSEA_F050_GENERATION_TURN object=([a-z0-9.-]+) turn=([0-9]+) contextMessages=([0-9]+) answerChars=([0-9]+) promptTokens=([0-9]+) generatedTokens=([0-9]+) elapsedMs=([0-9]+) modelLoadMs=([0-9]+) rssBeforeBytes=([0-9]+) rssAfterBytes=([0-9]+) failure=([a-z-]+)","minimumQuestionSegments":1,"minimumFollowupSegments":1},"offlineNetworkEvidence":{"monitoredInterfaces":["wlan0","rmnet0"]}}}}}' > "$TMP/f050-manifest.json"
printf '%s\n' \
  'PROBE natural=true local=false cann=false generate=true initialized=true q=18 f1=10 f2=10 elapsed=20 failure=none' \
  'DEEPSEA_F050_MODEL_COPY object=species.carcharhinus-perezi rawfile=g1/assets/models/qwen2.5-0.5b-instruct-q4_k_m.gguf bytes=491400032 elapsedMs=1 reused=false' \
  'DEEPSEA_F050_GENERATION_TURN object=species.carcharhinus-perezi turn=1 contextMessages=2 answerChars=20 promptTokens=100 generatedTokens=30 elapsedMs=100 modelLoadMs=50 rssBeforeBytes=100 rssAfterBytes=200 failure=none' \
  'DEEPSEA_F050_GENERATION_TURN object=species.carcharhinus-perezi turn=2 contextMessages=4 answerChars=20 promptTokens=150 generatedTokens=30 elapsedMs=100 modelLoadMs=0 rssBeforeBytes=200 rssAfterBytes=200 failure=none' \
  'DEEPSEA_F050_GENERATION_TURN object=species.carcharhinus-perezi turn=3 contextMessages=6 answerChars=20 promptTokens=210 generatedTokens=30 elapsedMs=100 modelLoadMs=0 rssBeforeBytes=200 rssAfterBytes=200 failure=none' \
  > "$TMP/f050-good.log"
printf '%s\n' \
  'PROBE natural=true local=false cann=false generate=true initialized=true q=18 f1=10 f2=10 elapsed=20 failure=none' \
  'DEEPSEA_F050_MODEL_COPY object=species.carcharhinus-perezi rawfile=g1/assets/models/qwen2.5-0.5b-instruct-q4_k_m.gguf bytes=491400032 elapsedMs=1 reused=false' \
  'DEEPSEA_F050_GENERATION_TURN object=species.carcharhinus-perezi turn=1 contextMessages=2 answerChars=20 promptTokens=100 generatedTokens=30 elapsedMs=100 modelLoadMs=50 rssBeforeBytes=100 rssAfterBytes=200 failure=none' \
  'DEEPSEA_F050_GENERATION_TURN object=species.carcharhinus-perezi turn=2 contextMessages=4 answerChars=20 promptTokens=150 generatedTokens=30 elapsedMs=100 modelLoadMs=0 rssBeforeBytes=200 rssAfterBytes=200 failure=none' \
  'DEEPSEA_F050_GENERATION_TURN object=species.carcharhinus-perezi turn=3 contextMessages=2 answerChars=20 promptTokens=210 generatedTokens=30 elapsedMs=100 modelLoadMs=0 rssBeforeBytes=200 rssAfterBytes=200 failure=none' \
  > "$TMP/f050-broken-followup.log"
node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/f050-manifest.json" F-050 \
  "$TMP/before.json" "$TMP/after.json" "$TMP/f050-good.log" >/dev/null
if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/f050-manifest.json" F-050 \
    "$TMP/before.json" "$TMP/after.json" "$TMP/f050-broken-followup.log" >/dev/null 2>&1; then
  echo "错误：F-050 门禁接受了缺失追问上下文的伪造第三轮" >&2
  exit 1
fi

echo "F-050 门禁受控故障验证通过：模型复制、首轮装载与三轮连续上下文均被校验"

cat > "$TMP/f050-offline-good.txt" <<'EOF'
schema=deepsea-f050-offline-network-v1
--- ifconfig ---
lo        Link encap:Local Loopback
          inet addr:127.0.0.1  Mask:255.0.0.0
wlan0     Link encap:Ethernet
          UP BROADCAST MULTICAST  MTU:1500
rmnet0    Link encap:Ethernet
          UP NOARP  MTU:1400
--- proc-net-route ---
Iface	Destination	Gateway
--- proc-net-ipv6-route ---
00000000000000000000000000000001 80 00000000000000000000000000000000 00 00000000000000000000000000000000 00000000 0000000f 00000000 80200001 lo
EOF
cat > "$TMP/f050-offline-ipv4-active.txt" <<'EOF'
schema=deepsea-f050-offline-network-v1
--- ifconfig ---
wlan0     Link encap:Ethernet
          inet addr:30.75.220.79  Bcast:30.75.223.255  Mask:255.255.248.0
rmnet0    Link encap:Ethernet
          UP NOARP  MTU:1400
--- proc-net-route ---
Iface	Destination	Gateway
--- proc-net-ipv6-route ---
EOF
cat > "$TMP/f050-offline-ipv6-active.txt" <<'EOF'
schema=deepsea-f050-offline-network-v1
--- ifconfig ---
wlan0     Link encap:Ethernet
          UP BROADCAST MULTICAST  MTU:1500
rmnet0    Link encap:Ethernet
          UP NOARP  MTU:1400
--- proc-net-route ---
Iface	Destination	Gateway
--- proc-net-ipv6-route ---
00000000000000000000000000000000 00 00000000000000000000000000000000 00 fe80000000000000979108982920c853 00000400 00000007 00000000 00000003 rmnet0
EOF
node "$ROOT/scripts/verify-offline-network-evidence.mjs" "$TMP/f050-manifest.json" F-050 "$TMP/f050-offline-good.txt" >/dev/null
if node "$ROOT/scripts/verify-offline-network-evidence.mjs" "$TMP/f050-manifest.json" F-050 "$TMP/f050-offline-ipv4-active.txt" >/dev/null 2>&1; then
  echo "错误：F-050 断网门禁接受了 WLAN IPv4 地址" >&2
  exit 1
fi
if node "$ROOT/scripts/verify-offline-network-evidence.mjs" "$TMP/f050-manifest.json" F-050 "$TMP/f050-offline-ipv6-active.txt" >/dev/null 2>&1; then
  echo "错误：F-050 断网门禁接受了移动数据 IPv6 默认路由" >&2
  exit 1
fi

echo "F-050 断网门禁受控故障验证通过：WLAN IPv4 与移动数据 IPv6 路由均被拒绝"

printf '%s\n' \
  '{"module":{"name":"entry"}}' \
  > "$TMP/f050-module-good.json5"
printf '%s\n' \
  'set(LLAMA_BUILD_SERVER OFF CACHE BOOL "" FORCE)' \
  'set(LLAMA_CURL OFF CACHE BOOL "" FORCE)' \
  > "$TMP/f050-cmake-good.txt"
printf '%s\n' \
  '{"module":{"requestPermissions":[{"name":"ohos.permission.INTERNET"}]}}' \
  > "$TMP/f050-module-network.json5"
printf '%s\n' \
  'set(LLAMA_BUILD_SERVER OFF CACHE BOOL "" FORCE)' \
  'set(LLAMA_CURL ON CACHE BOOL "" FORCE)' \
  > "$TMP/f050-cmake-curl.txt"
node "$ROOT/scripts/verify-f050-offline-boundary.mjs" \
  "$TMP/f050-module-good.json5" "$TMP/f050-cmake-good.txt" >/dev/null
if node "$ROOT/scripts/verify-f050-offline-boundary.mjs" \
    "$TMP/f050-module-network.json5" "$TMP/f050-cmake-good.txt" >/dev/null 2>&1; then
  echo "错误：F-050 离线边界接受了 INTERNET 权限" >&2
  exit 1
fi
if node "$ROOT/scripts/verify-f050-offline-boundary.mjs" \
    "$TMP/f050-module-good.json5" "$TMP/f050-cmake-curl.txt" >/dev/null 2>&1; then
  echo "错误：F-050 离线边界接受了 llama.cpp CURL" >&2
  exit 1
fi
node "$ROOT/scripts/verify-f050-offline-boundary.mjs" \
  "$ROOT/app/entry/src/main/module.json5" "$ROOT/app/entry/src/main/cpp/CMakeLists.txt" >/dev/null

echo "F-050 离线边界受控故障验证通过：INTERNET 权限与 llama.cpp CURL 均被拒绝"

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

node - "$ROOT/tests/manifest.json" "$TMP/device-suite-default-contaminated.json" <<'NODE'
const fs = require('node:fs');
const [source, destination] = process.argv.slice(2);
const manifest = JSON.parse(fs.readFileSync(source, 'utf8'));
manifest.defaultDeviceTestSuites = [
  'DeepSeaBaselineUiTest',
  'DeepSeaF050OfflineContextualQaTest'
];
fs.writeFileSync(destination, JSON.stringify(manifest));
NODE
if DEEPSEA_TEST_MANIFEST="$TMP/device-suite-default-contaminated.json" \
    node "$ROOT/scripts/check-test-manifest.mjs" >/dev/null 2>&1; then
  echo "错误：常规功能真机套件默认值接受了 F-050 本地生成" >&2
  exit 1
fi

node - "$ROOT/tests/manifest.json" "$TMP/device-suite-f050-incomplete.json" <<'NODE'
const fs = require('node:fs');
const [source, destination] = process.argv.slice(2);
const manifest = JSON.parse(fs.readFileSync(source, 'utf8'));
manifest.features['F-050'].deviceTestSuites = [
  'DeepSeaF050PlatformCapabilityTest',
  'DeepSeaF050NativeBridgeTest'
];
fs.writeFileSync(destination, JSON.stringify(manifest));
NODE
if DEEPSEA_TEST_MANIFEST="$TMP/device-suite-f050-incomplete.json" \
    node "$ROOT/scripts/check-test-manifest.mjs" >/dev/null 2>&1; then
  echo "错误：F-050 真机套件接受了缺失三轮生成的配置" >&2
  exit 1
fi

echo "真机套件隔离受控故障验证通过：常规功能不会连带本地模型，F-050 也不能缺少其自身验收。"
