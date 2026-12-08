#!/usr/bin/env python3
"""离线组件重建矩阵映射的单元测试。"""
import importlib.util
import pathlib
import unittest

SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "bin" / "offline-component-matrix.py"
spec = importlib.util.spec_from_file_location("offline_component_matrix", SCRIPT)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class ComponentMatrixTest(unittest.TestCase):
    def test_platform_source_rebuilds_shared_unit(self):
        rebuild, _ = module.classify("platform", ["internal/platform/router.go"])
        self.assertEqual(rebuild, ["common", "platform", "frontend"])

    def test_platform_scripts_reuse_all_images(self):
        rebuild, _ = module.classify("platform", ["tools/offline-delivery/README.md"])
        self.assertEqual(rebuild, [])

    def test_business_repo_rebuilds_only_itself(self):
        rebuild, _ = module.classify("contract_management", ["internal/approval.go"])
        self.assertEqual(rebuild, ["contract"])

    def test_frontend_change_rebuilds_basics(self):
        rebuild, _ = module.classify("frontend", ["src/main.ts"])
        self.assertEqual(rebuild, ["common", "platform", "frontend"])


if __name__ == "__main__":
    unittest.main()
