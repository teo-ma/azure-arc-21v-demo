# ✅ DEMO READY — Azure Arc on 21V

演示环境已全部就绪。您在分享会上只需打开 <https://portal.azure.cn> 按下方 runbook 展示，**无需现场创建或连接**。

## 资源清单（已验证）

| 类型 | 名称 | 位置 | 状态 |
|---|---|---|---|
| 资源组 | `rg-arc-demo` | chinanorth3 | ✅ |
| Log Analytics | `arc-demo-la` | chinanorth3 | ✅ |
| Arc Server | `arc-srv-demo01` | chinanorth3 | ✅ **Connected** |
| └─ 扩展 | `AzureMonitorLinuxAgent` | - | ✅ |
| └─ 扩展 | `OMSAgentForLinux` | - | ✅ |
| Arc K8s | `arc-k3s-demo01` | **chinanorth2** | ✅ **Connected** |
| └─ 扩展 | `azuremonitor-containers` (Container Insights) | - | ✅ Succeeded (ama-logs 运行中) |
| └─ 扩展 | `flux` (GitOps) | - | ✅ Succeeded |
| └─ GitOps 配置 | `gitops-demo` | - | ✅ Succeeded |
| Azure Policy | `arc-ama-audit-demo` | RG 范围 | ✅ Audit |
| VM (host) | `vm-arc-srv` | <SRV_VM_IP> | running |
| VM (host) | `vm-arc-k3s` | <K8S_VM_IP> | running |

## 演示流程 — 详见

[demo/30-demo-runbook.md](demo/30-demo-runbook.md)

## 脚本归档

- [`demo/.env`](demo/.env) — 所有凭据/ID（勿外传）
- [`demo/fix-arc-server.sh`](demo/fix-arc-server.sh) — azcmagent 直装 + connect（Azure VM bypass）
- [`demo/fix-arc-k8s-network.sh`](demo/fix-arc-k8s-network.sh) — containerd 镜像 mirror
- [`demo/retry-cn2.sh`](demo/retry-cn2.sh) — Arc K8s connect（chinanorth2）
- [`demo/10-install-server-extensions.sh`](demo/10-install-server-extensions.sh) — Arc Server AMA/OMS
- [`demo/11-install-k8s-extensions.sh`](demo/11-install-k8s-extensions.sh) — Container Insights + Flux
- [`demo/12-assign-policy.sh`](demo/12-assign-policy.sh) — Audit 策略
- [`demo/13-create-gitops-config.sh`](demo/13-create-gitops-config.sh) — Flux GitOps config
- [`demo/99-cleanup.sh`](demo/99-cleanup.sh) — **演示结束后跑此脚本即清理全部资源**

## 快速健康检查（演示前 5 分钟运行）

```bash
cd /Users/tema/projects/ppt
source demo/.env
az connectedmachine show -g $RG -n arc-srv-demo01 --query status -o tsv
az connectedk8s show -g $RG -n arc-k3s-demo01 --query connectivityStatus -o tsv
az k8s-extension list -c arc-k3s-demo01 -g $RG --cluster-type connectedClusters --query "[].{n:name,s:provisioningState}" -o table
ssh azureuser@<K8S_VM_IP> 'sudo k3s kubectl get pods -A | grep -v Running | grep -v Completed'
```

期望：Server=Connected, K8s=Connected, 两个 extension=Succeeded, 无异常 pod。

## 若演示当天有 pod 状态异常

- K8s pods 异常：登 `ssh azureuser@<K8S_VM_IP>`，用 `sudo k3s kubectl describe pod -n <ns> <pod>` 看事件。镜像拉取慢可 `sudo k3s crictl pull <img>` 手动预热。
- Arc agent 断连：`ssh azureuser@<SRV_VM_IP> 'sudo systemctl status himdsd arcproxyd && sudo azcmagent show'`
- 重新 onboard（极端情况）：重跑 `demo/fix-arc-server.sh` 或 `demo/retry-cn2.sh`

## 注意事项

- 所有资源都带 `demo=arc` tag，便于 ARG 过滤
- Arc K8s 资源在 **chinanorth2**，VM 在 chinanorth3，Portal 上看到两个不同 region 是**正常的**
- 演示结束后 `bash demo/99-cleanup.sh` 会异步删除 RG 和 SP
