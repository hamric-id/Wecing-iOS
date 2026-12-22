# STILL UNDER DEV

# Wecing App

| Login |
|-----------|
| ![Login Screen](docs/login_screen.png) |

Developed using Xcode 27.1:
* MVVM + Clean Architecture
* Multi Module (Local Packages)
* SwiftUI
* Unit & UI Test
* CI
* Concurrency + Observation
* Google Sign In
* KingFisher

## Getting Started

### 1. Clone the Repository

```bash
git clone https://github.com/hamric-id/Wecing-iOS.git
```

### 2. Create `Local.xcconfig`

add this line on `Local.xcconfig` in the project root (create new if not exist):

```text
API_BASE_URL = your_api_base_url (without https://)
GID_CLIENT_ID_IOS_IPAD = your_google_oauth_client_id_ios
GID_URL_SCHEME_IOS_IPAD = reversed_from_GID_CLIENT_ID_IOS_IPAD (read Note below)
GID_CLIENT_ID_WEB = your_google_oauth_client_id_web
```

> **Note:** *if GID_CLIENT_ID_IOS_IPAD is 12345-fufufafa.apps.googleusercontent.com , then GID_URL_SCHEME_IOS_IPAD is com.googleusercontent.apps.12345-fufufafa

### 3. Open in Xcode & Resolve Packages

Open `wecing.xcodeproj` in Xcode 27.1+.\
By default, xcode will download all dependencies automatically.
But if packages don't resolve automatically, go to **File → Packages → Resolve Package Versions**.

### 4. Run Tests

#### Local Swift packages:

```bash
swift test --package-path packages/wecingdomain
swift test --package-path packages/wecingdata
```

#### Single script/function that listed on scheme: 
press `Cmd + 6` and choose which script/function test on left screen

#### All App unit & UI tests (or press `Cmd + U` in Xcode):

```bash
xcodebuild test \
  -project wecing.xcodeproj \
  -scheme wecing \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=latest'
```