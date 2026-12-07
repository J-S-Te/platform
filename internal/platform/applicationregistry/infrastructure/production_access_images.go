package infrastructure

import (
	"context"
	"encoding/json"
	"os"
	"path/filepath"
	"slices"
	"strings"

	"github.com/J-S-Te/Basic-Platform/internal/platform/applicationregistry/application"
)

type productionAccessImageOutput func(context.Context, string, []string, string, ...string) ([]byte, error)

// SubsystemImageReadiness 读取受审拓扑并返回经过本机核验的不可变镜像身份。
// 参数：ctx为读取上下文，app/env为已受控登记的应用与环境。
// 返回值：逐服务镜像事实；业务引用、基础镜像来源或Docker不可核验时失败关闭。
func (p *ProductionComposeSubsystemProvisioner) SubsystemImageReadiness(ctx context.Context, app, env string) ([]application.SubsystemImageReadiness, error) {
	original, err := p.target(app, env)
	if err != nil {
		return nil, err
	}
	// Read-only inventory must not change the target cached by a concurrent deployment.
	target := &productionComposeTarget{config: original.config, runner: original.runner}
	if err = target.validateEnabledServices(ctx); err != nil {
		return nil, err
	}
	outputRunner, ok := target.runner.(interface {
		RunOutput(context.Context, string, []string, string, ...string) ([]byte, error)
	})
	if !ok {
		return nil, application.ErrRuntimeLicenseDockerUnavailable
	}
	if err = target.runner.Run(ctx, target.config.DeployRoot, os.Environ(), target.config.DockerBinary, "version", "--format", "{{.Server.Version}}"); err != nil {
		return nil, application.ErrRuntimeLicenseDockerUnavailable
	}
	raw, err := target.runComposeOutput(ctx, "config", "--format", "json")
	if err != nil {
		return nil, application.ErrRuntimeLicenseDockerUnavailable
	}
	// Resolved configuration can contain secrets. Keep it in memory, expose images only.
	var config struct {
		Services map[string]struct {
			Image string `json:"image"`
		} `json:"services"`
	}
	if json.Unmarshal(raw, &config) != nil {
		return nil, application.ErrValidation
	}
	services := append([]string{}, target.selectedRuntimeServices()...)
	services = append(services, target.config.Profile.Manifest.Compose.InitializationServices...)
	services = append(services, target.config.Profile.Manifest.Compose.MigrateService, target.config.Profile.Manifest.Compose.CatalogSyncService)
	slices.Sort(services)
	services = slices.Compact(services)
	images := []application.SubsystemImageReadiness{}
	for _, service := range services {
		if service == "" {
			continue
		}
		image := strings.TrimSpace(config.Services[service].Image)
		found, inspectErr := target.accessImageIdentity(ctx, outputRunner.RunOutput, app, service, image)
		if inspectErr != nil {
			return nil, inspectErr
		}
		images = append(images, found)
	}
	if len(images) == 0 {
		return nil, application.ErrValidation
	}
	return images, nil
}

