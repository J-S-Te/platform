#!/usr/bin/env bash
# 组件重封装：把已发布介质中的组件包复用到新版本，只改写版本号，不重建镜像。
# 参数：--component 组件码、--baseline-package 基线包、--version 新版本、--output 输出目录。
# 返回值：校验或写入失败时非零；成功时输出新组件包路径。
set -Eeuo pipefail
umask 077

component=""
baseline=""
version=""
output=""

usage() {
  cat <<'USAGE'
用法：repack-offline-component.sh --component <组件码> --baseline-package <基线组件包> \
  --version <新版本> --output <输出目录>
USAGE
}

die() { printf '[重封装错误] %s\n' "$*" >&2; exit 1; }

while (($#)); do
  case "$1" in
    --component) component="${2:?缺少组件码}"; shift 2 ;;
    --baseline-package) baseline="${2:?缺少基线组件包}"; shift 2 ;;
    --version) version="${2:?缺少版本号}"; shift 2 ;;
    --output) output="${2:?缺少输出目录}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "未知参数：$1" ;;
  esac
done

[[ -n "$component" && -n "$baseline" && -n "$version" && -n "$output" ]] || { usage >&2; die '参数不完整'; }
[[ "$version" =~ ^[A-Za-z0-9._-]+$ && "$version" != . && "$version" != .. ]] || die '版本号格式不正确'
[[ -f "$baseline" && ! -L "$baseline" ]] || die '基线组件包缺失或不是安全普通文件'
[[ -d "$output" && ! -L "$output" ]] || die '输出目录缺失或不是安全目录'
output="$(cd -- "$output" && pwd)"

case "$component" in
  common) package_name='common-infrastructure' ;;
  platform) package_name='platform-backend' ;;
  frontend) package_name='frontend' ;;
  customer-opportunity) package_name='customer-opportunity-backend' ;;
  customer-portal) package_name='customer-portal-backend' ;;
  contract) package_name='contract-backend' ;;
  project) package_name='project-backend' ;;
  reimbursement) package_name='reimbursement-backend' ;;
  settlement) package_name='settlement-backend' ;;
  data-analysis) package_name='data-analysis-backend' ;;
  *) die "不支持的组件：$component" ;;
esac

if [[ "$component" == common ]]; then
  archive="$output/${package_name}-linux-amd64.tar.gz"
else
  archive="$output/${package_name}-${version}-linux-amd64.tar.gz"
fi

work="$(mktemp -d "$output/.repack-${component}.XXXXXX")"
cleanup() { local status=$?; rm -rf -- "$work"; exit "$status"; }
trap cleanup EXIT

tar -xzf "$baseline" -C "$work" package.env SHA256SUMS images.tar || die '基线组件包解包失败'
listing="$(tar -tzf "$baseline" | LC_ALL=C sort | tr '\n' ' ')"
[[ "$listing" == 'SHA256SUMS images.tar package.env ' ]] || die '基线组件包条目不符合受控格式'
[[ -f "$work/package.env" && ! -L "$work/package.env" ]] || die '基线组件包缺少 package.env'
[[ -f "$work/SHA256SUMS" && ! -L "$work/SHA256SUMS" ]] || die '基线组件包缺少 SHA256SUMS'
[[ -f "$work/images.tar" && ! -L "$work/images.tar" ]] || die '基线组件包缺少 images.tar'
(cd "$work" && sha256sum --check SHA256SUMS >/dev/null) || die '基线组件包内部摘要校验失败'

value_of() {
  awk -F= -v key="$1" '
    $1 == key { if (count++) { bad=1 } value=substr($0, index($0,"=")+1) }
    END { if (bad || count != 1) exit 1; print value }
  ' "$work/package.env"
}

[[ "$(value_of PACKAGE_FORMAT)" == 2 ]] || die '基线组件包格式不是 PACKAGE_FORMAT=2'
[[ "$(value_of COMPONENT)" == "$component" ]] || die '基线组件包组件码与请求不一致'
[[ "$(value_of PLATFORM)" == linux/amd64 ]] || die '基线组件包平台不是 linux/amd64'
baseline_version="$(value_of VERSION)" || die '基线组件包缺少唯一 VERSION'
[[ -n "$baseline_version" ]] || die '基线组件包版本号为空'
images="$(value_of IMAGES)" || die '基线组件包缺少唯一 IMAGES'
digests="$(value_of IMAGE_CONFIG_DIGESTS)" || die '基线组件包缺少唯一 IMAGE_CONFIG_DIGESTS'
[[ -n "$images" && -n "$digests" ]] || die '基线组件包镜像清单为空'

count_items() {
  local raw="$1" count=0 item
  local IFS=','
  for item in $raw; do
    [[ -n "$item" ]] || die '镜像清单包含空项'
    count=$((count + 1))
  done
  printf '%s\n' "$count"
}
image_count="$(count_items "$images")"
digest_count="$(count_items "$digests")"
[[ "$image_count" == "$digest_count" ]] || die '镜像名称与配置摘要数量不一致'
local_digest=""
IFS=','
for local_digest in $digests; do
  [[ "$local_digest" =~ ^sha256:[a-f0-9]{64}$ ]] || die '镜像配置摘要格式非法'
done
unset IFS

if [[ -e "$archive" || -L "$archive" ]]; then
  die "目标组件包已存在，拒绝覆盖：$archive"
fi

# 只改写 VERSION；其余字段与顺序保持不变。
rewritten="$work/package.env.rewritten"
awk -F= -v newver="$version" '
  $1 == "VERSION" { if (count++) { bad=1 } print "VERSION=" newver; next }
  { print }
  END { if (bad || count != 1) exit 1 }
' "$work/package.env" > "$rewritten" || die '改写组件包版本号失败'
cmp -s "$work/package.env" "$rewritten" && die '组件包版本号未被改写'
mv -f -- "$rewritten" "$work/package.env"

archive_temporary="$(mktemp "$output/.${component}.repack.XXXXXX")"
sidecar_temporary="$(mktemp "$output/.${component}.repack-sidecar.XXXXXX")"
[[ -n "$archive_temporary" && -n "$sidecar_temporary" ]] || die '无法创建临时文件'
cleanup_files() { local status=$?; rm -f -- "$archive_temporary" "$sidecar_temporary"; exit "$status"; }
trap cleanup_files EXIT

COPYFILE_DISABLE=1 tar --no-xattrs -C "$work" -czf "$archive_temporary" package.env SHA256SUMS images.tar || die '重新打包失败'
gzip -t "$archive_temporary" || die '重新打包结果不是有效 gzip'
[[ "$(tar -tzf "$archive_temporary" | LC_ALL=C sort | tr '\n' ' ')" == 'SHA256SUMS images.tar package.env ' ]] || die '重新打包条目不符合受控格式'
archive_digest="$(sha256sum "$archive_temporary" | awk '{print tolower($1)}')"
printf '%s  %s\n' "$archive_digest" "$(basename -- "$archive")" > "$sidecar_temporary"

chmod 600 "$archive_temporary" "$sidecar_temporary"
mv -f -- "$archive_temporary" "$archive"
mv -f -- "$sidecar_temporary" "$archive.sha256"
archive_temporary=''
sidecar_temporary=''
trap - EXIT
trap cleanup EXIT
printf '已重封装组件：%s，版本：%s，包：%s\n' "$component" "$version" "$(basename -- "$archive")"
