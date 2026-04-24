# Azure Arc on 21Vianet (Azure China) Demo

一套用于在 **Azure 中国云（世纪互联 / 21Vianet）** 上快速搭建 **Azure Arc** 端到端演示环境的脚本、Runbook 和幻灯片。

演示覆盖：

- Arc-enabled Server（Ubuntu 22.04 VM 作为"非 Azure"主机，安装 AMA/OMSAgent，日志上报 Log Analytics）
- Arc-enabled Kubernetes（K3s 集群通过 `az connectedk8s connect` 接入，安装 Container Insights + Flux 扩展）
- GitOps（Flux v2 Kustomize-Helm 示例仓库）
- Azure Policy（内建策略审计 Arc Linux 机器 AMA 覆盖率）
- Azure Resource Graph / Log Analytics 展示

仓库按照"**预烘焙 Demo**"理念组织——所有资源在演示前已经 Connected / Succeeded，现场只走 Portal 结果演示，不演示创建过程。

---

## 1. 仓库结构

```
.
├── README.md
├── LICENSE
├── .env.example            # 复制为 .env 并填入你的订阅 / SP / LA 信息
├── scripts/
│   ├── cloud-init-arc-server.sh   # Arc Server VM 的 cloud-init 模板（占位符）
│   ├── cloud-init-arc-k8s.sh      # Arc K8s (K3s) VM 的 cloud-init 模板
│   ├── fix-arc-server.sh          # Arc Server 重连 / 修复脚本
│   ├── fix-arc-k8s.sh             # Arc K8s 连接脚本（首发）
│   ├── fix-arc-k8s-retry.sh       # Arc K8s 重连（使用 containerd 国内镜像）
│   ├── fix-arc-k8s-network.sh     # 中国网络兜底：配置 registries.yaml + 预热镜像
│   ├── retry-connect.sh           # Server 再次 connect
│   ├── retry-cn2.sh               # K8s 切换 chinanorth2 再 connect
│   ├── dispatch-*.sh              # 本地 wrapper：sed 渲染 + scp + ssh nohup
│   ├── 10-install-server-extensions.sh   # 为 Arc Server 装 AMA + OMSAgent
│   ├── 11-install-k8s-extensions.sh      # 为 Arc K8s 装 ContainerInsights + Flux
│   ├── 12-assign-policy.sh               # 指派内建策略（AMA 审计）
│   ├── 13-create-gitops-config.sh        # 创建 Flux GitOps 配置
│   └── 99-cleanup.sh                      # az group delete + ad sp delete
├── docs/
│   ├── runbook.md         # 现场演示 Runbook（5 个场景）
│   └── READY.md           # 交付自检清单（资源 / 状态 / 快速 Troubleshooting）
└── slides/
    └── azure-arc-china-intro.html   # 29 页 HTML 幻灯片（Reveal.js 风格）
```

> 说明：`*.rendered.sh`、本地 `.env` **不进仓库**（见 `.gitignore`），它们会被填入真实订阅 ID、SP Secret、LA Key，仅在本机使用。

---

## 2. 先决条件

1. **Azure 中国订阅** 已开通，且你拥有 RG 级 Contributor 权限。
2. 已在本地安装：
   - [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) ≥ 2.60
   - 扩展：`az extension add --name connectedk8s`、`az extension add --name k8s-extension`、`az extension add --name k8s-configuration`
3. 登录 Azure 中国：
   ```bash
   az cloud set -n AzureChinaCloud
   az login
   ```
4. 创建一个 **Service Principal**，并授予目标 RG `Contributor`：
   ```bash
   az ad sp create-for-rbac -n sp-arc-demo --role Contributor \
     --scopes /subscriptions/<SUB_ID>/resourceGroups/<RG>
   ```
5. 预先创建一个 **Log Analytics Workspace**，记录 `workspaceId` (CustomerId) 与 Primary Shared Key。

---

## 3. 填写 `.env`

```bash
cp .env.example .env
# 编辑 .env，填入 SUB_ID / TENANT_ID / SP_APPID / SP_SECRET / LA_ID / LA_CID / LA_KEY / 两台 VM 的公网 IP
```

`.env` 已被 `.gitignore` 排除，不会误提交。

---

## 4. 端到端流程

### 4.1 基础资源（手工 or IaC 准备）

