package application

import (
	"context"
	"sort"
	"strings"

	"github.com/J-S-Te/Basic-Platform/internal/platform/identity/domain"
)

// OrganizationDirectoryMaximum 是内部组织目录单次响应的最大组织数。目录用于子系统在
// 历史数据导入时判断负责组织是否仍存在/启用，不需要分页元数据；超过上限时返回前
// 2000 条并以 Truncated 明确标记，避免无界响应拖垮平台和调用方。
const OrganizationDirectoryMaximum = 2000

// OrganizationDirectory 是当前租户全部组织单元的只读快照，Items 始终按组织 ID 升序排列。
// Total 是租户内组织总数；Total 大于 len(Items) 时 Truncated 为 true。只返回目录所需的
// 最小字段，审计字段、创建人、版本号与层级路径不进入机器目录。
type OrganizationDirectory struct {
	Items     []domain.OrgUnit
	Total     int64
	Truncated bool
}

// ListOrganizationDirectory 返回租户范围内的全部组织单元（含 DISABLED），供内部机器接口判断
// 负责组织是否已撤销或不存在。
// 参数：ctx 为请求上下文，tenantID 只能来自已认证机器主体，不得由请求参数指定。
// 返回值：按 ID 升序的确定性组织快照；缺租户返回 ErrValidation，底层查询失败原样返回。
//
// 该查询直接复用管理端同一个仓储 ListOrgUnits 与租户/过滤谓词，不另写 SQL，也不套用某个
// 管理员的组织数据范围（这是平台内部机器目录）。为避免管理端每页 100 条的限制导致多次往返，
// 这里以目录上限作为 PageSize 一次取回；仓储仍负责 tenant_id 隔离与分页 Limit。
func (service *ManagementService) ListOrganizationDirectory(ctx context.Context, tenantID string) (OrganizationDirectory, error) {
	tenantID = strings.TrimSpace(tenantID)
	if tenantID == "" {
		return OrganizationDirectory{}, ErrValidation
	}
	// keyword/status 留空表示不过滤：停用组织必须保留在结果里，调用方才能区分"已撤销"与
	// "不存在"；ScopeRestricted 为 false，机器主体不继承任何管理员的组织数据范围。
	result, err := service.repository.ListOrgUnits(ctx, tenantID, "", "", PageRequest{
		Page: 1, PageSize: OrganizationDirectoryMaximum,
	})
	if err != nil {
		return OrganizationDirectory{}, err
	}
	items := make([]domain.OrgUnit, 0, len(result.Items))
	items = append(items, result.Items...)
	sort.SliceStable(items, func(left, right int) bool { return items[left].ID < items[right].ID })
	if len(items) > OrganizationDirectoryMaximum {
		items = items[:OrganizationDirectoryMaximum]
	}
	total := result.Total
	if total < int64(len(items)) {
		total = int64(len(items))
	}
	return OrganizationDirectory{
		Items:     items,
		Total:     total,
		Truncated: total > int64(len(items)),
	}, nil
}
