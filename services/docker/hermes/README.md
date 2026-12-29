# Hermes + 官方 QQ Bot

```text
QQ 官方网关 ──WSS──▶ Hermes（官方 qqbot 插件）──▶ agent
```

## 镜像

```bash
docker build -t crupest-hermes services/docker/hermes
```

- 基础镜像：`nousresearch/hermes-agent:v1.1.2`
- 构建上下文：`services/docker/hermes`
- 数据目录：`/opt/data`
- 启动：官方 s6-overlay 监督 `gateway run`
- 资源：compose 默认 `mem_limit: 1g`、`shm_size: 1g`；官方最低 1g，使用浏览器工具建议提到 2g

镜像包含：

- `crupest_deepseek` web backend
- 覆盖后的 `/opt/hermes/docker/SOUL.md`
- `/etc/cont-init.d/02-hermes`：写入 `platforms.qqbot` 默认配置；qqbot 插件安装/启用由
  Hermes 默认插件预检负责

开发 compose 直接构建该镜像；GitHub compose 使用 CI 的
`ghcr.io/<owner>/crupest-hermes:latest`。

## 首次启动

SOUL 走官方逻辑：`01-hermes-setup` 在 `/opt/data/SOUL.md` 不存在时，把
`/opt/hermes/docker/SOUL.md` 拷过去；已有文件不覆盖。

从 Hermes 1.1.2 起，`qqbot` 是默认 catalog 插件（`default: ">=0.24.0"`），由官方
stage2 的默认插件预检自动安装并启用：

- 首次启动需要访问 GitHub，安装结果记录在 `$HERMES_HOME/logs/default-plugins.log`
- `security.allow_lazy_installs: false` 时不会自动安装，需要手动：
  `hermes plugins install qqbot`
- 同一预检还会安装其他默认插件（如 `google`、`hermes-mobile-app-connector`、`weixin`）；
  `google` 会同步等待，首次启动可能比平时慢，最多约 300 秒

`02-hermes` 在 stage2 之后、gateway 启动之前执行，只负责：

1. `platforms.qqbot` 不存在时写入 `enabled: true`、`dm_policy: open`、`group_policy: open`

已有 `platforms.qqbot` 不会被覆盖；插件安装/启用不在这里处理。

## 环境变量

模板：`services/templates/envs/hermes.env.mustache`，两个 compose 共用。

| 变量 | 说明 |
| --- | --- |
| `QQ_APP_ID` | QQ 开放平台 App ID |
| `QQ_CLIENT_SECRET` | QQ 开放平台 App Secret |
| `QQ_ALLOW_ALL_USERS` | `true`；`dm_policy/group_policy: open` 的前提 |
| `QQBOT_HOME_CHANNEL` | cron/通知目标；可留空 |
| `HERMES_UID` / `HERMES_GID` | `1000`，匹配数据卷 |
| `DEEPSEEK_API_KEY` | DeepSeek key |
| `_HERMES_FORCE_DEEPSEEK_API_KEY` | 模板从 `CRUPEST_DEEPSEEK_API_KEY` 注入，与 `DEEPSEEK_API_KEY` 同值；让前景 `terminal` 命令能读到 `DEEPSEEK_API_KEY`（如查余额） |
| `TZ` | `Asia/Shanghai` |

`_HERMES_FORCE_DEEPSEEK_API_KEY` 只对前景 `terminal` 命令生效；`execute_code` 和后台
进程仍会剥离 provider 凭据。如果这些场景也要读 key，需要另加一个非 provider 名别名变量，
并写入配置的 `terminal.env_passthrough`。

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

1.1.2 会在 `/opt/data` 顶层写 `cache/`、`installs/`、`sandboxes/` 和
`models_dev_cache.json`；这些可重建路径已在 auto-backup 中排除。

env 固定 `HERMES_UID=1000`、`HERMES_GID=1000`。官方 stage2 会把 hermes 用户 remap
到 1000:1000，并对 `$HERMES_HOME` 的顶层、hermes 专用子目录和顶层状态文件做定向
chown；不会递归 chown 整个 `/opt/data`。

## 升级

修改 Dockerfile 的基础镜像 tag，并重新生成模板产物：

```bash
bash services/manage gen-tmpl --no-dry-run
docker compose build hermes
docker compose up -d hermes
```

升级前建议完整备份 `data/hermes`；回滚时需要连数据一起恢复。首次启动时：

- 官方会先自动迁移 `config.yaml`（旧版本配置迁移到新 schema，并保留备份）
- 默认插件预检会联网安装新增的默认 catalog 插件

qqbot 已安装在数据卷里，跟随 Hermes 版本更新时可按需：

```bash
docker compose exec hermes hermes plugins update qqbot
```

1.1.2 默认开启插件自动更新（`plugins.auto_apply: true`），数据卷里的插件会独立于镜像版本
自动升级；需要固定插件版本时：

```bash
docker compose exec hermes hermes plugins auto-update off
```

## 排查

| 现象 | 先看 |
| --- | --- |
| `qq_missing_credentials` | `envs/hermes.env` 的 `QQ_APP_ID` / `QQ_CLIENT_SECRET` |
| 没有 qqbot 平台 | `$HERMES_HOME/logs/default-plugins.log`、`hermes plugins list`；检查 `security.allow_lazy_installs` 和网络，必要时 `hermes plugins install qqbot` |
| 首次启动很慢 | 默认插件预检联网安装 `google` 等插件，最长等待约 300 秒 |
| 群消息没反应 | `group_policy`、是否被 @；群全量消息保持关闭 |
| 私聊没反应 | `dm_policy`、QQ 端是否允许私聊 |
| 文件/语音失败 | qqbot 日志、上传限制；SILK 需要 `pilk` 或 QQ ASR |
| 终端查余额读不到 `DEEPSEEK_API_KEY` | 确认 `envs/hermes.env` 有 `_HERMES_FORCE_DEEPSEEK_API_KEY`；只有前景 `terminal` 能读，`execute_code`/后台需另配非 provider 别名 + `terminal.env_passthrough` |
| SOUL 没生效 | `/opt/data/SOUL.md` 是否存在/可读 |
| 权限错误 | `data/hermes` 是否属于 1000:1000 |
