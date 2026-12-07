# 惠邻小满 Redis 独立部署服务

这是独立的 Redis 镜像构建项目，与 NestJS 后端分别部署。默认使用 `redis:7.2-alpine`，需要密码，开启 AOF，内存淘汰策略为 `noeviction`。不包含真实凭证。

## 微信云托管配置

在控制台新建 `huilinli-redis` 服务，通过代码仓库或代码包构建此目录：

| 项目 | 设置 |
| --- | --- |
| 构建上下文 | 本项目根目录 |
| Dockerfile | `Dockerfile` |
| 容器端口 | `6379` |
| 启动命令/参数 | 留空，使用镜像入口 |
| 公网访问 | 关闭 |
| 内网访问 | 开启，实际验证支持 TCP 6379 |
| 最小/最大实例数 | 都为 1，不设置自动扩容或缩容到 0 |
| 运行时变量 | `PORT=6379`、`REDIS_PASSWORD=自行生成的密码`、`REDIS_MAXMEMORY=128mb` |
| 持久存储 | 持久卷挂载 `/data`，需支持 redis 用户写入 |

在安全终端执行 `openssl rand -hex 32` 生成密码，保存到密码管理工具并直接填写云端环境变量。入口脚本仅接受 32-128 位十六进制密码，生成仅 redis 用户和 root 可读的运行时配置，不输出密码。镜像不会将密码写进 Git 或镜像层。

128mb 是 Redis 数据内存上限，不是容器内存规格。容器需为 Redis 本身、AOF 重写等留出额外内存；先查看平台可选的小规格和预估费用，部署后监控实际峰值。内存满时拒绝写入，不能静默淘汰登录撤销记录。

## 上线条件：必须逐项验证

本项目解决镜像构建、认证与进程启动，不代表云托管承诺支持 Redis 有状态运行。

1. 后端能用内网域名通过原生 TCP 连接 6379；HTTP 公网域名和 `callContainer` 不能作为 Redis 连接地址。
2. 平台健康检查必须支持 TCP 或执行 `redis-healthcheck.sh`。仅支持 HTTP 检查时不能直接检查 Redis，请先确认平台能力。
3. 必须保持单实例持续运行并获得 CPU。版本滚动发布可能临时出现新旧实例并存，即便最大实例数为 1 也不能假设不会发生；不支持安全的有状态更新时，不应作为生产 Redis 上线。
4. 确认提供跨重建保留数据的持久卷并挂载 `/data`，以及卷在新版本中的正确复用方式。Docker 基础镜像的 VOLUME 声明和 AOF 都不能替代平台持久卷。没有持久卷只适合数据可丢失的测试。
5. AOF everysec 仍可能在异常故障时丢失最近约一秒写入，不提供托管 Redis 的高可用保障；需要备份及恢复演练。退出撤销记录对当前后端有安全含义，不能把它当成无状态缓存。
6. 常驻服务仍产生计算费用，不保证比托管 Redis 更便宜；按控制台的实际报价确认。

若平台缺少以上能力，应使用可挂持久盘的服务器部署此镜像或托管 Redis，不通过关闭认证/健康检查或增加 HTTP 代理绕过。

## 后端连接

服务部署、网络和认证验证完成后，将后端的 `REDIS_URL` 设置为：

```text
redis://:你的Redis密码@实际分配的内网域名:6379/0
```

必须使用控制台实际分配的域名，不假定服务名本身可解析。不带 `http://` 或 `https://`。

## 本机 Docker 验证

准备仓库外的环境文件并填写真实密码（参照 `.env.example`）：

```sh
docker build -t huilinli-redis .
docker volume create huilinli-redis-data
docker run -d --name huilinli-redis --env-file /secure/path/redis.env --mount source=huilinli-redis-data,target=/data -p 127.0.0.1:6379:6379 huilinli-redis
docker exec huilinli-redis redis-healthcheck.sh
```

如果本机已有 Redis 占用 6379，请将宿主机端口改为 `127.0.0.1:6380:6379`。云端还需验证未认证访问被拒绝、后端鉴权连接成功，以及实例替换后测试数据仍保留。

参考：[Redis 官方镜像](https://hub.docker.com/_/redis)。
