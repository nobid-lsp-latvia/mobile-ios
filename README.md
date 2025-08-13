![Swift - EUDIW - LX/UI](cover.png)

# EUDIW: iOS App

This project is the **NOBID [EUDIW](https://ec.europa.eu/digital-building-blocks/sites/display/EUDIGITALIDENTITYWALLET/EU+Digital+Identity+Wallet+Home) Latvia** App for iOS.

It bundles and uses **EUDIW Latvia WebApp** (built on [LX/UI platform](https://github.com/wntrtech/lx-ui)) for consistent UI and should offer feature parity with **EUDIW Android App**.

---

## Contents

* [1. Prerequisites](#1-prerequisites)
* [2. Cloning the Project](#2-cloning-the-project)
* [3. Initializing the WebView (Vue) Application](#3-initializing-the-webview-vue-application)
* [4. Opening and Running the Project in Xcode](#4-opening-and-running-the-project-in-xcode)
* [5. Building Release Version](#5-building-release-version)
* [6. Module Structure](#6-module-structure)
* [7. Deeplink Schemes](#7-deeplink-schemes)
* [8. Additional Information](#8-additional-information)
* [References](#references)

---

## 1. Prerequisites

To compile and run the project successfully, ensure you have:

* **macOS** (latest stable version recommended)
* **Xcode** (latest stable version)
* **Node.js** + **pnpm** (for building the WebView Vue app)

Install `pnpm` globally:

```bash
npm install -g pnpm
```

---

## 2. Cloning the Project

```bash
git clone https://example.com/mobile-ios.git
cd mobile-ios
```

---

## 3. Initializing the WebView (Vue) Application

The app includes an embedded Vue.js application used in WebView, located at:

```
edim/
```

To initialize and build it:

```bash
cd edim
pnpm install
pnpm run build
```

The output will be included in the app bundle and loaded via WebView.

---

## 4. Opening and Running the Project in Xcode

1. Open the `edim.xcodeproj` file in Xcode.
2. Select the appropriate scheme (e.g., `Debug`, `Release`).
3. Choose a target device or simulator.
4. Press `Cmd + R` or click ▶️ to run.

Ensure that:

* Signing is configured (certificates and provisioning profiles)
* Bundle IDs are adjusted for your environment if needed

---

## 5. Building Release Version

To create a release build:

1. Select the `Release` scheme.
2. Go to **Product > Archive** in Xcode.
3. Use the Organizer to export via App Store or TestFlight.

For automated CI/CD, use `.xcodebuild` with the appropriate environment and secrets for signing.

---

## 6. Module Structure

The project is structured with modular components that separate responsibilities clearly.

| Module/Folders                  | Description                                 |
| ------------------------------- | ------------------------------------------- |
| `API/`, `Services/`, `Helpers/` | Business logic, networking, and utilities   |
| `CommunicationHelper/`          | Native ↔ WebView interaction handler        |
| `Destination interfaces/`       | Navigation targets and screen logic         |
| `Realm/`, `Models/`, `Session/` | Local data, DB models, and session state    |
| `Security layer/`               | Device checks, biometrics, encryption       |
| `UI/`, `Wallet/`                | Visual components and credential management |
| `SigningFileExtension/`         | iOS document signing extension              |
| `SigningLVRTCFileExtension/`    | Latvian trust integration                   |
| `edim/`                         | Vue WebView app folder                      |

---

## 7. Deeplink Schemes

The following deeplink URL schemes are registered in the iOS app and handled via `Info.plist` (`CFBundleURLTypes`):

| Deeplink URI                  | Function             | Description                                       |
|------------------------------|----------------------|---------------------------------------------------|
| `nobid.lv://`                | Wallet Deeplink      | Opens the app's main screen or pairing flow       |
| `NobidShareExtension.lv://`  | Share Extension Link | Invoked from iOS Share Sheet or file signing      |
| `openid-credential-offer://` | CREDENTIAL_OFFER     | Starts credential issuance from an external link  |

---

## 8. Additional Information

### 8.1. WebView Frontend (Vue)

A lightweight Vue.js app is used for frontend rendering inside WebView. The built output is stored in `dist/` and bundled inside the app.

### 8.2. Swift Package Dependencies

The project uses Swift Package Manager for modular SDKs:

* `eudi-lib-ios-wallet-kit` – Wallet core functionality
* `eudi-lib-ios-siop-openid4vp` – OpenID4VP and SIOP logic
* Other packages: `Moya`, `QRCodeScannerPackage`, `KeychainWrapperPackage`, `realm-swift`, etc.

These are resolved automatically by Xcode on project open.

### 8.3. Code Signing

Code signing and entitlements are managed via:

* `Info.plist`, `*.entitlements`
* Local provisioning profiles or CI/CD environment

---

## References

* [Wallet Core SDK (iOS)](https://github.com/eu-digital-identity-wallet/eudi-lib-ios-wallet-kit)
* [OWASP MASVS](https://mas.owasp.org/MASVS/)
* [Apple Developer – App Distribution](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases)