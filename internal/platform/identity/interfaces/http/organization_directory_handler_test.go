package identityhttp

import (
	"context"
	"encoding/json"
	"errors"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"sort"
	"strings"
	"testing"

	"github.com/J-S-Te/Basic-Platform/internal/platform/identity/application"
	"github.com/J-S-Te/Basic-Platform/internal/platform/identity/domain"
	"github.com/J-S-Te/Basic-Platform/internal/shared/appctx"
)

type organizationDirectoryServiceStub struct {
	calls    int
	tenantID string
	result   application.OrganizationDirectory
	err      error
}

func (stub *organizationDirectoryServiceStub) ListOrganizationDirectory(_ context.Context, tenantID string) (application.OrganizationDirectory, error) {
	stub.calls++
	stub.tenantID = tenantID
	return stub.result, stub.err
}

type organizationDirectoryEnvelope struct {
	Code string `json:"code"`
	Data struct {
		Items     []map[string]any `json:"items"`
		Total     int64            `json:"total"`
		Truncated bool             `json:"truncated"`
	} `json:"data"`
}

func newOrganizationDirectoryTestHandler(t *testing.T, service organizationDirectoryService) *OrganizationDirectoryHandler {
	t.Helper()
	handler, err := NewOrganizationDirectoryHandler(service, slog.New(slog.NewTextHandler(io.Discard, nil)))
	if err != nil {
		t.Fatalf("NewOrganizationDirectoryHandler: %v", err)
	}
	return handler
}

func machineDirectoryRequest(target string, tenantID string) *http.Request {
	request := httptest.NewRequest(http.MethodGet, target, nil)
	principal := appctx.Principal{
		OAuthClientID: "oauth-project-directory", ClientID: "project-directory", TenantID: tenantID,
		ApplicationID: "app-project", ApplicationCode: "PROJECT", EnvironmentID: "env-prod", EnvironmentCode: "PROD",
		Scopes: map[string]struct{}{"owner_directory.read": {}},
	}
	return request.WithContext(appctx.WithPrincipal(request.Context(), principal))
}

func TestOrganizationDirectoryHandlerRequiresCompleteMachinePrincipal(t *testing.T) {
	service := &organizationDirectoryServiceStub{}
	handler := newOrganizationDirectoryTestHandler(t, service)

	requests := []*http.Request{
		httptest.NewRequest(http.MethodGet, "/api/v1/internal/organization-directory", nil),
		machineDirectoryRequest("/api/v1/internal/organization-directory", ""),
		machineDirectoryRequest("/api/v1/internal/organization-directory", "   "),
	}
	for index, request := range requests {
		response := httptest.NewRecorder()
		handler.List(response, request)
		if response.Code != http.StatusUnauthorized {
			t.Fatalf("request %d status=%d want=%d body=%s", index, response.Code, http.StatusUnauthorized, response.Body.String())
		}
	}
	if service.calls != 0 {
		t.Fatalf("service calls = %d, want 0", service.calls)
	}
}

