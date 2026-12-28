# Campus Wake · 校园网开机自动直连与启动仪式弹窗

一个轻量、零依赖的 Windows 校园网开机助手（适配 **Dr.COM / 哆点 WebLogin 4.0**）：开机后自动检测是否处于校园网内，未认证时后台携带运营商后缀静默直连，并弹出深色毛玻璃风格的独立桌面卡片，支持 **一键唤醒 FlClash**。

---

## 文件说明与作用

| 文件 | 作用 |
| --- | --- |
| `index.html` | **前端启动弹窗界面**（单文件 HTML + CSS + JS，无需安装环境）。含实时时钟与时段问候、三态呼吸雷达动画、自动直连状态提示、**15 秒自动收起（鼠标悬停自动暂停）**、个性化设置面板，以及 **一键打开 FlClash** 按钮。 |
| `launch.ps1` | **Windows 网络检测与自动直连脚本**。先以 3 秒超时探测校园网 `chkstatus` 接口；在校外且已联网时直接静默退出不打扰；在校园网内且未认证时，自动读取本地 `config.local.json` 完成静默登录，随后以 Chrome/Edge `--app` 模式弹出 `index.html`。支持 `-ForceShow` 预览参数。 |
| `start_campus.bat` | **无黑框启动入口**。隐藏命令行窗口并调用 `launch.ps1`，放入 `shell:startup` 即可开机自启。 |
| `config.example.json` | **配置模板**（不含真实账号密码）。复制为 `config.local.json` 后填入自己的校园网 IP、账号、密码和运营商后缀即可。 |
| `.gitignore` | 已屏蔽 `config.local.json` 与 `*.local.json`，防止本地账号密码误上传到 GitHub。 |

---

## 校外 / 回家行为（不会卡死）

- 所有网络请求均带 **3 秒超时**，跑完即退出，不驻留后台：
  - **回家连了家里 Wi-Fi**：探测校园网网关失败 → 改测外网连通 → 已联网 → **静默退出不弹窗**。
  - **回家彻底没网**：探测校园网网关失败 → **直接跳过校园网登录请求**，不会白等超时。
  - **在学校连上校园网**：自动查 `chkstatus` → 未认证则自动携带运营商后缀直连 → 弹出翡翠绿「已就绪」卡片。

---

## 使用方法

### 1. 配置本地账号（仅保存在你电脑本地）
把 `config.example.json` 复制为 `config.local.json`，填入你的信息：

```json
{
  "portalHost": "你的校园网登录页IP",
  "portalPort": 801,
  "account": "你的学号或手机号",
  "password": "你的密码",
  "carrierSuffix": "@cmcc",
  "carrierLabel": "中国移动"
}
```

### 2. 预览效果
```powershell
powershell -ExecutionPolicy Bypass -File ".\launch.ps1" -ForceShow
```
也可以在浏览器里直接打开：
- 未联网态：`index.html?mock=offline`
- 已联网态：`index.html?mock=online`

### 3. 设置开机自启
1. 按 `Win + R` 输入 `shell:startup` 回车；
2. 给 `start_campus.bat` 创建快捷方式并放入启动文件夹。

### 4. 快捷键与交互
- `Enter`：关闭窗口 / 打开登录页
- `F`：一键唤醒 FlClash（依赖系统已注册的 `flclash://` 协议）
- `R`：重新检测网络状态
- `Esc`：关闭窗口 / 取消倒计时
- **鼠标悬停卡片**：自动暂停 15 秒收起倒计时

---

## 取消开机自启
删除 `shell:startup` 文件夹里的 `CampusWake.lnk` 快捷方式即可。
