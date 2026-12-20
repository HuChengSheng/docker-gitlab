# Security policy for docker-gitlab

[Report a vulnerability privately](https://github.com/HuChengSheng/docker-gitlab/security/advisories/new) through GitHub. Reports in English or Simplified Chinese are welcome. Reserve public issues and pull requests for non-sensitive bugs and improvements.

## Versions and scope

Use the latest published patch on a [maintained GitLab series](https://docs.gitlab.com/policy/maintenance/). The 19.4 series is retained for upgrade history. Match Compose files to the image tag. Check the [published releases](https://github.com/HuChengSheng/docker-gitlab/releases) for image tags and digests. A commit on a development branch can precede the release containing its fix.

This project handles reports about the GitLab image build, entrypoint, service templates, storage permissions, backup handling and PostgreSQL or Redis integration. For problems in GitLab CE itself, follow the [upstream security process](https://about.gitlab.com/security/disclosure/). If the affected component is unclear, start with a private report here.

## What to include

- The image registry, exact tag or digest, CPU architecture, Docker and Compose versions.
- The deployment mode, affected feature, prerequisites, expected behavior and observed impact.
- Minimal steps from an isolated test installation using synthetic data, plus relevant redacted logs or configuration.
- Any workaround you have tested and whether the issue persists after a restart or upgrade.

Remove repository contents, CI variables, Rails encryption keys, OAuth secrets, Redis passwords and backup archives before sharing evidence. Revoke any exposed credential at its provider and replace it wherever it was used.

## Coordinated disclosure

Keep technical details in the private advisory while the report is assessed. Maintainers can request clarification there and coordinate a fix and disclosure with the reporter. Check release notes for the fixed image digest and migration instructions. Test recovery on a copy before upgrading a deployment with persistent data.
