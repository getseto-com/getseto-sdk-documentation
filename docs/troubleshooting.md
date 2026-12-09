# Troubleshooting

## Installation and Android build

| Symptom | What to check |
|---|---|
| Git reports access denied or repository not found during `flutter pub get` | Check that your machine or CI job has Git credentials with read access to the repository in the error. Verify the SDK tag in your `pubspec.yaml`. |
| Pub reports a version conflict | Check the packages and version constraints in the error. Choose Firebase package versions that work together and satisfy the SDK's constraints. |
| Gradle reports a missing Android platform, JVM mismatch or desugaring error | Check Android SDK Platform 36, JDK 17, Java and Kotlin targets, and `coreLibraryDesugaring` in the app module. |
| Gradle cannot resolve a native dependency | Check that your Gradle dependency repositories include `google()`, `mavenCentral()` and JitPack. |
| `google-services.json` is missing or no matching client is found | Download the file for the app's final variant `applicationId` and place it under `android/app/` or in the corresponding variant directory. |

[Package access](flutter-integration.md#install-the-sdk) · [Android configuration](flutter-integration.md#configure-android)

## SDK startup and launch

- If launch throws immediately, check that `apiKey` and `tenantName` are nonblank and that you are passing the `BuildContext` of a mounted screen under your navigator. If access is denied, verify that your SDK API key matches your GetSetO environment.
- If `initializeCalling` throws, check your default Firebase app and its Android configuration. Use the same navigator key for `initializeCalling` and your `MaterialApp`. A `false` return can be normal before a calling session is active.
- If the SDK closes before submission, check which callback, if any, ran before `launch` returned. The error callback can report cancellation, and the SDK can close without calling either callback.

[Startup, launch and dismissal](flutter-integration.md#initialize-at-startup)

## Camera, microphone or location unavailable

Verify the permissions in the Android manifest and in the device's app settings. If Android previously denied a required permission, allow it in app settings before retrying the SDK step. Use a device with the required camera, microphone and location support for your journey. [Android permissions](flutter-integration.md#permissions)

## Incoming calls

Check that incoming calls are enabled for your GetSetO account. Verify your default Firebase configuration, navigator key and Android notification permissions. If the incoming call screen fails to appear over the lock screen, check your Flutter Activity's settings and Android's full-screen notification access. If your app uses its own Firebase background handler, confirm a supported setup with GetSetO. [Firebase and incoming calls](flutter-integration.md#firebase-and-incoming-calls)

## Google Sign-In

For `DEVELOPER_ERROR` or code 10, check the installed variant's application ID, SHA-1 fingerprint, configuration file and OAuth web client ID together. If the picker was dismissed, let the user retry the sign-in step. For network errors, check connectivity and retry when the device is online. [Google Sign-In setup](google-setup.md)

## Access token or application status errors

- If the SDK rejects a token, request a fresh one using the applicant's verified session and launch promptly. Verify the environment and pass the returned mobile, source, relationship ID and client code unchanged.
- If the GetSetO API returns HTTP 401, check your backend's Tenant API Key and confirm your GetSetO account is active. For HTTP 422, check the fields inside the encrypted request. If you cannot decrypt a status response, verify that the response was HTTP 200 and that you are using the issued Secret Key bytes and the expected Base64 format.
- If the SDK reports completion while the application still awaits approval, fetch its current status from your backend.

[GetSetO API errors](getseto-api.md#errors)

When you contact GetSetO for support, include your SDK version, platform and OS version, the affected step, and error details with tokens, credentials and applicant data removed.
