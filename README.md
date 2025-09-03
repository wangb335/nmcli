# 🌐 Network CLI 工具

> 这是一个强大的网络配置命令行工具，基于 `nmcli` 构建，用于简化 Linux 系统中的网络管理操作。通过简单的命令，您可以快速配置网络接口、管理连接以及切换网络模式。

## ✨ 主要功能

- 🔌 **列出所有网络设备**：快速查看系统中的所有网络接口
- 🖥️ **配置静态 IP**：直接为网络接口设置静态 IP 地址
- 🔄 **创建新网络连接**：创建并配置新的网络连接
- 🗑️ **删除现有连接**：移除不需要的网络连接
- 🔁 **切换到 DHCP 模式**：将网络接口恢复为自动获取 IP 地址
- 🏷️ **设置主机名**：修改系统主机名

## 📋 使用方法

```bash
./network_cli.sh <场景> <编号> <IP> <子网掩码> <网关> <DNS(逗号分隔)> [主机名]
```

### 🔢 场景参数说明

| 场景编号 | 描述 | 必需参数 |
|:--------:|:-----|:---------|
| 1 | 📝 直接配置 IP | 编号, IP, 子网掩码, 网关, DNS |
| 2 | ➕ 创建新连接 | 编号, IP, 子网掩码, 网关, DNS |
| 3 | ❌ 删除连接 | 编号 |
| 4 | 🔄 恢复为 DHCP | 编号 |

### 📊 输出信息

| 颜色 | 含义 |
|:-----|:-----|
| 🟢 绿色 | 操作成功 |
| 🔴 红色 | 操作失败 |
| 🟡 黄色 | 警告信息 |
| 🔵 蓝色 | 提示信息 |
| 🟣 紫色 | 其他信息 |

## 🔄 工作流程

```mermaid
flowchart TD
    A[开始] --> B{检查参数}
    B -->|参数不足| C[显示帮助]
    B -->|参数正确| D[解析场景和设备]
    D --> E{选择场景}
    E -->|场景1| F[直接配置IP]
    E -->|场景2| G[创建新连接]
    E -->|场景3| H[删除连接]
    E -->|场景4| I[恢复DHCP]
    F --> J{设置主机名?}
    G --> J
    H --> J
    I --> J
    J -->|是| K[设置主机名]
    J -->|否| L[显示当前IP]
    K --> L
    L --> M[结束]
    C --> M
```

## 📋 使用示例

>在支持bash的在线终端中运行,带参数执行示例（场景1，编号1网卡，IP 192.168.1.100，子网掩码 24，网关 192.168.1.1，DNS 8.8.8.8,114.114.114.114，主机名 my-server）

### 方法1：使用curl从GitHub下载单个脚本

```bash
curl -O https://github.com/wangb335/network_cli/blob/main/network_cli.sh
chmod +x network_cli.sh
```

### 📌 查看可用设备

```bash
# 列出所有网络设备和连接
./network_cli.sh
```

### 🖥️ 配置静态 IP

```bash
# 为设备1配置静态IP
./network_cli.sh 1 1 192.168.1.100 24 192.168.1.1 8.8.8.8,114.114.114.114 my-server
```

### 🔄 创建新连接

```bash
# 为设备2创建新连接并配置IP
./network_cli.sh 2 2 10.0.0.10 24 10.0.0.1 8.8.8.8 workstation
```

### 🗑️ 删除连接

```bash
# 删除设备1的连接
./network_cli.sh 3 1
```

### 🔁 恢复DHCP

```bash
# 将设备2恢复为DHCP模式
./network_cli.sh 4 2
```

## 🌐 在线使用

### 2. 使用在线终端服务

>务必执行一次不带参数命令，确认要配置网卡编号

```bash
curl -s https://raw.githubusercontent.com/wangb335/network_cli/main/network_cli.sh | bash 
```

```bash
curl -s https://raw.githubusercontent.com/wangb335/network_cli/main/network_cli.sh | bash -s -- 1 1 192.168.1.100 24 192.168.1.1 8.8.8.8,114.114.114.114 my-server
```

### 或

```bash
bash <(curl -s https://raw.githubusercontent.com/wangb335/network_cli/main/network_cli.sh)
```

```bash
bash <(curl -s https://raw.githubusercontent.com/wangb335/network_cli/main/network_cli.sh) 1 1 192.168.1.100 24 192.168.1.1 8.8.8.8,114.114.114.114 my-server
```

---

## ⚙️ 技术细节

>该脚本使用了以下技术和命令：

- **nmcli**: NetworkManager 命令行工具
- **hostnamectl**: 用于管理系统主机名

## ⚠️ 注意事项

- 🔒 **需要 root 权限**: 大多数网络配置操作需要管理员权限
- 🔍 **兼容性**: 仅适用于使用 NetworkManager 的 Linux 系统
- 🛡️ **备份**: 修改网络配置前，建议备份当前网络设置
- 🌐 **远程操作**: 修改远程服务器网络设置时需谨慎，以免断开连接

---
