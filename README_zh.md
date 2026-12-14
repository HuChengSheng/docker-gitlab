# 适用于 AMD64 和 ARM64 的 GitLab 社区版镜像

[README](README.md) | [中文文档](README_zh.md)

[发布检查清单](maintenance/RELEASE.md) · 已发布版本 [19.6.3](https://github.com/HuChengSheng/docker-gitlab/releases/tag/19.6.3) · [19.5.10](https://github.com/HuChengSheng/docker-gitlab/releases/tag/19.5.10) · [19.4.12](https://github.com/HuChengSheng/docker-gitlab/releases/tag/19.4.12)

已发布的 `19.6.3` 镜像尚未包含 [PR #4](https://github.com/HuChengSheng/docker-gitlab/pull/4) 中对首次启动时 Shell 密钥处理、备份和 Compose 设置的改进。这些改动已合入 [19.6 分支](https://github.com/HuChengSheng/docker-gitlab/tree/19.6)，将在后续通过验证的补丁版本中发布。

同一个 Docker 镜像标签可在 x86-64 和 ARM64 Linux 主机上运行 GitLab CE。本项目基于 `sameersbn/docker-gitlab`，保留了 `/home/git/data` 数据卷、原有环境变量及 `app:start` 入口。PostgreSQL 和 Redis 分别作为独立服务运行。[Docker Hub](https://hub.docker.com/r/huchengsheng/gitlab) · [快速开始](#快速开始)

```sh
docker pull huchengsheng/gitlab:19.6.3
```

## 已发布的镜像

| 维护系列 | 已验证的补丁标签 |
| --- | --- |
| `19.6` | `19.6.3` |
| `19.5` | `19.5.10` |
| `19.4` | `19.4.12` |

**从 19.4 升级到 19.6 必须先经过 19.5。** 请先升级到 `19.5.10`，等待后台迁移完成后再升级到 `19.6.3`。[升级指南](DOCKERHUB.md) · [GitLab 升级路径](https://docs.gitlab.com/update/upgrade_paths/)

GitHub Actions 在原生 AMD64 和 ARM64 运行器上分别构建每个补丁版本，检查应用能否正常启动后再发布多架构标签。[构建和发布工作流](https://github.com/HuChengSheng/docker-gitlab/actions/workflows/publish.yml)

## 目录

- [简介](#简介)
    - [更新日志](Changelog.md)
- [参与贡献](#参与贡献)
- [团队](#团队)
- [问题反馈](#问题反馈)
- [公告](https://github.com/sameersbn/docker-gitlab/issues/39)
- [前置条件](#前置条件)
- [安装](#安装)
- [快速开始](#快速开始)
- [配置](#配置)
    - [数据存储](#数据存储)
    - [数据库](#数据库)
        - [PostgreSQL（推荐）](#postgresql)
            - [外部 PostgreSQL 服务器](#外部-postgresql-服务器)
            - [连接 PostgreSQL 容器](#连接-postgresql-容器)
            - [升级 PostgreSQL](#升级-postgresql)
    - [Redis](#redis)
        - [内置 Redis 服务器](#内置-redis-服务器)
        - [外部 Redis 服务器](#外部-redis-服务器)
        - [连接 Redis 容器](#连接-redis-容器)
    - [邮件](#邮件)
        - [通过邮件回复](#通过邮件回复)
    - [SSL](#ssl)
        - [生成自签名证书](#生成自签名证书)
        - [加强服务器安全性](#加强服务器安全性)
        - [安装 SSL 证书](#安装-ssl-证书)
        - [启用 HTTPS](#启用-https)
        - [配置 HSTS](#配置-hsts)
        - [在负载均衡器后使用 HTTPS](#在负载均衡器后使用-https)
        - [让客户端信任服务器](#让客户端信任服务器)
        - [安装受信任的 SSL 服务器证书](#安装受信任的-ssl-服务器证书)
    - [部署到子目录（相对 URL 根路径）](#部署到子目录相对-url-根路径)
    - [集成 OmniAuth](#集成-omniauth)
        - [CAS3](#cas3)
        - [Authentiq](#authentiq)
        - [Google](#google)
        - [Twitter](#twitter)
        - [GitHub](#github)
        - [GitLab](#gitlab)
        - [BitBucket](#bitbucket)
        - [SAML](#saml)
        - [Crowd](#crowd)
        - [Microsoft Azure](#microsoft-azure)
        - [通用 OAuth2](#通用-oauth2)
        - [OpenID Connect](#openid-connect)
        - [JWT](#jwt)
    - [GitLab Pages](#gitlab-pages)
    - [外部问题跟踪系统](#外部问题跟踪系统)
    - [映射宿主机 UID 和 GID](#映射宿主机-uid-和-gid)
    - [Piwik](#piwik)
    - [功能开关](#功能开关)
    - [公开 GitLab CE 容器的 SSH 端口](docs/exposing-ssh-port.md)
    - [可用配置参数](#可用配置参数)
- [维护](#维护)
    - [创建备份](#创建备份)
    - [恢复备份](#恢复备份)
    - [自动备份](#自动备份)
    - [远程备份到 Amazon Web Services（AWS）](#远程备份到-amazon-web-servicesaws)
    - [远程备份到 Google Cloud Storage（GCS）](#远程备份到-google-cloud-storagegcs)
    - [Rake 任务](#rake-任务)
    - [导入仓库](#导入仓库)
    - [升级](#升级)
    - [访问容器终端](#访问容器终端)
- [监控](#监控)
    - [健康检查](#健康检查)
- [容器镜像仓库](docs/container_registry.md)
- [使用 Traefik 处理 HTTPS 并在 Docker Swarm 中部署 GitLab 和 Docker Registry](docs/docker-swarm-traefik-registry.md)
- [参考资料](#参考资料)

## 简介

本项目提供 Dockerfile，用于为开源容器平台 [Docker](https://www.docker.com/products/docker-engine) 构建 [GitLab](https://about.gitlab.com/) 镜像。

镜像按照 GitLab 官方文档中的[源码安装方法](https://docs.gitlab.com/ce/install/installation.html)部署 GitLab CE。

其他安装方法请参阅 [GitLab 官方安装指南](https://about.gitlab.com/install/)，其中也介绍了 [GitLab 的 Docker 镜像](https://docs.gitlab.com/omnibus/docker/)。

## 参与贡献

如果这个镜像对你有帮助，欢迎通过以下方式参与项目。

- 提交拉取请求，添加新功能或修复缺陷。
- 加入社区，帮助解决[问题](https://github.com/sameersbn/docker-gitlab/issues)。
- 通过[捐赠](http://www.damagehead.com/donate/)支持镜像开发。

## 团队

- Niclas Mietz ([solidnerd](https://github.com/solidnerd))
- Sameer Naik ([sameersbn](https://github.com/sameersbn))

完整的开发者名单见[贡献者列表](../../graphs/contributors)。

## 问题反馈

Docker 社区持续开发和测试，每个新版本都包含多项改进和缺陷修复。

Docker 迭代频繁，请尽量安装最新版。你遇到的问题可能已在新版中修复。

请从 [Docker 官方发布渠道](http://docs.docker.com/engine/installation/)安装适用于当前平台的最新版 Docker Engine，也可以执行以下命令。

```bash
wget -qO- https://get.docker.com/ | sh
```

Fedora 和 RHEL/CentOS 用户可以在隔离测试环境中用 `setenforce 0` 临时切换 SELinux 模式，确认问题是否与策略有关。如果问题消失，请检查宿主机策略。也可考虑改用 Ubuntu。红帽不建议长期停用 SELinux。排查后请恢复原有保护。

还可以设置 `DEBUG=true` 启用入口脚本的调试输出，以定位配置问题。

如果升级 Docker 和排查 SELinux 后问题依旧，请到[问题页面](https://github.com/sameersbn/docker-gitlab/issues)提交反馈。

请在报告中提供以下信息。

- 宿主机使用的发行版及版本号。
- `docker version` 命令的输出。
- `docker info` 命令的输出。
- 启动镜像时使用的 `docker run` 命令，敏感内容请先脱敏。

## 前置条件

运行 GitLab 的 Docker 主机至少需要 1 GB 可用内存。详情请查阅 GitLab [硬件要求](https://github.com/gitlabhq/gitlabhq/blob/master/doc/install/requirements.md#hardware-requirements)。

## 安装

推荐从 [Docker Hub](https://hub.docker.com/r/huchengsheng/gitlab) 安装自动构建的镜像。

```bash
docker pull huchengsheng/gitlab:19.6.3
```

也可以使用 `make build` 从当前源码构建相同版本。

## 快速开始

使用 [docker-compose](https://docs.docker.com/compose/) 是最快的入门方法。

```bash
wget https://raw.githubusercontent.com/HuChengSheng/docker-gitlab/master/docker-compose.yml
```

为以下每个变量分别生成长度至少为 `64` 个字符的随机字符串。各变量为 `GITLAB_SECRETS_OTP_KEY_BASE`、`GITLAB_SECRETS_DB_KEY_BASE`、`GITLAB_SECRETS_SECRET_KEY_BASE`、`GITLAB_SECRETS_ENCRYPTED_SETTINGS_KEY_BASE`，用途如下。

- `GITLAB_SECRETS_OTP_KEY_BASE` 用于加密数据库中的双因素认证（2FA）密钥。如果丢失或轮换该密钥，所有用户都将无法使用 2FA 登录。
- `GITLAB_SECRETS_DB_KEY_BASE` 用于加密数据库中的 CI 机密变量和导入凭据。如果丢失或轮换该密钥，现有 CI 机密将无法使用。
- `GITLAB_SECRETS_SECRET_KEY_BASE` 用于密码重置链接等常规身份验证功能。如果丢失或轮换该密钥，邮件中已有的密码重置令牌将失效。
- `GITLAB_SECRETS_ENCRYPTED_SETTINGS_KEY_BASE` 用于读取加密文件中的设置，例如 SMTP 或 LDAP 凭据。

> **提示**　可以用 `pwgen -Bsv1 64` 生成随机字符串，并将其赋给 `GITLAB_SECRETS_DB_KEY_BASE`。

还应为下列各项分别生成随机字符串，通常每个长 `32` 个字符。

- `GITLAB_SECRETS_ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`
- `GITLAB_SECRETS_ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY`
- `GITLAB_SECRETS_ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT`

这些值用于 `ActiveRecord::Encryption` 加密列。详情见 [Active Record 加密指南](https://guides.rubyonrails.org/active_record_encryption.html)。

运行以下命令启动 GitLab。

```bash
docker compose up -d
```

当 `/-/readiness` 返回 HTTP 200 后，打开 `http://localhost:10080`。随附的 Compose 文件运行 PostgreSQL 18，并授予应用角色在 public 模式下创建对象的权限。

至此，GitLab 应已可以用于测试。准备在生产环境使用此镜像时，请继续阅读下文。

*下文使用 Docker 命令行。也可以根据需要把配置转换为 `docker-compose.yml` 文件。*

## 配置

### 数据存储

GitLab 用于托管代码。为避免停止或删除 Docker 容器时丢失代码和其他数据，应将数据卷挂载到以下路径。

- `/home/git/data`

*注意*　如果使用 `docker-compose`，必须检查卷（```docker volume inspect```）才能确认挂载路径。

使用 SELinux 时，还需调整挂载点的安全上下文，确保 SELinux 允许容器访问。

```bash
mkdir -p /srv/docker/gitlab/gitlab
sudo chcon -Rt svirt_sandbox_file_t /srv/docker/gitlab/gitlab
```

在 docker run 命令中指定 `-v` 选项即可挂载数据卷。

```bash
docker run --name gitlab -d \
    --volume /srv/docker/gitlab/gitlab:/home/git/data \
    huchengsheng/gitlab:19.6.3
```

### 数据库

GitLab 使用数据库后端保存数据。本镜像可以配置为使用 PostgreSQL。

*注意*　GitLab 现已要求使用 PostgreSQL。若仍使用其他数据库，可以暂时保留 12.1 之前的旧镜像，或迁移到 PostgreSQL。

#### PostgreSQL

**重要提示**　本镜像内置了多个版本的 `postgresql-client`。

容器启动时会根据指定的连接目标检测数据库主版本。系统只使用与 PostgreSQL 数据库主版本匹配的 `postgresql-client`。如果没有匹配的客户端，则使用其中的最新版本，这可能会引起兼容性问题。运行时会删除其他版本的 `postgresql-client`。

可以用 `docker logs` 命令检查这一行为，应能看到类似以下的输出。

````sh
…
Configuring gitlab::database
- Installing postgresql client to avoid version mismatch on dumping
-- Detected server version: 160009
- Generating /home/git/.postgresqlrc
16 postgresql:5432 gitlabhq_production
- Uninstalling unused client(s): postgresql-client-13 postgresql-client-14 postgresql-client-15 postgresql-client-17
…
````

此外，镜像只提供与 GitLab 兼容的 `postgresql-client` 版本。目前包括以下版本。

- `postgresql-client-13`,
- `postgresql-client-14`,
- `postgresql-client-15`,
- `postgresql-client-16`,
- 以及 `postgresql-client-17`。

***注意事项***

- GitLab CE 13.7.0 及以上版本需要 PostgreSQL 12.x。
- GitLab CE 16.0.0 及以上版本需要 PostgreSQL 13.x。
- GitLab CE 17.0.0 及以上版本需要 PostgreSQL 14.x。
- GitLab CE 18.0.0 及以上版本需要 PostgreSQL 16.x。

##### 外部 PostgreSQL 服务器

本镜像也支持通过环境变量配置外部 PostgreSQL 服务器。

```sql
CREATE ROLE gitlab with LOGIN CREATEDB PASSWORD 'password';
CREATE DATABASE gitlabhq_production;
GRANT ALL PRIVILEGES ON DATABASE gitlabhq_production to gitlab;
```

另外，从 GitLab `8.6.0` 起，还应为 `gitlabhq_production` 数据库加载 `pg_trgm` 扩展。

现在可以启动 GitLab 应用了。

*注意*　以下示例假定 PostgreSQL 服务器的主机地址为 `192.168.1.100`。

```bash
docker run --name gitlab -d \
    --env 'DB_HOST=192.168.1.100' \
    --env 'DB_NAME=gitlabhq_production' \
    --env 'DB_USER=gitlab' --env 'DB_PASS=password' \
    --volume /srv/docker/gitlab/gitlab:/home/git/data \
    huchengsheng/gitlab:19.6.3
```

##### 连接 PostgreSQL 容器

可以将此镜像链接到 PostgreSQL 容器，以满足数据库要求。与 GitLab 镜像链接时，请将 PostgreSQL 服务器容器别名设为 **postgresql**。

链接 PostgreSQL 容器后，只有 `DB_HOST` 和 `DB_PORT` 会通过链接自动获取。仍可能需要设置 `DB_NAME`、`DB_USER`、`DB_PASS` 等其他数据库连接参数。

以下使用 [sameersbn/postgresql](https://github.com/sameersbn/docker-postgresql) 镜像演示如何链接 PostgreSQL 容器。生产环境应为 PostgreSQL 挂载数据卷，详见 docker-postgresql 的 [README](https://github.com/sameersbn/docker-postgresql/blob/master/README.md)。

首先从 Docker 镜像仓库拉取 PostgreSQL 镜像。

```bash
docker pull kkimurak/sameersbn-postgresql:16
```

为实现数据持久化，先创建 PostgreSQL 数据存储，再启动容器。

使用 SELinux 时，还需调整挂载点的安全上下文，确保 SELinux 允许容器访问。

```bash
mkdir -p /srv/docker/gitlab/postgresql
sudo chcon -Rt svirt_sandbox_file_t /srv/docker/gitlab/postgresql
```

启动命令如下。

```bash
docker run --name gitlab-postgresql -d \
    --env 'DB_NAME=gitlabhq_production' \
    --env 'DB_USER=gitlab' --env 'DB_PASS=password' \
    --env 'DB_EXTENSION=pg_trgm' \
    --volume /srv/docker/gitlab/postgresql:/var/lib/postgresql \
    kkimurak/sameersbn-postgresql:16
```

上述命令会创建名为 `gitlabhq_production` 的数据库，同时创建用户 `gitlab`，将密码设为 `password`，并授予其访问 `gitlabhq_production` 数据库的权限。

现在可以启动 GitLab 应用了。

```bash
docker run --name gitlab -d --link gitlab-postgresql:postgresql \
    --volume /srv/docker/gitlab/gitlab:/home/git/data \
    huchengsheng/gitlab:19.6.3
```

在此示例中，GitLab 镜像还会从 PostgreSQL 容器中自动获取 `DB_NAME`、`DB_USER` 和 `DB_PASS`，因为启动 PostgreSQL 容器的 `docker run` 命令已指定这些变量。这依赖于 Docker 的容器链接功能，适用于下列镜像。

- [postgres](https://hub.docker.com/_/postgres/)，
- [kkimurak/sameersbn-postgresql](https://hub.docker.com/r/kkimurak/sameersbn-postgresql)，或
- [sameersbn/postgresql](https://quay.io/repository/sameersbn/postgresql/)。

##### 升级 PostgreSQL

当 GitLab 镜像升级其依赖的 PostgreSQL 版本时，请确保使用相应版本的 PostgreSQL。

全新安装不涉及数据迁移。已有部署在升级 PostgreSQL 主版本时需要迁移数据库数据。

如果使用 [sameersbn/postgresql](https://quay.io/repository/sameersbn/postgresql/) 以外的镜像，请确认该镜像能够自行完成迁移，**或者**在启动新版 PostgreSQL 前手动迁移数据。

以下项目提供可迁移 PostgreSQL 数据的 Docker 镜像：[tianon/postgres-upgrade](https://hub.docker.com/r/tianon/postgres-upgrade/)。

数据迁移后，请核对数据目录中的 PostgreSQL 配置是否也已迁移。例如，应将旧数据目录中 `pg_hba.conf` 的相关规则迁移到新版本的数据目录。

### Redis

#### Redis Sentinel

**全新部署**请使用 Docker Compose 2.30 或更高版本，将 [docker-redis](https://github.com/HuChengSheng/docker-redis) 放在本目录旁，先配置 GitLab 密钥和数据库凭据，再用新的项目名启动。该示例创建新的 Redis 卷，不会自动导入单机数据。已有数据请单独备份和迁移。

```sh
git clone --branch 7.4 https://github.com/HuChengSheng/docker-redis.git ../docker-redis
docker compose -p gitlab-ha -f docker-compose.yml -f ../docker-redis/docker-compose.sentinel.yml -f docker-compose.redis-sentinel.yml up -d --build
```

覆盖文件在锁定的 GitLab 19.6.3 镜像上加入本仓库的 Redis 启动脚本，构建本地 GitLab 镜像。后续命令请继续使用这三个文件。三个哨兵监控一主两从。启动时会向哨兵查询当前主节点并检查角色。Rails、Sidekiq 和 Action Cable 都会获得哨兵配置，可在主节点切换后重新连接。请使用可信内网。单台 Docker 主机宕机时，这套部署也会中断。GitLab 不支持 Redis Cluster。

如使用外部哨兵组，请在包含新版启动脚本的 GitLab 服务上配置以下变量。

```yaml
environment:
  REDIS_SENTINEL_ENABLED: "true"
  REDIS_SENTINEL_MASTER_NAME: mymaster
  REDIS_SENTINEL_HOSTS: sentinel-1:26379,sentinel-2:26379,sentinel-3:26379
  REDIS_DB_NUMBER: "0"
```

直连或哨兵模式都可设置 `REDIS_PASSWORD`，也可挂载密码文件并设置 `REDIS_PASSWORD_FILE`。哨兵认证默认沿用此密码。若凭据不同，可设置 `REDIS_SENTINEL_PASSWORD` 或 `REDIS_SENTINEL_PASSWORD_FILE`。同一密码的两种形式不能同时设置。在 Compose 示例中，在项目私有的 `.env` 中配置 `REDIS_PASSWORD` 即可供各服务使用。使用文件时需要分别挂载到各容器。启用认证或哨兵模式时，`resque.yml` 和 `cable.yml` 需保留原有的生产环境 URL 占位符。请保护生成的配置文件。

GitLab 使用 Redis 存储键值数据。可以通过环境变量指定 Redis 服务器的连接信息。

#### 内置 Redis 服务器

镜像已移除内置 Redis 服务器。请[连接 Redis 容器](#连接-redis-容器)或配置[外部 Redis](#外部-redis-服务器) 连接。

#### 外部 Redis 服务器

启动 GitLab 镜像时设置环境变量，即可配置外部 Redis 服务器。

*注意*　以下示例假定 Redis 服务器的主机地址为 `192.168.1.100`。

```bash
docker run --name gitlab -it --rm \
    --env 'REDIS_HOST=192.168.1.100' --env 'REDIS_PORT=6379' \
    huchengsheng/gitlab:19.6.3
```

#### 连接 Redis 容器

可以通过链接 Redis 容器来满足 GitLab 对 Redis 的依赖。链接时，请将 Redis 容器的别名设置为 **redisio**。

以下使用 [Redis](https://github.com/docker-library/redis) 镜像演示容器链接。详情见其 [README](https://github.com/docker-library/docs/blob/master/redis/README.md)。

首先从 Docker 镜像仓库拉取 Redis 镜像。

```bash
docker pull redis:7
```

启动 Redis 容器。

```bash
docker run --name gitlab-redis -d \
    --volume /srv/docker/gitlab/redis:/data \
    redis:7
```

现在可以启动 GitLab 应用了。

```bash
docker run --name gitlab -d --link gitlab-redis:redisio \
    huchengsheng/gitlab:19.6.3
```

#### 邮件

启动 GitLab 镜像时通过环境变量配置邮件。默认使用 Gmail 发送邮件，需要提供有效的用户名和密码登录 Gmail 服务器。

使用 Gmail 时，只需按以下示例配置。

```bash
docker run --name gitlab -d \
    --env 'SMTP_USER=USER@gmail.com' --env 'SMTP_PASS=PASSWORD' \
    --volume /srv/docker/gitlab/gitlab:/home/git/data \
    huchengsheng/gitlab:19.6.3
```

完整的 SMTP 参数列表见[可用配置参数](#可用配置参数)。

##### 通过邮件回复

从 `8.0.0` 版本开始，GitLab 支持通过回复邮件为议题添加评论。

要启用此功能，请配置 IMAP 参数，让 GitLab 能够连接邮件服务器并读取邮件。如果收件地址与 `IMAP_USER` 不同，可能还需设置 `GITLAB_INCOMING_EMAIL_ADDRESS`。

如果邮件服务商支持[子地址](https://en.wikipedia.org/wiki/Email_address#Sub-addressing)，请在邮箱的用户名部分之后添加 `+%{key}` 占位符，例如 `GITLAB_INCOMING_EMAIL_ADDRESS=reply+%{key}@example.com`。请阅读[通过邮件回复的文档](http://doc.gitlab.com/ce/incoming_email/README.html)，了解使用要求。

使用 Gmail 时，只需按以下示例配置。

```bash
docker run --name gitlab -d \
    --env 'IMAP_USER=USER@gmail.com' --env 'IMAP_PASS=PASSWORD' \
    --env 'GITLAB_INCOMING_EMAIL_ADDRESS=USER+%{key}@gmail.com' \
    --volume /srv/docker/gitlab/gitlab:/home/git/data \
    huchengsheng/gitlab:19.6.3
```

完整的 IMAP 参数列表见[可用配置参数](#可用配置参数)。

#### SSL

使用 SSL 可以保护对 GitLab 的访问，防止未经授权的人员读取仓库数据。由证书颁发机构（CA）签发的证书可通过 CA 验证信任关系。使用自签名证书时，每个客户端都要额外验证网站身份，才能建立相应的信任关系。本节末尾会介绍具体步骤。

如果使用 hipache、HAProxy 或 Nginx 等负载均衡器，请跳转至[在负载均衡器后使用 HTTPS](#在负载均衡器后使用-https)。

为应用启用 SSL 需要以下两项。

- **私钥（.key）**
- **SSL 证书（.crt）**

使用 CA 签发的证书时，由 CA 提供相应文件。使用自签名证书时，需要自行生成文件。已有 CA 签发的 SSL 证书，可直接跳到[加强服务器安全性](#加强服务器安全性)。

##### 生成自签名证书

生成自签名 SSL 证书只需三步。

**第 1 步**　创建服务器私钥。

```bash
openssl genrsa -out gitlab.key 2048
```

**第 2 步**　创建证书签名请求（CSR）。

```bash
openssl req -new -key gitlab.key -out gitlab.csr
```

**第 3 步**　使用私钥和 CSR 签署证书。

```bash
openssl x509 -req -days 3650 -in gitlab.csr -signkey gitlab.key -out gitlab.crt
```

现在你已拥有一张有效期为 10 年的自签名 SSL 证书。

##### 加强服务器安全性

本节介绍如何[加强服务器安全性](https://raymii.org/s/tutorials/Strong_SSL_Security_On_nginx.html)。为此，需要生成强度更高的 DHE 参数。

```bash
openssl dhparam -out dhparam.pem 2048
```

##### 安装 SSL 证书

前面生成的四个文件中，需要在 GitLab 服务器上安装 `gitlab.key`、`gitlab.crt` 和 `dhparam.pem`。无需安装 CSR 文件，但请妥善备份，以便将来使用。

GitLab 默认在 `/home/git/data/certs` 查找 SSL 证书。可以通过 `SSL_KEY_PATH`、`SSL_CERTIFICATE_PATH` 和 `SSL_DHPARAM_PATH` 修改路径。

前文提到，`/home/git/data` 是[数据存储](#数据存储)路径。因此，需在 `/home/git/data` 指向的数据卷内创建 `certs/` 目录，将文件复制到其中。为安全起见，还要调整 `gitlab.key` 的权限，使其仅允许所有者读取。

如果使用 docker-compose，请执行以下命令。

```$>docker volume inspect```

查找名为“< user >_gitlab-data”的卷，将 certs 目录复制到 Mountpoint 所指的位置。

```bash
mkdir -p /srv/docker/gitlab/gitlab/certs
cp gitlab.key /srv/docker/gitlab/gitlab/certs/
cp gitlab.crt /srv/docker/gitlab/gitlab/certs/
cp dhparam.pem /srv/docker/gitlab/gitlab/certs/
chmod 400 /srv/docker/gitlab/gitlab/certs/gitlab.key
```

现在只差最后一步，即可通过 HTTPS 保护应用。

##### 启用 HTTPS

将 `GITLAB_HTTPS` 设为 `true` 即可启用 HTTPS。如果使用自签名 SSL 证书，还需将 `SSL_SELF_SIGNED` 设为 `true`。以下以自签名证书为例。

```bash
docker run --name gitlab -d \
    --publish 10022:22 --publish 10080:80 --publish 10443:443 \
    --env 'GITLAB_SSH_PORT=10022' --env 'GITLAB_PORT=10443' \
    --env 'GITLAB_HTTPS=true' --env 'SSL_SELF_SIGNED=true' \
    --volume /srv/docker/gitlab/gitlab:/home/git/data \
    huchengsheng/gitlab:19.6.3
```

此配置会自动把所有明文 HTTP 请求重定向到 HTTPS。在负载均衡器后部署时，应采用下节的配置。

##### 配置 HSTS

支持 HSTS 的浏览器会强制用户通过 HTTPS 访问服务器。首次访问时，服务器通过响应头告知浏览器，在接下来的多长时间内只能使用 HTTPS 访问本站。这个时长就是 HSTS 的 max-age 值。

可使用 `NGINX_HSTS_MAXAGE` 配置该时长，默认值为 `31536000` 秒。要取消此前发送的 HSTS MAXAGE 设置，请将其设为 `0`。

```bash
docker run --name gitlab -d \
 --env 'GITLAB_HTTPS=true' --env 'SSL_SELF_SIGNED=true' \
 --env 'NGINX_HSTS_MAXAGE=2592000' \
 --volume /srv/docker/gitlab/gitlab:/home/git/data \
 huchengsheng/gitlab:19.6.3
```

若要完全关闭 HSTS，请将 `NGINX_HSTS_ENABLED` 设为 `false`。

##### 在负载均衡器后使用 HTTPS

当 Nginx、HAProxy 或 hipache 等负载均衡器通过明文 HTTP 连接后端应用时，无需在容器内安装 SSL 密钥和证书，且**不应**安装。SSL 应配置在负载均衡器上。

使用负载均衡器时，**必须**将 `GITLAB_HTTPS` 设为 `true`。如果使用自签名 SSL 证书，还需将 `SSL_SELF_SIGNED` 设为 `true`。

然后在负载均衡器上启用 HTTPS 请求处理。本文不展开具体配置，详情见[在 HAProxy 中使用 SSL/HTTPS](http://seanmcgary.com/posts/using-sslhttps-with-haproxy)。

通常也应让负载均衡器负责将 HTTP 自动重定向到 HTTPS。上面的链接介绍了相关设置。

综上，使用负载均衡器时，Docker 启动命令大致如下。

```bash
docker run --name gitlab -d \
    --publish 10022:22 --publish 10080:80 \
    --env 'GITLAB_SSH_PORT=10022' --env 'GITLAB_PORT=443' \
    --env 'GITLAB_HTTPS=true' --env 'SSL_SELF_SIGNED=true' \
    --volume /srv/docker/gitlab/gitlab:/home/git/data \
    huchengsheng/gitlab:19.6.3
```

如果使用 CA 签发的 SSL 证书，请去掉 `--env 'SSL_SELF_SIGNED=true'` 选项。

如果 GitLab 对登录、OAuth、修改设置等 POST 请求返回 HTTP 422 错误，可考虑在反向代理配置中加入以下设置。

`proxy_set_header X-Forwarded-Ssl on;`（Nginx 格式）

##### 让客户端信任服务器

本节适用于自签名 SSL 证书。如果使用 CA 签发的证书，可以跳过。

客户端还需要验证服务器的身份，确认连接的确实是预期的服务器。

将服务器证书加入客户端的受信任证书列表即可。在 Ubuntu 上，将 `gitlab.crt` 文件复制到 `/usr/local/share/ca-certificates/`，然后执行 `update-ca-certificates`。

每台需要与服务器通信的客户端都要进行此配置。请将 `gitlab.crt` 文件分发给开发人员，让他们将其加入各自的受信任 SSL 证书列表。否则，可能会遇到类似以下的错误。

```bash
git clone https://git.local.host/gitlab-foss.git
fatal: unable to access 'https://git.local.host/gitlab-foss.git': server certificate verification failed. CAfile: /etc/ssl/certs/ca-certificates.crt CRLfile: none
```

浏览器也可进行同样的配置。Firefox 安装根证书的步骤见[此处](http://portal.threatpulse.com/docs/sol/Content/03Solutions/ManagePolicy/SSL/ssl_firefox_cert_ta.htm)。Chrome 提供类似选项，请在证书管理器的“证书颁发机构”选项卡中安装证书。

至此，客户端的信任配置已完成。

##### 安装受信任的 SSL 服务器证书

如果 GitLab CI 服务器使用自签名 SSL 证书，请让 GitLab 服务器信任该证书，以便双方正常通信。

镜像默认在 `/home/git/data/certs/ca.crt` 查找受信任的 SSL 证书。可以通过 `SSL_CA_CERTIFICATES_PATH` 更改路径。

将 `ca.crt` 复制到[数据存储](#数据存储)中的 certs 目录。`ca.crt` 应包含所有需要信任的服务器的根证书。对于 GitLab CI，请使用 [docker-gitlab-ci](https://github.com/sameersbn/docker-gitlab-ci) 容器的 [README](https://github.com/sameersbn/docker-gitlab-ci/blob/master/README.md#ssl) 中所述的 gitlab_ci.crt 文件内容。

默认情况下，本服务器的证书 [gitlab.crt](#生成自签名证书) 也会加入受信任证书列表。

#### 部署到子目录（相对 URL 根路径）

GitLab 默认在站点根路径（/）运行。本节说明如何改为部署到子目录。

假设需要将应用部署到 /git。为了生成正确的路由，请按下例通过 `GITLAB_RELATIVE_URL_ROOT` 告知 GitLab 所用的子目录。

```bash
docker run --name gitlab -it --rm \
    --env 'GITLAB_RELATIVE_URL_ROOT=/git' \
    --volume /srv/docker/gitlab/gitlab:/home/git/data \
    huchengsheng/gitlab:19.6.3
```

现在可以通过 `/git` 路径访问 GitLab，例如 `http://www.example.com/git`。

**注意**　*`GITLAB_RELATIVE_URL_ROOT` 参数必须以斜杠开头，* **不能** *以斜杠结尾。*

#### 集成 OmniAuth

GitLab 使用 OmniAuth，让用户可以通过 Twitter、GitHub 等常用服务登录。配置 OmniAuth 后，GitLab 的常规身份验证及已配置的 LDAP 仍可使用。用户可自由选择已配置的登录方式。

详情请参阅 GitLab [文档](http://doc.gitlab.com/ce/integration/omniauth.html)。

##### CAS3

要启用 CAS OmniAuth 提供程序，请先在 CAS 实例中注册应用。注册时需要填写 GitLab 将提供给 CAS 的服务 URL，格式类似 `https://git.example.com:443/users/auth/cas3/callback?url`。默认已启用单点登出（SLO）处理，只需在 CAS 中配置后端通道登出。

例如，若 CAS 服务器 URL 为 `https://sso.example.com`，在 docker run 命令中加入 `--env 'OAUTH_CAS3_SERVER=https://sso.example.com'` 即可启用 CAS3 OAuth。更多 CAS3 选项见[可用配置参数](#可用配置参数)。

##### Authentiq

要通过 Authentiq OmniAuth 启用无密码身份验证，请先在 [Authentiq](https://www.authentiq.com/) 注册应用。在 Authentiq 中生成客户端 ID 和密钥的步骤见 GitLab [文档](https://docs.gitlab.com/ce/administration/auth/authentiq.html)。

取得 API 客户端 ID 和密钥后，分别通过 `OAUTH_AUTHENTIQ_CLIENT_ID` 和 `OAUTH_AUTHENTIQ_CLIENT_SECRET` 环境变量进行配置。

例如，若 API 密钥标识为 `xxx`、密钥为 `yyy`，在 docker run 命令中加入 `--env 'OAUTH_AUTHENTIQ_CLIENT_ID=xxx' --env 'OAUTH_AUTHENTIQ_CLIENT_SECRET=yyy'` 即可启用 Authentiq OAuth。

还可以指定 `OAUTH_AUTHENTIQ_REDIRECT_URI`，并使用 `OAUTH_AUTHENTIQ_SCOPE` 调整 OAuth 授权范围，默认值为 `'aq:name email~rs address aq:push'`。

##### Google

要启用 Google OAuth2 OmniAuth，请先向 Google 注册应用。Google 会生成客户端 ID 和密钥，具体步骤见 GitLab [文档](http://doc.gitlab.com/ce/integration/google.html)。

取得客户端 ID 和密钥后，分别通过 `OAUTH_GOOGLE_API_KEY` 和 `OAUTH_GOOGLE_APP_SECRET` 环境变量进行配置。

例如，若客户端 ID 为 `xxx.apps.googleusercontent.com`、密钥为 `yyy`，在 docker run 命令中加入 `--env 'OAUTH_GOOGLE_API_KEY=xxx.apps.googleusercontent.com' --env 'OAUTH_GOOGLE_APP_SECRET=yyy'` 即可启用 Google OAuth。

还可添加 `--env "OAUTH_GOOGLE_RESTRICT_DOMAIN='example.com'"`，将登录限制在一个域内。

##### Facebook

要启用 Facebook OAuth2 OmniAuth，请向 Facebook 注册应用。Facebook 会生成 API 密钥标识和密钥，具体步骤见 GitLab [文档](http://doc.gitlab.com/ce/integration/facebook.html)。

取得 API 密钥标识和密钥后，分别通过 `OAUTH_FACEBOOK_API_KEY` 和 `OAUTH_FACEBOOK_APP_SECRET` 环境变量进行配置。

例如，若 API 密钥标识为 `xxx`、密钥为 `yyy`，在 docker run 命令中加入 `--env 'OAUTH_FACEBOOK_API_KEY=xxx' --env 'OAUTH_FACEBOOK_APP_SECRET=yyy'` 即可启用 Facebook OAuth。

##### Twitter

要启用 Twitter OAuth2 OmniAuth，请向 Twitter 注册应用。Twitter 会生成 API 密钥标识和密钥，具体步骤见 GitLab [文档](http://doc.gitlab.com/ce/integration/twitter.html)。

取得 API 密钥标识和密钥后，分别通过 `OAUTH_TWITTER_API_KEY` 和 `OAUTH_TWITTER_APP_SECRET` 环境变量进行配置。

例如，若 API 密钥标识为 `xxx`、密钥为 `yyy`，在 docker run 命令中加入 `--env 'OAUTH_TWITTER_API_KEY=xxx' --env 'OAUTH_TWITTER_APP_SECRET=yyy'` 即可启用 Twitter OAuth。

##### GitHub

要启用 GitHub OAuth2 OmniAuth，请向 GitHub 注册应用。GitHub 会生成客户端 ID 和密钥，具体步骤见 GitLab [文档](http://doc.gitlab.com/ce/integration/github.html)。

取得客户端 ID 和密钥后，分别通过 `OAUTH_GITHUB_API_KEY` 和 `OAUTH_GITHUB_APP_SECRET` 环境变量进行配置。

例如，若客户端 ID 为 `xxx`、密钥为 `yyy`，在 docker run 命令中加入 `--env 'OAUTH_GITHUB_API_KEY=xxx' --env 'OAUTH_GITHUB_APP_SECRET=yyy'` 即可启用 GitHub OAuth。

GitHub Enterprise 用户可能还需要指定 `OAUTH_GITHUB_URL` 和 `OAUTH_GITHUB_VERIFY_SSL`。

##### GitLab

要启用 GitLab OAuth2 OmniAuth，请在 GitLab 注册应用。GitLab 会生成客户端 ID 和密钥，具体步骤见 GitLab [文档](http://doc.gitlab.com/ce/integration/gitlab.html)。

取得客户端 ID 和密钥后，分别通过 `OAUTH_GITLAB_API_KEY` 和 `OAUTH_GITLAB_APP_SECRET` 环境变量进行配置。

例如，若客户端 ID 为 `xxx`、密钥为 `yyy`，在 docker run 命令中加入 `--env 'OAUTH_GITLAB_API_KEY=xxx' --env 'OAUTH_GITLAB_APP_SECRET=yyy'` 即可启用 GitLab OAuth。

##### BitBucket

要启用 BitBucket OAuth2 OmniAuth，请向 BitBucket 注册应用。BitBucket 会生成客户端 ID 和密钥，具体步骤见 GitLab [文档](http://doc.gitlab.com/ce/integration/bitbucket.html)。

取得客户端 ID 和密钥后，分别通过 `OAUTH_BITBUCKET_API_KEY` 和 `OAUTH_BITBUCKET_APP_SECRET` 环境变量进行配置。

例如，若客户端 ID 为 `xxx`、密钥为 `yyy`，在 docker run 命令中加入 `--env 'OAUTH_BITBUCKET_API_KEY=xxx' --env 'OAUTH_BITBUCKET_APP_SECRET=yyy'` 即可启用 BitBucket OAuth。

##### SAML

可以将 GitLab 配置为 SAML 2.0 服务提供方（SP），通过使用 Microsoft ADFS 等 SAML 2.0 身份提供方（IdP）发出的断言对用户进行身份验证。详见 GitLab [文档](http://doc.gitlab.com/ce/integration/saml.html)。

在此镜像中启用 SAML OAuth 需要配置 `OAUTH_SAML_ASSERTION_CONSUMER_SERVICE_URL`、`OAUTH_SAML_IDP_CERT_FINGERPRINT`、`OAUTH_SAML_IDP_SSO_TARGET_URL`、`OAUTH_SAML_ISSUER` 和 `OAUTH_SAML_NAME_IDENTIFIER_FORMAT`。

还可通过 `OAUTH_SAML_LABEL` 自定义默认的“Sign in with”按钮文字。

上述参数的默认值见[可用配置参数](#可用配置参数)。

##### Crowd

要启用 Crowd 服务器的 OAuth2 OmniAuth 提供程序，请在 Crowd 服务器上注册应用。

设置 `OAUTH_CROWD_SERVER_URL`、`OAUTH_CROWD_APP_NAME` 和 `OAUTH_CROWD_APP_PASSWORD` 环境变量，让 GitLab 可以访问 Crowd 服务器。

##### Auth0

要启用 Auth0 OmniAuth，请在 [Auth0](https://auth0.com/) 注册应用。

配置 `OAUTH_AUTH0_CLIENT_ID`、`OAUTH_AUTH0_CLIENT_SECRET` 和 `OAUTH_AUTH0_DOMAIN` 环境变量即可完成集成。

##### Microsoft Azure

要启用 Microsoft Azure OAuth2 OmniAuth，请向 Azure 注册应用。Azure 会生成客户端 ID、客户端密钥和租户 ID。具体步骤见 GitLab [文档](http://doc.gitlab.com/ce/integration/azure.html)。

取得客户端 ID、客户端密钥和租户 ID 后，分别使用 `OAUTH_AZURE_API_KEY`、`OAUTH_AZURE_API_SECRET` 和 `OAUTH_AZURE_TENANT_ID` 环境变量进行配置。

例如，若客户端 ID 为 `xxx`、密钥为 `yyy`、租户 ID 为 `zzz`，在 docker run 命令中加入 `--env 'OAUTH_AZURE_API_KEY=xxx' --env 'OAUTH_AZURE_API_SECRET=yyy' --env 'OAUTH_AZURE_TENANT_ID=zzz'` 即可启用 Microsoft Azure OAuth。

也可以通过 `OAUTH_AZURE_ACTIVEDIRECTORY_V2_CLIENT_ID`、`OAUTH_AZURE_ACTIVEDIRECTORY_V2_CLIENT_SECRET` 和 `OAUTH_AZURE_ACTIVEDIRECTORY_V2_TENANT_ID` 环境变量配置 v2 端点（`azure_activedirectory_v2`）。还可选用 `OAUTH_AZURE_ACTIVEDIRECTORY_V2_LABEL` 更改登录按钮的文字。

##### 通用 OAuth2

要启用通用 OAuth2，请向服务提供方注册应用，并确认应用 ID 和密钥、客户端选项及用户信息响应结构。

以下配置已通过 Keycloak 测试，涉及的变量为 `OAUTH2_GENERIC_APP_ID`、`OAUTH2_GENERIC_APP_SECRET`、`OAUTH2_GENERIC_CLIENT_SITE`、`OAUTH2_GENERIC_CLIENT_USER_INFO_URL`、`OAUTH2_GENERIC_CLIENT_AUTHORIZE_URL`、`OAUTH2_GENERIC_CLIENT_TOKEN_URL`、`OAUTH2_GENERIC_CLIENT_END_SESSION_ENDPOINT`、`OAUTH2_GENERIC_ID_PATH`、`OAUTH2_GENERIC_USER_UID`、`OAUTH2_GENERIC_USER_NAME`、`OAUTH2_GENERIC_USER_EMAIL`、`OAUTH2_GENERIC_AUTHORIZE_PARAMS_SCOPE`、`OAUTH2_GENERIC_LABEL` 和 `OAUTH2_GENERIC_NAME`。

详见 [GitLab 文档](https://docs.gitlab.com/ee/integration/oauth2_generic.html#sign-into-gitlab-with-almost-any-oauth2-provider) 和 [Omniauth-oauth2-generic 文档](https://gitlab.com/satorix/omniauth-oauth2-generic)。

##### OpenID Connect

要启用 OpenID Connect，请向服务提供方注册应用，并确认应用 ID 和密钥、客户端选项及用户信息响应结构。

使用 OIDC 至少需要设置 `OAUTH_OIDC_ISSUER` 和 `OAUTH_OIDC_CLIENT_ID`。

| GitLab 设置 | 环境变量 | 默认值 |
|--------------------------------|-------------------------------------|--------------------------------|
| `label`                        | `OAUTH_OIDC_LABEL`                  | `OpenID Connect`               |
| `icon`                         | `OAUTH_OIDC_ICON`                   |                                |
| `scope`                        | `OAUTH_OIDC_SCOPE`                  | `['openid','profile','email']` |
| `response_type`                | `OAUTH_OIDC_RESPONSE_TYPE`          | `code`                         |
| `issuer`                       | `OAUTH_OIDC_ISSUER`                 |                                |
| `discovery`                    | `OAUTH_OIDC_DISCOVERY`              | `true`                         |
| `client_auth_method`           | `OAUTH_OIDC_CLIENT_AUTH_METHOD`     | `basic`                        |
| `uid_field`                    | `OAUTH_OIDC_UID_FIELD`              | `sub`                          |
| `send_scope_to_token_endpoint` | `OAUTH_OIDC_SEND_SCOPE_TO_TOKEN_EP` | `false`                        |
| `pkce`                         | `OAUTH_OIDC_PKCE`                   | `true`                         |
| `client_options.identifier`    | `OAUTH_OIDC_CLIENT_ID`              |                                |
| `client_options.secret`        | `OAUTH_OIDC_CLIENT_SECRET`          | `secret`                       |
| `client_options.redirect_uri` | `OAUTH_OIDC_REDIRECT_URI` | 取决于 `GITLAB_HTTPS` 的值，可为 `http://${GITLAB_HOST}/users/auth/openid_connect/callback` 或 `https://${GITLAB_HOST}/users/auth/openid_connect/callback` |

参阅 [GitLab OIDC 文档](https://docs.gitlab.com/ee/administration/auth/oidc.html)和 [OmniAuth OpenID Connect 文档](https://github.com/omniauth/omniauth_openid_connect/)。

##### JWT

要启用 JWT OmniAuth，请在 JWT 服务中注册应用，获取服务提供的密钥。

使用 JWT 至少需要设置 `OAUTH_JWT_SECRET` 和 `OAUTH_JWT_AUTH_URL`。

| GitLab 设置 | 环境变量 | 默认值 |
| ------------------------------ | ----------------------------------- | -------------------------------|
| `label`                        | `OAUTH_JWT_LABEL`                   | `Jwt`                          |
| `secret`                       | `OAUTH_JWT_SECRET`                  |                                |
| `algorithm`                    | `OAUTH_JWT_ALGORITHM`               | `HS256`                        |
| `uid_claim`                    | `OAUTH_JWT_UID_CLAIM`               | `email`                        |
| `required_claims`              | `OAUTH_JWT_REQUIRED_CLAIMS`         | `["name", "email"]`            |
| `info_map.name`                | `OAUTH_JWT_INFO_MAP_NAME`           | `name`                         |
| `info_map.email`               | `OAUTH_JWT_INFO_MAP_EMAIL`          | `email`                        |
| `auth_url`                     | `OAUTH_JWT_AUTH_URL`                |                                |
| `valid_within`                 | `OAUTH_JWT_VALID_WITHIN`            | `3600`                         |


参阅 [OmniAuth JWT 文档](https://docs.gitlab.com/administration/auth/jwt/)。

#### GitLab Pages

GitLab Pages 允许用户通过项目托管静态网站。将环境变量 `GITLAB_PAGES_ENABLED` 设为 `true` 即可启用。

#### GitLab Pages 访问控制

从 `11.5.0` 版本起，GitLab Pages 支持访问控制。借助此功能，可以仅允许项目成员或具有指定项目访问权限的用户访问已发布的网站。

通过 `GITLAB_PAGES_ACCESS_CONTROL` 启用 GitLab Pages 访问控制前，需要先完成以下配置。

GitLab Pages 通过 GitLab OAuth 模块实现访问控制。

- 进入 GitLab 管理区域。
- 在菜单中选择 `Applications`。
- 创建 `New Application`。
    - 名称填 `Gitlab Pages`。
    - 选择以下授权范围。
        - api
    - 不要勾选 Trusted（受信任）。
    - 重定向 URI 填 `https://projects.<GITLAB_PAGES_DOMAIN>/auth`。

`Redirect URI` 的配置容易出错。要确保重定向 URI 最终由 `gitlab-pages` 守护进程的 `/auth` 端点处理。

例如，如果 GitLab Pages 的域名为 `pages.example.io`，它将作为通配域名，根据各项目的命名空间创建站点。建议使用一个尚不存在的 GitLab 项目 Pages 地址作为重定向 URI。

上例选择了 `projects` 作为 Pages 域名。内置 Nginx 或你自己的负载均衡器会将 `*.<GITLAB_PAGES_DOMAIN>` 转发给 `gitlab-pages` 守护进程，从而调用 Pages 端点。

请确保选定的地址没有对应的现有项目。若在 GitLab 前使用自己的 HTTP 负载均衡器，请确认请求路由到 `gitlab-pages` 守护进程。

创建 GitLab Pages 守护进程所需的 OAuth 应用端点后，就可以启用 Pages 访问控制了。

请向 GitLab 容器添加以下环境变量。

| 变量 | 是否必需 | 说明 |
|----------|-----|-------------|
| GITLAB_PAGES_ACCESS_CONTROL | 必需 | 设为 `true` 即可启用访问控制。 |
| GITLAB_PAGES_ACCESS_SECRET | 可选 | 至少 32 个字符的密钥哈希。省略时自动生成。 |
| GITLAB_PAGES_ACCESS_CONTROL_SERVER | 必需 | GitLab 实例 URI，例如 `https://gitlab.example.io`。 |
| GITLAB_PAGES_ACCESS_CLIENT_ID | 必需 | 前面创建的 OAuth 应用的客户端 ID。 |
| GITLAB_PAGES_ACCESS_CLIENT_SECRET | 必需 | 前面创建的 OAuth 应用的客户端密钥。 |
| GITLAB_PAGES_ACCESS_REDIRECT_URI | 必需 | 供 Pages 守护进程接收请求的重定向 URI。请使用未被项目占用的 Pages 域名，例如 `https://projects.example.io`。 |

启用 GitLab Pages 访问控制后，可以在项目的 `General Settings` → `Permissions` 中选择 Pages 的访问权限级别。

#### 外部问题跟踪系统

从 `7.10.0` 版本起，可以在设置面板的“Service Templates”（服务模板）中启用外部问题跟踪系统。

使用 [docker-redmine](https://github.com/sameersbn/docker-redmine) 镜像时，可在启动 Redmine 容器的 docker run 命令中加入 `--volumes-from=gitlab`，进一步集成 GitLab 和 Redmine。

使用上述选项后，Redmine 容器就能访问 `/home/git/data/repositories` 目录。现在可以将 Git 仓库路径添加到 Redmine 项目。例如，若 GitLab 服务器上的项目名为 `opensource/gitlab`，Redmine 容器就可以在 `/home/git/data/repositories/opensource/gitlab.git` 访问对应的裸仓库。

#### 映射宿主机 UID 和 GID

默认情况下，容器以 `git` 用户和同名组运行 GitLab，`uid` 和 `gid` 均为 `1000`。这些 ID 在宿主机上可能另有用途，造成意外的权限问题。从宿主机看，挂载的数据卷归 ID 为 `1000` 的用户或组所有。

容器进程看起来也由宿主机上 ID 为 `1000` 的用户或组运行。要将 `git` 的 `uid` 和 `gid` 映射到宿主机的其他 ID，可传入 `USERMAP_UID` 和 `USERMAP_GID` 环境变量。以下命令将它们映射到宿主机的 `git` 用户和组。

```bash
docker run --name gitlab -it --rm [options] \
    --env "USERMAP_UID=$(id -u git)" --env "USERMAP_GID=$(id -g git)" \
    huchengsheng/gitlab:19.6.3
```

更改映射后，挂载的数据卷 `/home/git/data` 内所有文件和目录的所有者和所属组都必须改为新 ID。以下命令可自动完成此操作。

```bash
docker run --name gitlab -d [OPTIONS] \
    huchengsheng/gitlab:19.6.3 app:sanitize
```

#### Piwik

要用 [Piwik](http://piwik.org/) 监控 GitLab 实例，请设置 `PIWIK_URL` 和 `PIWIK_SITE_ID` 两个选项。
配置示例如下。

- `PIWIK_URL=piwik.example.org`
- `PIWIK_SITE_ID=42`

#### 功能开关

本节介绍管理员可以更改状态的功能开关（见 <https://docs.gitlab.com/ee/administration/feature_flags.html>）。有关项目部署设置中的功能开关，请参阅 <https://docs.gitlab.com/ee/operations/feature_flags.html>。

GitLab 利用功能开关提前部署开发中的功能，再逐步向用户开放。有权访问 [Rails 控制台](https://docs.gitlab.com/ee/administration/feature_flags.html#how-to-enable-and-disable-features-behind-flags)或[功能开关 API](https://docs.gitlab.com/ee/api/features.html) 的 GitLab 管理员可以控制这些开关。`sameersbn/gitlab` 是从源码安装 GitLab 的容器镜像。
各版本的文档中列出了 GitLab 的全部功能开关，见 <https://docs.gitlab.com/ee/user/feature_flags.html>。

对于 `sameersbn/gitlab`，除上述方法外，还可以通过环境变量 [`GITLAB_FEATURE_FLAGS_DISABLE_TARGETS`](#gitlab_feature_flags_disable_targets) 和 [`GITLAB_FEATURE_FLAGS_ENABLE_TARGETS`](#gitlab_feature_flags_enable_targets) 控制开关。
镜像会递归查找 [`${GITLAB_INSTALL_DIR}/config/feature_flags`](https://gitlab.com/gitlab-org/gitlab-foss/-/tree/master/config/feature_flags) 目录（通常为 `/home/git/gitlab/config/feature_flags/`）中的 yml 文件，根据文件列表确定可用的功能开关。

以下是 `docker-compose.yml` 示例的部分内容。

````yml
services:
  gitlab:
    image: huchengsheng/gitlab:19.6.3
    environment:
    - GITLAB_FEATURE_FLAGS_DISABLE_TARGETS=auto_devops_banner_disabled,ci_enable_live_trace
    - GITLAB_FEATURE_FLAGS_ENABLE_TARGETS=git_push_create_all_pipelines,build_service_proxy
````

容器启动后，日志中会出现类似以下的信息。

````sh
...
Configuring gitlab::feature_flags...
- specified feature flags: {:to_be_disabled=>["auto_devops_banner_disabled", "ci_enable_live_trace"], :to_be_enabled=>["git_push_create_all_pipelines", "build_service_proxy"]}
- auto_devops_banner_disabled : off
- ci_enable_live_trace : off
- git_push_create_all_pipelines : on
- build_service_proxy : on
...
````

如果指定的开关名称不在列表中，容器会忽略它们，并在日志中显示类似以下的信息。

````sh
...
Configuring gitlab::feature_flags...
- specified feature flags: {:to_be_disabled=>["auto_devops_banner_disabled", "invalid_flag_name"], :to_be_enabled=>["git_push_create_all_pipelines", "another_invalid_flag_name"]}
- Following flags are probably invalid and have been ignored: invalid_flag_name,another_invalid_flag_name
- auto_devops_banner_disabled : off
- git_push_create_all_pipelines : on
...
````

#### 可用配置参数

*可以使用 docker run 的 `--env-file` 选项，在一个文件中指定所有必需的环境变量，避免命令过长。也可使用 docker-compose。使用 docker-compose 或 Docker Swarm 模式时，还可使用[密钥和配置文件选项](#docker-密钥和配置文件)。*

以下列出了可用于自定义 GitLab 实例的全部选项。

##### `DEBUG`

设为 `true` 可启用入口脚本调试。

##### `TZ`

容器时区，默认为 `UTC`。请使用规范的时区标识符，例如 `Europe/Amsterdam`。参见[可用值列表](https://en.wikipedia.org/wiki/List_of_tz_database_time_zones)。GitLab 应用本身的时区通过 `GITLAB_TIMEZONE` 设置。

##### `GITLAB_HOST`

GitLab 服务器主机名，默认为 `localhost`。

##### `GITLAB_CI_HOST`

从 GitLab CI 迁移时，用此参数设置重定向到 GitLab 服务的地址，让现有 Runner 无需修改即可继续运行。无默认值。

##### `GITLAB_PORT`

GitLab 对外提供服务的端口。GitLab 依此生成正确的 URL，容器内 Nginx 的监听端口不受影响。当 `GITLAB_HTTPS=true` 时默认为 `443`，其他情况下默认为 `80`。

##### `GITLAB_SECRETS_DB_KEY_BASE`

用于加密数据库中的 GitLab CI 机密变量和导入凭据。密钥至少需要 32 个字符，请妥善保管。可以用 `pwgen -Bsv1 64` 生成。从 GitLab CI 迁移时，必须沿用 `GITLAB_CI_SECRETS_DB_KEY_BASE` 的值。无默认值。

##### `GITLAB_SECRETS_SECRET_KEY_BASE`

用于加密会话机密。密钥至少需要 64 个字符，请妥善保管。轮换此密钥影响较小，主要会使已发送的密码重置邮件失效。可以用 `pwgen -Bsv1 64` 生成。无默认值。

##### `GITLAB_SECRETS_OTP_KEY_BASE`

 用于加密 GitLab 一次性密码（OTP）相关数据。密钥至少需要 64 个字符，请妥善保管。**丢失或更改此密钥会导致所有用户的双因素认证失效。** 可以用 `pwgen -Bsv1 64` 生成。无默认值。

##### `GITLAB_SECRETS_ENCRYPTED_SETTINGS_KEY_BASE`

 用于加密 GitLab 设置。密钥至少需要 64 个字符，请妥善保管。**丢失或更改此密钥会导致加密设置失效，并可能造成合并请求等功能报错。** 可以用 `pwgen -Bsv1 64` 生成。无默认值。

##### `GITLAB_SECRETS_ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`

用于 `ActiveRecord::Encryption` 非确定性加密列的基础密钥，对应 `config/secrets.yml` 中的 `active_record_encryption_primary_key`。请使用由字母和数字组成的字符串，建议长度为 32 个字符。配置多个密钥时使用 `["first_primary_key","second_primary_key"]` 格式。在 `docker-compose.yml` 中请勿给值额外加引号。**丢失或更改此密钥会导致加密设置失效，并可能使 API 和网页界面报错。** 无默认值。

##### `GITLAB_SECRETS_ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY`

用于 `ActiveRecord::Encryption` 确定性加密列的基础密钥，对应 `config/secrets.yml` 中的 `active_record_encryption_deterministic_key`。请使用由字母和数字组成的字符串，建议长度为 32 个字符。配置多个密钥时使用 `["first_deterministic_key","second_deterministic_key"]` 格式。在 `docker-compose.yml` 中请勿给值额外加引号。**丢失或更改此密钥会导致加密设置失效，并可能使 API 和网页界面报错。** 无默认值。

##### `GITLAB_SECRETS_ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT`

用于 `ActiveRecord::Encryption` 加密列的盐值，对应 `config/secrets.yml` 中的 `active_record_encryption_key_derivation_salt`。请使用由字母和数字组成的字符串，建议长度为 32 个字符。**丢失或更改盐值会导致加密设置失效，并可能使 API 和网页界面报错。** 无默认值。

##### `GITLAB_TIMEZONE`

GitLab 应用时区，不影响 cron 任务。默认为 `UTC`，参见[可用值列表](http://api.rubyonrails.org/classes/ActiveSupport/TimeZone.html)。影响 cron 的容器时区通过 `TZ` 设置。

##### `GITLAB_ROOT_PASSWORD`

首次运行时 root 用户的密码，默认为 `5iveL!fe`。GitLab 要求长度**至少为 8 个字符**。

##### `GITLAB_ROOT_EMAIL`

首次运行时 root 用户的邮箱，默认为 `admin@example.com`。

##### `GITLAB_EMAIL`

GitLab 服务器的发件邮箱。默认使用 `SMTP_USER` 的值，未设置时使用 `example@example.com`。

##### `GITLAB_EMAIL_DISPLAY_NAME`

GitLab 发送邮件时显示的发件人名称，默认为 `GitLab`。

##### `GITLAB_EMAIL_REPLY_TO`

GitLab 所发邮件的回复地址。默认使用 `GITLAB_EMAIL` 的值，未设置时使用 `noreply@example.com`。

##### `GITLAB_EMAIL_SUBJECT_SUFFIX`

GitLab 发出邮件时添加到主题末尾的后缀。无默认值。

##### `GITLAB_EMAIL_ENABLED`

是否启用 GitLab 邮件发送功能。默认沿用 `SMTP_ENABLED` 的设置。

##### `GITLAB_EMAIL_SMIME_ENABLE`

是否启用邮件 S/MIME 签名，默认为 `false`。

##### `GITLAB_EMAIL_SMIME_KEY_FILE`

未加密的 PEM 格式 S/MIME 私钥文件路径，默认为空（``）。

##### `GITLAB_EMAIL_SMIME_CERT_FILE`

PEM 格式 S/MIME 公钥证书文件路径，默认为空（``）。

##### `GITLAB_DEFAULT_THEME`

默认主题 ID，初始值为 2。可选值为 1 靛蓝、2 深色、3 浅色、4 蓝色、5 绿色、6 浅靛蓝、7 浅蓝、8 浅绿、9 红色、10 浅红。

##### `GITLAB_ISSUE_CLOSING_PATTERN`

匹配关闭议题操作的正则表达式。详见 [GitLab 文档](https://docs.gitlab.com/ee/administration/issue_closing_pattern.html)。默认为 ` \b((?:[Cc]los(?:e[sd]?|ing)|\b[Ff]ix(?:e[sd]|ing)?|\b[Rr]esolv(?:e[sd]?|ing)|\b[Ii]mplement(?:s|ed|ing)?)(:?) +(?:(?:issues? +)?%{issue_ref}(?:(?:, *| +and +)?)|([A-Z][A-Z0-9_]+-\d+))+) `。

##### `GITLAB_INCOMING_EMAIL_ADDRESS`

通过邮件回复时使用的收件地址。默认使用 `IMAP_USER` 的值，未设置时使用 `reply@example.com`。配置方法见[通过邮件回复](http://doc.gitlab.com/ce/incoming_email/README.html)。

##### `GITLAB_INCOMING_EMAIL_ENABLED`

是否启用 GitLab 的邮件回复功能。默认沿用 `IMAP_ENABLED` 的值。

##### `GITLAB_SIGNUP_ENABLED`

是否允许用户注册，仅首次运行时生效。默认为 `true`。

##### `GITLAB_IMPERSONATION_ENABLED`

是否允许管理员以其他用户的身份操作，默认为 `true`。

##### `GITLAB_PROJECTS_LIMIT`

默认的项目数量上限，默认为 `100`。

##### `GITLAB_USERNAME_CHANGE`

是否允许用户更改用户名，默认为 `true`。

##### `GITLAB_CREATE_GROUP`

是否允许用户创建群组，默认为 `true`。

##### `GITLAB_PROJECTS_ISSUES`

新项目是否默认启用*议题*，默认为 `true`。

##### `GITLAB_PROJECTS_MERGE_REQUESTS`

新项目是否默认启用*合并请求*，默认为 `true`。

##### `GITLAB_PROJECTS_WIKI`

新项目是否默认启用 *Wiki*，默认为 `true`。

##### `GITLAB_PROJECTS_SNIPPETS`

新项目是否默认启用*代码片段*，默认为 `false`。

##### `GITLAB_PROJECTS_BUILDS`

新项目是否默认启用*构建*，默认为 `true`。

##### `GITLAB_PROJECTS_CONTAINER_REGISTRY`

新项目是否默认启用*容器镜像仓库（container_registry）*，默认为 `true`。

##### `GITLAB_SHELL_CUSTOM_HOOKS_DIR`

全局自定义钩子目录，默认为 `/home/git/gitlab-shell/hooks`。

##### `GITLAB_WEBHOOK_TIMEOUT`

Webhook 超时时间，默认为 `10` 秒。

##### `GITLAB_NOTIFY_ON_BROKEN_BUILDS`

是否在构建失败时发送通知邮件，默认为 `true`。

##### `GITLAB_NOTIFY_PUSHER`

是否将推送者加入构建失败通知邮件的收件人列表，默认为 `false`。

##### `GITLAB_REPOS_DIR`

容器中的 Git 仓库目录，默认为 `/home/git/data/repositories`。

##### `GITLAB_BACKUP_DIR`

容器中的备份目录，默认为 `/home/git/data/backups`。

##### `GITLAB_BACKUP_DIR_CHOWN`

启动时是否更改备份文件的所有者，默认为 `true`。

##### `GITLAB_BACKUP_DIR_GROUP`

可将备份归入子目录，也可用来指定远程存储上的备份子目录。默认不使用子目录。

##### `GITLAB_BUILDS_DIR`

构建日志目录，默认为 `/home/git/data/builds`。

##### `GITLAB_DOWNLOADS_DIR`

仓库下载目录。用户在项目中点击 **Download Zip** 时，系统会在此目录创建临时 ZIP 文件。默认为 `/home/git/data/tmp/downloads`。

##### `GITLAB_SHARED_DIR`

存放构建产物的目录，默认为 `/home/git/data/shared`。

##### `GITLAB_ARTIFACTS_ENABLED`

是否启用 GitLab 构建产物支持，默认为 `true`。

##### `GITLAB_ARTIFACTS_DIR`

构建产物的存储目录，默认为 `$GITLAB_SHARED_DIR/artifacts`。

##### `AWS_ACCESS_KEY_ID`

对象存储使用的默认 AWS 访问密钥，默认为 `AWS_ACCESS_KEY_ID`。

##### `AWS_SECRET_ACCESS_KEY`

对象存储使用的默认 AWS 访问密钥，默认为 `AWS_SECRET_ACCESS_KEY`。

##### `AWS_REGION`

AWS 区域，默认为 `us-east-1`。

##### `AWS_HOST`

使用 MinIO 等兼容 AWS 的服务时设置此主机名。默认使用 `$AWS_HOST`，其默认值为 `s3.amazon.com`。

##### `AWS_ENDPOINT`

AWS 服务端点，例如 `http://127.0.0.1:9000`。默认为 `nil`。

##### `AWS_PATH_STYLE`

使用 AWS 路径式寻址 host/bucket_name/object，取代 bucket_name.host/object。默认为 `true`。

##### `AWS_SIGNATURE_VERSION`

AWS 签名版本，可选 2 或 4。DigitalOcean Spaces 等服务可能需要版本 2。默认为 `4`。

##### `GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_PROJECT`

对象存储默认使用的 Google 项目。

##### `GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_CLIENT_EMAIL`

对象存储默认使用的 Google 服务账号邮箱。

##### `GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_JSON_KEY_LOCATION`

默认的 Google 密钥文件，默认为 `/gcs/key.json`。

##### `GITLAB_OBJECT_STORE_CONNECTION_PROVIDER`

对象存储的默认连接提供方，默认为 `AWS`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_ENABLED`

是否使用对象存储远程保存构建产物，默认为 `false`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_REMOTE_DIRECTORY`

存放构建产物的存储桶名称，默认为 `artifacts`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_DIRECT_UPLOAD`

设为 true 可直接上传构建产物，无需本地共享存储。默认为 `false`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_BACKGROUND_UPLOAD`

用于限制自动上传的临时选项，默认为 `false`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_PROXY_DOWNLOAD`

是否让所有下载经由 GitLab 转发，避免重定向到对象存储。默认为 `false`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_CONNECTION_PROVIDER`

对象存储连接提供方，可选 `AWS` 或 `Google`。默认为 `$GITLAB_OBJECT_STORE_CONNECTION_PROVIDER`（`AWS`）。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_CONNECTION_AWS_ACCESS_KEY_ID`

访问存储桶的 AWS 访问密钥 ID，默认为 `$AWS_ACCESS_KEY_ID`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_CONNECTION_AWS_SECRET_ACCESS_KEY`

AWS 访问密钥的私密部分，默认为 `$AWS_SECRET_ACCESS_KEY`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_CONNECTION_AWS_REGION`

AWS 区域，默认为 `$AWS_REGION`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_CONNECTION_AWS_HOST`

使用 MinIO 等兼容 AWS 的服务时设置此主机名，默认为 `$AWS_HOST`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_CONNECTION_AWS_ENDPOINT`

AWS 服务端点，例如 `http://127.0.0.1:9000`。默认为 `$AWS_ENDPOINT`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_CONNECTION_AWS_PATH_STYLE`

使用 AWS 路径式寻址 host/bucket_name/object，取代 bucket_name.host/object。默认为 `$AWS_PATH_STYLE`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_CONNECTION_AWS_SIGNATURE_VERSION`

AWS 签名版本，可选 2 或 4。DigitalOcean Spaces 等服务可能需要版本 2。默认为 `$AWS_SIGNATURE_VERSION`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_CONNECTION_GOOGLE_PROJECT`

Google 项目，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_PROJECT`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_CONNECTION_GOOGLE_CLIENT_EMAIL`

Google 服务账号，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_CLIENT_EMAIL`。

##### `GITLAB_ARTIFACTS_OBJECT_STORE_CONNECTION_GOOGLE_JSON_KEY_LOCATION`

默认的 Google 密钥文件，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_JSON_KEY_LOCATION`（`/gcs/key.json`）。

##### `GITLAB_PIPELINE_SCHEDULE_WORKER_CRON`

GitLab 流水线调度任务的 cron 表达式，默认为 `'19 * * * *'`。

##### `GITLAB_LFS_ENABLED`

是否启用 Git LFS，默认为 `true`。

##### `GITLAB_LFS_OBJECTS_DIR`

LFS 对象存储目录，默认为 `$GITLAB_SHARED_DIR/lfs-objects`。

##### `GITLAB_LFS_OBJECT_STORE_ENABLED`

是否使用对象存储远程保存 LFS 对象，默认为 `false`。

##### `GITLAB_LFS_OBJECT_STORE_REMOTE_DIRECTORY`

存放 LFS 对象的存储桶名称，默认为 `lfs-object`。

##### `GITLAB_LFS_OBJECT_STORE_BACKGROUND_UPLOAD`

用于限制自动上传的临时选项，默认为 `false`。

##### `GITLAB_LFS_OBJECT_STORE_PROXY_DOWNLOAD`

是否让所有下载经由 GitLab 转发，避免重定向到对象存储。默认为 `false`。

##### `GITLAB_LFS_OBJECT_STORE_CONNECTION_PROVIDER`

对象存储连接提供方，可选 `AWS` 或 `Google`。默认为 `$GITLAB_OBJECT_STORE_CONNECTION_PROVIDER`（`AWS`）。

##### `GITLAB_LFS_OBJECT_STORE_CONNECTION_AWS_ACCESS_KEY_ID`

访问存储桶的 AWS 访问密钥 ID，默认为 `AWS_ACCESS_KEY_ID`。

##### `GITLAB_LFS_OBJECT_STORE_CONNECTION_AWS_SECRET_ACCESS_KEY`

AWS 访问密钥的私密部分，默认为 `AWS_SECRET_ACCESS_KEY`。

##### `GITLAB_LFS_OBJECT_STORE_CONNECTION_AWS_REGION`

AWS 区域，默认为 `$AWS_REGION`。

##### `GITLAB_LFS_OBJECT_STORE_CONNECTION_AWS_HOST`

使用 MinIO 等兼容 AWS 的服务时设置此主机名，默认为 `$AWS_HOST`。

##### `GITLAB_LFS_OBJECT_STORE_CONNECTION_AWS_ENDPOINT`

AWS 服务端点，例如 `http://127.0.0.1:9000`。默认为 `$AWS_ENDPOINT`。

##### `GITLAB_LFS_OBJECT_STORE_CONNECTION_AWS_PATH_STYLE`

使用 AWS 路径式寻址 host/bucket_name/object，取代 bucket_name.host/object。默认为 `$AWS_PATH_STYLE`。

##### `GITLAB_LFS_OBJECT_STORE_CONNECTION_AWS_SIGNATURE_VERSION`

AWS 签名版本，可选 2 或 4。DigitalOcean Spaces 等服务可能需要版本 2。默认为 `$AWS_SIGNATURE_VERSION`。

##### `GITLAB_LFS_OBJECT_STORE_CONNECTION_GOOGLE_PROJECT`

Google 项目，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_PROJECT`。

##### `GITLAB_LFS_OBJECT_STORE_CONNECTION_GOOGLE_CLIENT_EMAIL`

Google 服务账号，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_CLIENT_EMAIL`。

##### `GITLAB_LFS_OBJECT_STORE_CONNECTION_GOOGLE_JSON_KEY_LOCATION`

默认的 Google 密钥文件，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_JSON_KEY_LOCATION`（`/gcs/key.json`）。

##### `GITLAB_PACKAGES_ENABLED`

是否启用软件包功能，默认为 `true`。

##### `GITLAB_PACKAGES_DIR`

软件包数据目录，默认为 `$GITLAB_SHARED_DIR/packages`。

##### `GITLAB_PACKAGES_OBJECT_STORE_ENABLED`

是否使用对象存储远程保存软件包，默认为 `false`。

##### `GITLAB_PACKAGES_OBJECT_STORE_REMOTE_DIRECTORY`

存放软件包的存储桶名称，默认为 `packages`。

##### `GITLAB_PACKAGES_OBJECT_STORE_DIRECT_UPLOAD`

设为 true 可直接上传软件包，无需本地共享存储。默认为 `false`。

##### `GITLAB_PACKAGES_OBJECT_STORE_BACKGROUND_UPLOAD`

用于限制自动上传的临时选项，默认为 `false`。

##### `GITLAB_PACKAGES_OBJECT_STORE_PROXY_DOWNLOAD`

是否让所有下载经由 GitLab 转发，避免重定向到对象存储。默认为 `false`。

##### `GITLAB_PACKAGES_OBJECT_STORE_CONNECTION_PROVIDER`

对象存储连接提供方，可选 `AWS` 或 `Google`。默认为 `$GITLAB_OBJECT_STORE_CONNECTION_PROVIDER`（`AWS`）。

##### `GITLAB_PACKAGES_OBJECT_STORE_CONNECTION_AWS_ACCESS_KEY_ID`

访问存储桶的 AWS 访问密钥 ID，默认为 `$AWS_ACCESS_KEY_ID`。

##### `GITLAB_PACKAGES_OBJECT_STORE_CONNECTION_AWS_SECRET_ACCESS_KEY`

AWS 访问密钥的私密部分，默认为 `$AWS_SECRET_ACCESS_KEY`。

##### `GITLAB_PACKAGES_OBJECT_STORE_CONNECTION_AWS_REGION`

AWS 区域，默认为 `$AWS_REGION`。

##### `GITLAB_PACKAGES_OBJECT_STORE_CONNECTION_AWS_HOST`

使用 MinIO 等兼容 AWS 的服务时设置此主机名，默认为 `$AWS_HOST`。

##### `GITLAB_PACKAGES_OBJECT_STORE_CONNECTION_AWS_ENDPOINT`

AWS 服务端点，例如 `http://127.0.0.1:9000`。默认为 `$AWS_ENDPOINT`。

##### `GITLAB_PACKAGES_OBJECT_STORE_CONNECTION_AWS_PATH_STYLE`

使用 AWS 路径式寻址 host/bucket_name/object，取代 bucket_name.host/object。默认为 `AWS_PATH_STYLE`。

##### `GITLAB_PACKAGES_OBJECT_STORE_CONNECTION_GOOGLE_PROJECT`

Google 项目，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_PROJECT`。

##### `GITLAB_PACKAGES_OBJECT_STORE_CONNECTION_GOOGLE_CLIENT_EMAIL`

Google 服务账号，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_CLIENT_EMAIL`。

##### `GITLAB_PACKAGES_OBJECT_STORE_CONNECTION_GOOGLE_JSON_KEY_LOCATION`

默认的 Google 密钥文件，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_JSON_KEY_LOCATION`（`/gcs/key.json`）。

##### `GITLAB_TERRAFORM_STATE_ENABLED`

是否启用 Terraform 状态管理，默认为 `true`。

##### `GITLAB_TERRAFORM_STATE_STORAGE_PATH`

Terraform 状态数据目录，默认为 `$GITLAB_SHARED_DIR/terraform_state`。

##### `GITLAB_TERRAFORM_STATE_OBJECT_STORE_ENABLED`

是否使用对象存储远程保存 Terraform 状态，默认为 `false`。

##### `GITLAB_TERRAFORM_STATE_OBJECT_STORE_REMOTE_DIRECTORY`

存放 Terraform 状态的存储桶名称，默认为 `terraform_state`。

##### `GITLAB_TERRAFORM_STATE_OBJECT_STORE_CONNECTION_PROVIDER`

对象存储连接提供方，可选 AWS 或 Google。默认使用 $GITLAB_OBJECT_STORE_CONNECTION_PROVIDER（即 AWS）。

##### `GITLAB_TERRAFORM_STATE_OBJECT_STORE_CONNECTION_AWS_ACCESS_KEY_ID`

访问存储桶的 AWS 访问密钥 ID，默认为 `$AWS_ACCESS_KEY_ID`。

##### `GITLAB_TERRAFORM_STATE_OBJECT_STORE_CONNECTION_AWS_SECRET_ACCESS_KEY`

AWS 访问密钥的私密部分，默认为 `$AWS_SECRET_ACCESS_KEY`。

##### `GITLAB_TERRAFORM_STATE_OBJECT_STORE_CONNECTION_AWS_REGION`

AWS 区域，默认为 `$AWS_REGION`。

##### `GITLAB_TERRAFORM_STATE_OBJECT_STORE_CONNECTION_AWS_HOST`

使用 MinIO 等兼容 AWS 的服务时设置此主机名，默认为 `$AWS_HOST`。

##### `GITLAB_TERRAFORM_STATE_OBJECT_STORE_CONNECTION_AWS_ENDPOINT`

AWS 服务端点，例如 `http://127.0.0.1:9000`。默认为 `$AWS_ENDPOINT`。

##### `GITLAB_TERRAFORM_STATE_OBJECT_STORE_CONNECTION_AWS_PATH_STYLE`

使用 AWS 路径式寻址 host/bucket_name/object，取代 bucket_name.host/object。默认为 `AWS_PATH_STYLE`。

##### `GITLAB_TERRAFORM_STATE_OBJECT_STORE_CONNECTION_GOOGLE_PROJECT`

Google 项目，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_PROJECT`。

##### `GITLAB_TERRAFORM_STATE_OBJECT_STORE_CONNECTION_GOOGLE_CLIENT_EMAIL`

Google 服务账号，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_CLIENT_EMAIL`。

##### `GITLAB_TERRAFORM_STATE_OBJECT_STORE_CONNECTION_GOOGLE_JSON_KEY_LOCATION`

默认的 Google 密钥文件，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_JSON_KEY_LOCATION`（`/gcs/key.json`）。

##### `GITLAB_UPLOADS_STORAGE_PATH`

上传对象的存储位置，默认为 `$GITLAB_SHARED_DIR/public`。

##### `GITLAB_UPLOADS_BASE_DIR`

`GITLAB_UPLOADS_STORAGE_PATH` 的路径映射，默认为 `uploads/-/system`。

##### `GITLAB_UPLOADS_OBJECT_STORE_ENABLED`

是否使用对象存储远程保存上传文件，默认为 `false`。

##### `GITLAB_UPLOADS_OBJECT_STORE_REMOTE_DIRECTORY`

存放上传文件的存储桶名称，默认为 `uploads`。

##### `GITLAB_UPLOADS_OBJECT_STORE_BACKGROUND_UPLOAD`

用于限制自动上传的临时选项，默认为 `false`。

##### `GITLAB_UPLOADS_OBJECT_STORE_PROXY_DOWNLOAD`

是否让所有下载经由 GitLab 转发，避免重定向到对象存储。默认为 `false`。

##### `GITLAB_UPLOADS_OBJECT_STORE_CONNECTION_PROVIDER`

对象存储连接提供方，可选 `AWS` 或 `Google`。默认为 `$GITLAB_OBJECT_STORE_CONNECTION_PROVIDER`（`AWS`）。

##### `GITLAB_UPLOADS_OBJECT_STORE_CONNECTION_AWS_ACCESS_KEY_ID`

访问存储桶的 AWS 访问密钥 ID，默认为 `AWS_ACCESS_KEY_ID`。

##### `GITLAB_UPLOADS_OBJECT_STORE_CONNECTION_AWS_SECRET_ACCESS_KEY`

AWS 访问密钥的私密部分，默认为 `AWS_SECRET_ACCESS_KEY`。

##### `GITLAB_UPLOADS_OBJECT_STORE_CONNECTION_AWS_REGION`

AWS 区域，默认为 `$AWS_REGION`。

##### `GITLAB_UPLOADS_OBJECT_STORE_CONNECTION_AWS_HOST`

使用 MinIO 等兼容 AWS 的服务时设置此主机名，默认为 `$AWS_HOST`。

##### `GITLAB_UPLOADS_OBJECT_STORE_CONNECTION_AWS_ENDPOINT`

AWS 服务端点，例如 `http://127.0.0.1:9000`。默认为 `$AWS_ENDPOINT`。

##### `GITLAB_UPLOADS_OBJECT_STORE_CONNECTION_AWS_PATH_STYLE`

使用 AWS 路径式寻址 host/bucket_name/object，取代 bucket_name.host/object。默认为 `AWS_PATH_STYLE`。

##### `GITLAB_UPLOADS_OBJECT_STORE_CONNECTION_GOOGLE_PROJECT`

Google 项目，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_PROJECT`。

##### `GITLAB_UPLOADS_OBJECT_STORE_CONNECTION_GOOGLE_CLIENT_EMAIL`

Google 服务账号，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_CLIENT_EMAIL`。

##### `GITLAB_UPLOADS_OBJECT_STORE_CONNECTION_GOOGLE_JSON_KEY_LOCATION`

默认的 Google 密钥文件，默认为 `$GITLAB_OBJECT_STORE_CONNECTION_GOOGLE_JSON_KEY_LOCATION`（`/gcs/key.json`）。

##### `GITLAB_MATTERMOST_ENABLED`

是否启用 GitLab Mattermost 集成以显示 *Add Mattermost* 按钮，默认为 `false`。

##### `GITLAB_MATTERMOST_URL`

Mattermost 的 URL，默认为 `https://mattermost.example.com`。

##### `GITLAB_BACKUP_SCHEDULE`

设置用于自动备份的 cron 任务。可选值为 `disable`、`daily`、`weekly` 或 `monthly`。默认关闭。

##### `GITLAB_BACKUP_EXPIRY`

备份保留时间，以秒为单位，超过该时间后删除。默认情况下，停用自动备份时永久保留（0 秒），启用时保留 7 天（604800 秒）。

##### `GITLAB_BACKUP_PG_SCHEMA`

指定要备份的 PostgreSQL 模式。无默认值，即备份所有模式。参见 #524。

##### `GITLAB_BACKUP_ARCHIVE_PERMISSIONS`

备份归档的文件权限，默认为 `0600`。[查看说明](http://doc.gitlab.com/ce/raketasks/backup_restore.html#backup-archive-permissions)

##### `GITLAB_BACKUP_TIME`

自动备份的执行时间，采用 `HH:MM` 格式，默认为 `04:00`。

##### `GITLAB_BACKUP_SKIP`

备份时跳过的部分，默认为空，即 `lfs,uploads`。[查看说明](http://doc.gitlab.com/ce/raketasks/backup_restore.html#create-a-backup-of-the-gitlab-system)

##### `GITLAB_SSH_HOST`

SSH 主机名，默认为 **GITLAB_HOST**。

##### `GITLAB_SSH_LISTEN_PORT`

SSHD 监听的 SSH 端口，默认为 `22`。

##### `GITLAB_SSH_MAXSTARTUPS`

SSH 的 MaxStartups 参数，默认为 `10:30:60`。

##### `GITLAB_SSH_PORT`

对外提供的 SSH 端口号，默认为 `$GITLAB_SSH_LISTEN_PORT`。

##### `GITLAB_RELATIVE_URL_ROOT`

GitLab 服务器的相对 URL，例如 `/git`。无默认值。

##### `GITLAB_TRUSTED_PROXIES`

将反向代理的 IP 地址加入受信任代理列表。否则用户的登录来源会显示为该地址。目前仅允许一项。无默认值。

##### `GITLAB_REGISTRY_ENABLED`

是否启用 GitLab 容器镜像仓库，默认为 `false`。

##### `GITLAB_REGISTRY_HOST`

GitLab 镜像仓库主机名，默认为 `registry.example.com`。

##### `GITLAB_REGISTRY_PORT`

GitLab 镜像仓库端口，默认为 `443`。

##### `GITLAB_REGISTRY_API_URL`

GitLab 镜像仓库 API 地址，默认为 `http://localhost:5000`。

##### `GITLAB_REGISTRY_KEY_PATH`

GitLab 镜像仓库密钥路径，默认为 `config/registry.key`。

##### `GITLAB_REGISTRY_DIR`

与镜像仓库共享的容器镜像存储目录，默认为 `$GITLAB_SHARED_DIR/registry`。

##### `GITLAB_REGISTRY_ISSUER`

GitLab 镜像仓库令牌签发者，默认为 `gitlab-issuer`。

##### `GITLAB_REGISTRY_GENERATE_INTERNAL_CERTIFICATES`

设为 `true` 可生成用于 Docker Registry 与 GitLab 内部通信的 SSL 密钥。自签名证书的私钥会写入 `$GITLAB_REGISTRY_KEY_PATH` 指定的位置，例如 `/certs/registry.key`。证书文件保存在同一目录，文件名相同，扩展名从 `key` 改为 `crt`，例如 `/certs/registry.crt`。

##### `GITLAB_PAGES_ENABLED`

是否启用 GitLab Pages，默认为 `false`。

##### `GITLAB_PAGES_DOMAIN`

GitLab Pages 域名，默认为 `example.com`。

##### `GITLAB_PAGES_DIR`

存放所有 GitLab Pages 站点的目录，默认为 `$GITLAB_SHARED_DIR/pages`。

##### `GITLAB_PAGES_PORT`

Nginx 为 GitLab Pages 使用的端口，默认为 `80`。

##### `GITLAB_PAGES_HTTPS`

是否为 GitLab Pages 启用 HTTPS 并使用 gitlab-pages-ssl 配置，默认为 `false`。

##### `GITLAB_PAGES_ARTIFACTS_SERVER`

设为 `true` 可启用 Pages 构建产物服务器，默认已启用。

##### `GITLAB_PAGES_ARTIFACTS_SERVER_URL`

如果启用了 `GITLAB_PAGES_ARTIFACTS_SERVER`，请设置 GitLab Pages API 端点，例如 `https://example.com/api/v4`。无默认值。

##### `GITLAB_PAGES_EXTERNAL_HTTP`

设置 GitLab Pages 的外部 HTTP 监听地址，使用独立端口接收请求。默认关闭。

##### `GITLAB_PAGES_EXTERNAL_HTTPS`

设置 GitLab Pages 的外部 HTTPS 监听地址，使用独立端口接收请求。默认关闭。

##### `GITLAB_PAGES_ACCESS_CONTROL`

设为 `true` 可启用 Pages 访问控制，根据用户在项目中的成员身份限制站点访问。默认关闭。

##### `GITLAB_PAGES_NGINX_PROXY`

是否关闭 GitLab Pages 的 Nginx 代理，默认为 `true`。设为 `false` 会关闭通向 Pages 守护进程的 Nginx 代理，适用于使用自有 HTTP 负载均衡器并配置 Pages 自定义域名的场景。

##### `GITLAB_PAGES_ACCESS_SECRET`

密钥哈希，至少 32 个字符。省略时自动生成。

##### `GITLAB_PAGES_ACCESS_CONTROL_SERVER`

GitLab 实例的 URI，例如 `https://gitlab.example.io`。

##### `GITLAB_PAGES_ACCESS_CLIENT_ID`

前面创建的 OAuth 应用的客户端 ID。

##### `GITLAB_PAGES_ACCESS_CLIENT_SECRET`

前面创建的 OAuth 应用的客户端密钥。

##### `GITLAB_PAGES_ACCESS_REDIRECT_URI`

重定向 URI。请使用未被项目占用的 Pages 域名，将请求转至 Pages 守护进程，例如 `https://projects.example.io/auth`。

##### `GITLAB_HTTPS`

设为 `true` 可启用 HTTPS，默认关闭。

##### `GITALY_CLIENT_PATH`

Gitaly 默认路径，默认为 `/home/git/gitaly`。

##### `GITALY_TOKEN`

Gitaly 访问令牌，默认为空。

##### `GITLAB_MONITORING_UNICORN_SAMPLER_INTERVAL`

Unicorn 套接字指标的采样间隔，单位为秒，默认为 `10`。

##### `GITLAB_MONITORING_IP_WHITELIST`

允许访问监控端点的 IP 地址列表。无默认值。

##### `GITLAB_MONITORING_SIDEKIQ_EXPORTER_ENABLED`

设为 `true` 可启用 Sidekiq 指标导出器，默认已启用。

##### `GITLAB_MONITORING_SIDEKIQ_EXPORTER_ADDRESS`

Sidekiq 指标导出器地址，默认为 `0.0.0.0`。

##### `GITLAB_MONITORING_SIDEKIQ_EXPORTER_PORT`

Sidekiq 指标导出器端口，默认为 `3807`。

##### `GITLAB_CONTENT_SECURITY_POLICY_ENABLED`

设为 `true` 可启用[内容安全策略](https://guides.rubyonrails.org/security.html#content-security-policy)，默认已启用。

##### `GITLAB_CONTENT_SECURITY_POLICY_REPORT_ONLY`

设为 `true` 可设置 `Content-Security-Policy-Report-Only` 响应头，默认关闭。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_BASE_URI`

`Content-Security-Policy` 响应头中 `base-uri` 指令的值。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_CHILD_SRC`

`Content-Security-Policy` 响应头中 `child-src` 指令的值。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_CONNECT_SRC`

`Content-Security-Policy` 响应头中 `connect-src` 指令的值，默认为 `'self' http://localhost:* ws://localhost:* wss://localhost:*`。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_DEFAULT_SRC`

`Content-Security-Policy` 响应头中 `default-src` 指令的值，默认为 `'self'`。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_FONT_SRC`

`Content-Security-Policy` 响应头中 `font-src` 指令的值。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_FORM_ACTION`

`Content-Security-Policy` 响应头中 `form-action` 指令的值。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_FRAME_ANCESTORS`

`Content-Security-Policy` 响应头中 `frame-ancestors` 指令的值，默认为 `'self'`。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_FRAME_SRC`

`Content-Security-Policy` 响应头中 `frame-src` 指令的值，默认为 `'self' https://www.google.com/recaptcha/ https://www.recaptcha.net/ https://content.googleapis.com https://content-compute.googleapis.com https://content-cloudbilling.googleapis.com https://content-cloudresourcemanager.googleapis.com`。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_IMG_SRC`

`Content-Security-Policy` 响应头中 `img-src` 指令的值，默认为 `* data: blob:`。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_MANIFEST_SRC`

`Content-Security-Policy` 响应头中 `manifest-src` 指令的值。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_MEDIA_SRC`

`Content-Security-Policy` 响应头中 `media-src` 指令的值。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_OBJECT_SRC`

`Content-Security-Policy` 响应头中 `object-src` 指令的值，默认为 `'none'`。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_SCRIPT_SRC`

`Content-Security-Policy` 响应头中 `script-src` 指令的值，默认为 `'self' 'unsafe-eval' http://localhost:* https://www.google.com/recaptcha/ https://www.recaptcha.net/ https://www.gstatic.com/recaptcha/ https://apis.google.com`。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_STYLE_SRC`

`Content-Security-Policy` 响应头中 `style-src` 指令的值，默认为 `'self' 'unsafe-inline'`。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_WORKER_SRC`

`Content-Security-Policy` 响应头中 `worker-src` 指令的值，默认为 `'self' blob:`。

##### `GITLAB_CONTENT_SECURITY_POLICY_DIRECTIVES_REPORT_URI`

`Content-Security-Policy` 响应头中 `report-uri` 指令的值。

##### `GITLAB_FEATURE_FLAGS_DISABLE_TARGETS`

要禁用的功能开关名称，用逗号分隔，不能包含空白字符。
各版本的文档中列出了 GitLab 的全部功能开关，见 <https://docs.gitlab.com/ee/user/feature_flags.html>。
容器日志会显示功能开关的名称和状态。部分开关由 GitLab 自行隐式启用或禁用，不会出现在容器日志中。
无默认值。

##### `GITLAB_FEATURE_FLAGS_ENABLE_TARGETS`

用法与 [`GITLAB_FEATURE_FLAGS_DISABLE_TARGETS`](#gitlab_feature_flags_enable_targets) 相同，用于启用指定功能开关。无默认值。

##### `SSL_SELF_SIGNED`

使用自签名 SSL 证书时设为 `true`。默认为 `false`。

##### `SSL_CERTIFICATE_PATH`

SSL 证书路径，默认为 `/home/git/data/certs/gitlab.crt`。

##### `SSL_KEY_PATH`

SSL 私钥路径，默认为 `/home/git/data/certs/gitlab.key`。

##### `SSL_DHPARAM_PATH`

DH 参数文件路径，默认为 `/home/git/data/certs/dhparam.pem`。

##### `SSL_VERIFY_CLIENT`

使用 `SSL_CA_CERTIFICATES_PATH` 文件验证客户端证书，或将此变量设为 `on` 启用验证。默认为 `off`。

##### `SSL_CA_CERTIFICATES_PATH`

受信任的 SSL 证书列表，默认为 `/home/git/data/certs/ca.crt`。

##### `SSL_REGISTRY_KEY_PATH`

GitLab 容器镜像仓库的 SSL 私钥路径，默认为 `/home/git/data/certs/registry.key`。

##### `SSL_REGISTRY_CERT_PATH`

GitLab 容器镜像仓库的 SSL 证书路径，默认为 `/home/git/data/certs/registry.crt`。

##### `SSL_PAGES_KEY_PATH`

GitLab Pages 的 SSL 私钥路径，默认为 `/home/git/data/certs/pages.key`。

##### `SSL_PAGES_CERT_PATH`

GitLab Pages 的 SSL 证书路径，默认为 `/home/git/data/certs/pages.crt`。

##### `SSL_CIPHERS`

支持的 SSL 密码套件列表，默认为 `ECDHE-RSA-AES256-GCM-SHA384:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-RSA-AES256-SHA384:ECDHE-RSA-AES128-SHA256:ECDHE-RSA-AES256-SHA:ECDHE-RSA-AES128-SHA:ECDHE-RSA-DES-CBC3-SHA:AES256-GCM-SHA384:AES128-GCM-SHA256:AES256-SHA256:AES128-SHA256:AES256-SHA:AES128-SHA:DES-CBC3-SHA:!aNULL:!eNULL:!EXPORT:!DES:!MD5:!PSK:!RC4`。

##### `SSL_PROTOCOLS`

支持的 SSL 协议列表，默认为 `TLSv1 TLSv1.1 TLSv1.2 TLSv1.3`。

##### `SSL_PAGES_CIPHERS`

GitLab Pages 支持的 SSL 密码套件列表，默认为 `SSL_CIPHERS`。

##### `SSL_PAGES_PROTOCOLS`

GitLab Pages 支持的 SSL 协议列表，默认为 `SSL_PROTOCOLS`。

##### `SSL_REGISTRY_CIPHERS`

GitLab 容器镜像仓库支持的 SSL 密码套件列表，默认为 `SSL_CIPHERS`。

##### `SSL_REGISTRY_PROTOCOLS`

GitLab 容器镜像仓库支持的 SSL 协议列表，默认为 `SSL_PROTOCOLS`。

##### `NGINX_WORKERS`

Nginx 启动的工作进程数，默认为 `1`。

##### `NGINX_SERVER_NAMES_HASH_BUCKET_SIZE`

设置服务器名称哈希表的桶大小。若 server_names 过长，或 Nginx 报出 *nginx: [emerg] could not build server_names_hash, you should increase server_names_hash_bucket_size:..*，请将此值按 2 的幂次增大。默认为 `32`。

##### `NGINX_HSTS_ENABLED`

关闭 HSTS 的高级选项，仅使用 SSL 时有效。默认为 `true`。应用场景见 [#138](https://github.com/sameersbn/docker-gitlab/issues/138)。

##### `NGINX_HSTS_MAXAGE`

在 GitLab 的 Nginx 虚拟主机配置中设置 HSTS 的 max-age，仅使用 SSL 时有效。默认为 `31536000`。

##### `NGINX_PROXY_BUFFERING`

是否启用 `proxy_buffering`，默认为 `off`。

##### `NGINX_ACCEL_BUFFERING`

是否启用 `X-Accel-Buffering` 响应头，默认为 `no`。

##### `NGINX_X_FORWARDED_PROTO`

GitLab 的 Nginx 虚拟主机中用于设置 `proxy_set_header X-Forwarded-Proto` 的高级选项。当 `GITLAB_HTTPS` 为 `true` 时，默认为 `https`，否则默认为 `$scheme`。

##### `NGINX_REAL_IP_RECURSIVE`

Docker 容器位于反向代理后方时，如不希望将代理 IP 显示为客户端地址，请设为 `on`。默认为 `off`。

##### `NGINX_REAL_IP_TRUSTED_ADDRESSES`

将反向代理添加到 `NGINX_REAL_IP_TRUSTED_ADDRESSES` 后，Nginx 可以查找其他地址作为客户端地址。目前仅允许一项。无默认值。

##### `NGINX_CUSTOM_GITLAB_SERVER_CONFIG`

可添加自定义 Nginx 配置，例如为特定 location 设置代理。此高级选项类似于在 gitlab-omnibus 中将 `nginx['custom_gitlab_server_config']` 设置为 `gitlab.rb`。无默认值。

##### `REDIS_HOST`

Redis 服务器主机名，默认为 `localhost`。

##### `REDIS_PORT`

Redis 连接端口，默认为 `6379`。

##### `REDIS_DB_NUMBER`

Redis 数据库编号，默认为 0。

##### `PUMA_WORKERS`

Puma 启动的工作进程数，默认为 `3`。

##### `PUMA_TIMEOUT`

Puma 工作进程的超时时间，默认为 `60` 秒。

##### `PUMA_THREADS_MIN`

Puma 最小线程数，默认为 `1`。

##### `PUMA_THREADS_MAX`

Puma 最大线程数，默认为 `16`。

##### `PUMA_PER_WORKER_MAX_MEMORY_MB`

每个 Puma 工作进程的内存上限，默认为 `1024`。

##### `PUMA_MASTER_MAX_MEMORY_MB`

Puma 主进程的内存上限，默认为 `800`。

##### `SIDEKIQ_CONCURRENCY`

Sidekiq 的并发任务数，默认为 `25`。

##### `SIDEKIQ_SHUTDOWN_TIMEOUT`

Sidekiq 关闭超时时间，默认为 `4`。

##### `SIDEKIQ_MEMORY_KILLER_MAX_RSS`

非零值会启用 SidekiqMemoryKiller，默认为 `2000000`。更多选项见[配置 MemoryKiller](http://doc.gitlab.com/ce/operations/sidekiq_memory_killer.html)。

##### `GITLAB_SIDEKIQ_LOG_FORMAT`

Sidekiq 使用的日志格式，默认为 `json`。

##### `DB_ADAPTER`

数据库类型，目前仅支持 PostgreSQL。可选值为 `postgresql`，默认为 `postgresql`。

##### `DB_ENCODING`

数据库编码。当 `DB_ADAPTER` 为 `postgresql` 时，默认编码为 `utf8`。

##### `DB_HOST`

数据库服务器主机名，默认为 `localhost`。

##### `DB_PORT`

数据库服务器端口，PostgreSQL 默认为 `5432`。

##### `DB_NAME`

数据库名，默认为 `gitlabhq_production`。

##### `DB_USER`

数据库用户名，默认为 `root`。

##### `DB_PASS`

数据库密码，默认不设置密码。

##### `DB_POOL`

数据库连接池大小，默认为 `10`。

##### `DB_PREPARED_STATEMENTS`

是否使用数据库预处理语句。无默认值。与 [PgBouncer](https://pgbouncer.github.io/) 配合使用时请设为 `false`。

##### `SMTP_ENABLED`

是否通过 SMTP 发送邮件。若已定义 `SMTP_USER`，默认为 `true`，否则默认为 `false`。

##### `SMTP_DOMAIN`

SMTP 域名，默认为 `www.gmail.com`。

##### `SMTP_HOST`

SMTP 服务器主机名，默认为 `smtp.gmail.com`。

##### `SMTP_PORT`

SMTP 服务器端口，默认为 `587`。

##### `SMTP_USER`

SMTP 用户名。

##### `SMTP_PASS`

SMTP 密码。

##### `SMTP_STARTTLS`

是否启用 STARTTLS，默认为 `true`。

##### `SMTP_TLS`

是否启用 SSL/TLS，默认为 `false`。

##### `SMTP_OPENSSL_VERIFY_MODE`

SMTP 的 OpenSSL 验证模式。可选值为 `none`、`peer`、`client_once` 和 `fail_if_no_peer_cert`，默认为 `none`。

##### `SMTP_AUTHENTICATION`

SMTP 身份验证方式。若已设置 `SMTP_USER`，默认为 `login`。

##### `SMTP_CA_ENABLED`

是否为 SMTP 邮件配置启用自定义 CA 证书，默认为 `false`。

##### `SMTP_CA_PATH`

SMTP 邮件配置中的 `ca_path` 参数，默认为 `/home/git/data/certs`。

##### `SMTP_CA_FILE`

SMTP 邮件配置中的 `ca_file` 参数，默认为 `/home/git/data/certs/ca.crt`。

##### `IMAP_ENABLED`

是否通过 IMAP 接收邮件。若已定义 `IMAP_USER`，默认为 `true`，否则默认为 `false`。

##### `IMAP_HOST`

IMAP 服务器主机名，默认为 `imap.gmail.com`。

##### `IMAP_PORT`

IMAP 服务器端口，默认为 `993`。

##### `IMAP_USER`

IMAP 用户名。

##### `IMAP_PASS`

IMAP 密码。

##### `IMAP_SSL`

是否启用 SSL，默认为 `true`。

##### `IMAP_STARTTLS`

是否启用 STARTTLS，默认为 `false`。

##### `IMAP_MAILBOX`

接收来信的邮件文件夹名称，默认为 `inbox`。

##### `LDAP_ENABLED`

是否启用 LDAP，默认为 `false`。

##### `LDAP_LABEL`

登录页 LDAP 服务器选项卡的标签，默认为 LDAP。

##### `LDAP_HOST`

LDAP 主机名。

##### `LDAP_PORT`

LDAP 端口，默认为 `389`。

##### `LDAP_UID`

LDAP 用户标识属性（UID），默认为 `sAMAccountName`。

##### `LDAP_METHOD`

LDAP 连接方式。可选值为 `simple_tls`、`start_tls` 和 `plain`，默认为 `plain`。

##### `LDAP_VERIFY_SSL`

使用 `LDAP_METHOD: 'simple_tls'` 或 `LDAP_METHOD: 'start_tls'` 时是否验证 LDAP 的 SSL 证书，默认为 `true`。

##### `LDAP_CA_FILE`

包含 PEM 格式 CA 证书的文件路径，默认为空（``）。

##### `LDAP_SSL_VERSION`

OpenSSL 默认版本不适用时，可指定 SSL 版本，例如 TLSv1_1。默认为空（``）。

##### `LDAP_BIND_DN`

无默认值。

##### `LDAP_PASS`

LDAP 密码。

##### `LDAP_TIMEOUT`

LDAP 查询超时时间，单位为秒，默认为 `10`。

##### `LDAP_ACTIVE_DIRECTORY`

指定 LDAP 服务器是否为 Active Directory。若使用其他 LDAP 服务器，请设为 `false`。默认为 `true`。

##### `LDAP_ALLOW_USERNAME_OR_EMAIL_LOGIN`

启用后，GitLab 会忽略用户登录时提交的 LDAP 用户名中第一个 '@' 之后的所有内容。当 `LDAP_UID` 为 `userPrincipalName` 时，默认为 `false`，否则默认为 `true`。

##### `LDAP_BLOCK_AUTO_CREATED_USERS`

锁定这些用户，直到管理员批准。默认为 `false`。

##### `LDAP_BASE`

搜索用户的基准目录。无默认值。

##### `LDAP_USER_FILTER`

LDAP 用户过滤条件。无默认值。

##### `LDAP_USER_ATTRIBUTE_USERNAME`

用于标识用户的属性字段，默认为 `['uid', 'userid', 'sAMAccountName']`。

##### `LDAP_USER_ATTRIBUTE_MAIL`

用于显示邮箱地址的属性字段，默认为 `['mail', 'email', 'userPrincipalName']`。

##### `LDAP_USER_ATTRIBUTE_NAME`

用户名对应的属性字段，默认为 `cn`。

##### `LDAP_USER_ATTRIBUTE_FIRSTNAME`

名字对应的属性字段，默认为 `givenName`。

##### `LDAP_USER_ATTRIBUTE_LASTNAME`

 姓氏对应的属性字段，默认为 `sn`。

##### `LDAP_LOWERCASE_USERNAMES`

是否由 GitLab 将 LDAP 用户名转换为小写，默认为 `false`。

##### `LDAP_PREVENT_LDAP_SIGN_IN`

设为 `true` 可[禁用 LDAP 网页登录](https://docs.gitlab.com/ce/administration/auth/ldap/#disable-ldap-web-sign-in)，默认为 `false`。

##### `OAUTH_ENABLED`

是否启用 OAuth。配置了任一受支持的 OAuth 提供方时，默认为 `true`，否则默认为 `false`。

##### `OAUTH_AUTO_SIGN_IN_WITH_PROVIDER`

自动通过指定的 OAuth 提供方登录，跳过 GitLab 登录页。可选值为 `cas3`、`github`、`bitbucket`、`gitlab`、`google_oauth2`、`facebook`、`twitter`、`saml`、`crowd`、`auth0` 和 `azure_oauth2`。无默认值。

##### `OAUTH_ALLOW_SSO`

用于单点登录的 OAuth 提供方列表，用逗号分隔。用户无需事先拥有账号，身份验证成功后会自动创建账号。可选值为 `cas3`、`github`、`bitbucket`、`gitlab`、`google_oauth2`、`facebook`、`twitter`、`saml`、`crowd`、`auth0` 和 `azure_oauth2`。无默认值。

##### `OAUTH_BLOCK_AUTO_CREATED_USERS`

锁定这些用户，直到管理员批准。默认为 `true`。

##### `OAUTH_AUTO_LINK_LDAP_USER`

在 LDAP 服务器上查找新用户。若找到 UID 相同的用户，则自动将其 OmniAuth 身份关联到 LDAP 账号。默认为 `false`。

##### `OAUTH_AUTO_LINK_SAML_USER`

允许已有账号的用户通过 SAML 登录并自动关联账号，无需先手动登录再添加 SAML。默认为 `false`。

##### `OAUTH_AUTO_LINK_USER`

允许已有账号的用户通过指定的 OmniAuth 提供方登录并自动关联账号，无需先手动登录再关联所选提供方。默认为 `[]`。

##### `OAUTH_EXTERNAL_PROVIDERS`

用逗号分隔的外部 OAuth 提供方列表。通过这些提供方创建账号或登录的用户将被标记为外部用户，不会自动获得 `internal` 项目的访问权限。可选值为 `cas3`、`github`、`bitbucket`、`gitlab`、`google_oauth2`、`facebook`、`twitter`、`saml`、`crowd`、`auth0` 和 `azure_oauth2`。无默认值。

##### `OAUTH_ALLOW_BYPASS_TWO_FACTOR`

指定允许用户免于双因素认证（2FA）登录的 OAuth 提供方。可使用数组，例如 `["twitter", "google_oauth2"]`。设为 `true` 表示全部允许，设为 `false` 表示全部禁止。默认为 `false`。

##### `OAUTH_CAS3_LABEL`

“Sign in with”登录按钮的标签，默认为“cas3”。

##### `OAUTH_CAS3_SERVER`

CAS3 服务器 URL。无默认值。

##### `OAUTH_CAS3_DISABLE_SSL_VERIFICATION`

是否禁用 CAS3 的 SSL 验证，默认为 `false`。

##### `OAUTH_CAS3_LOGIN_URL`

CAS3 登录 URL，默认为 `/cas/login`。

##### `OAUTH_CAS3_VALIDATE_URL`

CAS3 验证 URL，默认为 `/cas/p3/serviceValidate`。

##### `OAUTH_CAS3_LOGOUT_URL`

CAS3 登出 URL，默认为 `/cas/logout`。

##### `OAUTH_GOOGLE_API_KEY`

Google 应用客户端 ID。无默认值。

##### `OAUTH_GOOGLE_APP_SECRET`

Google 应用客户端密钥。无默认值。

##### `OAUTH_GOOGLE_RESTRICT_DOMAIN`

Google 应用允许的域名列表。各组用单引号括起，以逗号分隔，例如 `'exemple.com','exemple2.com'`。无默认值。

##### `OAUTH_FACEBOOK_API_KEY`

Facebook 应用 API 密钥标识。无默认值。

##### `OAUTH_FACEBOOK_APP_SECRET`

Facebook 应用 API 密钥。无默认值。

##### `OAUTH_TWITTER_API_KEY`

Twitter 应用 API 密钥标识。无默认值。

##### `OAUTH_TWITTER_APP_SECRET`

Twitter 应用 API 密钥。无默认值。

##### `OAUTH_AUTHENTIQ_CLIENT_ID`

Authentiq 客户端 ID。无默认值。

##### `OAUTH_AUTHENTIQ_CLIENT_SECRET`

Authentiq 客户端密钥。无默认值。

##### `OAUTH_AUTHENTIQ_SCOPE`

Authentiq 应用授权范围，默认为 `'aq:name email~rs address aq:push'`。

##### `OAUTH_AUTHENTIQ_REDIRECT_URI`

 Authentiq 回调 URL。无默认值。

##### `OAUTH_GITHUB_API_KEY`

GitHub 应用客户端 ID。无默认值。

##### `OAUTH_GITHUB_APP_SECRET`

GitHub 应用客户端密钥。无默认值。

##### `OAUTH_GITHUB_URL`

GitHub Enterprise 服务器 URL，默认为 `https://github.com`。

##### `OAUTH_GITHUB_VERIFY_SSL`

与 GitHub 服务器通信时是否验证 SSL 证书，默认为 `true`。

##### `OAUTH_GITLAB_API_KEY`

GitLab 应用客户端 ID。无默认值。

##### `OAUTH_GITLAB_APP_SECRET`

GitLab 应用客户端密钥。无默认值。

##### `OAUTH_BITBUCKET_API_KEY`

BitBucket 应用客户端 ID。无默认值。

##### `OAUTH_BITBUCKET_APP_SECRET`

BitBucket 应用客户端密钥。无默认值。

##### `OAUTH_BITBUCKET_URL`

BitBucket URL，默认为 `https://bitbucket.org/`。

##### `OAUTH_SAML_ASSERTION_CONSUMER_SERVICE_URL`

接收 SAML 断言的 URL。当 `GITLAB_HTTPS=true` 时，默认为 `https://${GITLAB_HOST}/users/auth/saml/callback`，否则默认为 `http://${GITLAB_HOST}/users/auth/saml/callback`。

##### `OAUTH_SAML_IDP_CERT_FINGERPRINT`

证书的 SHA1 指纹。无默认值。

##### `OAUTH_SAML_IDP_SSO_TARGET_URL`

接收身份验证请求的 URL。无默认值。

##### `OAUTH_SAML_ISSUER`

应用名称。当 `GITLAB_HTTPS=true` 时，默认为 `https://${GITLAB_HOST}`，否则默认为 `http://${GITLAB_HOST}`。

##### `OAUTH_SAML_LABEL`

“Sign in with”登录按钮的标签，默认为“Our SAML Provider”。

##### `OAUTH_SAML_NAME_IDENTIFIER_FORMAT`

GitLab 要求的用户名格式，默认为 `urn:oasis:names:tc:SAML:2.0:nameid-format:transient`。

##### `OAUTH_SAML_GROUPS_ATTRIBUTE`

将 SAMLResponse 中的群组属性映射到外部群组。无默认值。

##### `OAUTH_SAML_EXTERNAL_GROUPS`

SAMLResponse 中的外部群组列表。各群组用单引号括起，以逗号分隔，例如 `'group1','group2'`。无默认值。

##### `OAUTH_SAML_ATTRIBUTE_STATEMENTS_EMAIL`

将 SAMLResponse 的 email 属性映射到 OmniAuth 的 info 哈希表条目。无默认值。详见 [GitLab 文档](http://doc.gitlab.com/ce/integration/saml.html#attribute_statements)。

##### `OAUTH_SAML_ATTRIBUTE_STATEMENTS_USERNAME`

将 SAMLResponse 的 username 属性映射到 OmniAuth 的 info 哈希表条目。无默认值。详见 [GitLab 文档](http://doc.gitlab.com/ce/integration/saml.html#attribute_statements)。

##### `OAUTH_SAML_ATTRIBUTE_STATEMENTS_NAME`

将 SAMLResponse 的 name 属性映射到 OmniAuth 的 info 哈希表条目。无默认值。详见 [GitLab 文档](http://doc.gitlab.com/ce/integration/saml.html#attribute_statements)。

##### `OAUTH_SAML_ATTRIBUTE_STATEMENTS_FIRST_NAME`

将 SAMLResponse 的 first_name 属性映射到 OmniAuth 的 info 哈希表条目。无默认值。详见 [GitLab 文档](http://doc.gitlab.com/ce/integration/saml.html#attribute_statements)。

##### `OAUTH_SAML_ATTRIBUTE_STATEMENTS_LAST_NAME`

将 SAMLResponse 的 last_name 属性映射到 OmniAuth 的 info 哈希表条目。无默认值。详见 [GitLab 文档](http://doc.gitlab.com/ce/integration/saml.html#attribute_statements)。

##### `OAUTH_CROWD_SERVER_URL`

Crowd 服务器 URL。无默认值。

##### `OAUTH_CROWD_APP_NAME`

Crowd 服务器应用名称。无默认值。

##### `OAUTH_CROWD_APP_PASSWORD`

Crowd 服务器应用密码。无默认值。

##### `OAUTH_AUTH0_CLIENT_ID`

Auth0 客户端 ID。无默认值。

##### `OAUTH_AUTH0_CLIENT_SECRET`

Auth0 客户端密钥。无默认值。

##### `OAUTH_AUTH0_DOMAIN`

Auth0 域名。无默认值。

##### `OAUTH_AUTH0_SCOPE`

Auth0 授权范围，默认为 `openid profile email`。

##### `OAUTH_AZURE_API_KEY`

Azure 客户端 ID。无默认值。

##### `OAUTH_AZURE_API_SECRET`

Azure 客户端密钥。无默认值。

##### `OAUTH_AZURE_TENANT_ID`

Azure 租户 ID。无默认值。

#### `OAUTH_AZURE_ACTIVEDIRECTORY_V2_CLIENT_ID`

OAuth 提供方 `azure_activedirectory_v2` 的客户端 ID。未设置时，容器启动会从 `gitlab.yml` 移除该提供方的配置。无默认值。

#### `OAUTH_AZURE_ACTIVEDIRECTORY_V2_CLIENT_SECRET`

OAuth 提供方 `azure_activedirectory_v2` 的客户端密钥。未设置时，容器启动会从 `gitlab.yml` 移除该提供方的配置。无默认值。

#### `OAUTH_AZURE_ACTIVEDIRECTORY_V2_TENANT_ID`

OAuth 提供方 `azure_activedirectory_v2` 的租户 ID。未设置时，容器启动会从 `gitlab.yml` 移除该提供方的配置。无默认值。

#### `OAUTH_AZURE_ACTIVEDIRECTORY_V2_LABEL`

`azure_activedirectory_v2` 登录按钮的可选标签，默认为 `Azure AD v2`。

##### `OAUTH2_GENERIC_APP_ID`

OAuth2 应用 ID。无默认值。

##### `OAUTH2_GENERIC_APP_SECRET`

OAuth2 应用密钥。无默认值。

##### `OAUTH2_GENERIC_CLIENT_SITE`

通用 OAuth2 客户端站点地址。无默认值。

##### `OAUTH2_GENERIC_CLIENT_USER_INFO_URL`

通用 OAuth2 客户端的用户信息 URL。无默认值。

##### `OAUTH2_GENERIC_CLIENT_AUTHORIZE_URL`

通用 OAuth2 客户端的授权 URL。无默认值。

##### `OAUTH2_GENERIC_CLIENT_TOKEN_URL`

通用 OAuth2 客户端获取令牌的 URL。无默认值。

##### `OAUTH2_GENERIC_CLIENT_END_SESSION_ENDPOINT`

通用 OAuth2 客户端的会话结束端点。无默认值。

##### `OAUTH2_GENERIC_ID_PATH`

通用 OAuth2 的 ID 字段路径。无默认值。

##### `OAUTH2_GENERIC_USER_UID`

通用 OAuth2 的用户 ID 字段路径。无默认值。

##### `OAUTH2_GENERIC_USER_NAME`

通用 OAuth2 的用户名字段。无默认值。

##### `OAUTH2_GENERIC_USER_EMAIL`

通用 OAuth2 的用户邮箱字段。无默认值。

##### `OAUTH2_GENERIC_AUTHORIZE_PARAMS_SCOPE`

OAuth2 提供方的授权范围。无默认值。

##### `OAUTH2_GENERIC_LABEL`

OAuth2 提供方的显示标签。无默认值。

##### `OAUTH2_GENERIC_NAME`

OAuth2 提供方名称。无默认值。

##### `GITLAB_GRAVATAR_ENABLED`

是否启用 Gravatar 集成，默认为 `true`。

##### `GITLAB_GRAVATAR_HTTP_URL`

设置自定义 Gravatar URL，默认为 `http://www.gravatar.com/avatar/%{hash}?s=%{size}&d=identicon`。也可用于[集成 Libravatar](http://doc.gitlab.com/ce/customization/libravatar.html)。

##### `GITLAB_GRAVATAR_HTTPS_URL`

与上一项相同，适用于 HTTPS。默认为 `https://secure.gravatar.com/avatar/%{hash}?s=%{size}&d=identicon`。

##### `USERMAP_UID`

将用户 `git` 的 UID 设为指定值，默认为 `1000`。

##### `USERMAP_GID`

将组 `git` 的 GID 设为指定值。如果已定义 `USERMAP_UID` 则默认使用该值，否则默认为 `1000`。

##### `GOOGLE_ANALYTICS_ID`

Google Analytics ID。无默认值。

##### `PIWIK_URL`

Piwik URL。无默认值。

##### `PIWIK_SITE_ID`

Piwik 站点 ID。无默认值。

##### `AWS_BACKUPS`

是否自动上传至 Amazon S3，默认为 `false`。

##### `AWS_BACKUP_REGION`

AWS 区域。无默认值。

##### `AWS_BACKUP_ENDPOINT`

AWS 服务端点。无默认值。

##### `AWS_BACKUP_ACCESS_KEY_ID`

AWS 访问密钥 ID。无默认值。

##### `AWS_BACKUP_SECRET_ACCESS_KEY`

AWS 访问密钥的私密部分。无默认值。

##### `AWS_BACKUP_BUCKET`

用于上传备份的 AWS 存储桶。无默认值。

##### `AWS_BACKUP_MULTIPART_CHUNK_SIZE`

文件达到指定大小时启用分段上传。详见 [AWS S3 文档](http://docs.aws.amazon.com/AmazonS3/latest/dev/uploadobjusingmpu.html)。

##### `AWS_BACKUP_ENCRYPTION`

是否启用 AWS 服务端加密，默认为 `false`。详见 [AWS S3 文档](http://docs.aws.amazon.com/AmazonS3/latest/dev/UsingServerSideEncryption.html)。

##### `AWS_BACKUP_STORAGE_CLASS`

设置对象的存储类别，默认为 `STANDARD`。详见 [AWS S3 文档](http://docs.aws.amazon.com/AmazonS3/latest/dev/storage-class-intro.html)。

##### `AWS_BACKUP_SIGNATURE_VERSION`

设置存储签名版本，默认为 `4`。详见 [AWS S3 文档](https://docs.aws.amazon.com/AmazonS3/latest/dev/UsingAWSSDK.html#specify-signature-version)。

##### `GCS_BACKUPS`

是否自动上传至 Google Cloud Storage（GCS），默认为 `false`。

##### `GCS_BACKUP_ACCESS_KEY_ID`

GCS 访问密钥 ID。无默认值。

##### `GCS_BACKUP_SECRET_ACCESS_KEY`

GCS 访问密钥的私密部分。无默认值。

##### `GCS_BACKUP_BUCKET`

用于上传备份的 GCS 存储桶。无默认值。

##### `GITLAB_ROBOTS_PATH`

自定义 `robots.txt` 的位置。默认使用 GitLab 自带的 `robots.txt` 配置，示例见 [www.robotstxt.org](http://www.robotstxt.org)。

##### `RACK_ATTACK_ENABLED`

是否启用 Rack 中间件以阻止滥用请求并限制速率，默认为 `true`。

##### `RACK_ATTACK_WHITELIST`

始终允许来自白名单主机的请求。
该值必须是合法的 YAML 主机地址序列。每个主机地址字符串都必须是 Ruby 的 `IPAddr.new` 能接受的有效 IP 地址。详见 [Ruby 语言参考](https://docs.ruby-lang.org/en/3.0/IPAddr.html#method-c-new)。
要设置多个主机，可按 `["1.1.1.1","192.168.0.0/24"]` 的格式配置。

````yaml
environment:
# pattern 1: `- key=value` style : you can specify array of hosts as is
- RACK_ATTACK_WHITELIST=["1.1.1.1","192.168.0.0/24"]
# pattern 2: `key: value` style : you must surround with quote, as the value of environment variable must not be an array
  RACK_ATTACK_WHITELIST: "['1.1.1.1','192.168.0.0/24']"
````

默认为 `["127.0.0.1"]`。

##### `RACK_ATTACK_MAXRETRY`

身份验证失败达到多少次后封禁该 IP 地址，默认为 `10`。

##### `RACK_ATTACK_FINDTIME`

每个 IP 的身份验证尝试计数器在多少秒后重置，默认为 `60`。

##### `RACK_ATTACK_BANTIME`

身份验证尝试次数过多时，封禁该 IP 的秒数，默认为 `3600`。

##### `GITLAB_WORKHORSE_TIMEOUT`

GitLab Workhorse HTTP 代理超时时间，默认为 `5m0s`。

##### `SENTRY_ENABLED`

是否使用 Sentry 报告错误和记录日志，默认为 `false`。

##### `SENTRY_DSN`

Sentry DSN。无默认值。

##### `SENTRY_CLIENTSIDE_DSN`

Sentry 客户端 DSN。无默认值。

##### `SENTRY_ENVIRONMENT`

Sentry 环境，默认为 `production`。

#### Docker 密钥和配置文件

可以将以上所有环境变量写入[密钥文件](https://docs.docker.com/compose/compose-file/#secrets)或[配置文件](https://docs.docker.com/compose/compose-file/#configs)，
再通过 docker-compose 或 Docker Swarm 将它们导入 GitLab 容器。

GitLab 容器启动时，先从名为 `gitlab-configs` 的配置文件加载环境变量，再读取名为 `gitlab-secrets` 的密钥文件。两者均挂载到默认位置。

请参阅示例文件 [`contrib/docker-swarm/docker-compose.yml`](./contrib/docker-swarm/docker-compose.yml)，
以及配套的 `gitlab.configs` 和 `gitlab.secrets` 示例。
源文件名可以不同于示例中的 `gitlab.configs` 和 `gitlab.secrets`，但要同步更新
`file: ./gitlab.configs` 和 `file: ./gitlab.secrets` 中的引用。请勿修改配置中使用的
键名 [`gitlab-configs`](contrib/docker-swarm/docker-compose.yml#L178) 和
[`gitlab-secrets`](contrib/docker-swarm/docker-compose.yml#L182)。这两个名称已经
[写入脚本](./assets/runtime/functions#L4-L9)，必须与示例一致。

如果不使用其中某个文件，请从 docker-compose 文件中移除对应条目。

## 维护

### 创建备份

GitLab 提供了用于备份实例的 Rake 任务。备份包括全部 Git 仓库、上传文件和 SQL 数据库。

开始备份前，请停止并移除容器，以免容器名称冲突。

```bash
docker stop gitlab && docker rm gitlab
```

执行以下 Rake 任务创建备份。

```bash
docker run --name gitlab -it --rm [OPTIONS] \
    huchengsheng/gitlab:19.6.3 app:rake gitlab:backup:create
```

备份会保存在[数据存储](#数据存储)的 backups 目录中。可以通过 `GITLAB_BACKUP_DIR` 修改备份位置。

*提示*　也可按照 [Rake 任务](#rake-任务) 一节的说明，使用 `docker exec` 在运行中的实例上生成备份。但为避免意外影响，建议先停止实例，再执行备份和恢复操作。

使用 `docker-compose` 时，可用以下命令执行备份。

```bash
docker-compose rm -sf gitlab
docker-compose run --rm gitlab app:rake gitlab:backup:create
```

备份完成后，运行以下命令重新启动实例。

```bash
docker-compose up -d
```

### 恢复备份

GitLab 也提供了用于恢复备份的 Rake 任务。

恢复前，请先停止并移除容器，以免容器名称冲突。

```bash
docker stop gitlab && docker rm gitlab
```

如果要将备份恢复到全新数据库，
请先运行以下命令准备数据库。

```bash
docker run --name gitlab -it --rm [OPTIONS] \
    huchengsheng/gitlab:19.6.3 app:rake db:setup
```

执行以下 Rake 任务恢复备份。请确保使用交互模式 `-it` 运行容器。

```bash
docker run --name gitlab -it --rm [OPTIONS] \
    huchengsheng/gitlab:19.6.3 app:rake gitlab:backup:restore
```

所有可用备份会按时间从新到旧排列。选择要恢复的备份后继续操作。

如需在恢复时避免交互，请通过 Rake 任务的 `BACKUP` 参数指定备份的时间戳、日期和版本。

```bash
docker run --name gitlab -it --rm [OPTIONS] \
    huchengsheng/gitlab:19.6.3 app:rake gitlab:backup:restore BACKUP=1515629493_2020_12_06_13.0.6
```

使用 `docker-compose` 时，可用以下命令执行恢复。

```bash
docker-compose run --rm gitlab app:rake gitlab:backup:restore # List available backups
docker-compose run --rm gitlab app:rake gitlab:backup:restore BACKUP=1515629493_2020_12_06_13.10.0 # Choose to restore from 1515629493
```

### 备份 SSH 主机密钥

GitLab 的常规备份流程不包含 SSH 密钥。
请手动备份数据卷中的 `ssh/` 目录，
并在恢复 GitLab 之前先恢复该目录。

### 自动备份

通过 `GITLAB_BACKUP_SCHEDULE` 可将镜像的自动备份周期设为每天（`daily`）、每周（`weekly`）或每月（`monthly`）。

每日备份在 `GITLAB_BACKUP_TIME` 指定的时间创建，默认为每天 `04:00`。每周备份在每周日的同一时间创建，每月备份则在每月 1 日的同一时间创建。

默认情况下，启用自动备份后，备份保留 7 天。停用自动备份时，备份永久保留。可以通过 `GITLAB_BACKUP_EXPIRY` 调整保留时间。

#### 远程备份到 Amazon Web Services（AWS）

镜像支持将备份自动上传到 AWS S3 存储桶。先在 docker run 命令中添加 `--env 'AWS_BACKUPS=true'`，再正确设置 `AWS_BACKUP_REGION` 和 `AWS_BACKUP_BUCKET`，指向目标 AWS 存储位置。最后，配置具备适当访问权限的 IAM 用户，通过 `AWS_BACKUP_ACCESS_KEY_ID` 和 `AWS_BACKUP_SECRET_ACCESS_KEY` 提供该用户的 AWS 凭据。

有关 IAM 用户属性的详细要求，参见 [GitLab 文档](http://doc.gitlab.com/ce/raketasks/backup_restore.html#upload-backups-to-remote-cloud-storage)。

要远程备份到自托管的 S3 兼容存储，请使用 `AWS_BACKUP_ENDPOINT`。

无论通过相应的 `app:rake` 命令手动备份，还是执行自动备份，系统都会在常规备份的同时上传至 AWS。

#### 远程备份到 Google Cloud Storage（GCS）

镜像支持将备份自动上传到 Google Cloud Storage 存储桶。请先在 docker run 命令中添加 `--env 'GCS_BACKUPS=true'`，再设置 `GCS_BACKUP_BUCKET`，指向目标 GCS 存储位置。
最后，为用户创建一对 `Interoperable storage access keys`，并通过 `GCS_BACKUP_ACCESS_KEY_ID` 和 `GCS_BACKUP_SECRET_ACCESS_KEY` 提供相应的凭据。

关于 Cloud Storage 互操作性的配置，详见 [cloud.google.com/storage](https://cloud.google.com/storage/docs/interoperability)。

无论通过相应的 `app:rake` 命令手动备份，还是执行自动备份，系统都会在常规备份的同时上传至 GCS。

### Rake 任务

使用 `app:rake` 命令可运行 GitLab 的 Rake 任务。将所需任务名传给 `app:rake` 即可。例如，以下命令可以收集 GitLab 及其运行环境的信息。

```bash
docker run --name gitlab -it --rm [OPTIONS] \
    huchengsheng/gitlab:19.6.3 app:rake gitlab:env:info
```

还可以使用 `docker exec` 在运行中的 GitLab 实例上执行 Rake 任务。例如，运行以下命令。

```bash
docker exec --user git -it gitlab bundle exec rake gitlab:env:info RAILS_ENV=production
```

同样，可以按以下方式将裸仓库导入 GitLab 项目。

```bash
docker run --name gitlab -it --rm [OPTIONS] \
    huchengsheng/gitlab:19.6.3 app:rake gitlab:import:repos
```

或者使用以下命令。

```bash
docker exec -it gitlab sudo -HEu git bundle exec rake gitlab:import:repos RAILS_ENV=production
```

所有可用的 Rake 任务见 <https://github.com/gitlabhq/gitlabhq/tree/master/doc/raketasks> 或当前 GitLab 实例的帮助页面。

*提示*　请避免在运行中的 GitLab 实例上执行备份和恢复相关的 Rake 任务。

结合 `docker-compose` 使用 `app:rake` 命令时，可按以下方式操作。

```bash
## For stopped instances
docker-compose run --rm gitlab app:rake gitlab:env:info
docker-compose run --rm gitlab app:rake gitlab:import:repos

## For running instances
docker-compose exec --user git gitlab bundle exec rake gitlab:env:info RAILS_ENV=production
docker-compose exec gitlab sudo -HEu git bundle exec rake gitlab:import:repos RAILS_ENV=production
```

### 导入仓库

将所有 Git **裸仓库**复制到[数据存储](#数据存储)的 `repositories/` 目录，然后按下例执行 `gitlab:import:repos` 任务。

```bash
docker run --name gitlab -it --rm [OPTIONS] \
    huchengsheng/gitlab:19.6.3 app:rake gitlab:import:repos
```

观察日志。导入完成后，就能在新的 GitLab 容器中访问这些仓库。

运行 Rake 任务的详细方法见 [Rake 任务](#rake-任务)。
该节还介绍了使用 `docker-compose` 时的操作方法。

### 升级

> **重要提示**
>
> 从 GitLab `8.6.0` 起，使用 PostgreSQL 时应在 GitLab 数据库中启用 `pg_trgm` 扩展。详情见 GitLab 的 [PostgreSQL 要求](http://doc.gitlab.com/ce/install/requirements.html#postgresql-requirements)。
>
> 如果使用 `sameersbn/postgresql`，请升级至 `kkimurak/sameersbn-postgresql:16` 或更高版本，并在 PostgreSQL 容器环境中添加 `DB_EXTENSION=pg_trgm,btree_gist`（参见 <https://github.com/sameersbn/docker-gitlab/blob/master/docker-compose.yml#L21>）。
>
> 请记住以下历史版本要求。
>
> - 从 13.7.0 起，需要 PostgreSQL 12.x。
> - 从 16.0.0 起，需要 PostgreSQL 13.x。
> - 从 17.0.0 起，需要 PostgreSQL 14.x。
> - 从 18.0.0 起，需要 PostgreSQL 16.x。
>
> 如果使用的 PostgreSQL 镜像与上述版本不同，请参阅[升级 PostgreSQL](#升级-postgresql)。

请查看 [GitLab 发布日程](https://docs.gitlab.com/releases/)和[维护政策](https://docs.gitlab.com/policy/maintenance/)。部署到生产环境前，先审阅补丁内容并验证升级和恢复方案。

升级到较新的 GitLab 版本时，请按以下四步操作。

> **注意**
>
> 从 `sameersbn/gitlab:7.x.x` 直接升级到 `huchengsheng/gitlab:19.6.3` 可能遇到问题。必须先升级到 `sameersbn/gitlab:8.0.5-1`，才能继续升级到 `sameersbn/gitlab:8.1.0` 或更高版本。

- **第 1 步**　更新 Docker 镜像。

```bash
docker pull huchengsheng/gitlab:19.6.3
```

- **第 2 步**　停止并移除当前运行的容器。

```bash
docker stop gitlab
docker rm gitlab
```

- **第 3 步**　创建备份。

```bash
docker run --name gitlab -it --rm [OPTIONS] \
    sameersbn/gitlab:x.x.x app:rake gitlab:backup:create
```

将 `x.x.x` 替换为升级前使用的版本。例如，若从 `6.0.0` 升级，请将 `x.x.x` 设为 `6.0.0`。

- **第 4 步**　启动新镜像。

> **注意**　从 GitLab `8.0.0` 起，启动镜像时需要提供 `GITLAB_SECRETS_DB_KEY_BASE` 参数。

> **注意**　从 GitLab `8.11.0` 起，启动镜像时需要提供 `GITLAB_SECRETS_SECRET_KEY_BASE` 和 `GITLAB_SECRETS_OTP_KEY_BASE` 参数。首次设置时，两者都应使用 `/home/git/data/.secret` 文件中的内容。详见[可用配置参数](#可用配置参数)。

> **注意**　从 GitLab 13.7 起，启动镜像时应提供 `GITLAB_SECRETS_ENCRYPTED_SETTINGS_KEY_BASE` 参数。省略时 GitLab 会自动生成密钥，因此仍可启动。若未备份 `secrets.yml`，关闭容器后将丢失该密钥。

> **注意**　从 GitLab 17.8 起，需要提供 `GITLAB_SECRETS_ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`、`GITLAB_SECRETS_ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY` 和 `GITLAB_SECRETS_ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT`。如果省略，GitLab 会自动生成这些密钥，镜像仍能启动。**但如果关闭容器前未备份 `secrets.yml`，这些设置将丢失。以加密方式保存的设置（例如依赖代理设置）将无法使用，也无法恢复。**

```bash
docker run --name gitlab -d [OPTIONS] huchengsheng/gitlab:19.6.3
```

### 访问容器终端

调试和维护时可能需要进入容器终端。Docker `1.3.0` 及以上版本可使用 `docker exec` 命令进入正在运行的容器。

```bash
docker exec -it gitlab bash
```

## 监控

可以按照[官方文档](https://docs.gitlab.com/ee/user/admin_area/monitoring/health_check.html)监控 GitLab 实例状态。例如，运行以下命令。

```bash
curl 'https://gitlab.example.com/-/liveness'
```

请求成功时，端点将返回 HTTP 状态码 `200` 和类似以下的响应。

```bash
{
   "status": "ok"
}
```

要让你的 IP 地址或所在子网能向 GitLab 实例发送请求，请设置环境变量 `GITLAB_MONITORING_IP_WHITELIST`。

### 健康检查

还可以在 `docker-compose.yml` 中配置[健康检查](https://docs.docker.com/compose/compose-file/compose-file-v2/#healthcheck)，定期检查服务状态。

```yml
services:
  gitlab:
    image: huchengsheng/gitlab:19.6.3
    healthcheck:
      test: ["CMD", "/usr/local/sbin/healthcheck"]
      interval: 1m
      timeout: 5s
      retries: 5
      start_period: 2m
```

运行以下命令查看健康检查日志。

```bash
docker inspect --format "{{json .State.Health }}" $(docker-compose ps -q gitlab) | jq
```

## 参考资料

- <https://github.com/gitlabhq/gitlabhq>
- <https://github.com/gitlabhq/gitlabhq/blob/master/doc/install/installation.md>
- <http://wiki.nginx.org/HttpSslModule>
- <https://raymii.org/s/tutorials/Strong_SSL_Security_On_nginx.html>
- <https://github.com/gitlabhq/gitlab-recipes/blob/master/web-server/nginx/gitlab-ssl>
- <https://github.com/jpetazzo/nsenter>
- <https://jpetazzo.github.io/2014/03/23/lxc-attach-nsinit-nsenter-docker-0-9/>
