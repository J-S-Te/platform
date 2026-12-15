package application

import (
	"context"
	"errors"
	"fmt"
	"testing"
	"time"

	"github.com/J-S-Te/Basic-Platform/internal/platform/identity/domain"
)

type organizationDirectoryRepositoryStub struct {
	ManagementRepository
	calls       int
	tenantID    string
	keyword     string
	status      string
	query       PageRequest
	page        PageResult[domain.OrgUnit]
	listOrgUnit error
}

func (repository *organizationDirectoryRepositoryStub) ListOrgUnits(_ context.Context, tenantID, keyword, status string, query PageRequest) (PageResult[domain.OrgUnit], error) {
	repository.calls++
	repository.tenantID, repository.keyword, repository.status, repository.query = tenantID, keyword, status, query
	if repository.listOrgUnit != nil {
		return PageResult[domain.OrgUnit]{}, repository.listOrgUnit
	}
	return repository.page, nil
}

func newOrganizationDirectoryService(t *testing.T, repository *organizationDirectoryRepositoryStub) *ManagementService {
	t.Helper()
	service, err := NewManagementService(
		repository,
		userCreateMobileProtectionStub{},
		&sequenceIDGenerator{},
		fixedClock{now: time.Date(2026, time.December, 15, 8, 0, 0, 0, time.UTC)},
	)
	if err != nil {
		t.Fatalf("construct management service: %v", err)
	}
	return service
}

// TestManagementServiceListOrganizationDirectoryReusesTenantOrganizationQuery 验证内部组织目录
// 复用管理端组织单元查询：按调用者租户过滤、不传状态/关键字（保留停用组织）、以目录上限
// 一次取回，并把结果按组织 ID 升序返回。
func TestManagementServiceListOrganizationDirectoryReusesTenantOrganizationQuery(t *testing.T) {
	t.Parallel()

	repository := &organizationDirectoryRepositoryStub{page: PageResult[domain.OrgUnit]{
		Items: []domain.OrgUnit{
			{ID: "org-c", TenantID: "tenant-1", Name: "研发中心", Status: domain.StatusDisabled},
			{ID: "org-a", TenantID: "tenant-1", Name: "总部", Status: domain.StatusActive},
			{ID: "org-b", TenantID: "tenant-1", Name: "市场部", Status: domain.StatusActive},
		},
		Total: 3,
	}}
	service := newOrganizationDirectoryService(t, repository)

	directory, err := service.ListOrganizationDirectory(context.Background(), "tenant-1")

	if err != nil {
		t.Fatalf("list organization directory: %v", err)
	}
	if repository.calls != 1 {
		t.Fatalf("ListOrgUnits calls = %d, want 1", repository.calls)
	}
	if repository.tenantID != "tenant-1" {
		t.Errorf("tenant ID = %q, want tenant-1", repository.tenantID)
	}
	if repository.keyword != "" || repository.status != "" {
		t.Errorf("unexpected filters keyword=%q status=%q", repository.keyword, repository.status)
	}
	if repository.query.Page != 1 || repository.query.PageSize != OrganizationDirectoryMaximum {
		t.Errorf("page query = %+v, want page 1 size %d", repository.query, OrganizationDirectoryMaximum)
	}
	if repository.query.ScopeRestricted || len(repository.query.AllowedOrgUnitIDs) != 0 || len(repository.query.AllowedResourceIDs) != 0 {
		t.Errorf("machine directory must not carry an administrator scope: %+v", repository.query)
	}
	if got := len(directory.Items); got != 3 {
		t.Fatalf("item count = %d, want 3", got)
	}
	for index, wantID := range []string{"org-a", "org-b", "org-c"} {
		if directory.Items[index].ID != wantID {
			t.Errorf("items[%d].ID = %q, want %q (sorted by ID)", index, directory.Items[index].ID, wantID)
		}
	}
	if directory.Items[2].Status != domain.StatusDisabled || directory.Items[2].Name != "研发中心" {
		t.Errorf("disabled organization was not preserved: %+v", directory.Items[2])
	}
	if directory.Total != 3 || directory.Truncated {
		t.Errorf("total=%d truncated=%v, want 3/false", directory.Total, directory.Truncated)
	}
}

func TestManagementServiceListOrganizationDirectoryRejectsBlankTenant(t *testing.T) {
	t.Parallel()

	repository := &organizationDirectoryRepositoryStub{}
	service := newOrganizationDirectoryService(t, repository)

	for _, tenantID := range []string{"", "   "} {
		_, err := service.ListOrganizationDirectory(context.Background(), tenantID)
		if !errors.Is(err, ErrValidation) {
			t.Fatalf("tenant=%q error = %v, want ErrValidation", tenantID, err)
		}
	}
	if repository.calls != 0 {
		t.Fatalf("ListOrgUnits calls = %d, want 0", repository.calls)
	}
}

