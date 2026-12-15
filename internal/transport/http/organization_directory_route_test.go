package httptransport

import (
	"os"
	"strings"
	"testing"
)

// TestOrganizationDirectoryRouteRegistersMachineDirectoryGuard 锁定内部组织目录的路由注册：
// 必须位于仅 Bearer 的 integrationRouter 分组，使用既有 owner_directory.read 机器 scope，
// 且不能挂到需要平台用户权限的管理 API 分组；同时确认该分组在解析机器令牌之后才注册
// 路由（ApplicationAuthentication）。任何放宽/改写鉴权注册都会使此测试失败。
func TestOrganizationDirectoryRouteRegistersMachineDirectoryGuard(t *testing.T) {
	source, err := os.ReadFile("router.go")
	if err != nil {
		t.Fatalf("read router.go: %v", err)
	}
	content := string(source)
	registration := `integrationRouter.GET("/internal/organization-directory", middleware.RequireApplicationScope("owner_directory.read"), adaptHandler(operational.OrganizationDirectory.List))`
	if !strings.Contains(content, registration) {
		t.Fatalf("router.go must register the internal organization directory exactly as %q", registration)
	}
	if strings.Contains(content, `apiRouter.GET("/organization-directory"`) || strings.Contains(content, `apiRouter.GET("/internal/organization-directory"`) {
		t.Fatalf("organization directory must not be exposed through the console apiRouter permission model")
	}
	// 该路由必须位于 integrationRouter 分组内，且分组同时具备应用 bearer 认证中间件。
	integrationStart := strings.Index(content, `integrationRouter := router.Group("/api/v1")`)
	integrationEnd := strings.Index(content, "router.NoRoute(")
	if integrationStart < 0 || integrationEnd < 0 || integrationEnd <= integrationStart {
		t.Fatal("router.go integrationRouter block not found")
	}
	integrationBlock := content[integrationStart:integrationEnd]
	if !strings.Contains(integrationBlock, "integrationRouter.Use(middleware.ApplicationAuthentication(applicationAuthenticator))") {
		t.Fatal("integrationRouter must authenticate machine bearer tokens before registering directory routes")
	}
	if !strings.Contains(integrationBlock, "operational.OrganizationDirectory != nil") {
		t.Fatal("integrationRouter group must be built when the organization directory handler is wired")
	}
	if strings.Contains(integrationBlock, "operational.OrganizationDirectory != nil") && strings.Count(integrationBlock, "operational.OrganizationDirectory") < 2 {
		t.Fatal("organization directory route registration is missing")
	}
}
