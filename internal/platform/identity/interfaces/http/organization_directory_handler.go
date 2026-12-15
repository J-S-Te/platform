package identityhttp

import (
	"context"
	"errors"
	"log/slog"
	"net/http"

	"github.com/J-S-Te/Basic-Platform/internal/platform/identity/application"
	"github.com/J-S-Te/Basic-Platform/internal/shared/appctx"
	"github.com/J-S-Te/Basic-Platform/internal/shared/httperror"
	"github.com/J-S-Te/Basic-Platform/internal/shared/httpresponse"
)

// organizationDirectoryService 是内部组织目录读取端口。它只接受租户 ID，不接受管理端
// 数据范围或操作者，避免把管理员权限模型带入机器接口。
type organizationDirectoryService interface {
	ListOrganizationDirectory(context.Context, string) (application.OrganizationDirectory, error)
}

// OrganizationDirectoryHandler 暴露仅限已认证机器主体的组织目录只读端点。
// 机器身份、租户与 owner_directory.read scope 均由集成路由中间件校验；handler 不读取
// Cookie 会话，也不接受请求参数覆盖租户。
type OrganizationDirectoryHandler struct {
	service organizationDirectoryService
	logger  *slog.Logger
}

// NewOrganizationDirectoryHandler 构造组织目录 HTTP 处理器；任一依赖为 nil 时失败关闭。
func NewOrganizationDirectoryHandler(service organizationDirectoryService, logger *slog.Logger) (*OrganizationDirectoryHandler, error) {
	if service == nil || logger == nil {
		return nil, errors.New("organization directory handler dependencies must not be nil")
	}
	return &OrganizationDirectoryHandler{service: service, logger: logger}, nil
}

type organizationDirectoryItemResponse struct {
	OrganizationID string `json:"organization_id"`
	Name           string `json:"name"`
	Status         string `json:"status"`
}

type organizationDirectoryResponse struct {
	Items     []organizationDirectoryItemResponse `json:"items"`
	Total     int64                               `json:"total"`
	Truncated bool                                `json:"truncated"`
}

// List 返回当前机器主体所属租户的全部组织单元。
// 参数：writer 写入响应；request 提供已认证机器主体的上下文。
// 返回值：无；输出统一的成功信封或 401/422/503 错误信封。
func (handler *OrganizationDirectoryHandler) List(writer http.ResponseWriter, request *http.Request) {
	principal, ok := appctx.PrincipalFromContext(request.Context())
	if !ok || !principal.Valid() {
		httpresponse.WriteError(writer, request, http.StatusUnauthorized, httperror.Unauthenticated)
		return
	}
	result, err := handler.service.ListOrganizationDirectory(request.Context(), principal.TenantID)
	if err != nil {
		if errors.Is(err, application.ErrValidation) {
			httpresponse.WriteError(writer, request, http.StatusUnprocessableEntity, httperror.Validation)
			return
		}
		handler.logger.Error("organization directory request failed", "error", err)
		httpresponse.WriteError(writer, request, http.StatusServiceUnavailable, httperror.Internal)
		return
	}
	items := make([]organizationDirectoryItemResponse, 0, len(result.Items))
	for _, item := range result.Items {
		items = append(items, organizationDirectoryItemResponse{
			OrganizationID: item.ID,
			Name:           item.Name,
			Status:         item.Status,
		})
	}
	httpresponse.WriteSuccess(writer, request, http.StatusOK, "组织目录查询成功", organizationDirectoryResponse{
		Items:     items,
		Total:     result.Total,
		Truncated: result.Truncated,
	})
}
