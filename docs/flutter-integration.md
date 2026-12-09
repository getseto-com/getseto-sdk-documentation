# GetSetO SDK Flutter integration

> **Version:** 1.6.0

## Requirements

- Android 7.0 (API 24) or later. Install Android SDK Platform 36 and use JDK 17.
- The Android example uses Flutter 3.44 with Dart 3.12, Android Gradle Plugin 8.13.1, Gradle 8.14, Kotlin 2.2.20 and Google Services 4.4.2. Use the example's Flutter and Dart versions as a reference when resolving dependencies.
- Read access to the private Git repositories, a GetSetO **SDK API key** for your environment, your company or brand display name, and a logo supplied as a Flutter `ImageProvider`.
- A default Firebase app if you need Android incoming calls. If you want to use Google Sign-In for email verification, follow the [Google Sign-In setup guide](google-setup.md).

### Dependency compatibility

Your app needs a single set of dependency versions compatible with the GetSetO SDK. Check your Firebase packages together, including versions brought in by other dependencies.

| Dependency | SDK constraint |
|---|---|
| Firebase Core | `^4.11.0` |
| Firebase Messaging | `^16.4.1` |
| Flutter Secure Storage | `^10.3.1` |
| PointyCastle | `^4.0.0` |

### iOS

This guide and the example cover Android. If you plan to integrate on iOS, use iOS 15.0 or later to meet the Firebase dependencies' minimum. Confirm SDK compatibility, native dependency resolution and device behavior for the KYC flows you need with GetSetO before rollout.

Check that your native libraries are compatible with the SDK's `WebRTC-SDK` pod (`150.7871.04`). Add the usage descriptions for capture and verification to your `Info.plist` (`NSCameraUsageDescription`, `NSMicrophoneUsageDescription` and `NSLocationWhenInUseUsageDescription`). Configure APNs if you use Firebase Messaging on Apple platforms. [Firebase Messaging setup for Apple platforms](https://firebase.google.com/docs/cloud-messaging/flutter/get-started)

## Install the SDK

Set up Git authentication on your development machines and in CI. You need read access to the GetSetO SDK repository and its private Git dependencies. If Git cannot fetch a dependency, share the repository name from the error with GetSetO to confirm your access. Store your Git credentials in a credential manager or your CI secret store. [GitHub authentication for Git](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/about-authentication-to-github)

Add the SDK to your `pubspec.yaml` and use the SDK Git tag provided to you by GetSetO.

```yaml
dependencies:
  getseto_sdk:
    git:
      url: https://github.com/getseto-com/getseto-sdk.git
      ref: v1.6.0
```

Run `flutter pub get`.

## Configure Android

### Gradle

Set the following in `android/app/build.gradle.kts`. Keep your app's target SDK, any higher minimum SDK, and other app-specific settings.

```kotlin
android {
    compileSdk = 36
    defaultConfig {
        minSdk = 24
    }
    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

Keep `google()` and `mavenCentral()` and make JitPack available where your Android project declares its Maven dependency repositories. [Android core library desugaring](https://developer.android.com/studio/write/java8-support)

```kotlin
maven { url = uri("https://jitpack.io") }
```

### Permissions

In `android/app/src/main/AndroidManifest.xml`, declare the permissions your SDK journey needs as children of `<manifest>`.

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
```

Camera access is needed for capture and live photos. Microphone and audio access are needed for video verification or calls. Location access is needed for in-person verification. Allow the corresponding runtime permissions when Android prompts.

For calling, the SDK's merged manifest supplies notification, full-screen intent, wake-lock and microphone foreground-service permissions. On Android 13 and later, allow notifications at runtime for incoming call alerts. On Android 14 and later, full-screen behavior also depends on Android's full-screen notification access and the app's distribution eligibility. [Android full-screen intent requirements](https://developer.android.com/about/versions/14/behavior-changes-14#secure-fsi)

### Firebase and incoming calls

Register your Android app in your Firebase project using the build variant's final `applicationId` as the package name. Place the matching `google-services.json` in `android/app/` or the appropriate variant directory. Use your existing default Firebase app if you already have one. [Firebase setup for Flutter](https://firebase.google.com/docs/flutter/setup)

For a Kotlin DSL project, add this entry to the existing `plugins` block in `android/settings.gradle.kts`.

```kotlin
id("com.google.gms.google-services") version "4.4.2" apply false
```

Apply it in the `plugins` block in `android/app/build.gradle.kts`. Keep your existing declaration if the plugin is already configured.

```kotlin
id("com.google.gms.google-services")
```

To display incoming calls over the lock screen, set these attributes on your Flutter Activity, typically `.MainActivity`. Android's full-screen notification settings still apply.

```xml
android:showWhenLocked="true"
android:turnScreenOn="true"
```

#### Hosts with a Firebase background handler

Firebase Messaging supports one Flutter `onBackgroundMessage` handler. The GetSetO SDK registers its handler for incoming calls and may register it again when calling becomes active. The SDK has no public API for combining handlers or forwarding messages, so changing the registration order leaves only one handler active. If your app already uses its own background handler, confirm a supported configuration with GetSetO before enabling incoming calls. [Firebase background message handling](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages)

## Initialize at startup

If you need incoming calls, make sure they are enabled for your GetSetO account. Initialize Flutter bindings and await any default Firebase initialization your app runs. Then call and await `GetsetoKyc.initializeCalling` once at startup, before `runApp`. If your app leaves Firebase initialization to the SDK, the SDK uses your app's Firebase configuration. Use the same GetSetO account and environment when you initialize calling and launch KYC. Pass the same navigator key to `initializeCalling` and your `MaterialApp`.

