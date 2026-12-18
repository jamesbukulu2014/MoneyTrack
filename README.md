# MoneyTrack

Free Android app for tracking income, expenses, budgets, savings goals, and bill reminders. Amounts start in Tanzanian shillings and can be labeled in another currency from Settings. The numbers are not converted. There is no account server, no advertising, and no in-app purchase.

## Run it

Flutter is not on the default PATH in this workspace. Use the SDK at `/Users/interlink/development/flutter`.

```bash
export XDG_CONFIG_HOME="$PWD/.flutter-config"
export JAVA_HOME="/Users/interlink/development/jdk-17/Contents/Home"
export ANDROID_HOME="$HOME/Library/Android/sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="/Users/interlink/development/flutter/bin:$JAVA_HOME/bin:$PATH"

flutter pub get
flutter run
```

`XDG_CONFIG_HOME` keeps Flutter from writing to the root-owned `~/.config` directory on this machine.

## What is saved

Everything lives in one local record (`moneytrack.v1` in the app's private preferences):

- profile, accounts, transactions, categories, goals, bills, and settings
- the last tab and screen, including a half-finished transaction
- the currency, budget, and notification choices

Closing the app and opening it again returns to that screen with the same books. A new account starts empty. Income and expense categories are ready, and Other or Other income lets you write a name that shows on the transaction. Logging out keeps the books and shows the welcome screen. Delete all data in Settings is the way to wipe the record. Data & Backup exports and imports an Excel workbook (.xlsx).

## Release build

```bash
flutter build appbundle --release
```

The bundle is `build/app/outputs/bundle/release/app-release.aab`.

- Application ID: `com.jamesbukulu.moneytrack` (cannot be changed after the first Play upload)
- Version name / code: `pubspec.yaml` `version: 1.0.0+1` (name `1.0.0`, code `1`). Raise the code for every new upload.
- minSdk 24, compileSdk 36, targetSdk 36
- Android NDK 27.0.12077973 (install with `sdkmanager "ndk;27.0.12077973"` if it is missing)
- Release signing uses `android/key.properties` when that file exists

The upload keystore is `android/app/upload-keystore.jks`. Passwords are in `android/KEYSTORE_CREDENTIALS.txt`. Both files are gitignored. Copy them somewhere safe. Losing the upload key blocks later updates.

`android/key.properties.example` shows the shape of the signing file.

## Before you upload to Play Console

1. Upload to the Play Console app whose package name is `com.jamesbukulu.moneytrack`. That name is fixed for the listing. Do not use `com.moneytrack.finance`; that id is already taken and its AndroidX startup authority was rejected.
2. In `lib/core/publisher.dart`, `kPublisherName` is `WeData`. Use the same name in `store/privacy-policy.html`, host that file at a public URL, and paste the URL into Play Console and the store listing.
3. Upload `app-release.aab`. Turn on Play App Signing if Console offers it, and keep the upload keystore as the upload key.
4. Store listing: use `store/ic_launcher_512.png` (512×512) and `store/feature_graphic_1024x500.png` (1024×500). Add phone screenshots of the welcome, home, transactions, budgets, goals, bills, reports, and settings screens.
5. Declare the app as free. Do not add products. There are no ads.
6. Data safety: the app does not collect or share user data. Records stay on the device. Notifications are optional and stay on the device. Users can delete all data in Settings. Excel backup and report files are created only when the user exports them, and the app does not upload those files.
7. Complete the content rating questionnaire, the target audience questions, and the news / government app declarations. Provide a support email you control.
8. Permissions to declare if Console asks: notifications (bill reminders, off until the user turns them on), boot completed (restore scheduled reminders), vibrate.

Suggested listing copy:

- Title: MoneyTrack
- Short description: Track income, expenses, budgets, goals, and bills. Free and offline.
- Full description: MoneyTrack keeps a simple record of money in and money out, a monthly budget, savings goals, bill reminders, and financial reports for the last 6 months or the last year. Income and expenses have everyday categories, and Other lets you write a name that shows on the transaction. Amounts start in Tanzanian shillings, and you can change the currency symbol in Settings. The numbers are not converted. A new account starts empty, and the books stay on the phone. Export an Excel backup when you want a copy, import it when you want those books back, and export a financial report as an Excel workbook. The app is free, with every feature included. There are no ads and no in-app purchases.

Regenerate the icons after a visual change with `swift tool/render_logo.swift`.
