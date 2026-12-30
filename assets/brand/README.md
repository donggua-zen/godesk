# GoDesk · Logo 设计源稿

| 版本 | 主图 | 小尺寸稿 |
| --- | --- | --- |
| A 光标兔（当前使用） | [SVG](A-cursor.svg) · [透明 PNG](A-cursor.png) | [SVG](small/A-cursor.svg) |
| B 屏幕兔（保留） | [SVG](B-display.svg) · [透明 PNG](B-display.png) · [ICO](B-display.ico) · [深色 ICO](B-display-dark.ico) | [SVG](small/B-display.svg) |
| C 飞跃兔（保留） | [SVG](C-leap.svg) · [透明 PNG](C-leap.png) · [ICO](C-leap.ico) · [深色 ICO](C-leap-dark.ico) | [SVG](small/C-leap.svg) |
| 原版蓝色链环 | [PNG](original/mark.png) · [ICO](original/app_icon.ico) · [深色 ICO](original/app_icon_dark.ico) · [首页插画](original/connection.webp) | 见 ICO 的小尺寸图层 |

此目录用于保留设计文件，不打入客户端。主图 PNG 为 1024 × 1024 像素，SVG 可编辑。变更品牌时需要同步以下实际应用资源：

- `packages/godesk_ui/assets/brand/mark*.png`：Flutter 标志。`ORBrandMark` 在 28 逻辑像素及以下选用 `small` 简化稿，暗色主题使用带浅色轮廓的 `dark` 稿。
- `apps/godesk/assets/illustrations/connection.webp`：首页插画，含单独的品牌徽标。
- `apps/godesk/windows/runner/resources/app_icon*.ico`：当前使用的 [A 标准 ICO](../../apps/godesk/windows/runner/resources/app_icon.ico) 和 [深色 ICO](../../apps/godesk/windows/runner/resources/app_icon_dark.ico)，均含 16 至 256 像素的 14 档尺寸。
- `apps/godesk/web/`：网页与 Linux 共用图标。`internal/signal/web/`：服务端内嵌页面。
- `apps/godesk/android/app/src/main/res/`、`apps/godesk/AppIcon.icon/`、`apps/godesk/{ios,macos}/Runner/Assets.xcassets/`：启动图、平台图标及菜单栏模板。
