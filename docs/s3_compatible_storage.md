# GitLab Backup to s3 compatible storage

Enables automatic backups to self-hosted s3 compatible storage like minio (<https://minio.io/>) and others.
This is an extend of AWS Remote Backups.

As explained in [doc.gitlab.com](https://docs.gitlab.com/ce/raketasks/backup_restore.html#upload-backups-to-remote-cloud-storage), it uses [Fog library](http://fog.io) and the module fog-aws. More details on [s3 supported parameters](https://github.com/fog/fog-aws/blob/master/lib/fog/aws/storage.rb)

- [Available parameters](#available-parameters)
- [Use the GitLab Compose stack](#use-the-gitlab-compose-stack)

## Available Parameters

Here is an example of all configuration parameters that can be used in the GitLab container.

```yaml
...
gitlab:
    ...
    environment:
    - AWS_BACKUPS=true
    - AWS_BACKUP_ENDPOINT='http://minio:9000'
    - AWS_BACKUP_ACCESS_KEY_ID=minio
    - AWS_BACKUP_SECRET_ACCESS_KEY=minio123
    - AWS_BACKUP_BUCKET=docker
    - AWS_BACKUP_MULTIPART_CHUNK_SIZE=104857600
```

where:

| Parameter | Description |
| --------- | ----------- |
| `AWS_BACKUPS` | Enables automatic uploads to an Amazon S3 instance. Defaults to `false`. |
| `AWS_BACKUP_ENDPOINT` | AWS endpoint. No defaults. |
| `AWS_BACKUP_ACCESS_KEY_ID` | AWS access key id. No defaults. |
| `AWS_BACKUP_SECRET_ACCESS_KEY` | AWS secret access key. No defaults. |
| `AWS_BACKUP_BUCKET` | AWS bucket for backup uploads. No defaults. |
| `AWS_BACKUP_MULTIPART_CHUNK_SIZE` | Enables multipart uploads when file size reaches a defined size. See at [AWS S3 Docs](http://docs.aws.amazon.com/AmazonS3/latest/dev/uploadobjusingmpu.html) |

For more info look at [Available Configuration Parameters](https://github.com/HuChengSheng/docker-gitlab#available-configuration-parameters).

A minimum set of these parameters are required to use the s3 compatible storage:

```yaml
...
gitlab:
    environment:
    - AWS_BACKUPS=true
    - AWS_BACKUP_ENDPOINT='http://minio:9000'
    - AWS_BACKUP_ACCESS_KEY_ID=minio
    - AWS_BACKUP_SECRET_ACCESS_KEY=minio123
    - AWS_BACKUP_BUCKET=docker
...
```

## Use the GitLab Compose stack

Start with the [project Compose file](../docker-compose.yml) and the [deployment guide](../README.md#quick-start). Configure a private bucket and credentials at your S3-compatible provider. Save the following as `compose.backup.yml` next to the base file. Use an endpoint reachable from inside the GitLab container.

```yaml
services:
  gitlab:
    environment:
      AWS_BACKUPS: "true"
      AWS_BACKUP_ENDPOINT: "${AWS_BACKUP_ENDPOINT:?Set the storage endpoint}"
      AWS_BACKUP_ACCESS_KEY_ID: "${AWS_BACKUP_ACCESS_KEY_ID:?Set the access key}"
      AWS_BACKUP_SECRET_ACCESS_KEY: "${AWS_BACKUP_SECRET_ACCESS_KEY:?Set the secret key}"
      AWS_BACKUP_BUCKET: "${AWS_BACKUP_BUCKET:?Set the bucket}"
```

Keep credentials outside version control. Use the same Compose project name and files on subsequent deployments.

```sh
docker compose -f docker-compose.yml -f compose.backup.yml up -d
docker compose -f docker-compose.yml -f compose.backup.yml run --rm gitlab app:rake gitlab:backup:create
```

Verify that the archive reached the bucket. Keep a separate backup of the encryption keys and configuration. Test restoration with the same GitLab version in an isolated environment before relying on the backup. Follow the [restore instructions](../README.md#restoring-backups).
