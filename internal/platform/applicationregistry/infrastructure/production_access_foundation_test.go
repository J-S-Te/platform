package infrastructure

import (
	"context"
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/J-S-Te/Basic-Platform/internal/platform/applicationregistry/application"
)

type foundationAccessImageRunner struct {
	metabaseImage string
	refs          []string
	metabaseID    string
	missing       bool
	mysqlRefs     []string
	mysqlID       string
}

// Run 模拟本机Docker引擎可用，不执行真实容器变更。
// 参数：其余参数为原生命令边界，在本用例不产生外部副作用。
// 返回值：无错误，镜像内容由RunOutput单独核验。
func (r *foundationAccessImageRunner) Run(context.Context, string, []string, string, ...string) error {
	return nil
}

// RunOutput 提供受审数析拓扑与逐个镜像的真实协议形状。
// 参数：args为Compose或Docker镜像只读查询参数。
// 返回值：拓扑或RepoDigests；缺失镜像显式报错。
func (r *foundationAccessImageRunner) RunOutput(_ context.Context, _ string, _ []string, _ string, args ...string) ([]byte, error) {
	if containsString(args, "--services") {
		return []byte("data-analysis-api\ndata-analysis-metabase\ndata-analysis-metabase-init\ndata-analysis-migrate\n"), nil
	}
	if containsString(args, "{{.Id}}") {
		image := args[len(args)-1]
		switch image {
		case r.metabaseImage:
			return []byte(strings.TrimSpace(r.metabaseID) + "\n"), nil
		case "mysql:8.4":
			return []byte(strings.TrimSpace(r.mysqlID) + "\n"), nil
		default:
			return []byte("sha256:" + strings.Repeat("0", 64) + "\n"), nil
		}
	}
	if len(args) > 1 && args[0] == "image" {
		image := args[len(args)-1]
		if image == r.metabaseImage {
			if r.missing {
				return nil, errors.New("image absent")
			}
			return json.Marshal(r.refs)
		}
		if image == "mysql:8.4" {
			if r.mysqlRefs != nil {
				return json.Marshal(r.mysqlRefs)
			}
			return json.Marshal([]string{"mysql@sha256:" + strings.Repeat("c", 64)})
		}
		return json.Marshal([]string{"example/analysis@sha256:" + strings.Repeat("a", 64)})
	}
	services := map[string]any{}
	for _, name := range []string{"data-analysis-api", "data-analysis-migrate"} {
		services[name] = map[string]string{"image": "example/analysis@sha256:" + strings.Repeat("a", 64)}
	}
	services["data-analysis-metabase"] = map[string]string{"image": r.metabaseImage}
	services["data-analysis-metabase-init"] = map[string]string{"image": "mysql:8.4"}
	return json.Marshal(map[string]any{"services": services})
}

// foundationImageFixture 构造与受审数析清单一致的独立镜像检查器。
// 参数：t为测试上下文，runner提供Docker协议边界。
// 返回值：生产Agent读取器；不连接真实Docker或数据库。
func foundationImageFixture(t *testing.T, runner *foundationAccessImageRunner) *ProductionComposeSubsystemProvisioner {
	t.Helper()
	target, _ := runtimeLicenseFixture(t)
	target.config.Profile.Manifest.Application.Code = "data_analysis"
	target.config.Profile.Manifest.Compose.RuntimeServices = []string{"data-analysis-api", "data-analysis-metabase"}
	target.config.Profile.Manifest.Compose.InitializationServices = []string{"data-analysis-metabase-init"}
	target.config.Profile.Manifest.Compose.MigrateService = "data-analysis-migrate"
	target.config.DockerBinary = "docker"
	target.runner = runner
	return &ProductionComposeSubsystemProvisioner{enabled: true,
		targets: map[string]*productionComposeTarget{productionSubsystemTargetKey("data_analysis", "prod"): target}}
}