// accessImageIdentity 以Docker实际摘要核验业务镜像及明确受审的基础镜像。
// 参数：ctx为读取上下文，read为只读Docker接口，app/service/image为清单中的精确引用。
// 返回值：存在性与不可变身份；基础镜像摘要缺失、错库或歧义时返回错误。
func (target *productionComposeTarget) accessImageIdentity(ctx context.Context, read productionAccessImageOutput, app, service, image string) (application.SubsystemImageReadiness, error) {
	result := application.SubsystemImageReadiness{ServiceID: service, ImageDigest: image}
	repository := reviewedFoundationRepository(app, service, image)
	if !isImmutableProductionImageReference(image) && repository == "" {
		return result, provisioningError("selected service requires immutable release image: " + service)
	}
	raw, err := read(ctx, target.config.DeployRoot, os.Environ(), target.config.DockerBinary,
		"image", "inspect", "--format", "{{json .RepoDigests}}", image)
	if err != nil {
		return result, nil
	}
	var refs []string
	if json.Unmarshal(raw, &refs) != nil {
		return result, application.ErrValidation
	}
	if repository != "" {
		candidates := foundationDigestCandidates(repository, refs)
		if len(candidates) == 1 {
			result.ImageDigest = candidates[0]
			result.Present = true
			return result, nil
		}
		if len(candidates) > 1 {
			return result, provisioningError("reviewed foundation image has no unique verified repository digest")
		}
		// 离线介质通过 docker load 导入的基础镜像没有 RepoDigests。此时改用公共镜像包
		// 导入记录中的配置摘要核验本机内容：该摘要来自已签名介质并在导入时与镜像 Id 比对过，
		// 因此仍能给出内容不可变的身份，而不是因为没有 RepoDigests 就拒绝整批镜像。
		digest, importErr := target.importedCommonImageDigest(image)
		if importErr != nil {
			return result, provisioningError("reviewed foundation image has no unique verified repository digest: " + importErr.Error())
		}
		actual, inspectErr := read(ctx, target.config.DeployRoot, os.Environ(), target.config.DockerBinary,
			"image", "inspect", "--format", "{{.Id}}", image)
		if inspectErr != nil {
			return result, nil
		}
		if strings.ToLower(strings.TrimSpace(string(actual))) != digest {
			return result, provisioningError("offline imported foundation image content does not match the signed delivery manifest")
		}
		result.ImageDigest = repository + "@" + digest
		result.Present = true
		return result, nil
	}
	for _, ref := range refs {
		if strings.HasSuffix(ref, image[strings.LastIndex(image, "@"):]) {
			result.Present = true
			break
		}
	}
	return result, nil
}

// reviewedFoundationRepository 限定受审Compose中明确固定版本的基础服务。
// 参数：app/service/image为应用、基础服务及完整声明引用。
// 返回值：允许核验的官方仓库；其他引用返回空，不接受任意业务tag。
func reviewedFoundationRepository(app, service, image string) string {
	if app != "data_analysis" {
		return ""
	}
	switch {
	case service == "data-analysis-metabase" && image == "metabase/metabase:v0.53.7":
		return "metabase/metabase"
	case service == "data-analysis-metabase-init" && image == "mysql:8.4":
		return "mysql"
	default:
		return ""
	}
}

// legacyCommonImageIndex 兼容未写入 IMAGES 的旧导入记录：公共镜像包内镜像顺序由
// deploy-import.sh 的 common 分支固定，记录里的 SOURCE_IMAGE_IDS 与之一一对应。
// 该顺序或数量变化时必须同步修改这里；无法确认时宁可失败关闭，也不猜测摘要归属。
var legacyCommonImageIndex = map[string]int{
	"mysql:8.4":                 0,
	"metabase/metabase:v0.53.7": 3,
}

const legacyCommonImageCount = 9

// importedCommonImageDigest 从公共镜像包导入记录确认基础镜像的配置摘要。
// 参数：image为受审基础服务的精确引用。
// 返回值：记录中经受签名介质校验的配置摘要；记录缺失、歧义或摘要非法时失败关闭。
func (target *productionComposeTarget) importedCommonImageDigest(image string) (string, error) {
	manifests := filepath.Join(target.config.DeployRoot, "manifests")
	name, err := commonImportRecordName(manifests)
	if err != nil {
		return "", err
	}
	content, err := os.ReadFile(filepath.Join(manifests, name))
	if err != nil {
		return "", err
	}
	values := parseEnvironmentValues(string(content))
	ids := splitCommaList(values["SOURCE_IMAGE_IDS"])
	if len(ids) == 0 {
		return "", provisioningError("common image import record has no source config digests")
	}
	index := -1
	if tags := splitCommaList(values["IMAGES"]); len(tags) > 0 {
		if len(tags) != len(ids) {
			return "", provisioningError("common image import record tags do not match source config digests")
		}
		for position, tag := range tags {
			if tag != image {
				continue
			}
			if index >= 0 {
				return "", provisioningError("common image import record lists the image more than once")
			}
			index = position
		}
	} else {
		position, ok := legacyCommonImageIndex[image]
		if !ok || len(ids) != legacyCommonImageCount {
			return "", provisioningError("common image import record cannot map the image without tags")
		}
		index = position
	}
	if index < 0 {
		return "", provisioningError("foundation image is not part of the imported common package")
	}
	digest := strings.ToLower(strings.TrimSpace(ids[index]))
	if !isImageConfigDigest(digest) {
		return "", provisioningError("common image import record has an invalid config digest")
	}
	return digest, nil
}

