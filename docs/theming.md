# Theming

Customize the SDK's appearance by passing a `GetsetoKycTheme` to `GetsetoKycConfig.theme`. The SDK uses its defaults for fields you omit.

```dart
const theme = GetsetoKycTheme(
  primaryColor: Color(0xFF066AFF),
  button: KycButtonTheme(
    borderRadius: 10,
    textColor: Color(0xFFFFFFFF),
  ),
);
```

| `GetsetoKycTheme` field | Purpose |
|---|---|
| `brightness` | Theme brightness. Defaults to `Brightness.light`. |
| `primaryColor` | Brand accent for primary controls and active states. |
| `backgroundColor` | Screen background. |
| `headerColor` | Header background. |
| `inputFillColor` | Input background. |
| `textPrimary`, `textSecondary` | Main and secondary text colors. |
| `linkColor` | Link color. |
| `errorColor`, `successColor` | Error and success colors. |
| `fontFamily` | Font family registered in your app's `pubspec.yaml`. Keep the family name consistent with the asset declaration. |
| `button` | Configuration for primary buttons. |

To customize the button background, choose one of `KycButtonTheme.backgroundColor` and `KycButtonTheme.gradient`. You can also set `textColor` and `borderColor`, and specify `borderRadius` in logical pixels. Check the text contrast against the backgrounds you choose.

Set your brand logo through `GetsetoKycConfig.logo`. See the [SDK configuration reference](flutter-integration.md#configuration).
