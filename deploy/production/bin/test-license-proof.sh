#!/usr/bin/env bash
set -Eeuo pipefail

# test-license-proof.sh 覆盖 delivery-license-proof 的输出解析。
#
# 现场故障：platform-api 容器启动期 logger（GORM record not found / catalog bootstrapped）
# 把日志写到 stdout，一键部署脚本把整段 stdout 交给 jq 解析，jq 在第 2 行报
# Invalid numeric literal，导致已 ENFORCED 的授权被判成 WAITING_AUTHORIZATION。
# 本测试用 deploy-license.sh 的真实函数体验证：只输出最后一份带 status 的 proof JSON，
# 日志不进入 stdout；找不到 JSON 或命令失败时保留原始输出并以非零返回。

source_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
test_root="$(mktemp -d "${TMPDIR:-/tmp}/license-proof-test.XXXXXX")"
trap 'rm -rf -- "$test_root"' EXIT

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'PASS: %s\n' "$*"; }

extract_function() {
  local name="$1" file="$2" rename="${3:-$1}"
  awk -v fn="$name" -v out="$rename" '
    $0 ~ "^" fn "\\(\\) \\{" {inside=1}
    inside {
      if ($0 ~ "^" fn "\\(\\) \\{") { print out "() {"; next }
      print
    }
    inside && $0 == "}" {exit}
  ' "$file"
}

for function_name in license_proof_json delivery_license_proof; do
  definition="$(extract_function "$function_name" "$source_dir/bin/deploy-license.sh")"
  [[ -n "$definition" ]] || fail "无法从 deploy-license.sh 提取 $function_name"
  [[ "$(printf '%s\n' "$definition" | tail -n 1)" == '}' ]] || fail "$function_name 提取不完整"
  eval "$definition"
done

# compose 桩：输出固定 fixture，并返回可配置退出码。
compose() {
  cat "$PROOF_FIXTURE"
  return "${PROOF_COMPOSE_STATUS:-0}"
}

run_proof() {
  set +e
  PROOF_STDOUT="$(delivery_license_proof 2>"$test_root/stderr")"
  PROOF_STATUS=$?
  set -e
  PROOF_STDERR="$(cat "$test_root/stderr")"
}

printf 'noise\n' >"$test_root/noise"
printf '%s\n' '{"status":"ENFORCED","applications":["contract_management"]}' >"$test_root/proof.json"
cat "$test_root/noise" "$test_root/proof.json" >"$test_root/noisy-proof"
cat "$test_root/proof.json" "$test_root/noise" >"$test_root/proof-then-noise"
printf '{"version":1}\n' >"$test_root/object-without-status"

PROOF_FIXTURE="$test_root/noisy-proof" PROOF_COMPOSE_STATUS=0 run_proof
[[ "$PROOF_STATUS" == 0 ]] || fail "日志混入时命令失败（退出码 $PROOF_STATUS）：$PROOF_STDERR"
[[ "$PROOF_STDOUT" == "$(cat "$test_root/proof.json")" ]] || fail "stdout 不是唯一 proof JSON：$PROOF_STDOUT"
[[ "$PROOF_STDERR" == "" ]] || fail "成功路径不应写 stderr：$PROOF_STDERR"
pass '容器启动日志混入 stdout 时仍只输出 proof JSON'

PROOF_FIXTURE="$test_root/proof-then-noise" PROOF_COMPOSE_STATUS=0 run_proof
[[ "$PROOF_STATUS" == 0 && "$PROOF_STDOUT" == "$(cat "$test_root/proof.json")" ]] || fail 'JSON 之后的日志行破坏了输出'
pass 'proof 之后的日志行被忽略'

cat "$test_root/proof.json" >"$test_root/two-proofs"
printf '%s\n' '{"status":"ENFORCED","applications":["contract_management","project_management"]}' >>"$test_root/two-proofs"
PROOF_FIXTURE="$test_root/two-proofs" PROOF_COMPOSE_STATUS=0 run_proof
[[ "$PROOF_STATUS" == 0 ]] || fail '两份 proof 时命令失败'
[[ "$PROOF_STDOUT" == *project_management* ]] || fail "应取最后一份 proof：$PROOF_STDOUT"
pass '多份 proof 取最后一份'

PROOF_FIXTURE="$test_root/noise" PROOF_COMPOSE_STATUS=0 run_proof
[[ "$PROOF_STATUS" != 0 ]] || fail '没有 proof JSON 时不得返回成功'
[[ "$PROOF_STDERR" == *noise* ]] || fail '失败时应把原始输出写到 stderr 供诊断'
[[ "$PROOF_STDOUT" == "" ]] || fail '失败时不得把原始输出写到 stdout'
pass '无可解析 JSON 时失败并保留原始输出'

PROOF_FIXTURE="$test_root/object-without-status" PROOF_COMPOSE_STATUS=0 run_proof
[[ "$PROOF_STATUS" != 0 ]] || fail '缺 status 的 JSON 不得当作授权证明'
pass '缺少 status 字段的 JSON 被拒绝'

PROOF_FIXTURE="$test_root/noisy-proof" PROOF_COMPOSE_STATUS=7 run_proof
[[ "$PROOF_STATUS" == 1 ]] || fail "compose 失败应返回 1，实际 $PROOF_STATUS"
[[ "$PROOF_STDERR" == *"授权核验命令执行失败"* ]] || fail 'compose 失败时应给出明确处置提示'
pass 'compose 失败时返回非零并提示处置'

grep -A4 '^  delivery-license-proof)' "$source_dir/bin/deploy.sh" | grep -Fq 'delivery_license_proof' ||
  fail 'deploy.sh delivery-license-proof 未走 delivery_license_proof（日志仍会进入 stdout）'
pass 'deploy.sh 子命令复用过滤后的证明输出'

printf 'all license proof parsing tests passed\n'