// commonImportRecordName 选择当前生效的公共镜像包导入记录。
// 参数：manifests为部署根下的导入记录目录。
// 返回值：记录文件名；指针缺失时仅接受唯一的公共记录，歧义即失败关闭。
func commonImportRecordName(manifests string) (string, error) {
	if entry, err := os.ReadFile(filepath.Join(manifests, "common.latest")); err == nil {
		name := strings.TrimSpace(string(entry))
		if name == "" || filepath.Base(name) != name || !strings.HasSuffix(name, ".imported") {
			return "", provisioningError("common image import pointer is invalid")
		}
		return name, nil
	} else if !os.IsNotExist(err) {
		return "", err
	}
	entries, err := os.ReadDir(manifests)
	if err != nil {
		return "", err
	}
	candidates := []string{}
	for _, entry := range entries {
		name := entry.Name()
		if entry.IsDir() || !strings.HasPrefix(name, "common-") || !strings.HasSuffix(name, ".imported") {
			continue
		}
		candidates = append(candidates, name)
	}
	if len(candidates) != 1 {
		return "", provisioningError("common image import record is ambiguous or missing")
	}
	return candidates[0], nil
}

// foundationDigestCandidates 收敛同仓库唯一内容身份。
// 参数：repository为受审官方仓库，refs为Docker实际返回的引用。
// 返回值：同源摘要列表；调用方按数量决定接受、回退或失败关闭。
func foundationDigestCandidates(repository string, refs []string) []string {
	verified := map[string]bool{}
	for _, ref := range refs {
		if !isImmutableProductionImageReference(ref) {
			continue
		}
		name, digest, _ := strings.Cut(ref, "@")
		name = strings.TrimPrefix(name, "docker.io/")
		if repository == "mysql" {
			name = strings.TrimPrefix(name, "library/")
		}
		if name == repository {
			verified[repository+"@"+digest] = true
		}
	}
	out := make([]string, 0, len(verified))
	for ref := range verified {
		out = append(out, ref)
	}
	slices.Sort(out)
	return out
}

// verifiedFoundationDigest 将实际本机RepoDigests收敛到同仓库唯一内容身份。
// 参数：repository为受审官方仓库，refs为Docker实际返回的引用。
// 返回值：规范不可变引用；无同源摘要、非法摘要或多内容歧义时失败关闭。
func verifiedFoundationDigest(repository string, refs []string) (string, error) {
	candidates := foundationDigestCandidates(repository, refs)
	if len(candidates) != 1 {
		return "", provisioningError("reviewed foundation image has no unique verified repository digest")
	}
	return candidates[0], nil
}

// isImageConfigDigest 判断Docker镜像配置摘要形状。
// 参数：value为待校验文本。
// 返回值：shape为sha256:加64位小写十六进制时为true。
func isImageConfigDigest(value string) bool {
	const prefix = "sha256:"
	if !strings.HasPrefix(value, prefix) || len(value) != len(prefix)+64 {
		return false
	}
	for _, character := range value[len(prefix):] {
		if !(character >= '0' && character <= '9' || character >= 'a' && character <= 'f') {
			return false
		}
	}
	return true
}

// splitCommaList 拆分逗号分隔的镜像/摘要清单，忽略空项。
// 参数：value为原始文本。
// 返回值：裁剪后的非空项。
func splitCommaList(value string) []string {
	out := []string{}
	for _, item := range strings.Split(value, ",") {
		item = strings.TrimSpace(item)
		if item != "" {
			out = append(out, item)
		}
	}
	return out
}
