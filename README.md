# Y_Browser

基于 [Aira](https://github.com/mason173/aira-browser) 的 HarmonyOS NEXT 社区版客户端。本仓库只维护鸿蒙应用，桌面扩展和同步服务器需单独获取。客户端保留原有同步功能。

## 本地开发

1. 安装 DevEco Studio 和 HarmonyOS API 26 SDK（含 Native SDK）。
2. 安装 rustup，运行 `rustup toolchain install 1.97.1 --profile minimal`。首次编译会下载鸿蒙目标及 Cargo 依赖。
3. 在仓库根目录运行 `npm ci`，再用 DevEco Studio 打开 `AiraBrowser/` 并同步依赖。
4. 在签名配置中为 `default` 配置本机调试签名。请勿提交证书、密钥或本机配置。
5. 选择 `entry` 和设备后运行。调试包输出到 `AiraBrowser/entry/build/default/outputs/default/`。

构建脚本使用 TypeScript 6.0.3 和 Terser 5.51.4。TypeScript 7.1.2 缺少当前 SDK 检查脚本调用的 `parseConfigFileTextToJson`。

## 构建脚本

Hvigor 会自动检查 SDK 版本、校验固定组件并生成视频探测脚本。入口见 [hvigorfile.ts](AiraBrowser/hvigorfile.ts)。

## 许可

Aira 原创源码按 [GPL-3.0-only](LICENSE) 提供。第三方组件保留各自许可，见 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) 及各组件目录中的声明。

许可不授予 Aira 名称、标识或其他商标权利。见 [`TRADEMARKS.md`](TRADEMARKS.md)。
