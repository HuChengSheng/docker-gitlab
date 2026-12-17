ARG VERSION=19.7.0
FROM gitlab/gitlab-ce:${VERSION}-ce.0 AS release
FROM ubuntu:noble-20261120.1
ARG VERSION

ENV GITLAB_VERSION=${VERSION} \
    RUBY_VERSION=3.4.13 \
    RUBY_SOURCE_SHA256SUM="d0d3bf3dd8c224a3c3b7ecd816a0f1b2cbcf4f87b5afcbdbe91d3fef177f351a" \
    RUBYGEMS_VERSION=4.1.2 \
    GOLANG_VERSION=1.27.5 \
    GITLAB_USER="git" \
    GITLAB_HOME="/home/git" \
    GITLAB_LOG_DIR="/var/log/gitlab" \
    GITLAB_CACHE_DIR="/etc/docker-gitlab" \
    RAILS_ENV=production \
    NODE_ENV=production \
    NO_SOURCEMAPS=true \
    POSTGRESQL_SERVER_REQUIRED_VERSION_MINIMUM=170000 \
    POSTGRESQL_SERVER_TESTED_VERSION_MAXIMUM=180007

ENV GITLAB_INSTALL_DIR="${GITLAB_HOME}/gitlab" \
    GITLAB_SHELL_INSTALL_DIR="${GITLAB_HOME}/gitlab-shell" \
    GITLAB_GITALY_INSTALL_DIR="${GITLAB_HOME}/gitaly" \
    GITLAB_DATA_DIR="${GITLAB_HOME}/data" \
    GITLAB_BUILD_DIR="${GITLAB_CACHE_DIR}/build" \
    GITLAB_RUNTIME_DIR="${GITLAB_CACHE_DIR}/runtime"

RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install --no-install-recommends -y \
    wget ca-certificates apt-transport-https gnupg2 \
 && apt-get upgrade -y \
 && rm -rf /var/lib/apt/lists/*

RUN set -ex && \
    mkdir -p /etc/apt/keyrings \
 && wget --quiet -O - https://www.postgresql.org/media/keys/ACCC4CF8.asc | gpg --dearmor -o /etc/apt/keyrings/postgres.gpg \
 && echo 'deb [signed-by=/etc/apt/keyrings/postgres.gpg] https://apt.postgresql.org/pub/repos/apt/ noble-pgdg main' > /etc/apt/sources.list.d/pgdg.list \
 && wget --quiet -O - https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg \
 && echo 'deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_22.x nodistro main' > /etc/apt/sources.list.d/nodesource.list \
 && wget --quiet -O - https://nginx.org/keys/nginx_signing.key | gpg --dearmor -o /etc/apt/keyrings/nginx-archive-keyring.gpg \
 && echo "deb [signed-by=/etc/apt/keyrings/nginx-archive-keyring.gpg] http://nginx.org/packages/ubuntu noble nginx" >> /etc/apt/sources.list.d/nginx.list \
 && printf "Package: *\nPin: origin nginx.org\nPin: release o=nginx\nPin-Priority: 900\n" >> /etc/apt/preferences.d/99nginx \
 && set -ex \
 && apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install --no-install-recommends -y \
      sudo supervisor logrotate locales curl \
      meson \
      nginx openssh-server redis-tools \
      postgresql-client-17 postgresql-client-18 \
      python3 python3-docutils nodejs gettext-base graphicsmagick \
      libpq5 zlib1g libyaml-dev libssl-dev libgdbm-dev libre2-dev \
      libreadline-dev libncurses5-dev libffi-dev curl openssh-server libxml2-dev libxslt-dev \
      libcurl4-openssl-dev libicu-dev libkrb5-dev rsync python3-docutils pkg-config cmake \
      tzdata unzip perl libmagic1 \
 && update-locale LANG=C.UTF-8 LC_MESSAGES=POSIX \
 && locale-gen en_US.UTF-8 \
 && DEBIAN_FRONTEND=noninteractive dpkg-reconfigure locales \
 && rm -rf /var/lib/apt/lists/* /etc/nginx/conf.d/default.conf

# Match the Node engine and packageManager checksum in GitLab CE package.json.
RUN dpkg --compare-versions "$(node -p process.versions.node)" ge 22.23.0 \
 && curl -fsSL --retry 2 https://repo.yarnpkg.com/4.18.1/packages/yarnpkg-cli/bin/yarn.js -o /usr/local/bin/yarn \
 && echo "b2e1e7524f654f2749d32b4ebcb4622473cb5bcbc485df2007e12a154e50162a4d795526768bc5f5b8f81717bfd79deb2472813d86fb5ae2eb551fa9c872b08f  /usr/local/bin/yarn" | sha512sum -c - \
 && chmod 755 /usr/local/bin/yarn \
 && ln -s yarn /usr/local/bin/yarnpkg \
 && test "$(yarn --version)" = 4.18.1

COPY assets/build/ ${GITLAB_BUILD_DIR}/
RUN --mount=type=bind,from=release,source=/opt/gitlab/embedded/service/gitlab-rails,target=/release-rails \
    bash ${GITLAB_BUILD_DIR}/install.sh

# Keep GitLab's restricted ExifTool and its Perl modules together (CVE-2026-151084).
COPY --from=release /opt/gitlab/embedded/lib/exiftool-perl/ /opt/gitlab/embedded/lib/exiftool-perl/
COPY --from=release /opt/gitlab/embedded/bin/exiftool /usr/bin/exiftool
RUN dpkg --compare-versions "$(exiftool -ver)" ge 13.68

COPY assets/runtime/ ${GITLAB_RUNTIME_DIR}/
COPY entrypoint.sh /sbin/entrypoint.sh
RUN chmod 755 /sbin/entrypoint.sh

ENV prometheus_multiproc_dir="/dev/shm"

ARG BUILD_DATE
ARG VCS_REF

LABEL \
    maintainer="sameer@damagehead.com" \
    org.label-schema.schema-version="1.0" \
    org.label-schema.build-date=${BUILD_DATE} \
    org.label-schema.name=gitlab \
    org.label-schema.vendor=damagehead \
    org.label-schema.url="https://github.com/sameersbn/docker-gitlab" \
    org.opencontainers.image.source="https://github.com/HuChengSheng/docker-gitlab" \
    org.opencontainers.image.version="${VERSION}" \
    org.label-schema.vcs-url="https://github.com/HuChengSheng/docker-gitlab.git" \
    org.label-schema.vcs-ref=${VCS_REF} \
    com.damagehead.gitlab.license=MIT

EXPOSE 22/tcp 80/tcp 443/tcp

VOLUME ["${GITLAB_DATA_DIR}", "${GITLAB_LOG_DIR}"]
WORKDIR ${GITLAB_INSTALL_DIR}
ENTRYPOINT ["/sbin/entrypoint.sh"]
CMD ["app:start"]
