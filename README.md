# 奶蛙桌面宠物 · Naiwa Desktop Pet

奶蛙会在桌面一角摸肚子、眨眼睛。点它一下，它会仰头大笑，双手捧着肚子笑弯腰，再慢慢站直。移动鼠标时，它会留在原地。

<p align="center">
  <img src="docs/belly-laugh.gif" width="192" height="208" alt="奶蛙仰头笑，双手捧着肚子弯下腰，再站直">
</p>

<p align="center">
  <a href="downloads/Naiwa-Desktop-Pet-macOS.zip?raw=true"><strong>下载奶蛙 1.2 · macOS</strong></a>
  &nbsp; · &nbsp;
  <a href="docs/使用说明.txt">使用说明</a>
</p>

支持 **macOS 13 及以上**，适用于 Apple 芯片和 Intel 芯片的 Mac。动画都在应用里，离线可用，无需登录。

## 把奶蛙放到桌面上

解压下载的 ZIP，将「奶蛙.app」拖入「应用程序」，双击打开。奶蛙会出现在屏幕左下角，菜单栏里会多一片叶子。

| 操作 | 奶蛙的反应 |
| --- | --- |
| 单击 | 捧腹大笑 3.6 秒，然后回到摸肚待机 |
| 按住并拖动 | 迈开腿，松手后留在新位置 |
| 右击 → 做个动作 | 从 10 组动作里选择挥手、笑跳、托腮思考等 |
| 右击 → 大小 | 选择小、适中、大或特大 |
| 点击菜单栏的叶子 | 暂停待机动画、回到屏幕左下角或退出 |

**首次打开**　此版本使用本地签名，未经 Apple 公证。如果 macOS 提示无法验证开发者，请先确认下载来源，参阅 [Apple 的安全打开说明](https://support.apple.com/zh-cn/102445)。

## 从源码构建

在 Mac 上安装 Xcode 命令行工具后，在项目根目录运行以下命令。打包使用 Python 3 标准库，无需安装第三方依赖。

```sh
make
make test
make package
```

- `make` 生成 `build/奶蛙/奶蛙.app`，包含 arm64 和 x86_64 两种架构。
- `make test` 在已登录的 macOS 图形桌面中验证 10 组动画、4 档尺寸、单击、拖动和暂停。
- `make package` 运行测试、打包并解压验证，生成 `build/Naiwa-Desktop-Pet-macOS.zip`。

[主程序](Sources/Naiwa.m) 使用 Objective-C 和 AppKit 管理透明窗口、菜单与鼠标交互。[动画图集](Resources/Naiwa.png) 每行对应一组动作，每格为 192 × 208 像素。[动作时间表](Sources/timing.h) 记录播放顺序和每一帧停留的毫秒数。

## English

Naiwa is an offline desktop companion for macOS 13 or later on Apple silicon and Intel Macs. [Download the app](downloads/Naiwa-Desktop-Pet-macOS.zip?raw=true), unzip it and open **奶蛙.app**. Click for a belly laugh, drag to move, or right-click to choose an animation or size. The leaf in the menu bar lets you pause, bring Naiwa back or quit. This build is locally signed and has not been notarized by Apple.
