# 打包成 Windows exe

工程是 **Tauri v2 + Rust**，只能编出 Windows 程序，必须在 Windows 上跑构建（手机/安卓里编不了，原因见最后）。

## 一、装环境（一次就好）

打开 PowerShell（管理员），依次执行：

```powershell
winget install OpenJS.NodeJS.LTS
winget install Rustlang.Rustup
winget install Microsoft.EdgeWebView2Runtime
```

Rust 装完要确认是 MSVC 工具链：

```powershell
rustup default stable-msvc
```

还差 C++ 编译器，装 VS 生成工具（体积大，但 Tauri 必需）：

```powershell
winget install Microsoft.VisualStudio.2022.BuildTools --override "--wait --quiet --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
```

装完**关掉再重开**终端，`node -v`、`cargo -V` 都能出结果就对了。

## 二、一键打包

双击工程根目录的 **`build-exe.bat`**。它会：

1. 检查 Node / Rust
2. `npm ci` 装前端依赖
3. 编便携版单个 exe
4. 再生成 NSIS 安装包
5. 把成品复制到 `输出\` 目录

产物：

| 文件 | 说明 |
| --- | --- |
| `输出\MuTools-1.1.0-便携版.exe` | 单文件，双击就跑，可拷给别人 |
| `输出\MuTools-1.1.0-安装包.exe` | 安装到用户目录，带开始菜单和卸载 |

首次编译要拉 500 多个 crate 并编译，10~25 分钟很正常；之后改代码再编只要一两分钟。

## 三、没有 Windows 电脑时的替代方案

把整个文件夹推到 GitHub 仓库，`.github/workflows/build.yml` 已经写好，Actions 会用免费的 Windows 机器编译，产物在 run 页面的 Artifacts 里下载。要点：

- 仓库根目录下必须有 `MuToolsCode/`
- 点 Actions → build → Run workflow

## 四、我这次改了什么

原压缩包直接编会失败，改了三处：

1. **补图标**：`src-tauri/icons/` 里只有 `icon.ico`，但配置引用了 `32x32.png`、`128x128.png`、`128x128@2x.png`、`icon.icns`。已从 ico 生成前三张，并从配置里去掉 mac 的 `icon.icns`（Windows 用不上）。
2. **补侧边栏图标**：`src/index.html` 引用 `assets/images/icon.png`，但这个文件缺失，打包后左上角是裂图。已补上。
3. **打包配置**：`bundle.targets` 只留 `nsis`（原配置还要 MSI，需要额外下 WiX，容易失败）；NSIS 改成当前用户安装（`currentUser`）+ 简体中文，避免每次弹管理员。

前端已在本机跑过 `npm ci && npm run build`，16 个模块、产物正常，图标已正确内联。

## 五、常见报错

| 报错 | 处理 |
| --- | --- |
| `linker 'link.exe' not found` | VS 生成工具的 C++ 工作负载没装全，重跑上面的 winget 命令 |
| `error: failed to download` / 卡在 crates | 换国内源：`setx CARGO_HTTP_MIRROR` 或直接用 `~/.cargo/config.toml` 指 rsproxy.cn |
| `failed to create icon` / `icon not found` | 图标又被删了，重新放回 `src-tauri/icons/` |
| 打包后白屏 | WebView2 运行时缺失，装 `Microsoft.EdgeWebView2Runtime` |
| 路径带中文/空格报错 | 把工程挪到 `D:\MuTools` 这种纯英文路径 |
| 编译到一半内存不足 | 关掉其他程序；或 `set CARGO_BUILD_JOBS=2` 再跑 |

## 六、为什么不能在手机上直接编

Tauri 的 Windows 目标要用 MSVC，需要 `link.exe`、Windows SDK 和资源编译器；NSIS 安装包还要跑 Windows 可执行文件。这台手机是 aarch64 的 proot Ubuntu，没有 Rust、没有 clang、没有 MSVC 链接器，内存也只有几 G，交叉编译这条路走不通。所以这里做的是：把工程修到「在 Windows 上一键能出 exe」，而不是假装能在这编出来。
