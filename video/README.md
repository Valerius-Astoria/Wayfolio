# Novoyage 宣传片素材包

从 [Seedance 提示词与分镜](Seedance-prompts.md) 开始。默认是 30 秒竖屏，三段各 10 秒。文件提供完整旁白、参考图上传顺序和后期剪辑表。剪辑软件可直接导入 [简中旁白字幕](novoyage-zh-Hans.srt)。

## 示例冒险

| 字段 | 内容 |
| --- | --- |
| 示例用户 | 林小路，虚构的周末路线创作者 |
| 冒险 | 豫园寻踪 |
| 简介 | 沿着茶香，找回旧城的三条线索 |
| 路线 | 从九曲桥到老街 |
| 途经点 | 九曲桥 → 仰山堂 → 上海老街 |
| 线索 | 水中的第二座亭子、守门的石狮、老街的招牌 |
| 演示答案 | 第一条线索的答案是「倒影」 |

示例由 [PromoDemo.swift](../Wayfolio/Data/PromoDemo.swift) 在 Debug iOS 模拟器中创建，数据保存在内存。它提供探索、冒险、路线、线索和个人资料五个录制入口，演示结束后关闭 App 即可。示例的发布标记用于展示界面。示例入口没有 Firebase 会话，云端分享与同步功能请用旁白、字幕或另行录制的真实账号操作来说明。

## 素材来源

| 文件 | 来源与权利信息 |
| --- | --- |
| [豫园封面](assets/yuyuan-cover.jpg) | Hermann Luyken 摄影，[Wikimedia Commons 原图与授权](https://commons.wikimedia.org/wiki/File:2014.11.16.121201_Jiuqu_Bridge_Yuyuan_Park_Shanghai.jpg)，CC0 1.0。照片中的地点为上海豫园湖心亭一带。 |
| [林小路头像](assets/lin-avatar.png) | 使用 [DiceBear Notionists](https://www.dicebear.com/styles/notionists/) 从网络下载的插画头像，原风格作者 Zoish，CC0 1.0。[头像下载地址](https://api.dicebear.com/11.x/notionists/png?seed=LinXiaolu&size=512&backgroundColor=f7e7cc)。 |
| [应用图标](assets/wayfolio-icon.png) | 项目原始 AppIcon。工程和文件路径沿用 Wayfolio，宣传文字统一使用 Novoyage。 |
| [产品截图](screenshots/) | 原生 iOS 模拟器界面，供分镜参考及后期合成。 |

发布前保留截图原有的 Apple 地图标识。发布预告时可将截图和实景镜头分层剪辑，避免生成模型重绘地图文字。

## 重新录制

用 Xcode 构建 Wayfolio 的 Debug 模拟器版本并启动一个 iOS 模拟器。从工程根目录运行以下命令，将应用路径换成 Xcode 构建产物的实际路径。若同时运行了多个模拟器，可先用 `SIMULATOR_ID` 指定设备。

```bash
bash video/capture-demo.sh "/绝对路径/Wayfolio.app"
```

脚本安装应用、复制两张图片到模拟器沙盒，并依次进入五个演示界面。可在模拟器中停留于对应画面进行屏幕录制。地图底图和自动路线仍由 Apple 地图加载，等待时间可用 `CAPTURE_SETTLE_SECONDS` 调整。
