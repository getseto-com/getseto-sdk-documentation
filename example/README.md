# GetSetO SDK Android example

Use this example to see how to initialize the SDK with your app's navigator key, launch KYC with the SDK's mobile OTP flow, and handle the result after the SDK closes.

## Run on Android

1. Install Flutter 3.44 with Dart 3.12 or a compatible newer Flutter toolchain, JDK 17 and Android SDK Platform 36. Select an Android device or emulator running API 24 or later. Use a Google Play services image if you need Firebase Messaging or Google Sign-In.
2. Set up Git access to the SDK and its private Git dependencies. Ask GetSetO for your UAT **SDK API key**. [Package access](../docs/flutter-integration.md#install-the-sdk)
3. Register `com.example.getseto_kyc_example` as an Android app in your Firebase project, or set `applicationId` in [app/build.gradle.kts](android/app/build.gradle.kts) to an ID you already registered. Download the matching `google-services.json` to `android/app/` on your machine. The example already applies the Google Services plugin.
4. If you want to use Google Sign-In for email verification, register the signing certificate for the build you install and add `--dart-define=GETSETO_GOOGLE_WEB_CLIENT_ID=YOUR_WEB_CLIENT_ID` to the run command. [Google Sign-In setup](../docs/google-setup.md)
5. From the `example` directory, run the commands below with your UAT SDK API key and your company or brand display name.

```sh
flutter pub get
flutter run --dart-define=GETSETO_SDK_API_KEY=YOUR_UAT_SDK_API_KEY --dart-define="GETSETO_TENANT_NAME=Your Company"
```

Select **Start KYC**. If you need incoming calls, check that they are enabled for your GetSetO account and allow Android notifications. See [Android incoming-call setup](../docs/flutter-integration.md#firebase-and-incoming-calls) for platform settings.

To use your own logo, update `logo` in [main.dart](lib/main.dart) and declare the asset in [pubspec.yaml](pubspec.yaml).
