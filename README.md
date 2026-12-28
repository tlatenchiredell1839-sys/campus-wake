# Campus Wake · 校园网开机启动仪式弹窗

一个轻量、零依赖的 Windows 校园网开机启动辅助工具：开机后后台静默检测网络状态，若尚未通过校园网认证，则自动弹出深色毛玻璃风格的桌面独立窗口，并提供 **一键前往认证页** 与 **一键唤醒 FlClash**。

---

## 文件说明与作用

| 文件 | 作用 |
| --- | --- |
| `index.html` | **前端启动弹窗界面**（单文件 HTML + CSS + JS，无需安装环境）。包含实时时钟与时段问候、三态呼吸雷达动画（检测中 / 未认证 / 已就绪）、个性化设置面板（称呼、登录页地址、3 秒自动跳转倒计时），以及 FlClash 快捷唤醒按钮。 |
| `launch.ps1` | **Windows 网络检测与弹窗启动脚本**。开机后访问微软连通性探测地址 `http://www.msftconnecttest.com/connecttest.txt`：已联网则静默退出，未联网则以 Chrome/Edge 的 `--app` 独立窗口模式拉起 `index.html`。支持 `-ForceShow` 参数强制预览。 |
| `start_campus.bat` | **无黑框启动入口**。隐藏命令行窗口并调用 `launch.ps1`，适合放进 Windows 启动文件夹（`shell:startup`）实现开机自启。 |

---

## 工作原理

- **无需写死学校登录网址**：在校园网未认证状态下，访问 `http://www.msftconnecttest.com/redirect` 会被校园网网关自动拦截并重定向到学校的真实登录页（与 Windows 自带弹窗机制相同）。
- **判断是否已联网**：若 `http://www.msftconnecttest.com/connecttest.txt` 返回 `Microsoft Connect Test`，说明已认证通过，直接静默退出不打扰。
- **一键打开 FlClash**：通过系统已注册的 `flclash://` URL 协议直接唤醒 FlClash（首次点击如出现浏览器确认框，勾选「始终允许」即可）。

---

## 使用方法

### 1. 预览效果
- 直接双击 `index.html` 即可查看；
- 加参数分别预览两种状态：
  - 未联网弹窗：`index.html?mock=offline`
  - 已联网弹窗：`index.html?mock=online`
- 以独立桌面弹窗预览（PowerShell）：
  ```powershell
  powershell -ExecutionPolicy Bypass -File ".\launch.ps1" -ForceShow
  ```

### 2. 设置开机自启
1. 按 `Win + R`，输入 `shell:startup` 回车打开 Windows 启动文件夹；
2. 给 `start_campus.bat` 创建一个快捷方式，放入该文件夹即可。

### 3. 快捷键
- `Enter`：一键前往认证页（已联网时为关闭窗口）
- `F`：一键唤醒 FlClash
- `R`：重新检测网络状态
- `Esc`：关闭弹窗 / 取消自动倒计时

### 4. 免 Chrome Windows Hello PIN 小贴士
如果 Chrome 自动填充校园网密码时反复弹出 PIN 验证框，可在 Chrome 地址栏打开：
```text
chrome://password-manager/settings
```
关闭 **「填充密码时使用 Windows Hello」**（部分版本显示为「在填充密码前验证您的身份」），输入最后一次 PIN 确认即可。

---

## 取消开机自启
删除 `shell:startup` 文件夹中的 `CampusWake.lnk` 快捷方式即可，无任何系统残留。
