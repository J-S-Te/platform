#!/usr/bin/env bash
set -Eeuo pipefail

# 覆盖组件重封装：只改写版本号，镜像归档与内部摘要不变；篡改/错组件/非法版本失败关闭。

script_dir="$(cd -- "$(dirname -- "$0")" && pwd)"
helper="$script_dir/repack-offline-component.sh"
builder="$script_dir/build-offline-packages.sh"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'PASS: %s\n' "$*"; }

make_package() {
  local component="$1" version="$2" out="$3" dir name archive
  dir="$tmp/pkg-$component"
  mkdir -p "$dir" "$out"
  {
    printf 'PACKAGE_FORMAT=2\n'
    printf 'COMPONENT=%s\n' "$component"
    printf 'VERSION=%s\n' "$version"
    printf 'PLATFORM=linux/amd64\n'
    printf 'IMAGES=demo/image:test\n'
    printf 'IMAGE_CONFIG_DIGESTS=sha256:%064d\n' 1
    if [[ "$component" == common ]]; then
      printf 'DOCKER_SOCKET_PROXY_UPSTREAM_REF=ghcr.io/demo/proxy:v1@sha256:%064d\n' 2
      printf 'DOCKER_SOCKET_PROXY_CONFIG_DIGEST=sha256:%064d\n' 2
    fi
  } > "$dir/package.env"
  printf 'image-bytes-%s\n' "$component" > "$dir/dummy"
  tar -cf "$dir/images.tar" -C "$dir" dummy
  (cd "$dir" && sha256sum images.tar > SHA256SUMS)
  case "$component" in
    common) name=common-infrastructure ;;
    platform) name=platform-backend ;;
    contract) name=contract-backend ;;
    *) fail "未登记组件 $component" ;;
  esac
  if [[ "$component" == common ]]; then
    archive="$out/$name-linux-amd64.tar.gz"
  else
    archive="$out/$name-$version-linux-amd64.tar.gz"
  fi
  (cd "$dir" && tar -czf "$archive" package.env SHA256SUMS images.tar)
  (cd "$out" && sha256sum "$(basename -- "$archive")" > "$(basename -- "$archive").sha256")
}

extract_field() {
  local archive="$1" field="$2" dir
  dir="$(mktemp -d "$tmp/extract.XXXXXX")"
  tar -xzf "$archive" -C "$dir" package.env images.tar SHA256SUMS
  awk -F= -v key="$field" '$1 == key {print substr($0, index($0,"=")+1)}' "$dir/package.env"
}

make_package platform 2026-old "$tmp/out"
old_images_hash="$(tar -xOf "$tmp/out/platform-backend-2026-old-linux-amd64.tar.gz" images.tar | sha256sum | awk '{print $1}')"
bash "$helper" --component platform --baseline-package "$tmp/out/platform-backend-2026-old-linux-amd64.tar.gz" \
  --version 2026-new --output "$tmp/out" >/dev/null || fail 'platform 重封装失败'
new_archive="$tmp/out/platform-backend-2026-new-linux-amd64.tar.gz"
[[ -f "$new_archive" && -f "$new_archive.sha256" ]] || fail '未生成新组件包或 sidecar'
[[ "$(extract_field "$new_archive" VERSION)" == 2026-new ]] || fail 'VERSION 未改写'
[[ "$(tar -xOf "$new_archive" images.tar | sha256sum | awk '{print $1}')" == "$old_images_hash" ]] || fail 'images.tar 内容发生变化'
(cd "$tmp/out" && sha256sum --check "$(basename -- "$new_archive").sha256" >/dev/null) || fail 'sidecar 校验失败'
pass '组件重封装只改写版本号，镜像归档不变'

make_package common 2026-old "$tmp/common-base"
mkdir -p "$tmp/common-out"
bash "$helper" --component common --baseline-package "$tmp/common-base/common-infrastructure-linux-amd64.tar.gz" \
  --version 2026-new --output "$tmp/common-out" >/dev/null || fail 'common 重封装失败'
common_archive="$tmp/common-out/common-infrastructure-linux-amd64.tar.gz"
[[ "$(extract_field "$common_archive" VERSION)" == 2026-new ]] || fail 'common VERSION 未改写'
case "$(extract_field "$common_archive" DOCKER_SOCKET_PROXY_UPSTREAM_REF)" in
  ghcr.io/demo/proxy:v1@sha256:*) ;;
  *) fail 'common 代理来源字段丢失' ;;
esac
pass 'common 重封装保留代理来源字段'

make_package platform 2026-old "$tmp/bad"
printf 'tampered\n' >> "$tmp/bad/platform-backend-2026-old-linux-amd64.tar.gz"
if bash "$helper" --component platform --baseline-package "$tmp/bad/platform-backend-2026-old-linux-amd64.tar.gz" \
  --version 2026-new --output "$tmp/bad" >/dev/null 2>&1; then
  fail '篡改的基线包被接受'
fi
pass '篡改基线包被拒绝'

make_package platform 2026-old "$tmp/wrong"
if bash "$helper" --component contract --baseline-package "$tmp/wrong/platform-backend-2026-old-linux-amd64.tar.gz" \
  --version 2026-new --output "$tmp/wrong" >/dev/null 2>&1; then
  fail '组件错配被接受'
fi
pass '组件错配被拒绝'

make_package platform 2026-old "$tmp/version"
if bash "$helper" --component platform --baseline-package "$tmp/version/platform-backend-2026-old-linux-amd64.tar.gz" \
  --version '../bad' --output "$tmp/version" >/dev/null 2>&1; then
  fail '非法版本被接受'
fi
pass '非法版本被拒绝'

make_package platform 2026-old "$tmp/exists"
bash "$helper" --component platform --baseline-package "$tmp/exists/platform-backend-2026-old-linux-amd64.tar.gz" \
  --version 2026-new --output "$tmp/exists" >/dev/null || fail '首次重封装失败'
if bash "$helper" --component platform --baseline-package "$tmp/exists/platform-backend-2026-old-linux-amd64.tar.gz" \
  --version 2026-new --output "$tmp/exists" >/dev/null 2>&1; then
  fail '目标包已存在时仍覆盖'
fi
pass '拒绝覆盖已有组件包'

make_package platform 2026-old "$tmp/dispatch"
bash "$builder" --repack-component platform --baseline-package "$tmp/dispatch/platform-backend-2026-old-linux-amd64.tar.gz" \
  --version 2026-new --output "$tmp/dispatch" >/dev/null || fail '构建器调度重封装失败'
[[ -f "$tmp/dispatch/platform-backend-2026-new-linux-amd64.tar.gz" ]] || fail '构建器入口未生成新组件包'
pass 'build-offline-packages.sh --repack-component 调度正常'

printf 'all component repack tests passed\n'
