package infrastructure

import (
	"context"
	"errors"
	"fmt"
	"sort"
	"strings"
	"time"

	"github.com/J-S-Te/Basic-Platform/internal/platform/bootstrapadmin"
	"github.com/J-S-Te/Basic-Platform/internal/platform/identity/application"
	"github.com/J-S-Te/Basic-Platform/internal/platform/identity/domain"
	sessionstore "github.com/J-S-Te/Basic-Platform/internal/platform/sessiongovernance/infrastructure"
	"github.com/J-S-Te/Basic-Platform/internal/shared/ulid"
	"gorm.io/gorm"
	"gorm.io/gorm/clause"
)

// ListUsers 读取租户范围内的用户；手机号掩码交给应用层处理。
func (repository *GORMRepository) ListUsers(ctx context.Context, tenantID string, query application.PageRequest) (application.PageResult[domain.User], error) {
	// IAM 用户就是任职关系中的人员主档案；没有任何任职记录的历史/外部孤儿用户
	// 不进入用户模块，避免用户列表与人员列表出现两套事实来源。
	identity, initialized, err := bootstrapadmin.Resolve(ctx, repository.database, tenantID)
	if err != nil {
		return application.PageResult[domain.User]{}, err
	}
	database := applyUserFilter(repository.database.WithContext(ctx).Model(&userModel{}).
		Where("EXISTS (SELECT 1 FROM iam_membership AS membership WHERE membership.tenant_id = iam_user.tenant_id AND membership.user_id = iam_user.id)"), tenantID, query)
	database = applyUserManagementScope(database, query)
	database = excludeBootstrapUser(database, identity, initialized)
	var total int64
	if err := database.Count(&total).Error; err != nil {
		return application.PageResult[domain.User]{}, fmt.Errorf("count users: %w", err)
	}

	var rows []userModel
	if err := database.Order("created_at DESC, id DESC").Limit(query.PageSize).Offset(pageOffset(query)).Find(&rows).Error; err != nil {
		return application.PageResult[domain.User]{}, fmt.Errorf("list users: %w", err)
	}
	items := make([]domain.User, 0, len(rows))
	for _, row := range rows {
		items = append(items, toDomainUser(row))
	}
	return application.PageResult[domain.User]{Items: items, Page: query.Page, PageSize: query.PageSize, Total: total}, nil
}

// CreateUser 保持单用户仓储契约，内部复用与批量创建相同的“用户 + 角色绑定”原子事务。
func (repository *GORMRepository) CreateUser(ctx context.Context, write application.UserWrite) (domain.User, error) {
	users, err := repository.CreateUsers(ctx, []application.UserWrite{write})
	if err != nil {
		return domain.User{}, err
	}
	return users[0], nil
}