// TestOrganizationDirectoryHandlerReturnsMinimalTenantProjection 验证 handler 只把机器主体
// 的租户传给服务，并把组织投影裁剪为 organization_id/name/status 三个字段，不泄漏租户 ID、
// 层级路径、创建人或版本号等管理端字段。
func TestOrganizationDirectoryHandlerReturnsMinimalTenantProjection(t *testing.T) {
	parentID := "org-parent"
	service := &organizationDirectoryServiceStub{result: application.OrganizationDirectory{
		Items: []domain.OrgUnit{
			{ID: "org-1", TenantID: "tenant-secret", ParentID: &parentID, Code: "ORG-1", Name: "总部", OrgType: "COMPANY", Path: "/org-1/", Depth: 1, SortOrder: 10, Status: domain.StatusActive, Version: 7},
			{ID: "org-2", TenantID: "tenant-secret", Code: "ORG-2", Name: "已撤销部门", Status: domain.StatusDisabled, Version: 3},
		},
		Total: 2,
	}}
	handler := newOrganizationDirectoryTestHandler(t, service)
	response := httptest.NewRecorder()

	handler.List(response, machineDirectoryRequest("/api/v1/internal/organization-directory", "tenant-1"))

	if response.Code != http.StatusOK {
		t.Fatalf("status=%d body=%s", response.Code, response.Body.String())
	}
	if service.calls != 1 || service.tenantID != "tenant-1" {
		t.Fatalf("service calls=%d tenant=%q, want 1/tenant-1", service.calls, service.tenantID)
	}
	var envelope organizationDirectoryEnvelope
	if err := json.Unmarshal(response.Body.Bytes(), &envelope); err != nil {
		t.Fatalf("decode response: %v body=%s", err, response.Body.String())
	}
	if envelope.Code != "OK" {
		t.Fatalf("code=%q want OK", envelope.Code)
	}
	if envelope.Data.Total != 2 || envelope.Data.Truncated {
		t.Errorf("total=%d truncated=%v want 2/false", envelope.Data.Total, envelope.Data.Truncated)
	}
	if len(envelope.Data.Items) != 2 {
		t.Fatalf("items=%d want 2", len(envelope.Data.Items))
	}
	allowed := []string{"name", "organization_id", "status"}
	for index, item := range envelope.Data.Items {
		keys := make([]string, 0, len(item))
		for key := range item {
			keys = append(keys, key)
		}
		sort.Strings(keys)
		if strings.Join(keys, ",") != strings.Join(allowed, ",") {
			t.Errorf("items[%d] keys=%v want=%v", index, keys, allowed)
		}
	}
	first := envelope.Data.Items[0]
	if first["organization_id"] != "org-1" || first["name"] != "总部" || first["status"] != domain.StatusActive {
		t.Errorf("first item = %v", first)
	}
	second := envelope.Data.Items[1]
	if second["organization_id"] != "org-2" || second["name"] != "已撤销部门" || second["status"] != domain.StatusDisabled {
		t.Errorf("second item = %v", second)
	}
	body := response.Body.String()
	for _, forbidden := range []string{"tenant-secret", "tenant-1", "ORG-1", "/org-1/", "parent_id", "org_type", "sort_order", "version"} {
		if strings.Contains(body, forbidden) {
			t.Errorf("response unexpectedly exposes %q: %s", forbidden, body)
		}
	}
}

func TestOrganizationDirectoryHandlerMapsServiceErrors(t *testing.T) {
	cases := []struct {
		name   string
		err    error
		status int
	}{
		{name: "validation", err: application.ErrValidation, status: http.StatusUnprocessableEntity},
		{name: "unavailable", err: errors.New("database unavailable"), status: http.StatusServiceUnavailable},
	}
	for _, testCase := range cases {
		t.Run(testCase.name, func(t *testing.T) {
			service := &organizationDirectoryServiceStub{err: testCase.err}
			handler := newOrganizationDirectoryTestHandler(t, service)
			response := httptest.NewRecorder()
			handler.List(response, machineDirectoryRequest("/api/v1/internal/organization-directory", "tenant-1"))
			if response.Code != testCase.status {
				t.Fatalf("status=%d want=%d body=%s", response.Code, testCase.status, response.Body.String())
			}
		})
	}
}

func TestOrganizationDirectoryHandlerReturnsEmptyArrayJSON(t *testing.T) {
	service := &organizationDirectoryServiceStub{result: application.OrganizationDirectory{Items: []domain.OrgUnit{}, Total: 0}}
	handler := newOrganizationDirectoryTestHandler(t, service)
	response := httptest.NewRecorder()

	handler.List(response, machineDirectoryRequest("/api/v1/internal/organization-directory", "tenant-1"))

	if response.Code != http.StatusOK {
		t.Fatalf("status=%d body=%s", response.Code, response.Body.String())
	}
	if !strings.Contains(response.Body.String(), `"items":[]`) {
		t.Errorf("empty directory must encode items as []: %s", response.Body.String())
	}
}
