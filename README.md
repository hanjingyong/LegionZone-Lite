# Legion Zone 精简版

联想拯救者 Legion Zone 3.0.1.12093 去冗精简脚本。原版塞满了游戏推广、AI、账号、加速器等用不到的东西，这个项目把它们全删掉，只留硬件控制核心。

## 保留的功能

| 页面 | 内容 |
| --- | --- |
| 首页 | CPU/GPU/内存实时监控（放大居中）、性能四模式（安静/均衡/野兽/超能）、CPU/GPU 超频开关 |
| 我的设备 · 灯效 | RGB 灯效总开关、主题库、亮度、键盘/正面/背面分区 |
| 我的设备 · 显示 | 显卡模式（独显/智能）、自动切换刷新率、一键防烧屏 |
| 我的设备 · 电源 | 通电自启、电源模式联动 |

## 删除的功能

游戏 AI、AI 游戏伙伴、AI 游戏工具箱、账号登录、游戏中心/我的游戏/游戏推荐/排行榜/游戏日历、加速器、游戏变声、存储空间、右键菜单、显示页的「显示模式/OverDrive/色域转换」、「更多」页、自定义模式页的「热门自定义模式/我的分享」。

## 界面截图

![首页](https://aka.doubaocdn.com/s/f3AIKkCyS3)

![灯效](https://aka.doubaocdn.com/s/ttMJfgEdDQ)

![显示](https://aka.doubaocdn.com/s/GLqfKJCcvL)

![电源](https://aka.doubaocdn.com/s/gQz5hx2N8E)

## 安装使用

1. 从联想官网下载安装原版 Legion Zone 3.0.1.12093
2. 下载本仓库文件到本地任意目录
3. 右键 `一键精简.bat` → 以管理员身份运行
4. 等脚本跑完，用桌面的「Legion Zone 精简版」快捷方式打开

## 文件说明

| 文件 | 说明 |
| --- | --- |
| `apply.ps1` | 一键精简脚本（核心） |
| `一键精简.bat` | 双击入口 |
| `使用说明.txt` | 详细使用说明 |
| `lz-hook.js` / `lz-lite.css` / `lz-lite.js` | 界面补丁 |
| `RELEASE.md` | 发布页说明 |

## 支持打赏

折腾这个精简版花了不少功夫，如果你觉得好用、帮你省了事，欢迎请我喝杯奶茶，有能力的捧个钱场 🙏

<div align='center'>
  <img src='https://aka.doubaocdn.com/s/p5DF2G6GIM' width='220' alt='微信收款码'>
  &nbsp;&nbsp;&nbsp;&nbsp;
  <img src='https://aka.doubaocdn.com/s/xQMpZfiFHM' width='220' alt='支付宝收款码'>
  <br>
  <sub>微信 &nbsp;·&nbsp; 支付宝</sub>
</div>

## 注意事项

- 仅支持联想拯救者（装 Legion Zone）机型，本版针对 3.0.1.12093 验证
- 精简采用「移走备份」而非删除，出问题可还原
- 仅供个人学习自用，Legion Zone 版权归联想所有