// TestReviewedFoundationImagesResolveImmutableIdentities 覆盖固定基础镜像的真实digest核验。
// 参数：t为本地只读协议测试上下文。
// 返回值：无；来源、版本、摘要或可用性不满足时不能报告就绪。
func TestReviewedFoundationImagesResolveImmutableIdentities(t *testing.T) {
	valid := "metabase/metabase@sha256:" + strings.Repeat("b", 64)
	for _, scenario := range []string{"present", "alias", "mysql_alias", "missing", "foreign", "nested_alias", "nested_docker_alias", "ambiguous", "mutable"} {
		t.Run(scenario, func(t *testing.T) {
			runner := &foundationAccessImageRunner{metabaseImage: "metabase/metabase:v0.53.7", refs: []string{valid}}
			switch scenario {
			case "alias":
				runner.refs = []string{"docker.io/" + valid, valid}
			case "mysql_alias":
				runner.mysqlRefs = []string{"docker.io/library/mysql@sha256:" + strings.Repeat("c", 64)}
			case "missing":
				runner.missing = true
			case "foreign":
				runner.refs = []string{"other/metabase@sha256:" + strings.Repeat("b", 64)}
			case "nested_alias":
				runner.refs = []string{"library/" + valid}
			case "nested_docker_alias":
				runner.refs = []string{"docker.io/library/" + valid}
			case "ambiguous":
				runner.refs = append(runner.refs, "metabase/metabase@sha256:"+strings.Repeat("d", 64))
			case "mutable":
				runner.metabaseImage = "metabase/metabase:latest"
			}
			p := foundationImageFixture(t, runner)
			images, err := p.SubsystemImageReadiness(context.Background(), "data_analysis", "prod")
			if scenario == "foreign" || scenario == "nested_alias" || scenario == "nested_docker_alias" || scenario == "ambiguous" || scenario == "mutable" {
				if err == nil {
					t.Fatal("unreviewed or unbound foundation identity accepted")
				}
				return
			}
			if err != nil || len(images) != 4 {
				t.Fatalf("reviewed foundation inventory: %v %v", images, err)
			}
			for _, item := range images {
				if item.ServiceID == "data-analysis-metabase" && scenario == "missing" {
					if item.Present {
						t.Fatal("missing foundation reported as present")
					}
					continue
				}
				if !item.Present || !isImmutableProductionImageReference(item.ImageDigest) {
					t.Fatalf("readiness lacks verified immutable identity: %#v", item)
				}
			}
		})
	}
}

// TestFoundationDigestChangesInvalidateCandidateIdentity 确保同标签不同内容能使候选身份改变。
// 参数：t为镜像摘要变更的独立测试上下文。
// 返回值：无；新摘要不得复用旧候选内容。
func TestFoundationDigestChangesInvalidateCandidateIdentity(t *testing.T) {
	runner := &foundationAccessImageRunner{metabaseImage: "metabase/metabase:v0.53.7",
		refs: []string{"metabase/metabase@sha256:" + strings.Repeat("b", 64)}}
	p := foundationImageFixture(t, runner)
	first, err := p.SubsystemImageReadiness(context.Background(), "data_analysis", "prod")
	if err != nil {
		t.Fatal(err)
	}
	runner.refs = []string{"metabase/metabase@sha256:" + strings.Repeat("d", 64)}
	second, err := p.SubsystemImageReadiness(context.Background(), "data_analysis", "prod")
	if err != nil {
		t.Fatal(err)
	}
	var before, after application.SubsystemImageReadiness
	for _, image := range first {
		if image.ServiceID == "data-analysis-metabase" {
			before = image
		}
	}
	for _, image := range second {
		if image.ServiceID == "data-analysis-metabase" {
			after = image
		}
	}
	if before.ImageDigest == after.ImageDigest {
		t.Fatal("foundation content changed without candidate identity change")
	}
}

// foundationCommonImageTags 与 deploy-import.sh 中 common 分支的固定镜像顺序一致。
const foundationCommonImageTags = "mysql:8.4,quay.io/keycloak/keycloak:26.2,temporalio/auto-setup:1.29.7,metabase/metabase:v0.53.7,prom/prometheus:v3.5.0,prom/node-exporter:v1.9.1,registry:2.8.3,tecnativa/docker-socket-proxy:v0.5.0,uip-package/file-gateway:test"

// foundationCommonImageIDs 按公共镜像包顺序构造配置摘要清单。
// 参数：mysqlID/metabaseID为对应镜像的配置摘要。
// 返回值：逗号分隔的九个摘要。
func foundationCommonImageIDs(mysqlID, metabaseID string) string {
	ids := make([]string, legacyCommonImageCount)
	for index := range ids {
		ids[index] = "sha256:" + strings.Repeat("0", 64)
	}
	ids[0] = mysqlID
	ids[3] = metabaseID
	return strings.Join(ids, ",")
}

// writeCommonFoundationRecord 在部署根写入公共镜像包导入记录。
// 参数：t为测试上下文，p为待测读取器，record为记录正文。
// 返回值：无；写入失败直接终止用例。
func writeCommonFoundationRecord(t *testing.T, p *ProductionComposeSubsystemProvisioner, record string) {
	t.Helper()
	target := p.targets[productionSubsystemTargetKey("data_analysis", "prod")]
	manifests := filepath.Join(target.config.DeployRoot, "manifests")
	if err := os.MkdirAll(manifests, 0700); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(manifests, "common.latest"), []byte("common-test.imported\n"), 0600); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(manifests, "common-test.imported"), []byte(record), 0600); err != nil {
		t.Fatal(err)
	}
}

// foundationImageByService 按服务ID取镜像事实。
func foundationImageByService(images []application.SubsystemImageReadiness, service string) (application.SubsystemImageReadiness, bool) {
	for _, image := range images {
		if image.ServiceID == service {
			return image, true
		}
	}
	return application.SubsystemImageReadiness{}, false
}

