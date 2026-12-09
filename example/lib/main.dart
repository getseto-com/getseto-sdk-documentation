import 'package:flutter/material.dart';
import 'package:getseto_sdk/getseto_sdk.dart';

const _apiKey = String.fromEnvironment('GETSETO_SDK_API_KEY');
const _tenantName = String.fromEnvironment(
  'GETSETO_TENANT_NAME',
  defaultValue: 'Example Company',
);
const _googleWebClientId = String.fromEnvironment(
  'GETSETO_GOOGLE_WEB_CLIENT_ID',
);
final _navigatorKey = GlobalKey<NavigatorState>();

const _config = GetsetoKycConfig(
  environment: KycEnvironment.uat,
  apiKey: _apiKey,
  tenantName: _tenantName,
  logo: AssetImage('assets/images/logo.jpg'),
  googleSignInClientId: _googleWebClientId == '' ? null : _googleWebClientId,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? setupMessage;
  if (_apiKey.trim().isEmpty) {
    setupMessage =
        'Set GETSETO_SDK_API_KEY to your UAT SDK API key using --dart-define.';
  } else {
    try {
      await GetsetoKyc.initializeCalling(
        config: _config,
        navigatorKey: _navigatorKey,
      );
    } catch (_) {
      setupMessage =
          'Could not start GetSetO. Check your UAT SDK API key and Android Firebase configuration, then restart the app.';
    }
  }

  runApp(ExampleApp(setupMessage: setupMessage));
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key, required this.setupMessage});

  final String? setupMessage;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GetSetO SDK Example',
      navigatorKey: _navigatorKey,
      home: HomeScreen(setupMessage: setupMessage),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.setupMessage});

  final String? setupMessage;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _launching = false;
  String? _message;

  Future<void> _startKyc() async {
    if (_launching) return;
    setState(() {
      _launching = true;
      _message = null;
    });

    KycResult? submission;
    var endedWithError = false;
    try {
      await GetsetoKyc.launch(
        context,
        config: _config,
        callbacks: GetsetoKycCallbacks(
          onComplete: (result) => submission = result,
          onError: (_) => endedWithError = true,
        ),
      );
    } catch (_) {
      endedWithError = true;
    }

    if (!mounted) return;
    final result = submission;
    setState(() {
      _launching = false;
      if (result != null) {
        _message = 'KYC submitted. Application ID: ${result.applicationId}.';
      } else if (endedWithError) {
        _message = 'KYC ended before submission. You can try again.';
      } else {
        _message = 'KYC closed before submission.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.setupMessage ?? _message;
    return Scaffold(
      appBar: AppBar(title: const Text('GetSetO SDK Example')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton(
                onPressed: widget.setupMessage == null && !_launching
                    ? _startKyc
                    : null,
                child: const Text('Start KYC'),
              ),
              if (message != null) ...[
                const SizedBox(height: 12),
                Text(message, textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
