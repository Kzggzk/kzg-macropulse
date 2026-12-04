# MacroPulse Privacy Policy / 宏观脉搏隐私政策

**Effective Date:** December 2026  
**Developer:** KZG Studio (`com.kzg.macropulse`)

## 1. Zero Personal Data Collection (English)

MacroPulse is engineered with a strict privacy-first architecture:

- **No Account Required:** You do not create an account, sign in, or submit your name, email, phone number, or financial holdings.
- **No Tracking or Ads:** MacroPulse contains zero advertising SDKs, zero cross-app tracking identifiers (IDFA), and zero third-party analytics SDKs (`NSPrivacyTracking = false`).
- **On-Device Storage Only:** Your language preference and last-retrieved public market snapshot are stored exclusively on your device via iOS `UserDefaults` (and App Group storage solely to synchronize the MacroPulse Home Screen and Lock Screen Widgets).
- **Public Market Data Requests:** To display live benchmark quotes, the app sends standard HTTPS GET requests directly to public market data endpoints (`query1.finance.yahoo.com`, `query2.finance.yahoo.com`, `api.coinbase.com`, and `api.kraken.com`). No personal identifiers or user profile payloads are transmitted.
- **Optional Local Notifications:** Catalyst calendar alerts are scheduled strictly locally via Apple's `UNUserNotificationCenter` only when you explicitly tap a reminder button. No push notification token or server is used.

## 2. 零个人数据收集承诺（简体中文）

宏观脉搏严格遵循隐私优先原则：

- **无需注册登录：** 使用本应用无需创建账号，也不收集姓名、邮箱、手机号或任何个人持仓信息。
- **零追踪、零广告：** 应用不集成任何广告 SDK、第三方统计 SDK 或跨应用追踪标识（`NSPrivacyTracking = false`）。
- **纯本地存储：** 界面语言偏好与最近一次公开行情快照仅保存在您的设备本地（`UserDefaults` 及同应用组容器，仅用于主程序与小组件数据同步）。
- **公开行情请求：** 应用直接向公开财经数据接口发起标准 HTTPS GET 请求以获取市场基准行情，绝不上传任何用户身份数据。
- **按需本地提醒：** 仅在您主动点击日历提醒按钮时才请求系统通知权限并创建纯本地倒计时提醒，不经过任何远程推送服务器。

## 3. Contact

For privacy inquiries, contact: `support@macropulse.app`
