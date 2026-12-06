# Hermes + 官方 QQ Bot

```text
QQ 官方网关 ──WSS──▶ Hermes（官方 qqbot 插件）──▶ agent
```

## 镜像

```bash
docker build -t crupest-hermes:0.23.6 services/docker/hermes
```

- 基础镜像：`nousresearch/hermes-agent:v0.23.6`
- 构建上下文：`services/docker/hermes`
- 数据目录：`/opt/data`
- 启动：官方 s6-overlay 监督 `gateway run`

镜像包含：

- `crupest_deepseek` web backend
- 覆盖后的 `/opt/hermes/docker/SOUL.md`
- `/etc/cont-init.d/02-hermes`：首次启动安装/启用 qqbot，并写入默认 open 策略

开发 compose 直接构建该镜像；GitHub compose 使用 CI 的
`ghcr.io/<owner>/crupest-hermes:latest`。

## 首次启动

SOUL 走官方逻辑：`01-hermes-setup` 在 `/opt/data/SOUL.md` 不存在时，把
`/opt/hermes/docker/SOUL.md` 拷过去；已有文件不覆盖。

`02-hermes` 在官方 stage2 之后、gateway 启动之前执行：

1. `$HERMES_HOME/plugins/qqbot/plugin.yaml` 不存在：
   `hermes plugins install qqbot`（首次启动需要访问 GitHub）。
2. `plugins.enabled` 里没有 `qqbot`：`hermes plugins enable qqbot`。
3. `platforms.qqbot` 不存在：写入 `enabled: true`、`dm_policy: open`、
   `group_policy: open`。

已有 `platforms.qqbot` 和已启用的 `qqbot` 不会被覆盖。

## 环境变量

模板：`services/templates/envs/hermes.env.mustache`，两个 compose 共用。

| 变量 | 说明 |
| --- | --- |
| `QQ_APP_ID` | QQ 开放平台 App ID |
| `QQ_CLIENT_SECRET` | QQ 开放平台 App Secret |
| `QQ_ALLOW_ALL_USERS` | `true`；`dm_policy/group_policy: open` 的前提 |
| `QQBOT_HOME_CHANNEL` | cron/通知目标；可留空 |
| `HERMES_UID` / `HERMES_GID` | `1000`，匹配数据卷 |
| `TZ` | `Asia/Shanghai` |
| `DEEPSEEK_API_KEY` | DeepSeek key |

`data/config` 需要：

```text
CRUPEST_QQ_APP_ID=...
CRUPEST_QQ_CLIENT_SECRET=...
CRUPEST_QQ_GROUP_OPENID=
```

`CRUPEST_QQ_GROUP_OPENID` 只影响 cron/主动通知，可留空。
旧 `CRUPEST_ONEBOT_*`、`CRUPEST_CHATBOT_*`、`CRUPEST_QQ_ACCOUNT`、
`CRUPEST_QQ_GROUP_ID` 不再使用。

修改 `data/config` 后重新生成环境文件：

```bash
bash services/manage gen-tmpl --no-dry-run
```

## qqbot 配置

`02-hermes` 只在 `platforms.qqbot` 不存在时写默认值。等价配置：

```yaml
platforms:
  qqbot:
    enabled: true
    extra:
      dm_policy: open
      group_policy: open

platform_toolsets:
  qqbot: [hermes-qqbot]
```

`QQ_ALLOW_ALL_USERS=true` 是 open 策略的必要条件。不使用
`QQ_ALLOWED_USERS` / `QQ_GROUP_ALLOWED_USERS`，访问控制交给 QQ 端。

## SOUL

Dockerfile 直接覆盖：

```dockerfile
COPY SOUL.md /opt/hermes/docker/SOUL.md
```

只写平台无关内容：身份、说话方式、聊天边界、安全与隐私。平台格式、`MEDIA:`、
回复工具由官方 qqbot 的 `platform_hint` 和工具描述负责。

已有 `/opt/data/SOUL.md` 不会被覆盖；要换新版，删除或备份后重启。

## 数据与权限

| 宿主 | 容器 | 内容 |
| --- | --- | --- |
| `data/hermes` | `/opt/data` | 配置、`.env`、SOUL、sessions、plugins、skills |

旧布局是 `data/hermes/.hermes/*`，迁移时上移到 `data/hermes/`，`share` 保持在
`/opt/data/share`。

env 固定 `HERMES_UID=1000`、`HERMES_GID=1000`。官方 stage2 会把 hermes 用户 remap
到 1000:1000，并对 `$HERMES_HOME` 的顶层、hermes 专用子目录和顶层状态文件做定向
chown；不会递归 chown 整个 `/opt/data`。

## 升级

修改 Dockerfile 的基础镜像 tag，然后：

```bash
docker compose build hermes
docker compose up -d hermes
```

qqbot 已安装在数据卷里，跟随 Hermes 版本更新时可按需：

```bash
docker compose exec hermes hermes plugins update qqbot
```

## 排查

| 现象 | 先看 |
| --- | --- |
| `qq_missing_credentials` | `envs/hermes.env` 的 `QQ_APP_ID` / `QQ_CLIENT_SECRET` |
| 没有 qqbot 平台 | `docker compose logs hermes` 的 `[init]`；`hermes plugins list` |
| 群消息没反应 | `group_policy`、是否被 @；群全量消息保持关闭 |
| 私聊没反应 | `dm_policy`、QQ 端是否允许私聊 |
| 文件/语音失败 | qqbot 日志、上传限制；SILK 需要 `pilk` 或 QQ ASR |
| SOUL 没生效 | `/opt/data/SOUL.md` 是否存在/可读 |
| 权限错误 | `data/hermes` 是否属于 1000:1000 |
