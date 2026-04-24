# Azure Arc on 21V — Demo Runbook

> 演示环境已预先创建完毕，本次分享只在 Portal/CLI 中展示 UI 和结果，**不演示创建/连接过程**。

## 资源总览

| 资源 | 名称 | Region | 备注 |
|---|---|---|---|
| 资源组 | `rg-arc-demo` | chinanorth3 | 所有资源父容器 |
| Log Analytics | `arc-demo-la` | chinanorth3 | 监控数据汇聚 |
| Arc Server | `arc-srv-demo01` | chinanorth3 | Ubuntu 22.04 (位于 `vm-arc-srv`) |
| Arc K8s | `arc-k3s-demo01` | **chinanorth2** | K3s 集群 (在 `vm-arc-k3s` 上),Arc K8s 资源在 chinanorth2 (chinanorth3 不支持 Arc K8s) |
| SP | `http://arc-demo-onboard` | - | 用于自动 onboard |

**Portal 入口**：<https://portal.azure.cn> → 资源组 `rg-arc-demo`

---

## 演示 1：Azure Arc Servers 体验

**Portal 路径**：`portal.azure.cn` → 搜索 "Azure Arc" → 左侧菜单 **Servers** → 点击 `arc-srv-demo01`

**要展示的页面**：
1. **Overview** — 显示 Status: Connected, OS: Ubuntu 22.04, Cloud Provider: Azure, Private IP  
2. **Properties** — 显示 agent version、machine FQDN、resource ID  
3. **Extensions** — 已装 `AzureMonitorLinuxAgent` 和 `OMSAgentForLinux`,向客户讲"可同 Azure VM 一样一键装扩展"  
4. **Activity log** — 显示最近的 connect 事件、extension 安装事件  
5. **Tags** — 看到 `demo=arc env=lab os=linux` 标签(CLI 在 onboard 时自动打上)  
6. **Access control (IAM)** — 讲 "Arc 机器享受 Azure RBAC"  

**讲要点**：
- "这台 Linux 机器在 Azure VM 上,但**从 Arc 视角它就是混合资源**。同样的体验可用于本地、客户数据中心、其他云"
- "一行 `azcmagent connect` 即可纳管"(指向幻灯片 #24 CLI 示例)
- "装了 AMA 之后,日志/性能数据汇到 Log Analytics,与原生 Azure VM 完全一致"

---

## 演示 2：Resource Graph 查询

**Portal 路径**：搜索 "Resource Graph Explorer"

**查询示例**：
```kusto
resources
| where type =~ "microsoft.hybridcompute/machines"
| project name, location, resourceGroup, 
          osName = properties.osName,
          osVersion = properties.osVersion,
          status = properties.status,
          tags
```

**讲要点**：
- "ARG 是跨云、跨订阅的统一查询面"
- "可以混合查 Arc Server + Azure VM,回答 **'我所有 Ubuntu 22.04 机器谁缺补丁'** 这类治理问题"

---

## 演示 3：Azure Arc-enabled Kubernetes

**Portal 路径**：`portal.azure.cn` → Azure Arc → **Kubernetes clusters** → `arc-k3s-demo01`

**要展示的页面**：
1. **Overview** — Connected, Kubernetes version, distribution=k3s  
2. **Namespaces** — 展示命名空间 `azure-arc` 里的 agent pods  
3. **Extensions** (若已装) — 讲 Container Insights / GitOps / Azure Policy 都是扩展  
4. **GitOps** — 讲 Flux v2 集成,声明式部署到任意 Arc K8s  

**CLI 演示**(若时间充裕):
```bash
az connectedk8s list -g rg-arc-demo -o table
az connectedk8s show -g rg-arc-demo -n arc-k3s-demo01 -o json | head -40
```

**讲要点**:
- "任何 CNCF 兼容的 K8s(k3s、RKE、OpenShift、Tanzu、EKS、GKE…)只要装上 agent 就能被纳管"
- "Arc K8s 目前在 China 仅支持 **chinaeast2 / chinanorth2** 地域(VM 本身可在任意地域)"

---

## 演示 4：Log Analytics 查询

**Portal 路径**: Log Analytics workspaces → `arc-demo-la` → **Logs**

**查询示例**:
```kusto
Heartbeat
| where Computer contains "arc-srv" or Computer contains "vm-arc"
| summarize LastHeartbeat=max(TimeGenerated) by Computer, OSType, ResourceProvider
```
```kusto
InsightsMetrics
| where Namespace == "Processor"
| where Name == "UtilizationPercentage"
| summarize avg(Val) by bin(TimeGenerated, 5m), Computer
| render timechart
```

**讲要点**:
- "Arc 机器发往 LA 的数据与原生 Azure VM 没有区别"
- "一个查询横扫 Arc + 原生 VM + AKS + Arc K8s 的所有日志"

---

## 演示 5：Azure Policy 合规视图(如已应用)

**Portal 路径**: Azure Policy → Compliance → 选 scope=`rg-arc-demo`

**讲要点**:
- 内置策略 "Azure Arc-enabled servers should have Azure Monitor Agent installed"
- "不论机器在哪,同一个 Policy 就能 Audit/Deny/Remediate"

---

## 关键金句(给观众带走)

1. **"将非 Azure 资源投影到 Azure 的控制平面"** ← 一句话讲清 Arc
2. **"你已有的 Azure 能力（RBAC / Policy / Monitor / Log Analytics）现在覆盖到你的数据中心"**
3. **"中国区 Arc Server + K8s + SQL 均已 GA,Data Services 预览中"**
4. **"不改变你的工作负载位置,只改变你管理它的方式"**

---

## 演示结束后清理

```bash
bash demo/99-cleanup.sh
```