- 资源组：`rg-arc-demo`（chinanorth3）
- VM 1：`vm-arc-srv`（Ubuntu 22.04）—— 将作为 **Arc Server**
- VM 2：`vm-arc-k3s`（Ubuntu 22.04）—— 将运行 K3s 并作为 **Arc K8s**
- Log Analytics Workspace：`la-arc-demo`

> 仓库不包含基础 IaC，因为企业客户通常已有自己的 VM 供给方式；如需可用 `az vm create` 一条命令生成（见 `docs/runbook.md`）。

### 4.2 接入 Arc（在每台 VM 上以 root 运行）

```bash
# 1) 将模板渲染为本地版本（替换占位符），用 sed 或自己的模板引擎
#    以下 dispatch-*.sh 会自动 sed + scp + ssh nohup 启动
source .env
bash scripts/dispatch-retry.sh    # Arc Server 接入
bash scripts/dispatch-cn2.sh      # Arc K8s 接入（chinanorth2 区域）
```

### 4.3 装扩展、配策略、建 GitOps

按编号顺序执行（幂等）：

```bash
bash scripts/10-install-server-extensions.sh
bash scripts/11-install-k8s-extensions.sh
bash scripts/12-assign-policy.sh
bash scripts/13-create-gitops-config.sh
```

### 4.4 演示

打开 `docs/runbook.md`，按 5 个场景点 Portal / Cloud Shell：Arc Server → Resource Graph → Arc K8s → Log Analytics → Policy。

### 4.5 清理

```bash
bash scripts/99-cleanup.sh
```

---

## 5. 中国环境专属坑位（全部已在脚本里修好）

| 现象 | 原因 | 解法（脚本中已实现） |
|------|------|----------------------|
| `azcmagent install.sh` 拒绝安装（检测到 Azure VM） | 官方脚本默认禁止在 Azure VM 上做 Arc（生产正确，但 Demo 里需要绕过） | 改用 `packages.microsoft.com` apt 源直装 `azcmagent`；并 `export MSFT_ARC_TEST=true` |
| K3s 拉 `docker.io/rancher/*` 镜像极慢 / 失败 | 中国网络 | `/etc/rancher/k3s/registries.yaml` 配 daocloud + aliyun 镜像；**注意不要给 `mcr.microsoft.com` 加镜像**，daocloud 不托管 `azurearck8s/*`，MCR 直连在中国可用 |
| `az connectedk8s connect -l chinanorth3` 报区域不支持 | Arc-enabled K8s 仅在 `chinanorth2` GA | 使用 `-l chinanorth2`，VM 本身可在 chinanorth3 |
| `az policy assignment ... --policy /providers/...` 失败 | 中国云这里只接受 built-in policy 的 **GUID name** | 传策略 GUID（脚本里是 `f17d891d-ff20-46f2-bad3-9e0a5403a4d3`） |
| ContainerInsights 扩展 `InstallationFailed [apiserver not ready]` | 集群刚起来 apiserver 尚不稳定 | 等 K3s 全部 Ready 后 `delete` 再 `create`；`ama-logs` 落在 `kube-system` 命名空间 |
| `az ... list` 偶发 `No module named 'rpds.rpds'` | Python 依赖 ABI 冲突 | 改用 `az ... show --query` 绕过 |
| zsh `status` 变量只读 | 与脚本局部变量冲突 | 脚本里统一用 `st` |

---

## 6. 安全声明

- **永远不要**把 `.env`、`*.rendered.sh`、私钥提交到仓库 —— `.gitignore` 已覆盖。
- SP Secret 仅用于 Demo；演示结束执行 `99-cleanup.sh` 会连带 `az ad sp delete`。
- 演示 VM 默认暴露 22 端口到公网，请勿承载真实数据。

---

## 7. 引用 / 参考

- [Azure Arc overview](https://learn.microsoft.com/azure/azure-arc/overview)
- [Connect Kubernetes cluster (`az connectedk8s connect`)](https://learn.microsoft.com/azure/azure-arc/kubernetes/quickstart-connect-cluster)
- [Flux v2 GitOps](https://learn.microsoft.com/azure/azure-arc/kubernetes/tutorial-use-gitops-flux2)
- [Container Insights for Arc K8s](https://learn.microsoft.com/azure/azure-monitor/containers/container-insights-enable-arc-enabled-clusters)
- 示例 GitOps 仓库：`Azure/gitops-flux2-kustomize-helm-mt`

---

## 8. 许可

MIT — 详见 [LICENSE](./LICENSE)。