// TestOfflineLoadedFoundationImagesUseImportedConfigDigest 覆盖离线docker load后RepoDigests为空的基础镜像：
// 只要本机镜像Id与公共镜像包导入记录中的配置摘要一致，就应给出不可变身份而不是让整批镜像“未验证”。
func TestOfflineLoadedFoundationImagesUseImportedConfigDigest(t *testing.T) {
	metabaseID := "sha256:" + strings.Repeat("1", 64)
	mysqlID := "sha256:" + strings.Repeat("2", 64)
	runner := &foundationAccessImageRunner{metabaseImage: "metabase/metabase:v0.53.7", refs: []string{}, metabaseID: metabaseID, mysqlRefs: []string{}, mysqlID: mysqlID}
	p := foundationImageFixture(t, runner)
	writeCommonFoundationRecord(t, p, "COMPONENT=common\nVERSION=test\nIMAGES="+foundationCommonImageTags+"\nSOURCE_IMAGE_IDS="+foundationCommonImageIDs(mysqlID, metabaseID)+"\n")
	images, err := p.SubsystemImageReadiness(context.Background(), "data_analysis", "prod")
	if err != nil {
		t.Fatal(err)
	}
	metabase, ok := foundationImageByService(images, "data-analysis-metabase")
	if !ok || !metabase.Present || metabase.ImageDigest != "metabase/metabase@"+metabaseID {
		t.Fatalf("metabase identity: %#v", metabase)
	}
	mysql, ok := foundationImageByService(images, "data-analysis-metabase-init")
	if !ok || !mysql.Present || mysql.ImageDigest != "mysql@"+mysqlID {
		t.Fatalf("mysql identity: %#v", mysql)
	}
	for _, image := range images {
		if !image.Present || !isImmutableProductionImageReference(image.ImageDigest) {
			t.Fatalf("readiness lacks immutable identity: %#v", image)
		}
	}
}

// TestLegacyCommonImportRecordResolvesFoundationDigest 兼容未写入IMAGES的旧记录：顺序由导入器固定。
func TestLegacyCommonImportRecordResolvesFoundationDigest(t *testing.T) {
	metabaseID := "sha256:" + strings.Repeat("3", 64)
	mysqlID := "sha256:" + strings.Repeat("4", 64)
	runner := &foundationAccessImageRunner{metabaseImage: "metabase/metabase:v0.53.7", refs: []string{}, metabaseID: metabaseID, mysqlRefs: []string{}, mysqlID: mysqlID}
	p := foundationImageFixture(t, runner)
	writeCommonFoundationRecord(t, p, "COMPONENT=common\nVERSION=test\nSOURCE_IMAGE_IDS="+foundationCommonImageIDs(mysqlID, metabaseID)+"\n")
	images, err := p.SubsystemImageReadiness(context.Background(), "data_analysis", "prod")
	if err != nil {
		t.Fatal(err)
	}
	metabase, _ := foundationImageByService(images, "data-analysis-metabase")
	if !metabase.Present || metabase.ImageDigest != "metabase/metabase@"+metabaseID {
		t.Fatalf("legacy metabase identity: %#v", metabase)
	}
}

// TestOfflineFoundationImageContentMismatchFailsClosed 本机镜像内容与导入记录不一致时必须失败关闭。
func TestOfflineFoundationImageContentMismatchFailsClosed(t *testing.T) {
	metabaseID := "sha256:" + strings.Repeat("5", 64)
	mysqlID := "sha256:" + strings.Repeat("6", 64)
	runner := &foundationAccessImageRunner{metabaseImage: "metabase/metabase:v0.53.7", refs: []string{}, metabaseID: "sha256:" + strings.Repeat("7", 64), mysqlRefs: []string{}, mysqlID: mysqlID}
	p := foundationImageFixture(t, runner)
	writeCommonFoundationRecord(t, p, "COMPONENT=common\nVERSION=test\nIMAGES="+foundationCommonImageTags+"\nSOURCE_IMAGE_IDS="+foundationCommonImageIDs(mysqlID, metabaseID)+"\n")
	if _, err := p.SubsystemImageReadiness(context.Background(), "data_analysis", "prod"); err == nil {
		t.Fatal("mismatched offline foundation image accepted")
	}
}

// TestAmbiguousFoundationDigestsAreNotMaskedByImportRecord 同仓库多个RepoDigest属于歧义，不能用导入记录绕过。
func TestAmbiguousFoundationDigestsAreNotMaskedByImportRecord(t *testing.T) {
	metabaseID := "sha256:" + strings.Repeat("8", 64)
	mysqlID := "sha256:" + strings.Repeat("9", 64)
	runner := &foundationAccessImageRunner{metabaseImage: "metabase/metabase:v0.53.7",
		refs:       []string{"metabase/metabase@sha256:" + strings.Repeat("a", 64), "metabase/metabase@sha256:" + strings.Repeat("b", 64)},
		metabaseID: metabaseID, mysqlRefs: []string{}, mysqlID: mysqlID}
	p := foundationImageFixture(t, runner)
	writeCommonFoundationRecord(t, p, "COMPONENT=common\nVERSION=test\nIMAGES="+foundationCommonImageTags+"\nSOURCE_IMAGE_IDS="+foundationCommonImageIDs(mysqlID, metabaseID)+"\n")
	if _, err := p.SubsystemImageReadiness(context.Background(), "data_analysis", "prod"); err == nil {
		t.Fatal("ambiguous repository digests masked by import record")
	}
}
