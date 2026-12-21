# 周练

iPhone 健身打卡应用。可以按周或按月发起挑战，记录每次训练的开始和结束时间，并在日历里回看打卡与时长。

## 功能

- 挑战周期可选每周或每月：每周默认 7 天内完成 3 次有效打卡，每月默认完成 12 次
- 在挑战首页直接修改当前奖励，保存后立即生效；已经过去的周期保持原来的奖励
- 打卡时选择开始时间和结束时间，自动计算本次时长
- 显示今日、本周、本月训练时长
- 月历查看哪几天完成了有效打卡
- 每周日或每月最后一天达标后可领取对应奖励
- 侧边栏切换挑战、日历、奖励、设置，全屏只显示当前页

## 运行

1. 用 Xcode 打开 `ZhouLian.xcodeproj`
2. 选择 iPhone 14 或 iPhone 15 模拟器，或连接真机
3. 运行 `ZhouLian`

最低系统版本为 iOS 17。已在 iOS 27.2 的 iPhone 14 / iPhone 15 模拟器上验证。

## 测试

```bash
xcodebuild test -scheme ZhouLian -destination 'platform=iOS Simulator,name=iPhone 15'
```