// CreateUsers 在一个事务内持久化用户、普通用户角色绑定与授权策略修订。缺少平台应用或
// 基线角色按部署种子损坏处理并整批失败，而不是静默创建没有必需角色的用户。
func (repository *GORMRepository) CreateUsers(ctx context.Context, writes []application.UserWrite) ([]domain.User, error) {
	if len(writes) == 0 {
		return nil, application.ErrValidation
	}

	users := make([]domain.User, 0, len(writes))
	err := repository.database.WithContext(ctx).Transaction(func(transaction *gorm.DB) error {
		// 整批用户必须属于同一租户；应用角色先整体解析再开始写入，任何歧义、越界或
		// 角色数量冲突都会使整批失败，避免 CSV 导入留下半批成功数据。
		tenantID := writes[0].TenantID
		var platformApplication bootstrapApplicationModel
		result := transaction.Where(
			"tenant_id = ? AND code = ? AND status = ?",
			tenantID, application.DefaultPlatformApplicationCode, domain.StatusActive,
		).First(&platformApplication)
		if errors.Is(result.Error, gorm.ErrRecordNotFound) {
			return fmt.Errorf("resolve platform application: %w", application.ErrNotFound)
		}
		if result.Error != nil {
			return fmt.Errorf("resolve platform application: %w", result.Error)
		}

		var ordinaryUserRole bootstrapRoleModel
		result = transaction.Where(
			"tenant_id = ? AND application_id = ? AND code = ? AND status = ?",
			tenantID, platformApplication.ID, application.DefaultUserRoleCode, domain.StatusActive,
		).First(&ordinaryUserRole)
		if errors.Is(result.Error, gorm.ErrRecordNotFound) {
			return fmt.Errorf("resolve ordinary-user role: %w", application.ErrNotFound)
		}
		if result.Error != nil {
			return fmt.Errorf("resolve ordinary-user role: %w", result.Error)
		}

		resolvedApplicationRoles, err := resolveImportedApplicationRoles(transaction, tenantID, writes)
		if err != nil {
			return err
		}

		now := time.Now().UTC()
		changedApplications := map[string]struct{}{platformApplication.ID: {}}
		for _, write := range writes {
			if write.TenantID != tenantID || write.ID == "" || write.RoleBindingID == "" || write.OperatorID == "" {
				return application.ErrValidation
			}
			row := userModel{
				ID: write.ID, TenantID: write.TenantID, EmployeeNo: nullableString(write.EmployeeNo),
				DisplayName: write.DisplayName, Email: nullableString(write.Email),
				MobileCiphertext: nullableBytes(write.MobileCiphertext), MobileHash: nullableBytes(write.MobileHash),
				EmploymentStatus: "EMPLOYED", Status: write.Status, ValidUntil: nullableTime(write.ValidUntil), Version: 1,
				CreatedAt: now, CreatedBy: nullableString(&write.OperatorID), UpdatedAt: now, UpdatedBy: nullableString(&write.OperatorID),
			}
			if err := transaction.Create(&row).Error; err != nil {
				return mapWriteError(err, "create user")
			}
			binding := bootstrapRoleBindingModel{
				ID: write.RoleBindingID, TenantID: tenantID, ApplicationID: platformApplication.ID,
				RoleID: ordinaryUserRole.ID, SubjectType: "USER", SubjectID: write.ID,
				ScopeType: "TENANT", ScopeID: "", Status: domain.StatusActive, GrantOrigin: "SYSTEM", Version: 1,
				CreatedAt: now, CreatedBy: nullableString(&write.OperatorID), UpdatedAt: now, UpdatedBy: nullableString(&write.OperatorID),
			}
			if err := transaction.Create(&binding).Error; err != nil {
				return mapWriteError(err, "bind ordinary-user role")
			}
			for _, imported := range write.ApplicationRoleBindings {
				resolved, ok := resolvedApplicationRoles[importedApplicationRoleKey(imported)]
				if !ok {
					return application.ErrValidation
				}
				applicationBinding := bootstrapRoleBindingModel{
					ID: imported.ID, TenantID: tenantID, ApplicationID: resolved.ApplicationID,
					RoleID: resolved.RoleID, SubjectType: "USER", SubjectID: write.ID,
					ScopeType: "TENANT", ScopeID: "", Status: domain.StatusActive,
					GrantOrigin: "MANUAL", Version: 1,
					CreatedAt: now, CreatedBy: nullableString(&write.OperatorID), UpdatedAt: now, UpdatedBy: nullableString(&write.OperatorID),
				}
				if err := transaction.Create(&applicationBinding).Error; err != nil {
					return mapWriteError(err, "bind imported application role")
				}
				changedApplications[resolved.ApplicationID] = struct{}{}
			}
			users = append(users, toDomainUser(row))
		}

		for applicationID := range changedApplications {
			reason := "批量导入用户并绑定角色"
			if applicationID == platformApplication.ID {
				reason = "自动绑定新建用户的普通用户角色"
			}
			result = transaction.Model(&identityPolicyRevisionModel{}).
				Where("tenant_id = ? AND application_id = ?", tenantID, applicationID).
				Updates(map[string]any{"revision": gorm.Expr("revision + 1"), "changed_at": now, "change_reason": reason})
			if result.Error != nil {
				return fmt.Errorf("advance authorization policy revision: %w", result.Error)
			}
			if result.RowsAffected == 0 {
				return fmt.Errorf("advance authorization policy revision: %w", application.ErrNotFound)
			}
		}
		identityIDs := make([]string, 0, len(writes))
		for _, write := range writes {
			identityIDs = append(identityIDs, write.ID)
		}
		if err := enqueueKeycloakIdentityEvents(transaction, tenantID, identityIDs, now, "IDENTITY_CHANGED"); err != nil {
			return err
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return users, nil
}

type importedApplicationRole struct {
	ApplicationID string
	RoleID        string
}

// resolveImportedApplicationRoles 在写入第一个用户之前校验全部 CSV 角色。接受稳定编码
// （向后兼容）或精确的人类可读名称；名称有歧义时失败关闭。只有 ACTIVE 的应用自有目录
// 角色可被分配。
func resolveImportedApplicationRoles(transaction *gorm.DB, tenantID string, writes []application.UserWrite) (map[string]importedApplicationRole, error) {
	requested := make(map[string]application.ApplicationRoleBindingWrite)
	for _, write := range writes {
		for _, role := range write.ApplicationRoleBindings {
			key := importedApplicationRoleKey(role)
			requested[key] = role
		}
	}
	if len(requested) == 0 {
		return map[string]importedApplicationRole{}, nil
	}

	applicationCodes := make([]string, 0, len(requested))
	applicationNames := make([]string, 0, len(requested))
	seenApplicationCodes := make(map[string]struct{})
	seenApplicationNames := make(map[string]struct{})
	for _, request := range requested {
		if request.ApplicationCode != "" {
			if _, exists := seenApplicationCodes[request.ApplicationCode]; exists {
				continue
			}
			seenApplicationCodes[request.ApplicationCode] = struct{}{}
			applicationCodes = append(applicationCodes, request.ApplicationCode)
			continue
		}
		if _, exists := seenApplicationNames[request.ApplicationName]; !exists {
			seenApplicationNames[request.ApplicationName] = struct{}{}
			applicationNames = append(applicationNames, request.ApplicationName)
		}
	}
	query := transaction.Where("tenant_id = ? AND status = ?", tenantID, domain.StatusActive)
	if len(applicationCodes) > 0 && len(applicationNames) > 0 {
		query = query.Where("(code IN ? OR name IN ?)", applicationCodes, applicationNames)
	} else if len(applicationCodes) > 0 {
		query = query.Where("code IN ?", applicationCodes)
	} else {
		query = query.Where("name IN ?", applicationNames)
	}
	var applications []bootstrapApplicationModel
	if err := query.Find(&applications).Error; err != nil {
		return nil, fmt.Errorf("resolve imported role applications: %w", err)
	}
	applicationsByCode := make(map[string]bootstrapApplicationModel, len(applications))
	applicationsByName := make(map[string][]bootstrapApplicationModel, len(applications))
	for _, item := range applications {
		applicationsByCode[item.Code] = item
		applicationsByName[item.Name] = append(applicationsByName[item.Name], item)
	}

	resolved := make(map[string]importedApplicationRole, len(requested))
	for key, request := range requested {
		var app bootstrapApplicationModel
		if request.ApplicationCode != "" {
			var exists bool
			app, exists = applicationsByCode[request.ApplicationCode]
			if !exists {
				return nil, application.ErrValidation
			}
		} else {
			matches := applicationsByName[request.ApplicationName]
			if len(matches) != 1 {
				return nil, application.ErrValidation
			}
			app = matches[0]
		}

		roleQuery := transaction.Where(
			"tenant_id = ? AND application_id = ? AND role_type = ? AND status = ?",
			tenantID, app.ID, "APPLICATION", domain.StatusActive,
		)
		if request.RoleCode != "" {
			roleQuery = roleQuery.Where("code = ?", request.RoleCode)
		} else {
			roleQuery = roleQuery.Where("name = ?", request.RoleName)
		}
		var roles []bootstrapRoleModel
		if err := roleQuery.Limit(2).Find(&roles).Error; err != nil {
			return nil, fmt.Errorf("resolve imported application role: %w", err)
		}
		if len(roles) != 1 {
			return nil, application.ErrValidation
		}
		resolved[key] = importedApplicationRole{ApplicationID: app.ID, RoleID: roles[0].ID}
	}

	for _, write := range writes {
		rolesByApplication := make(map[string]map[string]struct{})
		for _, request := range write.ApplicationRoleBindings {
			role := resolved[importedApplicationRoleKey(request)]
			if rolesByApplication[role.ApplicationID] == nil {
				rolesByApplication[role.ApplicationID] = make(map[string]struct{})
			}
			if _, duplicate := rolesByApplication[role.ApplicationID][role.RoleID]; duplicate {
				return nil, application.ErrValidation
			}
			rolesByApplication[role.ApplicationID][role.RoleID] = struct{}{}
		}
		for applicationID, roleIDs := range rolesByApplication {
			var policy struct {
				MaxEffectiveRoles int `gorm:"column:max_effective_roles"`
			}
			err := transaction.Table("authz_application_authorization_policy").Select("max_effective_roles").Where("tenant_id = ? AND application_id = ?", tenantID, applicationID).Take(&policy).Error
			if err != nil && !errors.Is(err, gorm.ErrRecordNotFound) {
				return nil, fmt.Errorf("load imported role application policy: %w", err)
			}
			if policy.MaxEffectiveRoles > 0 && len(roleIDs) > policy.MaxEffectiveRoles {
				return nil, application.ErrValidation
			}
		}
	}
	for _, write := range writes {
		for _, request := range write.ApplicationRoleBindings {
			role := resolved[importedApplicationRoleKey(request)]
			if err := verifyIdentityRoleDelegation(transaction.Statement.Context, transaction, tenantID, write.OperatorID, role.ApplicationID, role.RoleID, ""); err != nil {
				return nil, err
			}
		}
	}
	return resolved, nil
}

func importedApplicationRoleKey(role application.ApplicationRoleBindingWrite) string {
	return role.ApplicationCode + "\x00" + role.ApplicationName + "\x00" + role.RoleCode + "\x00" + role.RoleName
}

// GetUser 精确检索一个租户范围内的用户；逻辑删除的用户不返回。
func (repository *GORMRepository) GetUser(ctx context.Context, tenantID, userID string) (domain.User, error) {
	var row userModel
	result := repository.database.WithContext(ctx).Where("tenant_id = ? AND id = ? AND deleted_at IS NULL", tenantID, userID).First(&row)
	if errors.Is(result.Error, gorm.ErrRecordNotFound) {
		return domain.User{}, application.ErrNotFound
	}
	if result.Error != nil {
		return domain.User{}, fmt.Errorf("get user: %w", result.Error)
	}
	return toDomainUser(row), nil
}

// UpdateUser 在既有人员更新事务内同步必要的会话撤销。
//
//	UpdateUser 以乐观锁执行更新，持久化字段使用显式白名单。
//
// 参数：ctx为调用上下文与取消边界。
//
//	input为经过调用方边界校验的业务输入。
//	mobileCiphertext为按既有机制加密的联系方式。
//	mobileHash为联系方式的不可逆检索摘要。
//
// 返回值：与该调用匹配的核验或持久化结果；失败保留原有错误语义。
func (repository *GORMRepository) UpdateUser(ctx context.Context, input application.UserUpdateInput, mobileCiphertext, mobileHash []byte) (domain.User, error) {
	err := repository.database.WithContext(ctx).Transaction(func(transaction *gorm.DB) error {
		var existing userModel
		result := transaction.Clauses(clause.Locking{Strength: "UPDATE"}).
			Where("tenant_id = ? AND id = ? AND deleted_at IS NULL", input.TenantID, input.UserID).First(&existing)
		if errors.Is(result.Error, gorm.ErrRecordNotFound) {
			return application.ErrNotFound
		}
		if result.Error != nil {
			return fmt.Errorf("lock user for update: %w", result.Error)
		}
		identity, initialized, err := bootstrapadmin.Resolve(ctx, transaction, input.TenantID)
		if err != nil {
			return err
		}
		if initialized && bootstrapadmin.UserUpdateViolation(identity, input.UserID, input.Status, input.UpdateValidity, input.ValidUntil) {
			return bootstrapadmin.ErrProtected
		}
		if existing.Version != input.Version {
			return application.ErrVersionConflict
		}
		now := time.Now().UTC()
		updates := map[string]any{
			"display_name": input.DisplayName,
			"updated_at":   now,
			"updated_by":   input.OperatorID,
			"version":      gorm.Expr("version + 1"),
		}
		if input.EmployeeNo != nil {
			updates["employee_no"] = nullableString(input.EmployeeNo)
		}
		if input.PMSPersonID != nil {
			updates["pms_person_id"] = nullableString(input.PMSPersonID)
		}
		if input.Email != nil {
			updates["email"] = nullableString(input.Email)
		}
		if input.Status != nil {
			updates["status"] = *input.Status
		}
		if input.UpdateValidity {
			updates["valid_until"] = nullableTime(input.ValidUntil)
			updates["expiry_processed_at"] = nil
		}
		if input.UpdateMobile {
			updates["mobile_ciphertext"] = nullableBytes(mobileCiphertext)
			updates["mobile_hash"] = nullableBytes(mobileHash)
		}
		result = transaction.Model(&userModel{}).Where("tenant_id = ? AND id = ? AND version = ?", input.TenantID, input.UserID, input.Version).Updates(updates)
		if result.Error != nil {
			return mapWriteError(result.Error, "update user")
		}
		if result.RowsAffected != 1 {
			return application.ErrVersionConflict
		}
		if input.Status != nil && *input.Status == domain.StatusDisabled && existing.Status != domain.StatusDisabled {
			accountIDs, err := managementUserAccountIDs(transaction, input.TenantID, input.UserID)
			if err != nil {
				return err
			}
			// 停用用户必须先做与离职执行一致的完整撤销：平台会话、OAuth 刷新令牌族、未消费
			// 授权码以及 RP Back-Channel Logout。仅更新 iam_session 会让已停用账号的子系统
			// 会话与可刷新的 ID/访问令牌继续存活。撤销与业务写入同事务，任一失败全部回滚。
			for _, accountID := range accountIDs {
				if _, err := repository.revokeAccountSessionsTx(transaction, input.TenantID, accountID, now, "USER_DISABLED"); err != nil {
					return err
				}
			}
			if err := transaction.Model(&accountModel{}).Where("tenant_id = ? AND user_id = ?", input.TenantID, input.UserID).
				Updates(map[string]any{"username": nil, "status": domain.StatusDisabled, "updated_at": now, "updated_by": input.OperatorID, "version": gorm.Expr("version + 1")}).Error; err != nil {
				return mapWriteError(err, "disable user accounts")
			}
			if err := transaction.Model(&passwordCredentialModel{}).Where("account_id IN (?) AND status <> ?", accountIDs, domain.StatusDisabled).
				Updates(map[string]any{"status": domain.StatusDisabled, "updated_at": now}).Error; err != nil {
				return fmt.Errorf("disable user password credentials: %w", err)
			}
			if err := transaction.Model(&membershipModel{}).Where("tenant_id = ? AND user_id = ? AND status <> ?", input.TenantID, input.UserID, domain.StatusDisabled).
				Updates(map[string]any{"status": domain.StatusDisabled, "is_primary": false, "updated_at": now, "updated_by": input.OperatorID, "version": gorm.Expr("version + 1")}).Error; err != nil {
				return mapWriteError(err, "disable user memberships")
			}
			if err := transaction.Model(&userModel{}).Where("tenant_id = ? AND id = ?", input.TenantID, input.UserID).
				Updates(map[string]any{"primary_org_id": nil, "updated_at": now, "updated_by": input.OperatorID, "version": gorm.Expr("version + 1")}).Error; err != nil {
				return mapWriteError(err, "clear user primary organization")
			}
			if err := transaction.Model(&sessionModel{}).Where("tenant_id = ? AND account_id IN (?) AND status = ? AND revoked_at IS NULL", input.TenantID, accountIDs, domain.StatusActive).
				Updates(map[string]any{"status": domain.StatusDisabled, "revoked_at": now, "revoke_reason": "USER_DISABLED"}).Error; err != nil {
				return fmt.Errorf("revoke disabled user sessions: %w", err)
			}
			if repository.central != nil {
				if err := sessionstore.RevokeIdentityTx(transaction, input.TenantID, input.UserID, now, "USER_DISABLED", ""); err != nil {
					return err
				}
			}
		}
		if err := enqueueKeycloakIdentityEvents(transaction, input.TenantID, []string{input.UserID}, now, "IDENTITY_CHANGED"); err != nil {
			return err
		}
		return nil
	})
	if err != nil {
		return domain.User{}, err
	}
	return repository.GetUser(ctx, input.TenantID, input.UserID)
}

// DeleteUser 逻辑删除用户并在同一事务内停用其基础角色绑定、撤销会话。
//
//	用户、账号、任职及基础角色绑定保留为停用记录，以维持审计与外键完整性。
//
// 参数：ctx为调用上下文与取消边界。
//
//	input为经过调用方边界校验的业务输入。
//
// 返回值：无；参数、校验、存储或依赖失败时返回错误。
func (repository *GORMRepository) DeleteUser(ctx context.Context, input application.UserDeleteInput) error {
	return repository.database.WithContext(ctx).Transaction(func(transaction *gorm.DB) error {
		var user userModel
		result := transaction.Clauses(clause.Locking{Strength: "UPDATE"}).
			Where("tenant_id = ? AND id = ?", input.TenantID, input.UserID).First(&user)
		if errors.Is(result.Error, gorm.ErrRecordNotFound) {
			return application.ErrNotFound
		}
		if result.Error != nil {
			return fmt.Errorf("lock user for deletion: %w", result.Error)
		}
		identity, initialized, err := bootstrapadmin.Resolve(ctx, transaction, input.TenantID)
		if err != nil {
			return err
		}
		if initialized && identity.ProtectsUser(input.UserID) {
			return bootstrapadmin.ErrProtected
		}
		if user.Version != input.Version {
			return application.ErrVersionConflict
		}
		if user.Status != domain.StatusActive {
			return application.ErrConflict
		}

		now := time.Now().UTC()
		reason := "USER_DELETED"
		if err := transaction.Model(&userModel{}).Where("tenant_id = ? AND id = ? AND version = ?", input.TenantID, input.UserID, input.Version).
			Updates(map[string]any{
				"status": domain.StatusDisabled, "primary_org_id": nil, "deleted_at": now, "deleted_by": input.OperatorID, "updated_at": now, "updated_by": input.OperatorID, "version": gorm.Expr("version + 1"),
			}).Error; err != nil {
			return mapWriteError(err, "delete user")
		}

		accountIDs, err := managementUserAccountIDs(transaction, input.TenantID, input.UserID)
		if err != nil {
			return err
		}
		// 与停用用户一致：业务删除必须先做完整撤销（会话、OAuth 刷新令牌族、未消费授权码、
		// RP Back-Channel Logout），否则被删用户的子系统 SSO 会话与可刷新令牌仍可继续访问。
		for _, accountID := range accountIDs {
			if _, err := repository.revokeAccountSessionsTx(transaction, input.TenantID, accountID, now, reason); err != nil {
				return err
			}
		}
		if err := transaction.Model(&accountModel{}).
			Where("tenant_id = ? AND user_id = ?", input.TenantID, input.UserID).
			Updates(map[string]any{"username": nil, "status": domain.StatusDisabled, "updated_at": now, "updated_by": input.OperatorID, "version": gorm.Expr("version + 1")}).Error; err != nil {
			return mapWriteError(err, "disable user accounts")
		}
		if err := transaction.Model(&passwordCredentialModel{}).
			Where("account_id IN (?) AND status <> ?", accountIDs, domain.StatusDisabled).
			Updates(map[string]any{"status": domain.StatusDisabled, "updated_at": now}).Error; err != nil {
			return fmt.Errorf("disable user password credentials: %w", err)
		}
		if err := transaction.Model(&membershipModel{}).
			Where("tenant_id = ? AND user_id = ? AND status <> ?", input.TenantID, input.UserID, domain.StatusDisabled).
			Updates(map[string]any{"status": domain.StatusDisabled, "is_primary": false, "updated_at": now, "updated_by": input.OperatorID, "version": gorm.Expr("version + 1")}).Error; err != nil {
			return mapWriteError(err, "disable user memberships")
		}
		if err := transaction.Model(&sessionModel{}).
			Where("tenant_id = ? AND account_id IN (?) AND status = ? AND revoked_at IS NULL", input.TenantID, accountIDs, domain.StatusActive).
			Updates(map[string]any{"status": domain.StatusDisabled, "revoked_at": now, "revoke_reason": reason}).Error; err != nil {
			return fmt.Errorf("revoke user sessions: %w", err)
		}
		if repository.central != nil {
			if err := sessionstore.RevokeIdentityTx(transaction, input.TenantID, input.UserID, now, reason, ""); err != nil {
				return err
			}
		}
		if err := disablePlatformUserRoleBindings(transaction, input, now); err != nil {
			return err
		}
		if err := enqueueKeycloakIdentityEvents(transaction, input.TenantID, []string{input.UserID}, now, "IDENTITY_CHANGED"); err != nil {
			return err
		}
		return nil
	})
}

// disablePlatformUserRoleBindings 停用被删用户的基础角色绑定并刷新平台授权版本。
// 参数：transaction 为删除事务，input 提供租户、用户和操作者，now 为删除时间。
// 返回值：无匹配绑定或更新成功时返回 nil，写入失败时返回错误以回滚删除事务。
func disablePlatformUserRoleBindings(transaction *gorm.DB, input application.UserDeleteInput, now time.Time) error {
	platformApplication := transaction.Model(&bootstrapApplicationModel{}).Select("id").
		Where("tenant_id = ? AND code = ?", input.TenantID, application.DefaultPlatformApplicationCode)
	baselineRole := transaction.Model(&bootstrapRoleModel{}).Select("id").
		Where("tenant_id = ? AND application_id IN (?) AND code = ?",
			input.TenantID, platformApplication, application.DefaultUserRoleCode)

	result := transaction.Model(&bootstrapRoleBindingModel{}).
		Where("tenant_id = ? AND application_id IN (?) AND role_id IN (?)",
			input.TenantID, platformApplication, baselineRole).
		Where("subject_type = ? AND subject_id = ? AND status = ?", "USER", input.UserID, domain.StatusActive).
		Updates(map[string]any{
			"status": domain.StatusDisabled, "updated_at": now, "updated_by": input.OperatorID,
			"version": gorm.Expr("version + 1"),
		})
	if result.Error != nil {
		return mapWriteError(result.Error, "disable platform user role bindings")
	}
	if result.RowsAffected == 0 {
		return nil
	}
	result = transaction.Model(&identityPolicyRevisionModel{}).
		Where("tenant_id = ? AND application_id IN (?)", input.TenantID, platformApplication).
		Updates(map[string]any{
			"revision": gorm.Expr("revision + 1"), "changed_at": now, "change_reason": "删除员工并停用基础角色绑定",
		})
	if result.Error != nil {
		return fmt.Errorf("advance platform authorization policy revision: %w", result.Error)
	}
	if result.RowsAffected == 0 {
		return fmt.Errorf("advance platform authorization policy revision: %w", application.ErrNotFound)
	}
	return nil
}

// ListAccounts 列出租户范围内的账号（含密码初始化标记与关联用户名回填）。
func (repository *GORMRepository) ListAccounts(ctx context.Context, tenantID string, query application.PageRequest) (application.PageResult[domain.Account], error) {
	identity, initialized, err := bootstrapadmin.Resolve(ctx, repository.database, tenantID)
	if err != nil {
		return application.PageResult[domain.Account]{}, err
	}
	database := applyAccountFilter(repository.database.WithContext(ctx).Model(&accountModel{}), tenantID, query)
	database = applyAccountManagementScope(database, query)
	database = excludeBootstrapAccount(database, identity, initialized)
	var total int64
	if err := database.Count(&total).Error; err != nil {
		return application.PageResult[domain.Account]{}, fmt.Errorf("count accounts: %w", err)
	}

	var rows []accountModel
	if err := database.Select(`iam_account.*, EXISTS (
		SELECT 1 FROM iam_password_credential AS credential
		WHERE credential.account_id = iam_account.id AND credential.status = 'ACTIVE'
	) AS password_initialized`).Order("created_at DESC, id DESC").Limit(query.PageSize).Offset(pageOffset(query)).Find(&rows).Error; err != nil {
		return application.PageResult[domain.Account]{}, fmt.Errorf("list accounts: %w", err)
	}
	items := make([]domain.Account, 0, len(rows))
	linkedUserIDs := make([]string, 0, len(rows))
	for _, row := range rows {
		items = append(items, toAccountWithFallbackName(row))
		if row.UserID != nil && strings.TrimSpace(*row.UserID) != "" {
			linkedUserIDs = append(linkedUserIDs, strings.TrimSpace(*row.UserID))
		}
	}
	if len(linkedUserIDs) > 0 {
		var linkedUsers []userModel
		if err := repository.database.WithContext(ctx).
			Select("id", "display_name").
			Where("tenant_id = ? AND id IN ? AND deleted_at IS NULL", tenantID, linkedUserIDs).
			Find(&linkedUsers).Error; err != nil {
			return application.PageResult[domain.Account]{}, fmt.Errorf("list account users: %w", err)
		}
		userNames := make(map[string]string, len(linkedUsers))
		for _, user := range linkedUsers {
			userNames[user.ID] = user.DisplayName
		}
		for index := range items {
			if items[index].UserID == nil {
				continue
			}
			userID := strings.TrimSpace(*items[index].UserID)
			if displayName, ok := userNames[userID]; ok {
				items[index].User = &domain.ReferenceName{ID: userID, Name: displayName}
			}
		}
	}
	return application.PageResult[domain.Account]{Items: items, Page: query.Page, PageSize: query.PageSize, Total: total}, nil
}

// UpdateAccount 按统一人员锁顺序更新账号，失效时在同一事务撤销会话。
// 参数：ctx为请求与取消边界，input为已校验的租户、账号、版本和状态变更。
// 返回值：更新后账号；范围、版本、状态或数据库错误会回滚整个事务。
func (repository *GORMRepository) UpdateAccount(ctx context.Context, input application.AccountUpdateInput) (domain.Account, error) {
	identity, err := repository.accountIdentityForLock(ctx, input.TenantID, input.AccountID)
	if err != nil {
		return domain.Account{}, err
	}
	ownerClause, ownerArgs := accountOwnerVisibilityFilter()
	err = repository.database.WithContext(ctx).Transaction(func(transaction *gorm.DB) error {
		if err := sessionstore.LockIdentityTx(transaction, input.TenantID, identity); err != nil {
			return err
		}
		var existing accountModel
		result := transaction.Clauses(clause.Locking{Strength: "UPDATE"}).
			Where("tenant_id = ? AND id = ? AND version = ?", input.TenantID, input.AccountID, input.Version).
			Where(ownerClause, ownerArgs...).
			First(&existing)
		if errors.Is(result.Error, gorm.ErrRecordNotFound) {
			return repository.versionedAccountError(ctx, input.TenantID, input.AccountID)
		}
		if result.Error != nil {
			return fmt.Errorf("lock account before update: %w", result.Error)
		}
		identity, initialized, err := bootstrapadmin.Resolve(ctx, transaction, input.TenantID)
		if err != nil {
			return err
		}
		if initialized && bootstrapadmin.AccountUpdateViolation(identity, input.AccountID, input.Status, input.UpdateValidity, input.ValidUntil) {
			return bootstrapadmin.ErrProtected
		}

		now := time.Now().UTC()
		updates := map[string]any{
			"status": input.Status, "updated_at": now, "updated_by": input.OperatorID,
			"version": gorm.Expr("version + 1"),
		}
		if input.UpdateValidity {
			updates["valid_until"] = nullableTime(input.ValidUntil)
			updates["expiry_processed_at"] = nil
		}
		result = transaction.Model(&accountModel{}).
			Where("tenant_id = ? AND id = ? AND version = ?", input.TenantID, input.AccountID, input.Version).
			Updates(updates)
		if result.Error != nil {
			return mapWriteError(result.Error, "update account")
		}
		if result.RowsAffected != 1 {
			return application.ErrVersionConflict
		}

		// 重新启用账号不是恢复会话：从 ACTIVE 进入任一非活动状态时撤销旧会话，之后
		// 即使重新启用也必须重新认证。这里保留泛化的非 ACTIVE 判断，供后续锁定生命周期复用。
		validityNowExpired := input.UpdateValidity && input.ValidUntil != nil && !input.ValidUntil.After(now)
		if existing.Status == domain.StatusActive && (input.Status != domain.StatusActive || validityNowExpired) {
			// 与停用用户/离职执行一致：除了平台会话，还必须撤销该账号派生的 OAuth 刷新令牌族
			// 与未消费授权码，并为已登录 RP 入队 Back-Channel Logout，否则停用账号仍可用旧刷新
			// 令牌换发子系统令牌。撤销与账号写入同事务，任一失败全部回滚。
			if _, err := repository.revokeAccountSessionsTx(transaction, input.TenantID, input.AccountID, now, "ACCOUNT_STATUS_CHANGED"); err != nil {
				return err
			}
			result = transaction.Model(&sessionModel{}).
				Where("tenant_id = ? AND account_id = ? AND status = ? AND revoked_at IS NULL", input.TenantID, input.AccountID, domain.StatusActive).
				Updates(map[string]any{"status": "REVOKED", "revoked_at": now, "revoke_reason": "ACCOUNT_STATUS_CHANGED"})
			if result.Error != nil {
				return fmt.Errorf("revoke account sessions after status change: %w", result.Error)
			}
			if repository.central != nil {
				if err := sessionstore.RevokeAccountTx(transaction, input.TenantID, input.AccountID, now, "ACCOUNT_STATUS_CHANGED"); err != nil {
					return err
				}
			}
		}
		if existing.UserID != nil {
			if err := enqueueKeycloakIdentityEvents(transaction, input.TenantID, []string{*existing.UserID}, now, "IDENTITY_CHANGED"); err != nil {
				return err
			}
		}
		return nil
	})
	if err != nil {
		return domain.Account{}, err
	}
	return repository.getAccount(ctx, input.TenantID, input.AccountID)
}

// DisableExternalIdentity 禁用外部身份并撤销该账号关联的中央会话。
//
//	DisableExternalIdentity 把提供方侧的停用结果对账进平台聚合。它有意永不启用任何东西：
//	平台侧管理员是恢复访问的唯一权威。
//
// 参数：ctx为调用上下文与取消边界。
//
//	tenantID为可信租户标识。
//	userID为目标租户内人员标识。
//
// 返回值：无；参数、校验、存储或依赖失败时返回错误。
func (repository *GORMRepository) DisableExternalIdentity(ctx context.Context, tenantID, userID string) error {
	tenantID = strings.TrimSpace(tenantID)
	userID = strings.TrimSpace(userID)
	if tenantID == "" || userID == "" {
		return application.ErrValidation
	}
	return repository.database.WithContext(ctx).Transaction(func(transaction *gorm.DB) error {
		var user userModel
		result := transaction.Clauses(clause.Locking{Strength: "UPDATE"}).
			Where("tenant_id = ? AND id = ?", tenantID, userID).First(&user)
		if errors.Is(result.Error, gorm.ErrRecordNotFound) {
			return application.ErrNotFound
		}
		if result.Error != nil {
			return fmt.Errorf("lock externally disabled user: %w", result.Error)
		}
		identity, initialized, err := bootstrapadmin.Resolve(ctx, transaction, tenantID)
		if err != nil {
			return err
		}
		if initialized && identity.ProtectsUser(userID) {
			return bootstrapadmin.ErrProtected
		}

		var accounts []accountModel
		result = transaction.Clauses(clause.Locking{Strength: "UPDATE"}).
			Where("tenant_id = ? AND user_id = ?", tenantID, userID).Find(&accounts)
		if result.Error != nil {
			return fmt.Errorf("lock externally disabled user accounts: %w", result.Error)
		}
		now := time.Now().UTC()
		changed := user.Status != domain.StatusDisabled
		if changed {
			if err := transaction.Model(&userModel{}).Where("tenant_id = ? AND id = ?", tenantID, userID).
				Updates(map[string]any{"status": domain.StatusDisabled, "primary_org_id": nil, "updated_at": now, "updated_by": nil, "version": gorm.Expr("version + 1")}).Error; err != nil {
				return mapWriteError(err, "persist externally disabled user")
			}
		}

		accountIDs := make([]string, 0, len(accounts))
		for _, account := range accounts {
			accountIDs = append(accountIDs, account.ID)
			if account.Status == domain.StatusDisabled {
				continue
			}
			changed = true
		}
		if len(accounts) > 0 {
			if err := transaction.Model(&accountModel{}).Where("tenant_id = ? AND user_id = ? AND status <> ?", tenantID, userID, domain.StatusDisabled).
				Updates(map[string]any{"username": nil, "status": domain.StatusDisabled, "updated_at": now, "updated_by": nil, "version": gorm.Expr("version + 1")}).Error; err != nil {
				return mapWriteError(err, "persist externally disabled accounts")
			}
			if err := transaction.Model(&passwordCredentialModel{}).Where("account_id IN ? AND status <> ?", accountIDs, domain.StatusDisabled).
				Updates(map[string]any{"status": domain.StatusDisabled, "updated_at": now}).Error; err != nil {
				return fmt.Errorf("disable external user credentials: %w", err)
			}
			if err := transaction.Model(&membershipModel{}).Where("tenant_id = ? AND user_id = ? AND status <> ?", tenantID, userID, domain.StatusDisabled).
				Updates(map[string]any{"status": domain.StatusDisabled, "is_primary": false, "updated_at": now, "updated_by": nil, "version": gorm.Expr("version + 1")}).Error; err != nil {
				return mapWriteError(err, "disable external user memberships")
			}
			// 与停用用户/账号/离职执行保持一致：外部提供方停用后，除了平台会话，还必须撤销
			// 该账号派生的 OAuth 刷新令牌族、刷新令牌与未消费授权码，并为已登录 RP 入队
			// Back-Channel Logout，否则外部停用的账号仍能用旧刷新令牌换发子系统令牌。
			// 撤销与账号写入同事务，任一账号失败都回滚整个对账。撤销语句只命中仍有效的
			// 派生物，因此重复对账不会报错。
			if err := repository.revokeExternallyDisabledAccountSessionsTx(transaction, tenantID, accountIDs, now); err != nil {
				return err
			}
			if repository.central != nil {
				if err := sessionstore.RevokeIdentityTx(transaction, tenantID, userID, now, "EXTERNAL_ACCOUNT_DISABLED", ""); err != nil {
					return err
				}
			}
		}
		if changed {
			return enqueueKeycloakIdentityEvents(transaction, tenantID, []string{userID}, now, "IDENTITY_CHANGED")
		}
		return nil
	})
}

// externalAccountDisabledReason 是外部提供方停用对账写入撤销原因的固定取值，供审计与
// 排障区分“外部来源停用”和平台侧停用/离职。
const externalAccountDisabledReason = "EXTERNAL_ACCOUNT_DISABLED"

// revokeExternallyDisabledAccountSessionsTx 在外部停用对账的同一事务内，对每个受影响的账号
// 执行与 IAM-02 一致的完整撤销：平台会话、OAuth 刷新令牌族与刷新令牌、未消费授权码，以及
// 面向已登录 RP 的 Back-Channel Logout 投递任务。
//
// 它必须是调用方事务的句柄：任一账号撤销失败都要让整个停用对账回滚。撤销条件只命中仍然
// 有效的行，所以对账重复执行是幂等的，不会因为会话已 REVOKED 而报错。
func (repository *GORMRepository) revokeExternallyDisabledAccountSessionsTx(transaction *gorm.DB, tenantID string, accountIDs []string, now time.Time) error {
	for _, accountID := range accountIDs {
		if _, err := repository.revokeAccountSessionsTx(transaction, tenantID, accountID, now, externalAccountDisabledReason); err != nil {
			return fmt.Errorf("revoke externally disabled account sessions: %w", err)
		}
	}
	return nil
}

func (repository *GORMRepository) versionedAccountError(ctx context.Context, tenantID, accountID string) error {
	var total int64
	ownerClause, ownerArgs := accountOwnerVisibilityFilter()
	if err := repository.database.WithContext(ctx).Model(&accountModel{}).
		Where("tenant_id = ? AND id = ?", tenantID, accountID).
		Where(ownerClause, ownerArgs...).
		Count(&total).Error; err != nil {
		return fmt.Errorf("check account after update: %w", err)
	}
	if total == 0 {
		return application.ErrNotFound
	}
	return application.ErrVersionConflict
}

func (repository *GORMRepository) getAccount(ctx context.Context, tenantID, accountID string) (domain.Account, error) {
	var row accountModel
	ownerClause, ownerArgs := accountOwnerVisibilityFilter()
	result := repository.database.WithContext(ctx).
		Select(`iam_account.*, EXISTS (
			SELECT 1 FROM iam_password_credential AS credential
			WHERE credential.account_id = iam_account.id AND credential.status = 'ACTIVE'
		) AS password_initialized`).
		Where("tenant_id = ? AND id = ?", tenantID, accountID).
		Where(ownerClause, ownerArgs...).
		First(&row)
	if errors.Is(result.Error, gorm.ErrRecordNotFound) {
		return domain.Account{}, application.ErrNotFound
	}
	if result.Error != nil {
		return domain.Account{}, fmt.Errorf("get account: %w", result.Error)
	}
	return toAccountWithFallbackName(row), nil
}

// ListOrgUnits 列出租户范围内的组织单元，按物化路径与排序字段排序。
func (repository *GORMRepository) ListOrgUnits(ctx context.Context, tenantID, keyword, status string, query application.PageRequest) (application.PageResult[domain.OrgUnit], error) {
	database := applyOrganizationFilter(repository.database.WithContext(ctx).Model(&orgUnitModel{}), tenantID, keyword, status)
	database = applyManagementAuthorizationScope(database, query, "id", "id")
	var total int64
	// Count 与列表查询各用独立 Session：复用同一 GORM 链会让前一次构建的语句污染
	// 后续查询（DryRun 捕获的 SQL 会退化为重复的 count），也避免并发复用时的隐藏状态。
	if err := database.Session(&gorm.Session{}).Count(&total).Error; err != nil {
		return application.PageResult[domain.OrgUnit]{}, fmt.Errorf("count organization units: %w", err)
	}

	var rows []orgUnitModel
	if err := database.Session(&gorm.Session{}).Order("path, sort_order, code").Limit(query.PageSize).Offset(pageOffset(query)).Find(&rows).Error; err != nil {
		return application.PageResult[domain.OrgUnit]{}, fmt.Errorf("list organization units: %w", err)
	}
	items := make([]domain.OrgUnit, 0, len(rows))
	for _, row := range rows {
		items = append(items, toDomainOrgUnit(row))
	}
	return application.PageResult[domain.OrgUnit]{Items: items, Page: query.Page, PageSize: query.PageSize, Total: total}, nil
}

// CreateOrgUnit 在事务内派生物化路径并创建组织节点；父节点缺失或停用时返回 ErrNotFound。
func (repository *GORMRepository) CreateOrgUnit(ctx context.Context, orgUnit domain.OrgUnit, operatorID string) (domain.OrgUnit, error) {
	err := repository.database.WithContext(ctx).Transaction(func(transaction *gorm.DB) error {
		// path 采用包含自身 ID 的物化路径，既支持稳定的子树前缀查询，也使移动节点时能
		// 一次批量替换所有后代路径；父节点必须来自同一租户且处于活动状态。
		path, depth := "/"+orgUnit.ID+"/", uint(1)
		if orgUnit.ParentID != nil {
			var parent orgUnitModel
			result := transaction.Where("tenant_id = ? AND id = ? AND status = ?", orgUnit.TenantID, *orgUnit.ParentID, domain.StatusActive).First(&parent)
			if errors.Is(result.Error, gorm.ErrRecordNotFound) {
				return application.ErrNotFound
			}
			if result.Error != nil {
				return fmt.Errorf("get organization parent: %w", result.Error)
			}
			path, depth = parent.Path+orgUnit.ID+"/", parent.Depth+1
		}
		orgUnit.Path, orgUnit.Depth = path, depth
		now := time.Now().UTC()
		if err := transaction.Create(&orgUnitModel{
			ID:        orgUnit.ID,
			TenantID:  orgUnit.TenantID,
			ParentID:  nullableString(orgUnit.ParentID),
			Code:      orgUnit.Code,
			Name:      orgUnit.Name,
			OrgType:   orgUnit.OrgType,
			Path:      orgUnit.Path,
			Depth:     orgUnit.Depth,
			SortOrder: orgUnit.SortOrder,
			Status:    orgUnit.Status,
			Version:   1,
			CreatedAt: now,
			CreatedBy: nullableString(&operatorID),
			UpdatedAt: now,
			UpdatedBy: nullableString(&operatorID),
		}).Error; err != nil {
			return mapWriteError(err, "create organization unit")
		}
		return nil
	})
	if err != nil {
		return domain.OrgUnit{}, err
	}
	return orgUnit, nil
}

// UpdateOrgUnit 移动组织节点时，在同一事务内重写全部后代的物化路径和深度；新父节点
// 不能是自身或自身后代，避免形成环并破坏后续组织范围授权的子树展开。
func (repository *GORMRepository) UpdateOrgUnit(ctx context.Context, input application.OrgUnitUpdateInput) (domain.OrgUnit, error) {
	var updated domain.OrgUnit
	err := repository.database.WithContext(ctx).Transaction(func(transaction *gorm.DB) error {
		var existing orgUnitModel
		result := transaction.Clauses(clause.Locking{Strength: "UPDATE"}).
			Where("tenant_id = ? AND id = ?", input.TenantID, input.OrgUnitID).
			First(&existing)
		if errors.Is(result.Error, gorm.ErrRecordNotFound) {
			return application.ErrNotFound
		}
		if result.Error != nil {
			return fmt.Errorf("lock organization unit for update: %w", result.Error)
		}
		if existing.Version != input.Version {
			return application.ErrVersionConflict
		}
		if existing.Status != domain.StatusActive {
			return application.ErrConflict
		}

		newPath, newDepth := "/"+existing.ID+"/", uint(1)
		if input.ParentID != nil {
			if *input.ParentID == existing.ID {
				return application.ErrConflict
			}
			var parent orgUnitModel
			result = transaction.Clauses(clause.Locking{Strength: "UPDATE"}).
				Where("tenant_id = ? AND id = ? AND status = ?", input.TenantID, *input.ParentID, domain.StatusActive).
				First(&parent)
			if errors.Is(result.Error, gorm.ErrRecordNotFound) {
				return application.ErrNotFound
			}
			if result.Error != nil {
				return fmt.Errorf("lock organization parent for update: %w", result.Error)
			}
			if strings.HasPrefix(parent.Path, existing.Path) {
				return application.ErrConflict
			}
			newPath, newDepth = parent.Path+existing.ID+"/", parent.Depth+1
		}

		now := time.Now().UTC()
		result = transaction.Model(&orgUnitModel{}).
			Where("tenant_id = ? AND id = ? AND version = ?", input.TenantID, input.OrgUnitID, input.Version).
			Updates(map[string]any{
				"parent_id":  nullableString(input.ParentID),
				"name":       input.Name,
				"path":       newPath,
				"depth":      newDepth,
				"sort_order": input.SortOrder,
				"updated_at": now,
				"updated_by": input.OperatorID,
				"version":    gorm.Expr("version + 1"),
			})
		if result.Error != nil {
			return mapWriteError(result.Error, "update organization unit")
		}
		if result.RowsAffected != 1 {
			return application.ErrVersionConflict
		}

		if existing.Path != newPath {
			depthOffset := int(newDepth) - int(existing.Depth)
			result = transaction.Model(&orgUnitModel{}).
				Where("tenant_id = ? AND id <> ? AND path LIKE ?", input.TenantID, existing.ID, existing.Path+"%").
				Updates(map[string]any{
					"path":       gorm.Expr("REPLACE(path, ?, ?)", existing.Path, newPath),
					"depth":      gorm.Expr("depth + ?", depthOffset),
					"updated_at": now,
					"updated_by": input.OperatorID,
					"version":    gorm.Expr("version + 1"),
				})
			if result.Error != nil {
				return mapWriteError(result.Error, "update organization subtree path")
			}
		}
		identityIDs, err := membershipIdentityIDs(transaction, input.TenantID, transaction.Model(&membershipModel{}).Where("org_unit_id IN (?)", transaction.Model(&orgUnitModel{}).Select("id").Where("tenant_id = ? AND path LIKE ?", input.TenantID, newPath+"%")))
		if err != nil {
			return err
		}
		if err := enqueueKeycloakIdentityEvents(transaction, input.TenantID, identityIDs, now, "ORGANIZATION_CHANGED"); err != nil {
			return err
		}

		var row orgUnitModel
		if err := transaction.Where("tenant_id = ? AND id = ?", input.TenantID, input.OrgUnitID).First(&row).Error; err != nil {
			return fmt.Errorf("read updated organization unit: %w", err)
		}
		updated = toDomainOrgUnit(row)
		return nil
	})
	if err != nil {
		return domain.OrgUnit{}, err
	}
	return updated, nil
}

// DeleteOrgUnit 逻辑停用整个组织子树，并同步停用其岗位、任职及组织/岗位授权产物；
// 数据仍按状态保留用于审计，但不能再作为身份归属或授权继承来源。
func (repository *GORMRepository) DeleteOrgUnit(ctx context.Context, input application.OrgUnitDeleteInput) error {
	return repository.database.WithContext(ctx).Transaction(func(transaction *gorm.DB) error {
		var existing orgUnitModel
		result := transaction.Clauses(clause.Locking{Strength: "UPDATE"}).
			Where("tenant_id = ? AND id = ?", input.TenantID, input.OrgUnitID).
			First(&existing)
		if errors.Is(result.Error, gorm.ErrRecordNotFound) {
			return application.ErrNotFound
		}
		if result.Error != nil {
			return fmt.Errorf("lock organization unit for deletion: %w", result.Error)
		}
		if existing.Version != input.Version {
			return application.ErrVersionConflict
		}
		if existing.Status != domain.StatusActive {
			return application.ErrConflict
		}
		identity, initialized, err := bootstrapadmin.Resolve(ctx, transaction, input.TenantID)
		if err != nil {
			return err
		}
		if initialized {
			protected, err := organizationSubtreeHoldsProtectedIdentity(ctx, transaction, input.TenantID, identity.UserID, existing.Path)
			if err != nil {
				return err
			}
			if protected {
				return bootstrapadmin.ErrProtected
			}
		}

		now := time.Now().UTC()
		organizationIDs := transaction.Model(&orgUnitModel{}).Select("id").
			Where("tenant_id = ? AND path LIKE ?", input.TenantID, existing.Path+"%")
		identityIDs, err := membershipIdentityIDs(transaction, input.TenantID, transaction.Model(&membershipModel{}).Where("org_unit_id IN (?)", organizationIDs))
		if err != nil {
			return err
		}
		positionIDs := transaction.Model(&positionModel{}).Select("id").
			Where("tenant_id = ? AND org_unit_id IN (?)", input.TenantID, organizationIDs)
		if err := disableOrganizationRoleBindings(transaction, input.TenantID, organizationIDs, input.OperatorID, now); err != nil {
			return err
		}
		if err := disablePositionAuthorizationArtifacts(transaction, input.TenantID, positionIDs, input.OperatorID, now); err != nil {
			return err
		}
		if result = transaction.Model(&orgUnitModel{}).
			Where("tenant_id = ? AND path LIKE ? AND status <> ?", input.TenantID, existing.Path+"%", domain.StatusDisabled).
			Updates(map[string]any{
				"status":     domain.StatusDisabled,
				"updated_at": now,
				"updated_by": input.OperatorID,
				"version":    gorm.Expr("version + 1"),
			}); result.Error != nil {
			return mapWriteError(result.Error, "disable organization subtree")
		}
		if result = transaction.Model(&positionModel{}).
			Where("tenant_id = ? AND org_unit_id IN (?) AND status <> ?", input.TenantID, organizationIDs, domain.StatusDisabled).
			Updates(map[string]any{
				"status":     domain.StatusDisabled,
				"updated_at": now,
				"updated_by": input.OperatorID,
				"version":    gorm.Expr("version + 1"),
			}); result.Error != nil {
			return mapWriteError(result.Error, "disable organization positions")
		}
		if result = transaction.Model(&membershipModel{}).
			Where("tenant_id = ? AND org_unit_id IN (?) AND status <> ?", input.TenantID, organizationIDs, domain.StatusDisabled).
			Updates(map[string]any{
				"status":     domain.StatusDisabled,
				"is_primary": false,
				"updated_at": now,
				"updated_by": input.OperatorID,
				"version":    gorm.Expr("version + 1"),
			}); result.Error != nil {
			return mapWriteError(result.Error, "disable organization memberships")
		}
		if result = transaction.Model(&userModel{}).
			Where("tenant_id = ? AND primary_org_id IN (?)", input.TenantID, organizationIDs).
			Updates(map[string]any{
				"primary_org_id": nil,
				"updated_at":     now,
				"updated_by":     input.OperatorID,
				"version":        gorm.Expr("version + 1"),
			}); result.Error != nil {
			return mapWriteError(result.Error, "clear users primary organization")
		}
		if err := advanceMembershipAuthorizationRevisions(transaction, input.TenantID, now, "组织删除导致组织/岗位继承授权变化"); err != nil {
			return err
		}
		if err := enqueueKeycloakIdentityEvents(transaction, input.TenantID, identityIDs, now, "ORGANIZATION_CHANGED"); err != nil {
			return err
		}
		return nil
	})
}

// disableOrganizationRoleBindings 关闭被删子树中组织持有的全部角色绑定。行保留供审计；
// subject_type 谓词把用户与岗位绑定排除在本主体生命周期清理之外。该清理有意比管理界面
// （只允许吊销 MANUAL 绑定）更宽。
func disableOrganizationRoleBindings(transaction *gorm.DB, tenantID string, organizationIDs *gorm.DB, operatorID string, now time.Time) error {
	result := buildDisableOrganizationRoleBindings(transaction, tenantID, organizationIDs, operatorID, now)
	if result.Error != nil {
		return mapWriteError(result.Error, "disable organization role bindings")
	}
	return nil
}

func buildDisableOrganizationRoleBindings(transaction *gorm.DB, tenantID string, organizationIDs *gorm.DB, operatorID string, now time.Time) *gorm.DB {
	return transaction.Table("authz_role_binding").
		Where("tenant_id = ? AND subject_type = ? AND subject_id IN (?) AND status = ?", tenantID, "ORG_UNIT", organizationIDs, domain.StatusActive).
		Updates(map[string]any{
			"status":     domain.StatusDisabled,
			"updated_at": now,
			"updated_by": operatorID,
			"version":    gorm.Expr("version + 1"),
		})
}

// ListPositions 列出租户范围内的岗位，并按调用方的数据范围授权过滤。
func (repository *GORMRepository) ListPositions(ctx context.Context, tenantID, keyword, status string, query application.PageRequest) (application.PageResult[domain.Position], error) {
	database := applyPositionFilter(repository.database.WithContext(ctx).Model(&positionModel{}), tenantID, keyword, status)
	database = applyManagementAuthorizationScope(database, query, "id", "org_unit_id")
	var total int64
	if err := database.Count(&total).Error; err != nil {
		return application.PageResult[domain.Position]{}, fmt.Errorf("count positions: %w", err)
	}

	var rows []positionModel
	if err := database.Order("org_unit_id, code").Limit(query.PageSize).Offset(pageOffset(query)).Find(&rows).Error; err != nil {
		return application.PageResult[domain.Position]{}, fmt.Errorf("list positions: %w", err)
	}
	items := make([]domain.Position, 0, len(rows))
	for _, row := range rows {
		items = append(items, toDomainPosition(row))
	}
	return application.PageResult[domain.Position]{Items: items, Page: query.Page, PageSize: query.PageSize, Total: total}, nil
}

// CreatePosition 创建岗位；所属组织必须存在且处于 ACTIVE 状态，否则返回 ErrNotFound。
func (repository *GORMRepository) CreatePosition(ctx context.Context, position domain.Position, operatorID string) (domain.Position, error) {
	err := repository.database.WithContext(ctx).Transaction(func(transaction *gorm.DB) error {
		var total int64
		if err := transaction.Model(&orgUnitModel{}).Where("id = ? AND tenant_id = ? AND status = ?", position.OrgUnitID, position.TenantID, domain.StatusActive).Count(&total).Error; err != nil {
			return fmt.Errorf("check position organization unit: %w", err)
		}
		if total != 1 {
			return application.ErrNotFound
		}
		now := time.Now().UTC()
		if err := transaction.Create(&positionModel{
			ID:        position.ID,
			TenantID:  position.TenantID,
			OrgUnitID: position.OrgUnitID,
			Code:      position.Code,
			Name:      position.Name,
			Status:    position.Status,
			Version:   1,
			CreatedAt: now,
			CreatedBy: nullableString(&operatorID),
			UpdatedAt: now,
			UpdatedBy: nullableString(&operatorID),
		}).Error; err != nil {
			return mapWriteError(err, "create position")
		}
		return nil
	})
	if err != nil {
		return domain.Position{}, err
	}
	return position, nil
}

// DeletePosition 逻辑删除一个岗位并停用指向它的全部活跃任职。事务同时清空受影响用户的
// 主组织快捷引用，并推进继承授权修订号，使刷新后的子系统声明不再携带该岗位角色。
func (repository *GORMRepository) DeletePosition(ctx context.Context, input application.PositionDeleteInput) error {
	return repository.database.WithContext(ctx).Transaction(func(transaction *gorm.DB) error {
		var existing positionModel
		result := transaction.Clauses(clause.Locking{Strength: "UPDATE"}).
			Where("tenant_id = ? AND id = ?", input.TenantID, input.PositionID).
			First(&existing)
		if errors.Is(result.Error, gorm.ErrRecordNotFound) {
			return application.ErrNotFound
		}
		if result.Error != nil {
			return fmt.Errorf("lock position for deletion: %w", result.Error)
		}
		if existing.Version != input.Version {
			return application.ErrVersionConflict
		}
		if existing.Status != domain.StatusActive {
			return application.ErrConflict
		}
		identity, initialized, err := bootstrapadmin.Resolve(ctx, transaction, input.TenantID)
		if err != nil {
			return err
		}
		if initialized {
			protected, err := positionHoldsProtectedIdentity(ctx, transaction, input.TenantID, identity.UserID, input.PositionID)
			if err != nil {
				return err
			}
			if protected {
				return bootstrapadmin.ErrProtected
			}
		}

		now := time.Now().UTC()
		positionIDs := transaction.Model(&positionModel{}).Select("id").
			Where("tenant_id = ? AND id = ?", input.TenantID, input.PositionID)
		identityIDs, err := membershipIdentityIDs(transaction, input.TenantID, transaction.Model(&membershipModel{}).Where("position_id IN (?)", positionIDs))
		if err != nil {
			return err
		}
		if err := disablePositionAuthorizationArtifacts(transaction, input.TenantID, positionIDs, input.OperatorID, now); err != nil {
			return err
		}
		primaryUserIDs := transaction.Model(&membershipModel{}).Select("user_id").
			Where("tenant_id = ? AND position_id = ? AND status = ? AND is_primary = ?", input.TenantID, input.PositionID, domain.StatusActive, true)
		if result = transaction.Model(&userModel{}).
			Where("tenant_id = ? AND id IN (?)", input.TenantID, primaryUserIDs).
			Updates(map[string]any{
				"primary_org_id": nil,
				"updated_at":     now,
				"updated_by":     input.OperatorID,
				"version":        gorm.Expr("version + 1"),
			}); result.Error != nil {
			return mapWriteError(result.Error, "clear deleted position primary organizations")
		}
		if result = transaction.Model(&membershipModel{}).
			Where("tenant_id = ? AND position_id = ? AND status <> ?", input.TenantID, input.PositionID, domain.StatusDisabled).
			Updates(map[string]any{
				"status":     domain.StatusDisabled,
				"is_primary": false,
				"updated_at": now,
				"updated_by": input.OperatorID,
				"version":    gorm.Expr("version + 1"),
			}); result.Error != nil {
			return mapWriteError(result.Error, "disable deleted position memberships")
		}
		if result = transaction.Model(&positionModel{}).
			Where("tenant_id = ? AND id = ? AND version = ? AND status = ?", input.TenantID, input.PositionID, input.Version, domain.StatusActive).
			Updates(map[string]any{
				"status":     domain.StatusDisabled,
				"updated_at": now,
				"updated_by": input.OperatorID,
				"version":    gorm.Expr("version + 1"),
			}); result.Error != nil {
			return mapWriteError(result.Error, "disable position")
		}
		if result.RowsAffected != 1 {
			return application.ErrVersionConflict
		}
		if err := advanceMembershipAuthorizationRevisions(transaction, input.TenantID, now, "岗位删除导致岗位继承授权变化"); err != nil {
			return err
		}
		if err := enqueueKeycloakIdentityEvents(transaction, input.TenantID, identityIDs, now, "ORGANIZATION_CHANGED"); err != nil {
			return err
		}
		return nil
	})
}

// disablePositionAuthorizationArtifacts 在岗位停用前关闭其持有的全部活跃授权边。行保留为
// DISABLED 以维持审计与乐观锁历史，同时防止过期模板分配继续表现为生效。
func disablePositionAuthorizationArtifacts(transaction *gorm.DB, tenantID string, positionIDs *gorm.DB, operatorID string, now time.Time) error {
	assignmentResult := buildDisablePositionAuthorizationTemplateAssignments(transaction, tenantID, positionIDs, operatorID, now)
	if assignmentResult.Error != nil {
		return mapWriteError(assignmentResult.Error, "disable position authorization template assignments")
	}

	bindingResult := buildDisablePositionRoleBindings(transaction, tenantID, positionIDs, operatorID, now)
	if bindingResult.Error != nil {
		return mapWriteError(bindingResult.Error, "disable position role bindings")
	}
	return nil
}

func buildDisablePositionAuthorizationTemplateAssignments(transaction *gorm.DB, tenantID string, positionIDs *gorm.DB, operatorID string, now time.Time) *gorm.DB {
	return transaction.Table("authz_position_grant_template_assignment").
		Where("tenant_id = ? AND position_id IN (?) AND status <> ?", tenantID, positionIDs, domain.StatusDisabled).
		Updates(map[string]any{
			"status":     domain.StatusDisabled,
			"updated_at": now,
			"updated_by": operatorID,
			"version":    gorm.Expr("version + 1"),
		})
}

func buildDisablePositionRoleBindings(transaction *gorm.DB, tenantID string, positionIDs *gorm.DB, operatorID string, now time.Time) *gorm.DB {
	return transaction.Table("authz_role_binding").
		Where("tenant_id = ? AND subject_type = ? AND subject_id IN (?) AND status <> ?", tenantID, "POSITION", positionIDs, domain.StatusDisabled).
		Updates(map[string]any{
			"status":     domain.StatusDisabled,
			"updated_at": now,
			"updated_by": operatorID,
			"version":    gorm.Expr("version + 1"),
		})
}

// ListMemberships 列出租户范围内的任职关系（联表带出用户/组织/岗位名称），并按调用方
// 数据范围授权过滤。
func (repository *GORMRepository) ListMemberships(ctx context.Context, tenantID string, query application.PageRequest) (application.PageResult[domain.Membership], error) {
	identity, initialized, err := bootstrapadmin.Resolve(ctx, repository.database, tenantID)
	if err != nil {
		return application.PageResult[domain.Membership]{}, err
	}
	database := applyMembershipFilter(repository.membershipQuery(ctx), tenantID, query)
	database = excludeBootstrapMembership(database, identity, initialized)
	database = applyManagementAuthorizationScope(database, query, "m.id", "m.org_unit_id")
	var total int64
	if err := database.Count(&total).Error; err != nil {
		return application.PageResult[domain.Membership]{}, fmt.Errorf("count memberships: %w", err)
	}

	var rows []membershipProjection
	if err := database.Select(membershipSelectColumns).Order("m.created_at DESC, m.id DESC").Limit(query.PageSize).Offset(pageOffset(query)).Find(&rows).Error; err != nil {
		return application.PageResult[domain.Membership]{}, fmt.Errorf("list memberships: %w", err)
	}
	items := make([]domain.Membership, 0, len(rows))
	for _, row := range rows {
		items = append(items, toDomainMembership(row))
	}
	return application.PageResult[domain.Membership]{Items: items, Page: query.Page, PageSize: query.PageSize, Total: total}, nil
}

// CreateMembership 创建任职关系；主任职唯一性、用户/组织/岗位同租户校验与主组织快捷
// 引用写入在同一事务内完成。
func (repository *GORMRepository) CreateMembership(ctx context.Context, input application.MembershipCreateInput, id string) (domain.Membership, error) {
	err := repository.database.WithContext(ctx).Transaction(func(transaction *gorm.DB) error {
		// 服务端以联表校验用户、组织、岗位同租户且岗位确属该组织，不能信任前端提交的
		// org_unit_id/position_id 组合；主任职唯一性当前仅做事务内应用层检查，并发完整性仍需
		// 数据库约束或用户级锁兜底。用户快捷主组织与任职写入则在同一事务内提交。
		if err := ensureMembershipReferences(ctx, transaction, input); err != nil {
			return err
		}
		if err := lockMembershipUsers(ctx, transaction, input.TenantID, input.UserID); err != nil {
			return err
		}
		isPrimary := input.MembershipType == domain.MembershipPrimary
		if isPrimary {
			if err := ensureNoOtherPrimary(ctx, transaction, input.TenantID, input.UserID, ""); err != nil {
				return err
			}
		}
		now := time.Now().UTC()
		if err := validateMembershipDelegation(ctx, transaction, input.TenantID, input.OperatorID, membershipForDelegation(input, domain.StatusActive), nil, now); err != nil {
			return err
		}
		if err := transaction.Create(&membershipModel{
			ID:                   id,
			TenantID:             input.TenantID,
			UserID:               input.UserID,
			OrgUnitID:            input.OrgUnitID,
			PositionID:           input.PositionID,
			MembershipType:       input.MembershipType,
			IsPrimary:            isPrimary,
			InheritAuthorization: input.InheritAuthorization == nil || *input.InheritAuthorization,
			ValidFrom:            nullableTime(input.EffectiveFrom),
			ValidUntil:           nullableTime(input.EffectiveTo),
			Status:               domain.StatusActive,
			Version:              1,
			CreatedAt:            now,
			CreatedBy:            nullableString(&input.OperatorID),
			UpdatedAt:            now,
			UpdatedBy:            nullableString(&input.OperatorID),
		}).Error; err != nil {
			return mapWriteError(err, "create membership")
		}
		if isPrimary {
			result := transaction.Model(&userModel{}).Where("id = ? AND tenant_id = ?", input.UserID, input.TenantID).Updates(map[string]any{
				"primary_org_id": input.OrgUnitID,
				"updated_at":     now,
				"updated_by":     input.OperatorID,
				"version":        gorm.Expr("version + 1"),
			})
			if result.Error != nil {
				return fmt.Errorf("set user primary organization: %w", result.Error)
			}
		}
		if err := advanceMembershipAuthorizationRevisions(transaction, input.TenantID, now, "任职关系创建导致组织/岗位继承授权变化"); err != nil {
			return err
		}
		if err := enqueueKeycloakIdentityEvents(transaction, input.TenantID, []string{input.UserID}, now, "ORGANIZATION_CHANGED"); err != nil {
			return err
		}
		return nil
	})
	if err != nil {
		return domain.Membership{}, err
	}
	return repository.getMembership(ctx, input.TenantID, id)
}

// UpdateMembership 以乐观锁更新任职关系；组织/岗位/主次变化按人员异动处理——结束旧任职
// 并创建新任职，返回新任职 ID。
func (repository *GORMRepository) UpdateMembership(ctx context.Context, input application.MembershipUpdateInput) (domain.Membership, error) {
	resultID := input.MembershipID
	err := repository.database.WithContext(ctx).Transaction(func(transaction *gorm.DB) error {
		// 任职更新可能同时换用户、组织、岗位、主次和继承开关；先验证新引用，再用版本号
		// 更新，并在同一事务清理旧主组织、设置新主组织和推进授权修订号。
		var existing membershipModel
		result := transaction.Where("tenant_id = ? AND id = ?", input.TenantID, input.MembershipID).First(&existing)
		if errors.Is(result.Error, gorm.ErrRecordNotFound) {
			return application.ErrNotFound
		}
		if result.Error != nil {
			return fmt.Errorf("get membership before update: %w", result.Error)
		}
		// 乐观锁必须在任何写入之前校验：人员异动分支（换组织 / 岗位 / 主次）曾经直接用
		// 数据库里的当前版本更新，完全忽略请求版本，旧页面可以覆盖后来发生的变更。
		if existing.Version != input.Version {
			return application.ErrVersionConflict
		}
		identity, initialized, err := bootstrapadmin.Resolve(ctx, transaction, input.TenantID)
		if err != nil {
			return err
		}
		if initialized && membershipUpdateViolates(identity, existing, input) {
			return bootstrapadmin.ErrProtected
		}
		if err := ensureMembershipReferences(ctx, transaction, input.MembershipCreateInput); err != nil {
			return err
		}
		if err := lockMembershipUsers(ctx, transaction, input.TenantID, existing.UserID, input.UserID); err != nil {
			return err
		}

		status := existing.Status
		if input.Status != nil {
			status = *input.Status
		}
		isPrimary := input.MembershipType == domain.MembershipPrimary && status == domain.StatusActive
		if isPrimary {
			if err := ensureNoOtherPrimary(ctx, transaction, input.TenantID, input.UserID, input.MembershipID); err != nil {
				return err
			}
		}

		now := time.Now().UTC()
		desired := membershipForDelegation(input.MembershipCreateInput, status)
		if input.InheritAuthorization == nil {
			desired.InheritAuthorization = existing.InheritAuthorization
		}
		if err := validateMembershipDelegation(ctx, transaction, input.TenantID, input.OperatorID, desired, &existing, now); err != nil {
			return err
		}
		// 岗位、组织或主次任职发生变化属于人员异动，绝不能覆盖历史任职。
		// 结束旧任职并创建新任职，使晋升、降职和调岗的授权来源可审计。
		if existing.OrgUnitID != input.OrgUnitID || existing.PositionID != input.PositionID || existing.MembershipType != input.MembershipType {
			newID, idErr := ulid.Generator{}.New(now)
			if idErr != nil {
				return fmt.Errorf("generate personnel change membership id: %w", idErr)
			}
			if err := transaction.Model(&membershipModel{}).Where("tenant_id = ? AND id = ? AND version = ?", input.TenantID, existing.ID, input.Version).Updates(map[string]any{"status": domain.StatusDisabled, "is_primary": false, "valid_until": nullableTime(input.EffectiveFrom), "updated_at": now, "updated_by": input.OperatorID, "version": gorm.Expr("version + 1")}).Error; err != nil {
				return mapWriteError(err, "close prior membership")
			}
			primary := input.MembershipType == domain.MembershipPrimary && *input.Status == domain.StatusActive
			if primary {
				if err := ensureNoOtherPrimary(ctx, transaction, input.TenantID, input.UserID, ""); err != nil {
					return err
				}
			}
			if err := transaction.Create(&membershipModel{ID: newID, TenantID: input.TenantID, UserID: input.UserID, OrgUnitID: input.OrgUnitID, PositionID: input.PositionID, MembershipType: input.MembershipType, IsPrimary: primary, InheritAuthorization: desired.InheritAuthorization, ValidFrom: nullableTime(input.EffectiveFrom), ValidUntil: nullableTime(input.EffectiveTo), Status: *input.Status, Version: 1, CreatedAt: now, CreatedBy: nullableString(&input.OperatorID), UpdatedAt: now, UpdatedBy: nullableString(&input.OperatorID)}).Error; err != nil {
				return mapWriteError(err, "create changed membership")
			}
			if primary {
				if err := transaction.Model(&userModel{}).Where("tenant_id = ? AND id = ?", input.TenantID, input.UserID).Updates(map[string]any{"primary_org_id": input.OrgUnitID, "updated_at": now, "updated_by": input.OperatorID, "version": gorm.Expr("version + 1")}).Error; err != nil {
					return err
				}
			}
			if err := advanceMembershipAuthorizationRevisions(transaction, input.TenantID, now, "人员异动导致岗位继承授权变化"); err != nil {
				return err
			}
			if err := enqueueKeycloakIdentityEvents(transaction, input.TenantID, []string{existing.UserID, input.UserID}, now, "ORGANIZATION_CHANGED"); err != nil {
				return err
			}
			resultID = newID
			return nil
		}
		updates := map[string]any{
			"user_id":         input.UserID,
			"org_unit_id":     input.OrgUnitID,
			"position_id":     input.PositionID,
			"membership_type": input.MembershipType,
			"is_primary":      isPrimary,
			"valid_from":      nullableTime(input.EffectiveFrom),
			"valid_until":     nullableTime(input.EffectiveTo),
			"status":          status,
			"updated_at":      now,
			"updated_by":      input.OperatorID,
			"version":         gorm.Expr("version + 1"),
		}
		if input.InheritAuthorization != nil {
			updates["inherit_authorization"] = *input.InheritAuthorization
		}
		result = transaction.Model(&membershipModel{}).
			Where("tenant_id = ? AND id = ? AND version = ?", input.TenantID, input.MembershipID, input.Version).
			Updates(updates)
		if result.Error != nil {
			return mapWriteError(result.Error, "update membership")
		}
		if result.RowsAffected == 0 {
			return application.ErrVersionConflict
		}
		existingPrimary := existing.IsPrimary && existing.Status == domain.StatusActive
		if existingPrimary {
			result = transaction.Model(&userModel{}).
				Where("tenant_id = ? AND id = ? AND primary_org_id = ?", input.TenantID, existing.UserID, existing.OrgUnitID).
				Updates(map[string]any{"primary_org_id": nil, "updated_at": now, "updated_by": input.OperatorID, "version": gorm.Expr("version + 1")})
			if result.Error != nil {
				return fmt.Errorf("clear prior primary organization: %w", result.Error)
			}
		}
		if isPrimary {
			result = transaction.Model(&userModel{}).
				Where("tenant_id = ? AND id = ?", input.TenantID, input.UserID).
				Updates(map[string]any{"primary_org_id": input.OrgUnitID, "updated_at": now, "updated_by": input.OperatorID, "version": gorm.Expr("version + 1")})
			if result.Error != nil {
				return fmt.Errorf("set updated primary organization: %w", result.Error)
			}
		}
		if err := advanceMembershipAuthorizationRevisions(transaction, input.TenantID, now, "任职关系更新导致组织/岗位继承授权变化"); err != nil {
			return err
		}
		if err := enqueueKeycloakIdentityEvents(transaction, input.TenantID, []string{existing.UserID, input.UserID}, now, "ORGANIZATION_CHANGED"); err != nil {
			return err
		}
		return nil
	})
	if err != nil {
		return domain.Membership{}, err
	}
	return repository.getMembership(ctx, input.TenantID, resultID)
}

// advanceMembershipAuthorizationRevisions 使所有可能通过组织或岗位继承角色的应用授权
// 快照失效。这里保守更新租户内全部相关应用，而不猜测新旧任职具体命中了哪些绑定，
// 从而覆盖有效期切换和后续绑定解析，并保持事务内一致。
func advanceMembershipAuthorizationRevisions(transaction *gorm.DB, tenantID string, now time.Time, reason string) error {
	result := buildMembershipAuthorizationRevisionUpdate(transaction, tenantID, now, reason)
	if result.Error != nil {
		return fmt.Errorf("advance membership authorization policy revisions: %w", result.Error)
	}
	return nil
}

func buildMembershipAuthorizationRevisionUpdate(transaction *gorm.DB, tenantID string, now time.Time, reason string) *gorm.DB {
	return transaction.Model(&identityPolicyRevisionModel{}).
		Where("tenant_id = ?", tenantID).
		Where(`EXISTS (
			SELECT 1
			FROM authz_role_binding AS inherited_binding
			WHERE inherited_binding.tenant_id = authz_policy_revision.tenant_id
				AND inherited_binding.application_id = authz_policy_revision.application_id
				AND inherited_binding.subject_type IN ('ORG_UNIT', 'POSITION')
		)`).
		Updates(map[string]any{
			"revision":      gorm.Expr("revision + 1"),
			"changed_at":    now,
			"change_reason": reason,
		})
}

const membershipSelectColumns = `m.id, m.tenant_id, u.id AS user_id, u.display_name AS user_name,
	o.id AS org_unit_id, o.name AS org_unit_name, p.id AS position_id, p.name AS position_name,
	m.membership_type, m.valid_from, m.valid_until, m.status, m.version, m.is_primary, m.inherit_authorization`

func (repository *GORMRepository) membershipQuery(ctx context.Context) *gorm.DB {
	return repository.database.WithContext(ctx).
		Table("iam_membership AS m").
		Joins("JOIN iam_user AS u ON u.id = m.user_id AND u.tenant_id = m.tenant_id").
		Joins("JOIN iam_org_unit AS o ON o.id = m.org_unit_id AND o.tenant_id = m.tenant_id").
		Joins("JOIN iam_position AS p ON p.id = m.position_id AND p.tenant_id = m.tenant_id")
}

func (repository *GORMRepository) getMembership(ctx context.Context, tenantID, membershipID string) (domain.Membership, error) {
	var row membershipProjection
	result := repository.membershipQuery(ctx).Select(membershipSelectColumns).Where("m.tenant_id = ? AND m.id = ?", tenantID, membershipID).Limit(1).Find(&row)
	if result.Error != nil {
		return domain.Membership{}, fmt.Errorf("get membership: %w", result.Error)
	}
	if result.RowsAffected == 0 {
		return domain.Membership{}, application.ErrNotFound
	}
	return toDomainMembership(row), nil
}

func ensureMembershipReferences(ctx context.Context, database *gorm.DB, input application.MembershipCreateInput) error {
	// 一条联表查询同时证明：用户活动、组织活动、岗位活动、三者同租户且岗位属于组织。
	// 这道应用层约束是跨租户与组织岗位错配写入的主要防线。
	var total int64
	result := database.WithContext(ctx).
		Model(&userModel{}).
		Joins("JOIN iam_org_unit AS o ON o.id = ? AND o.tenant_id = iam_user.tenant_id AND o.status = ?", input.OrgUnitID, domain.StatusActive).
		Joins("JOIN iam_position AS p ON p.id = ? AND p.tenant_id = iam_user.tenant_id AND p.org_unit_id = o.id AND p.status = ?", input.PositionID, domain.StatusActive).
		Where("iam_user.id = ? AND iam_user.tenant_id = ? AND iam_user.status = ?", input.UserID, input.TenantID, domain.StatusActive).
		Count(&total)
	if result.Error != nil {
		return fmt.Errorf("validate membership references: %w", result.Error)
	}
	if total != 1 {
		return application.ErrNotFound
	}
	return nil
}

func ensureNoOtherPrimary(ctx context.Context, database *gorm.DB, tenantID, userID, excludingID string) error {
	query := database.WithContext(ctx).Model(&membershipModel{}).
		Where("tenant_id = ? AND user_id = ? AND is_primary = ? AND status = ?", tenantID, userID, true, domain.StatusActive)
	if excludingID != "" {
		query = query.Where("id <> ?", excludingID)
	}
	var total int64
	if err := query.Count(&total).Error; err != nil {
		return fmt.Errorf("check primary membership: %w", err)
	}
	if total > 0 {
		return application.ErrConflict
	}
	return nil
}

// lockMembershipUsers 串行化受影响用户的全部主任职变更。ID 按确定性顺序加锁，使两个
// 方向相反的并发任职转移不会死锁。
func lockMembershipUsers(ctx context.Context, database *gorm.DB, tenantID string, userIDs ...string) error {
	ids := make([]string, 0, len(userIDs))
	seen := make(map[string]struct{}, len(userIDs))
	for _, id := range userIDs {
		id = strings.TrimSpace(id)
		if id == "" {
			continue
		}
		if _, ok := seen[id]; ok {
			continue
		}
		seen[id] = struct{}{}
		ids = append(ids, id)
	}
	sort.Strings(ids)
	for _, id := range ids {
		var user userModel
		result := database.WithContext(ctx).Clauses(clause.Locking{Strength: "UPDATE"}).
			Where("tenant_id = ? AND id = ? AND status = ?", tenantID, id, domain.StatusActive).First(&user)
		if errors.Is(result.Error, gorm.ErrRecordNotFound) {
			return application.ErrNotFound
		}
		if result.Error != nil {
			return fmt.Errorf("lock membership user: %w", result.Error)
		}
	}
	return nil
}

func applyUserFilter(database *gorm.DB, tenantID string, query application.PageRequest) *gorm.DB {
	database = database.Where("tenant_id = ? AND deleted_at IS NULL", tenantID)
	if query.Keyword != "" {
		like := "%" + query.Keyword + "%"
		// employee_no/email 等列可能是 ascii_bin；中文关键字直接比较会在 MySQL 8
		// 报"conversion ... impossible for parameter"。与组织/岗位筛选一致，先把代码列
		// 转成 utf8mb4 再比较，不改变匹配语义。
		database = database.Where("display_name LIKE ? OR CONVERT(employee_no USING utf8mb4) LIKE ? OR email LIKE ?", like, like, like)
	}
	if query.Status != "" {
		database = database.Where("status = ?", query.Status)
	}
	return database
}

func applyAccountFilter(database *gorm.DB, tenantID string, query application.PageRequest) *gorm.DB {
	ownerClause, ownerArgs := accountOwnerVisibilityFilter()
	database = database.Where("tenant_id = ?", tenantID).Where(ownerClause, ownerArgs...)
	if query.Keyword != "" {
		database = database.Where("username LIKE ?", "%"+query.Keyword+"%")
	}
	if query.Status != "" {
		database = database.Where("status = ?", query.Status)
	}
	return database
}

// accountOwnerVisibilityFilter 隐藏属主用户已被业务删除的登录账号。停用但未删除的用户
// 仍可管理；没有 user_id 的服务账号保持可见。账号行留在数据库中，安全与审计引用保持
// 完整。
func accountOwnerVisibilityFilter() (string, []any) {
	return `(iam_account.user_id IS NULL OR EXISTS (
		SELECT 1 FROM iam_user AS linked_user
		WHERE linked_user.id = iam_account.user_id
		  AND linked_user.tenant_id = iam_account.tenant_id
		  AND linked_user.deleted_at IS NULL
	))`, nil
}

func applyOrganizationFilter(database *gorm.DB, tenantID, keyword, status string) *gorm.DB {
	database = database.Where("tenant_id = ?", tenantID)
	if keyword != "" {
		like := "%" + keyword + "%"
		// iam_org_unit.code / iam_position.code 使用 ascii_bin，而导入名称常见中文、以
		// utf8mb4 参数到达。先转换 code 表达式再做 OR 比较，避免 MySQL 8 尝试不兼容的
		// ascii_bin/utf8mb4 排序规则强转。
		database = database.Where("CONVERT(code USING utf8mb4) LIKE ? OR name LIKE ?", like, like)
	}
	if status != "" {
		database = database.Where("status = ?", status)
	}
	return database
}

func applyPositionFilter(database *gorm.DB, tenantID, keyword, status string) *gorm.DB {
	database = database.Where("tenant_id = ?", tenantID)
	if keyword != "" {
		like := "%" + keyword + "%"
		database = database.Where("CONVERT(code USING utf8mb4) LIKE ? OR name LIKE ?", like, like)
	}
	if status != "" {
		database = database.Where("status = ?", status)
	}
	return database
}

func applyMembershipFilter(database *gorm.DB, tenantID string, query application.PageRequest) *gorm.DB {
	database = database.Where("m.tenant_id = ?", tenantID)
	if query.Keyword != "" {
		like := "%" + query.Keyword + "%"
		database = database.Where("u.id LIKE ? OR u.display_name LIKE ? OR o.name LIKE ? OR p.name LIKE ?", like, like, like, like)
	}
	if query.Status != "" {
		database = database.Where("m.status = ?", query.Status)
	}
	return database
}

func applyManagementAuthorizationScope(database *gorm.DB, query application.PageRequest, resourceColumn, organizationColumn string) *gorm.DB {
	if !query.ScopeRestricted {
		return database
	}
	clauses := make([]string, 0, 2)
	arguments := make([]any, 0, 2)
	if len(query.AllowedOrgUnitIDs) > 0 {
		clauses = append(clauses, organizationColumn+" IN ?")
		arguments = append(arguments, query.AllowedOrgUnitIDs)
	}
	if len(query.AllowedResourceIDs) > 0 {
		clauses = append(clauses, resourceColumn+" IN ?")
		arguments = append(arguments, query.AllowedResourceIDs)
	}
	if len(clauses) == 0 {
		return database.Where("1 = 0")
	}
	return database.Where("("+strings.Join(clauses, " OR ")+")", arguments...)
}

func pageOffset(query application.PageRequest) int {
	return (query.Page - 1) * query.PageSize
}

// applyUserManagementScope 把受限数据管理范围下推为用户的有效任职组织谓词。Count 与 Items
// 必须使用同一口径，因此调用方在分页与计数之前一次性应用它。
//
// 资源级（RESOURCE）范围不映射到用户：资源 ID 可能是组织、岗位、任职或任意受管对象，
// 无法可靠还原为人员归属，安全默认是只在组织范围成立时放行；仅含资源绑定的受限调用者
// 因此看不到/管理不了任何用户。授权组织已在解析阶段展开到全部后代，这里只做精确匹配。
func applyUserManagementScope(database *gorm.DB, query application.PageRequest) *gorm.DB {
	if !query.ScopeRestricted {
		return database
	}
	predicate, arguments := effectiveMembershipScopePredicate("iam_user.tenant_id", "iam_user.id", query)
	return database.Where(predicate, arguments...)
}

// applyAccountManagementScope 把受限数据管理范围下推为账号属主用户的有效任职组织谓词。
// 没有属主用户的服务账号不属于任何组织范围，受限调用者不得列出或管理它们。
func applyAccountManagementScope(database *gorm.DB, query application.PageRequest) *gorm.DB {
	if !query.ScopeRestricted {
		return database
	}
	predicate, arguments := effectiveMembershipScopePredicate("iam_account.tenant_id", "iam_account.user_id", query)
	return database.Where(predicate, arguments...)
}

// effectiveMembershipScopePredicate 生成“目标用户存在有效任职于授权组织”的范围谓词。
// userColumn 指向待判定的用户列（用户表主键，或账号表的属主用户列）。范围为空或仅含资源
// 绑定时没有可匹配的组织，必须显式失败关闭而不是退化为全租户。
func effectiveMembershipScopePredicate(tenantColumn, userColumn string, query application.PageRequest) (string, []any) {
	if len(query.AllowedOrgUnitIDs) == 0 {
		return "1 = 0", nil
	}
	now := time.Now().UTC()
	predicate := "EXISTS (SELECT 1 FROM iam_membership AS scope_membership" +
		" WHERE scope_membership.tenant_id = " + tenantColumn +
		" AND scope_membership.user_id = " + userColumn +
		" AND scope_membership.status = ?" +
		" AND (scope_membership.valid_from IS NULL OR scope_membership.valid_from <= ?)" +
		" AND (scope_membership.valid_until IS NULL OR scope_membership.valid_until > ?)" +
		" AND scope_membership.org_unit_id IN ?)"
	return predicate, []any{domain.StatusActive, now, now, query.AllowedOrgUnitIDs}
}

// UserScopeOrgUnitIDs 返回用户当前有效任职的组织单元，供 HTTP 适配器按 ID 判定管理范围。
// 组织范围在解析阶段包含后代，因此这里返回精确任职组织即可；用户不存在时返回 ErrNotFound，
// 调用方据此按无权限拒绝，避免泄露范围外对象是否存在。
func (repository *GORMRepository) UserScopeOrgUnitIDs(ctx context.Context, tenantID, userID string) ([]string, error) {
	tenantID = strings.TrimSpace(tenantID)
	userID = strings.TrimSpace(userID)
	if tenantID == "" || userID == "" {
		return nil, application.ErrValidation
	}
	var found int64
	if err := repository.database.WithContext(ctx).Model(&userModel{}).
		Where("tenant_id = ? AND id = ? AND deleted_at IS NULL", tenantID, userID).
		Count(&found).Error; err != nil {
		return nil, fmt.Errorf("check user management scope target: %w", err)
	}
	if found == 0 {
		return nil, application.ErrNotFound
	}
	var orgUnitIDs []string
	if err := effectiveMembershipQuery(repository.database.WithContext(ctx), tenantID, userID, time.Now().UTC()).
		Distinct().Pluck("org_unit_id", &orgUnitIDs).Error; err != nil {
		return nil, fmt.Errorf("load user effective membership organizations: %w", err)
	}
	return orgUnitIDs, nil
}

// effectiveMembershipQuery 是“用户当前有效任职”的唯一定义：状态 ACTIVE 且落在有效窗口内。
// 列表范围谓词、按 ID 范围判定和人员目录都复用同一套条件，避免两处口径漂移。
func effectiveMembershipQuery(database *gorm.DB, tenantID, userID string, now time.Time) *gorm.DB {
	return database.Model(&membershipModel{}).
		Where("tenant_id = ? AND user_id = ? AND status = ?", tenantID, userID, domain.StatusActive).
		Where("valid_from IS NULL OR valid_from <= ?", now.UTC()).
		Where("valid_until IS NULL OR valid_until > ?", now.UTC())
}

// AccountScopeOrgUnitIDs 返回账号的权威组织归属：经其属主用户的当前有效任职。没有属主
// 用户的服务账号不属于任何组织范围，返回空集合（调用方按范围外拒绝）。
func (repository *GORMRepository) AccountScopeOrgUnitIDs(ctx context.Context, tenantID, accountID string) ([]string, error) {
	tenantID = strings.TrimSpace(tenantID)
	accountID = strings.TrimSpace(accountID)
	if tenantID == "" || accountID == "" {
		return nil, application.ErrValidation
	}
	var row accountModel
	ownerClause, ownerArgs := accountOwnerVisibilityFilter()
	result := repository.database.WithContext(ctx).Select("id", "user_id").
		Where("tenant_id = ? AND id = ?", tenantID, accountID).
		Where(ownerClause, ownerArgs...).
		Take(&row)
	if errors.Is(result.Error, gorm.ErrRecordNotFound) {
		return nil, application.ErrNotFound
	}
	if result.Error != nil {
		return nil, fmt.Errorf("load account management scope target: %w", result.Error)
	}
	if row.UserID == nil || strings.TrimSpace(*row.UserID) == "" {
		return nil, nil
	}
	return repository.UserScopeOrgUnitIDs(ctx, tenantID, strings.TrimSpace(*row.UserID))
}

// managementUserAccountIDs 列出用户下的全部账号 ID，供停用/删除时逐个执行完整撤销。
func managementUserAccountIDs(transaction *gorm.DB, tenantID, userID string) ([]string, error) {
	var accountIDs []string
	if err := transaction.Model(&accountModel{}).
		Where("tenant_id = ? AND user_id = ?", tenantID, userID).
		Pluck("id", &accountIDs).Error; err != nil {
		return nil, fmt.Errorf("list user accounts for revocation: %w", err)
	}
	return accountIDs, nil
}

func toAccountWithFallbackName(model accountModel) domain.Account {
	account := toDomainAccount(model)
	if account.AccountName == "" {
		account.AccountName = account.ID
	}
	return account
}

// excludeBootstrapUser 在计数与分页之前把部署初始化的管理员从所有管理列表中隐藏，
// 保证总数、搜索与导出的一致性。
func excludeBootstrapUser(database *gorm.DB, identity bootstrapadmin.Identity, initialized bool) *gorm.DB {
	if !initialized {
		return database
	}
	return database.Where("iam_user.id <> ?", identity.UserID)
}

// excludeBootstrapAccount 隐藏部署登录账号以及仍与受保护用户关联的账号。账号行保留在
// 数据库中，认证与审计完整性不受影响。
func excludeBootstrapAccount(database *gorm.DB, identity bootstrapadmin.Identity, initialized bool) *gorm.DB {
	if !initialized {
		return database
	}
	return database.
		Where("iam_account.id <> ?", identity.AccountID).
		Where("(iam_account.user_id IS NULL OR iam_account.user_id <> ?)", identity.UserID)
}

// excludeBootstrapMembership 把受保护用户的任职关系从任职模块中隐藏。
func excludeBootstrapMembership(database *gorm.DB, identity bootstrapadmin.Identity, initialized bool) *gorm.DB {
	if !initialized {
		return database
	}
	return database.Where("m.user_id <> ?", identity.UserID)
}

// membershipUpdateViolates 阻止会把受保护用户任职停用、过期、转移或改派的人员异动式
// 编辑；无害的元数据更新保持放行。
func membershipUpdateViolates(identity bootstrapadmin.Identity, existing membershipModel, input application.MembershipUpdateInput) bool {
	if !identity.ProtectsUser(existing.UserID) && !identity.ProtectsUser(input.UserID) {
		return false
	}
	if strings.TrimSpace(input.UserID) != existing.UserID {
		return true
	}
	if input.Status != nil && *input.Status != domain.StatusActive {
		return true
	}
	if input.EffectiveTo != nil {
		return true
	}
	return input.OrgUnitID != existing.OrgUnitID ||
		input.PositionID != existing.PositionID ||
		input.MembershipType != existing.MembershipType
}

// organizationSubtreeHoldsProtectedIdentity 报告删除该子树是否会级联影响受保护管理员的
// 活跃任职或主组织快捷引用。
func organizationSubtreeHoldsProtectedIdentity(ctx context.Context, database *gorm.DB, tenantID, userID, path string) (bool, error) {
	var membershipCount int64
	err := protectedMembershipInOrganizationSubtreeQuery(database.WithContext(ctx), tenantID, userID, path).Count(&membershipCount).Error
	if err != nil {
		return false, fmt.Errorf("check protected membership in organization subtree: %w", err)
	}
	if membershipCount > 0 {
		return true, nil
	}
	var primaryCount int64
	err = protectedPrimaryOrganizationInSubtreeQuery(database.WithContext(ctx), tenantID, userID, path).Count(&primaryCount).Error
	if err != nil {
		return false, fmt.Errorf("check protected primary organization in subtree: %w", err)
	}
	return primaryCount > 0, nil
}

func protectedMembershipInOrganizationSubtreeQuery(database *gorm.DB, tenantID, userID, path string) *gorm.DB {
	return database.Table("iam_membership AS membership").
		Joins("JOIN iam_org_unit AS organization ON organization.id = membership.org_unit_id AND organization.tenant_id = membership.tenant_id").
		Where("membership.tenant_id = ? AND membership.user_id = ? AND membership.status = ?", tenantID, userID, domain.StatusActive).
		Where("organization.tenant_id = ? AND organization.path LIKE ?", tenantID, path+"%")
}

func protectedPrimaryOrganizationInSubtreeQuery(database *gorm.DB, tenantID, userID, path string) *gorm.DB {
	return database.Table("iam_user AS user").
		Joins("JOIN iam_org_unit AS organization ON organization.id = user.primary_org_id AND organization.tenant_id = user.tenant_id").
		Where("user.tenant_id = ? AND user.id = ? AND user.deleted_at IS NULL", tenantID, userID).
		Where("organization.path LIKE ?", path+"%")
}

// positionHoldsProtectedIdentity 报告删除该岗位是否会停用受保护管理员的活跃任职。
func positionHoldsProtectedIdentity(ctx context.Context, database *gorm.DB, tenantID, userID, positionID string) (bool, error) {
	var count int64
	err := positionMembershipQuery(database.WithContext(ctx), tenantID, userID, positionID).Count(&count).Error
	if err != nil {
		return false, fmt.Errorf("check protected membership on position: %w", err)
	}
	return count > 0, nil
}

func positionMembershipQuery(database *gorm.DB, tenantID, userID, positionID string) *gorm.DB {
	return database.Table("iam_membership").
		Where("tenant_id = ? AND user_id = ? AND position_id = ? AND status = ?", tenantID, userID, positionID, domain.StatusActive)
}

func mapWriteError(err error, operation string) error {
	if errors.Is(err, gorm.ErrDuplicatedKey) {
		return application.ErrConflict
	}
	return fmt.Errorf("%s: %w", operation, err)
}

// 在应用层筛选保持显式的同时，借助该编译期检查保留 strings 导入。
