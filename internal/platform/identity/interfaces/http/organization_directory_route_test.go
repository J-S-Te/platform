package identityhttp

import (
	"context"
	"encoding/json"
	"errors"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/J-S-Te/Basic-Platform/internal/platform/identity/application"
	"github.com/J-S-Te/Basic-Platform/internal/platform/identity/domain"
	"github.com/J-S-Te/Basic-Platform/internal/shared/appctx"
	"github.com/J-S-Te/Basic-Platform/internal/transport/http/middleware"
	"github.com/gin-gonic/gin"
)

type organizationDirectoryRouteAuthenticator struct {
	principals map[string]appctx.Principal
}

func (authenticator *organizationDirectoryRouteAuthenticator) Authenticate(_ context.Context, token string) (appctx.Principal, error) {
	principal, ok := authenticator.principals[token]
	if !ok {
		return appctx.Principal{}, errors.New("invalid bearer token")
	}
	return principal, nil
}

type tenantAwareOrganizationDirectoryService struct {
	tenants []string
}

func (service *tenantAwareOrganizationDirectoryService) ListOrganizationDirectory(_ context.Context, tenantID string) (application.OrganizationDirectory, error) {
	service.tenants = append(service.tenants, tenantID)
	return application.OrganizationDirectory{
		Items: []domain.OrgUnit{
			{ID: "org-" + tenantID, Name: "组织-" + tenantID, Status: domain.StatusActive, TenantID: tenantID},
		},
		Total: 1,
	}, nil
}

func newOrganizationDirectoryRouteTestRouter(t *testing.T, service organizationDirectoryService) *gin.Engine {
	t.Helper()
	gin.SetMode(gin.TestMode)
	handler, err := NewOrganizationDirectoryHandler(service, slog.New(slog.NewTextHandler(io.Discard, nil)))
	if err != nil {
		t.Fatalf("NewOrganizationDirectoryHandler: %v", err)
	}
	authenticator := &organizationDirectoryRouteAuthenticator{principals: map[string]appctx.Principal{
		"tenant-1-token": machinePrincipal("tenant-1", "owner_directory.read"),
		"tenant-2-token": machinePrincipal("tenant-2", "owner_directory.read"),
		"other-scope":    machinePrincipal("tenant-1", "dictionary.read"),
	}}
	// 与 router.go 的 integrationRouter 使用完全相同的认证链：ApplicationAuthentication +
	// RequireApplicationScope("owner_directory.read")。router.go 的实际注册由 transport/http
	// 中的路由源码守卫测试锁定。
	router := gin.New()
	router.Use(middleware.ApplicationAuthentication(authenticator))
	router.GET("/api/v1/internal/organization-directory", middleware.RequireApplicationScope("owner_directory.read"), gin.WrapF(handler.List))
	return router
}

func machinePrincipal(tenantID, scope string) appctx.Principal {
	return appctx.Principal{
		OAuthClientID: "oauth-project-directory", ClientID: "project-directory", TenantID: tenantID,
		ApplicationID: "app-project", ApplicationCode: "PROJECT", EnvironmentID: "env-prod", EnvironmentCode: "PROD",
		Scopes: map[string]struct{}{scope: {}},
	}
}

func routeRequest(router *gin.Engine, token string) *httptest.ResponseRecorder {
	request := httptest.NewRequest(http.MethodGet, "/api/v1/internal/organization-directory", nil)
	if token != "" {
		request.Header.Set("Authorization", "Bearer "+token)
	}
	response := httptest.NewRecorder()
	router.ServeHTTP(response, request)
	return response
}

func TestOrganizationDirectoryRouteRequiresMachineBearerAndScope(t *testing.T) {
	service := &tenantAwareOrganizationDirectoryService{}
	router := newOrganizationDirectoryRouteTestRouter(t, service)

	cases := []struct {
		name   string
		token  string
		status int
	}{
		{name: "missing bearer", token: "", status: http.StatusUnauthorized},
		{name: "invalid bearer", token: "unknown-token", status: http.StatusUnauthorized},
		{name: "missing owner_directory.read scope", token: "other-scope", status: http.StatusForbidden},
	}
	for _, testCase := range cases {
		t.Run(testCase.name, func(t *testing.T) {
			response := routeRequest(router, testCase.token)
			if response.Code != testCase.status {
				t.Fatalf("status=%d want=%d body=%s", response.Code, testCase.status, response.Body.String())
			}
		})
	}
	if len(service.tenants) != 0 {
		t.Fatalf("unauthorized requests reached the service for tenants %v", service.tenants)
	}
}

// TestOrganizationDirectoryRouteReturnsOnlyCallerTenantData 验证走完整机器认证链后，返回的
// 组织只来自 bearer 绑定的租户：tenant-2 的凭据看不到 tenant-1 的组织，反之亦然。
func TestOrganizationDirectoryRouteReturnsOnlyCallerTenantData(t *testing.T) {
	service := &tenantAwareOrganizationDirectoryService{}
	router := newOrganizationDirectoryRouteTestRouter(t, service)

	for _, tenantID := range []string{"tenant-1", "tenant-2"} {
		response := routeRequest(router, tenantID+"-token")
		if response.Code != http.StatusOK {
			t.Fatalf("tenant=%s status=%d want=%d body=%s", tenantID, response.Code, http.StatusOK, response.Body.String())
		}
		var body struct {
			Data struct {
				Items []organizationDirectoryItemResponse `json:"items"`
			} `json:"data"`
		}
		if err := json.Unmarshal(response.Body.Bytes(), &body); err != nil {
			t.Fatalf("decode response: %v", err)
		}
		if len(body.Data.Items) != 1 || body.Data.Items[0].OrganizationID != "org-"+tenantID {
			t.Fatalf("tenant=%s items=%+v", tenantID, body.Data.Items)
		}
		otherTenant := "tenant-2"
		if tenantID == "tenant-2" {
			otherTenant = "tenant-1"
		}
		if strings.Contains(response.Body.String(), "org-"+otherTenant) || strings.Contains(response.Body.String(), otherTenant) {
			t.Fatalf("tenant=%s response leaked %s: %s", tenantID, otherTenant, response.Body.String())
		}
	}
	if len(service.tenants) != 2 || service.tenants[0] != "tenant-1" || service.tenants[1] != "tenant-2" {
		t.Fatalf("service tenants = %v, want [tenant-1 tenant-2]", service.tenants)
	}
}
