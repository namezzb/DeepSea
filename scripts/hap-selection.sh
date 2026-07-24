#!/usr/bin/env bash

# 仅供 find-hap.sh 与测试 harness source。实体机与本机模拟器的已有签名
# lineage 可以不同：前者优先 signed，后者优先 unsigned，均允许另一种作兜底。

resolve_hap_selection_kind() {
  local target="${1:-127.0.0.1:5555}"
  case "$target" in
    127.0.0.1:*|localhost:*|::1:*) printf '%s' 'simulator' ;;
    *) printf '%s' 'physical-device' ;;
  esac
}

select_hap_for_target() {
  local output="$1"
  local target_kind="$2"
  local first_pattern
  local second_pattern
  local candidate

  case "$target_kind" in
    simulator)
      first_pattern='*-unsigned.hap'
      second_pattern='*-signed.hap'
      ;;
    physical-device)
      first_pattern='*-signed.hap'
      second_pattern='*-unsigned.hap'
      ;;
    *)
      echo "未知 HAP 目标类别：$target_kind" >&2
      return 2
      ;;
  esac

  for pattern in "$first_pattern" "$second_pattern"; do
    candidate="$(find "$output" -maxdepth 1 -type f -name "$pattern" -print -quit 2>/dev/null || true)"
    if [[ -n "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done

  echo "未找到适用于 $target_kind 的 HAP 产物：$output" >&2
  return 1
}