```dart
import 'package:flutter/material.dart';
import 'package:getseto_sdk/getseto_sdk.dart';

final hostNavigatorKey = GlobalKey<NavigatorState>();

GetsetoKycConfig kycConfig({ApplicationAccessToken? accessToken}) =>
    GetsetoKycConfig(
      environment: KycEnvironment.uat,
      apiKey: const String.fromEnvironment('GETSETO_SDK_API_KEY'),
      tenantName: 'Your company',
      logo: const AssetImage('assets/logo.png'),
      accessToken: accessToken,
    );

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetsetoKyc.initializeCalling(
    config: kycConfig(),
    navigatorKey: hostNavigatorKey,
  );
  runApp(MaterialApp(navigatorKey: hostNavigatorKey, home: const HomeScreen()));
}
```

Use your app's entry screen in place of `HomeScreen`. Provide the SDK API key for your selected environment and declare the logo asset in `pubspec.yaml`. If you use Google Sign-In for email verification, set `googleSignInClientId`. `initializeCalling` returns whether calling is active. A `false` return is normal before a calling session is active. Catch and handle any startup exceptions in your app. See the [Android example](../example/README.md).

## Launch the KYC journey

Call `GetsetoKyc.launch` with the `BuildContext` of a screen under your app's navigator, for example from a button handler. Wait for the SDK to close before launching it again. If you omit `accessToken`, the SDK handles mobile OTP verification.

```dart
KycResult? submission;
Object? sdkError;
try {
  await GetsetoKyc.launch(
    context,
    config: kycConfig(),
    callbacks: GetsetoKycCallbacks(
      onComplete: (result) => submission = result,
      onError: (error) => sdkError = error,
    ),
  );
} catch (error) {
  sdkError = error;
}
if (!context.mounted) return;
// Update your screen with the submission result, error, or dismissal message.
```

### Configuration

| Field | Requirement |
|---|---|
| `environment` | Required. Use `KycEnvironment.uat` for testing or `KycEnvironment.production` for live applications. Use the credentials for that environment. |
| `apiKey` | Required. Use the nonblank SDK API key GetSetO provided for your Flutter app. Keep it out of public source and logs. |
| `tenantName` | Required. Enter your company or brand display name. It must be nonblank. |
| `logo` | Required. A Flutter `ImageProvider`, such as an `AssetImage` declared in your app. |
| `theme` | Optional. Defaults to the SDK theme. See [Theming](theming.md). |
| `locale` | Optional. Initial SDK language. Use `en` (default), `hi` or `gu`. |
| `googleSignInClientId` | Optional. Set the OAuth web client ID if you use [Google Sign-In for email verification](google-setup.md). |
| `source` | Optional. Defaults to `ApplicationCreationSources.kyc`. Choose a journey enabled for your account, such as `modification`. |
| `accessToken` | Optional. A token issued through your backend after it verifies the user. See [Access token login](#access-token-login). |

### Callbacks and dismissal

- `onComplete(KycResult)` runs when the applicant reaches the KYC completion screen. It gives you the integer `applicationId`, the SDK status string and an optional `message`. The SDK briefly displays the completion screen before closing. To check whether the application was approved, use the [GetSetO application status endpoint](getseto-api.md#application-status).
- `onError(Object)` can report a terminal SDK error or a confirmed cancellation. The SDK UI handles some recoverable failures. Record only sanitized diagnostics.
- The `Future<void>` from `launch` tells you when the SDK screen closes. Save any result from the callbacks and await `launch` before navigating in your app. The SDK can close without either callback, for example when the applicant leaves the access-token journey at its first step. The SDK has no separate cancellation or dismissal callback. Catch launch exceptions separately, including `ArgumentError` for blank required strings.

## Access token login

Use this flow if your backend verifies the applicant through your own sign-in or OTP flow. Your backend must authenticate the request, verify that the session belongs to the intended applicant, and request a GetSetO token immediately before launch. See the [GetSetO access-token endpoint](getseto-api.md#access-token).

After the applicant signs in, call your own authenticated endpoint. The backend example uses `POST /api/kyc/access-token` with an empty body. Set `hostSessionToken` to the credential from the verified sign-in session and `hostApiBase` to your backend's HTTPS base URL ending in `/`. To use the snippet, add the `http` dependency, import `package:http/http.dart` as `http`, and import `dart:convert`.

```dart
final response = await http.post(
  hostApiBase.resolve('api/kyc/access-token'),
  headers: {'Authorization': 'Bearer $hostSessionToken'},
);
if (response.statusCode != 200) {
  throw StateError('Unable to start verified KYC.');
}
final data = jsonDecode(response.body) as Map<String, dynamic>;
final accessToken = ApplicationAccessToken(
  token: data['token'] as String,
  mobile: data['mobile'] as String,
  mobileRelationshipId: data['mobileRelationshipId'] as int,
  clientCode: data['clientCode'] as String?,
  source: ApplicationCreationSources.fromValue(data['source'] as int),
);
final config = kycConfig(accessToken: accessToken);
```

After the network request, check `context.mounted` before passing `config` to `GetsetoKyc.launch`. Use the same callbacks as in the launch example. The SDK validates the token and starts or resumes the journey without showing its OTP screens. Pass the returned identity and journey fields unchanged, including `clientCode` for a modification. If the token expires, request a fresh one through the applicant's verified session. Keep your **Tenant API Key** and **Secret Key** on your backend.
