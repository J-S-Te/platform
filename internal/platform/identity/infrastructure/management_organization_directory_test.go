package infrastructure

import (
	"context"
	"strings"
	"testing"

	"github.com/J-S-Te/Basic-Platform/internal/platform/identity/application"
)

// TestListOrgUnitsForOrganizationDirectoryScopesTenantAndCapsRows 用 GORM dry-run 捕获实际 SQL：
// 内部组织目录必须复用组织单元查询的 tenant_id 谓词、不附加管理端组织范围（1 = 0），
// 不带状态过滤（保留 DISABLED），并由仓储 Limit 封顶到 2000 条。不连接任何数据库。
func TestListOrgUnitsForOrganizationDirectoryScopesTenantAndCapsRows(t *testing.T) {
	database, capture := newStatementCapturingDryRunDatabase(t)
	repository := &GORMRepository{database: database}

	_, err := repository.ListOrgUnits(context.Background(), "tenant-1", "", "", application.PageRequest{
		Page: 1, PageSize: application.OrganizationDirectoryMaximum,
	})
	if err != nil {
		t.Fatalf("ListOrgUnits() error = %v", err)
	}

	statements := capture.all()
	organizationStatements := statementsContaining(statements, "FROM `iam_org_unit`")
	if len(organizationStatements) < 2 {
		t.Fatalf("expected count and list statements against iam_org_unit; statements = %v", statements)
	}
	for _, statement := range organizationStatements {
		if !strings.Contains(statement, "tenant_id = 'tenant-1'") {
			t.Errorf("organization query must bind the caller tenant: %s", statement)
		}
		if strings.Contains(statement, "1 = 0") {
			t.Errorf("machine directory must not inherit an administrator organization scope: %s", statement)
		}
		if strings.Contains(statement, "status =") {
			t.Errorf("directory must include every organization status (including DISABLED): %s", statement)
		}
	}
	if len(statementsContaining(organizationStatements, "LIMIT 2000")) != 1 {
		t.Errorf("expected exactly one list statement capped with LIMIT 2000; statements = %v", organizationStatements)
	}
	if len(statementsContaining(organizationStatements, "ORDER BY path, sort_order, code")) != 1 {
		t.Errorf("expected the existing organization list ordering to be reused; statements = %v", organizationStatements)
	}
}