func TestManagementServiceListOrganizationDirectoryPropagatesRepositoryError(t *testing.T) {
	t.Parallel()

	repository := &organizationDirectoryRepositoryStub{listOrgUnit: fmt.Errorf("database unavailable")}
	service := newOrganizationDirectoryService(t, repository)

	_, err := service.ListOrganizationDirectory(context.Background(), "tenant-1")

	if err == nil || !errors.Is(err, repository.listOrgUnit) {
		t.Fatalf("error = %v, want repository error", err)
	}
}

// TestManagementServiceListOrganizationDirectoryCapsItemsAndReportsTruncation 验证即使底层
// 返回超过上限的组织，服务仍只输出前 2000 条（按 ID 升序）并标记 truncated，且 total 保持
// 租户真实总数。
func TestManagementServiceListOrganizationDirectoryCapsItemsAndReportsTruncation(t *testing.T) {
	t.Parallel()

	items := make([]domain.OrgUnit, 0, OrganizationDirectoryMaximum+5)
	total := int64(OrganizationDirectoryMaximum + 5)
	for index := total - 1; index >= 0; index-- {
		items = append(items, domain.OrgUnit{
			ID:     fmt.Sprintf("org-%04d", index),
			Name:   fmt.Sprintf("组织-%04d", index),
			Status: domain.StatusActive,
		})
	}
	repository := &organizationDirectoryRepositoryStub{page: PageResult[domain.OrgUnit]{Items: items, Total: total}}
	service := newOrganizationDirectoryService(t, repository)

	directory, err := service.ListOrganizationDirectory(context.Background(), "tenant-1")

	if err != nil {
		t.Fatalf("list organization directory: %v", err)
	}
	if len(directory.Items) != OrganizationDirectoryMaximum {
		t.Fatalf("item count = %d, want %d", len(directory.Items), OrganizationDirectoryMaximum)
	}
	for index, item := range directory.Items {
		wantID := fmt.Sprintf("org-%04d", index)
		if item.ID != wantID {
			t.Fatalf("items[%d].ID = %q, want %q", index, item.ID, wantID)
		}
	}
	if directory.Total != total {
		t.Errorf("total = %d, want %d", directory.Total, total)
	}
	if !directory.Truncated {
		t.Error("truncated = false, want true when items are capped")
	}
}

// TestManagementServiceListOrganizationDirectoryReportsRepositoryTruncation 验证仓储已经按
// 上限截断时（items=2000、total 更大）服务仍如实标记 truncated。
func TestManagementServiceListOrganizationDirectoryReportsRepositoryTruncation(t *testing.T) {
	t.Parallel()

	items := make([]domain.OrgUnit, 0, OrganizationDirectoryMaximum)
	for index := OrganizationDirectoryMaximum - 1; index >= 0; index-- {
		items = append(items, domain.OrgUnit{ID: fmt.Sprintf("org-%04d", index), Status: domain.StatusActive})
	}
	repository := &organizationDirectoryRepositoryStub{page: PageResult[domain.OrgUnit]{
		Items: items, Total: int64(OrganizationDirectoryMaximum + 7),
	}}
	service := newOrganizationDirectoryService(t, repository)

	directory, err := service.ListOrganizationDirectory(context.Background(), "tenant-1")

	if err != nil {
		t.Fatalf("list organization directory: %v", err)
	}
	if len(directory.Items) != OrganizationDirectoryMaximum || !directory.Truncated {
		t.Errorf("items=%d truncated=%v, want %d/true", len(directory.Items), directory.Truncated, OrganizationDirectoryMaximum)
	}
	if directory.Total != int64(OrganizationDirectoryMaximum+7) {
		t.Errorf("total = %d, want %d", directory.Total, OrganizationDirectoryMaximum+7)
	}
}

func TestManagementServiceListOrganizationDirectoryReturnsEmptySliceForEmptyTenant(t *testing.T) {
	t.Parallel()

	repository := &organizationDirectoryRepositoryStub{page: PageResult[domain.OrgUnit]{Items: nil, Total: 0}}
	service := newOrganizationDirectoryService(t, repository)

	directory, err := service.ListOrganizationDirectory(context.Background(), "tenant-1")

	if err != nil {
		t.Fatalf("list organization directory: %v", err)
	}
	if directory.Items == nil || len(directory.Items) != 0 || directory.Total != 0 || directory.Truncated {
		t.Errorf("directory = %+v, want empty non-nil items", directory)
	}
}
