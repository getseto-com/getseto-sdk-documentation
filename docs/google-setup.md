# Google Sign-In for Android

Follow these steps if you want to use Google Sign-In for email verification in the GetSetO SDK. Use your Android app's Firebase project and confirm with GetSetO which OAuth web client ID to use for your account.

1. Register each Android build variant you use with Google Sign-In in Firebase. Use its final Gradle `applicationId`, including any debug or staging suffix.
2. Add the SHA-1 fingerprint of each certificate that signs an installed build under **Project settings → Your apps**. For local builds, run `sh ./gradlew signingReport` from `android/` on macOS or Linux, or `.\gradlew.bat signingReport` from PowerShell, and use the SHA-1 for the relevant variant. For Play-distributed builds, use the **app signing certificate** from Play Console. If you also install release builds signed locally or in CI, register those certificates too. [Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756)
3. If you manage sign-in in Firebase, enable Google under **Authentication → Sign-in method**. After adding the certificates and enabling Google, download an updated `google-services.json` to `android/app/` or the matching variant directory. Apply the Google Services plugin as shown in the [Flutter integration guide](flutter-integration.md#firebase-and-incoming-calls). [Firebase Google Sign-In setup](https://firebase.google.com/docs/auth/android/google-signin)
4. In the corresponding Google Cloud project, copy the OAuth 2.0 client ID of type **Web application** into `GetsetoKycConfig.googleSignInClientId`. The Android OAuth client links your package name and signing certificate. Keep the OAuth client secret on your server.

```dart
googleSignInClientId: 'YOUR_WEB_CLIENT_ID.apps.googleusercontent.com',
```

If Google Sign-In fails only in certain builds, compare the installed variant's application ID and signing certificate with the Firebase entry and configuration file. For other errors see [Troubleshooting](troubleshooting.md#google-sign-in).
