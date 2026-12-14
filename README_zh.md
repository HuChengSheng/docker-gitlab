# GitLab 社区版 双架构镜像

[README](README.md) | [中文文档](README_zh.md)

这里以 **19.5.10** 为例。Docker 会根据 Linux 主机选择 AMD64 或 ARM64 镜像。部署时使用完整版本号，先确认要维护的系列。

已发布版本包括 [19.6.3](https://github.com/HuChengSheng/docker-gitlab/releases/tag/19.6.3) · [19.5.10](https://github.com/HuChengSheng/docker-gitlab/releases/tag/19.5.10) · [19.4.12](https://github.com/HuChengSheng/docker-gitlab/releases/tag/19.4.12)。

```sh
docker pull huchengsheng/gitlab:19.5.10
# 也可以从 GitHub Container Registry 拉取
docker pull ghcr.io/huchengsheng/gitlab:19.5.10
```

## 选择版本

历史镜像 `19.5.10` 不含 [19.5 分支](https://github.com/HuChengSheng/docker-gitlab/tree/19.5) 在 [PR #3](https://github.com/HuChengSheng/docker-gitlab/pull/3) 中合入的首次启动密钥、备份文件名和 Compose 配置修复。新建实例时请先在独立卷上演练启动。若 Gitaly 在初始化阶段反复重启，请检查 GitLab Shell 密钥及链接，保留原有密钥和数据卷。

## 启动实例

1. 下载与目标系列对应的 [Compose 文件](https://github.com/HuChengSheng/docker-gitlab/blob/19.5/docker-compose.yml)。示例使用独立的 PostgreSQL 和 Redis。请更换示例口令，并让数据库服务与 GitLab 的用户名、密码和库名保持一致。
2. 配置 `GITLAB_HOST`、端口和初始管理员密码。首次部署时按[密钥说明](README.md)为各个 `GITLAB_SECRETS_*` 设置独立随机值，妥善备份。迁移实例时沿用原密钥。
3. 在 Compose 文件所在目录执行以下命令。先检查输出的 GitLab、PostgreSQL 和 Redis 镜像是否符合预期。

```sh
export GITLAB_IMAGE_VERSION=19.5.10
docker compose config --images
docker compose up -d
docker compose ps
docker compose exec -T gitlab curl -fsS 'http://127.0.0.1/-/readiness?all=1'
```

示例默认通过主机的 10080 端口访问网页，10022 端口用于 SSH。初始化需要时间。若登录页无法访问，可运行 `docker compose logs --tail 100 gitlab`，同时检查数据库、Redis、Gitaly 和 Sidekiq。

## 持久化与升级

- 将 GitLab 数据挂载到 `/home/git/data`。数据库和 Redis 分别使用独立卷。生产环境需要另外配置 TLS、访问控制和异地备份。
- 使用 `docker compose run --rm gitlab app:rake gitlab:backup:create` 创建备份。另行保存配置与密钥，在隔离环境使用相同版本验证恢复。检查登录、项目仓库和后台任务后再升级。
- GitLab 19 使用 PostgreSQL 17 或 18。新建卷和升级旧数据库是两种操作。不要把旧数据卷直接挂到另一个数据库主版本。部分 Swarm、Keycloak 和 Registry 示例需要显式设置 `GITLAB_POSTGRESQL_IMAGE`。
- 从 19.4 升到 19.6 需要先升级至 19.5 的最新补丁，等待后台迁移全部完成。其他版本请查阅[官方升级路径](https://docs.gitlab.com/update/upgrade_paths/)和[后台迁移指南](https://docs.gitlab.com/update/background_migrations/)。

[完整配置参考](README.md) · [部署说明](DOCKERHUB.md) · [发布检查](maintenance/RELEASE.md)
