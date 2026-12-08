#!/usr/bin/env python3
"""根据仓库变更路径计算离线交付组件重建矩阵。

离线交付里 common/platform/frontend 属于同一共享输入兼容单元；任一基础组件
或 deploy/production 共享资产变化时三者一起重建。业务仓库只重建自身组件。
纯脚本/文档/工具变更不触发镜像重建（deployment-assets 每次都重建）。
"""
import argparse
import json
import subprocess
import sys

BASICS = ["common", "platform", "frontend"]
REPO_COMPONENT = {
    "frontend": "frontend",
    "customer_and_opportunity": "customer-opportunity",
    "contract_management": "contract",
    "project_management": "project",
    "reimbursement": "reimbursement",
    "Settlement": "settlement",
    "data_analysis": "data-analysis",
}
PLATFORM_IMAGE_PREFIXES = (
    "internal/", "cmd/", "migrations/", "deploy/production/", "Dockerfile",
    "go.mod", "go.sum", "frontend/",
)


def classify(repo, paths):
    """返回 (重建组件列表, 原因说明)。路径为仓库相对路径。"""
    rebuild = set()
    reasons = {}
    for path in paths:
        path = path.strip()
        if not path:
            continue
        if repo in ("platform", "frontend"):
            if path.startswith(("tools/offline-delivery/", "docs/", ".github/", ".ai/", "README")):
                reasons[path] = "仅构建/文档工具变化；assets 会重建，镜像可全部复用"
                continue
            if repo == "frontend" or path.startswith(PLATFORM_IMAGE_PREFIXES):
                rebuild.update(BASICS)
                reasons[path] = "基础共享输入变化；common/platform/frontend 必须一起重建"
            else:
                reasons[path] = "未命中镜像输入；镜像可复用"
            continue
        component = REPO_COMPONENT.get(repo)
        if component:
            rebuild.add(component)
            reasons[path] = "业务仓库变化；只重建该组件"
        else:
            reasons[path] = "未知仓库；需人工确认"
    ordered = [name for name in ("common", "platform", "frontend", "customer-opportunity",
                                 "customer-portal", "contract", "project", "reimbursement",
                                 "settlement", "data-analysis") if name in rebuild]
    return ordered, reasons


def changed_paths(base, head):
    out = subprocess.check_output(
        ["git", "diff", "--name-only", "--diff-filter=ACDMRTUXB", f"{base}...{head}"],
        text=True,
    )
    return [line for line in out.splitlines() if line.strip()]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", required=True, help="仓库名，如 platform/frontend/contract_management")
    parser.add_argument("--base", default="origin/main")
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--paths", nargs="*", help="直接给出变更路径（测试用），省略则读取 git diff")
    parser.add_argument("--format", choices=["text", "json"], default="text")
    args = parser.parse_args()
    paths = args.paths if args.paths is not None else changed_paths(args.base, args.head)
    rebuild, reasons = classify(args.repo, paths)
    result = {
        "repo": args.repo,
        "base": args.base,
        "head": args.head,
        "changed": paths,
        "rebuild": rebuild,
        "reuse": [name for name in ("common", "platform", "frontend", "customer-opportunity",
                                    "customer-portal", "contract", "project", "reimbursement",
                                    "settlement", "data-analysis") if name not in rebuild],
        "assets_always_rebuilt": True,
        "reasons": reasons,
    }
    if args.format == "json":
        json.dump(result, sys.stdout, ensure_ascii=False, indent=2)
        sys.stdout.write("\n")
    else:
        print("rebuild=" + (",".join(rebuild) if rebuild else "none"))
        for path, reason in reasons.items():
            print(f"  {path}: {reason}")


if __name__ == "__main__":
    main()
