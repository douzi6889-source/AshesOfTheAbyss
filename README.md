# 深渊余烬 / Ashes of the Abyss — V0.1

这是手机优先的 Godot 4 俯视角动作肉鸽原型，含 Android ARM64 Debug APK 云端构建工作流。

## 直接在 Android 手机上运行
1. 安装 Godot 4 Android Editor。
2. 解压项目 ZIP。
3. 在 Godot Android Editor 中导入 `project.godot` 并运行 `scenes/Main.tscn`。

## 通过 GitHub Actions 构建 APK（无需电脑）
1. 在 GitHub 网站创建一个空仓库，例如 `ashes-of-the-abyss`。
2. 在仓库页面选择 Add file -> Upload files。
3. 上传本 ZIP 解压后的**全部文件和文件夹**（包括隐藏的 `.github` 文件夹）。
4. 提交到 `main` 分支。工作流会自动开始；也可以进入 Actions，手动运行 `Build Android APK`。
5. 等待工作流完成，打开成功的运行记录，在 Artifacts 区域下载 `AshesOfTheAbyss-debug-arm64`。
6. 解压下载的 artifact，得到 `AshesOfTheAbyss-debug.apk`，在荣耀 90 GT 上安装。

## 构建说明
- 工作流使用 `barichello/godot-ci:4.3.0` 容器镜像。
- 导出预设：Android，ARM64，Debug APK。
- 这是调试版 APK，适合自测；正式上架 Google Play 需要单独配置签名密钥并导出 AAB。
- 如果 Actions 报错，请把失败日志截图发回，我们根据具体错误修复。
- iOS 版本仍需 macOS/Xcode 环境完成最终签名和发布。

## 操作
- 左下虚拟摇杆：移动。
- 右下 ATK：近距离范围攻击。
- 右下偏左 DASH：闪避。
- 角色生命值归零后，点击屏幕重新开始。