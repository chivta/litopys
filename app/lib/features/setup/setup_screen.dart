import 'package:dio/dio.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../api/providers.dart';
import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../../widgets/dog_ear.dart';
import '../../widgets/format.dart';
import '../../widgets/language_switch.dart';

const _markSize = 96.0;
const _redirectUrl = 'litopys://oauth2-callback';
const _discoveryPath = '.well-known/openid-configuration';
const _scopes = ['openid'];
const _noSignInStatuses = [401, 404];

enum _Method { google, token }

class _NoSignIn implements Exception {
  const _NoSignIn();
}

/// Asks for the server and how to sign in, and keeps the token once the server
/// accepts it.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _form = GlobalKey<FormState>();
  final _urlField = GlobalKey<FormFieldState<String>>();
  late final _url = TextEditingController(
    text: ref.read(connectionProvider)?.url,
  );
  late final _token = TextEditingController(
    text: ref.read(connectionProvider)?.token,
  );
  Object? _error;
  _Method? _busy;

  @override
  void dispose() {
    _url.dispose();
    _token.dispose();
    super.dispose();
  }

  Api _api(String url, String token) =>
      Api((url: url, token: token), adapter: ref.read(httpAdapterProvider));

  Future<void> _connect() async {
    if (!_form.currentState!.validate()) return;
    final token = _token.text.trim();
    await _save(_Method.token, (url) async => token);
  }

  Future<void> _signIn() async {
    if (!_urlField.currentState!.validate()) return;
    await _save(_Method.google, (url) async {
      final ({String issuer, String clientId}) provider;
      try {
        provider = await _api(url, '').signInProvider();
      } on DioException catch (error) {
        if (_noSignInStatuses.contains(error.response?.statusCode)) {
          throw const _NoSignIn();
        }
        rethrow;
      }
      final response = await ref
          .read(appAuthProvider)
          .authorizeAndExchangeCode(
            AuthorizationTokenRequest(
              provider.clientId,
              _redirectUrl,
              discoveryUrl: '${provider.issuer}$_discoveryPath',
              scopes: _scopes,
            ),
          );
      return _api(url, response.accessToken!).exchangeToken();
    });
  }

  Future<void> _save(
    _Method method,
    Future<String> Function(String url) fetchToken,
  ) async {
    var url = _url.text.trim();
    if (!url.contains('://')) url = 'http://$url';
    url = url.replaceAll(RegExp(r'/+$'), '');
    setState(() {
      _busy = method;
      _error = null;
    });
    final Connection connection;
    try {
      connection = (url: url, token: await fetchToken(url));
      await _api(connection.url, connection.token).goals();
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = null;
          _error = error is FlutterAppAuthUserCancelledException ? null : error;
        });
      }
      return;
    }
    await ref.read(connectionProvider.notifier).save(connection);
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    String? required(String? value) =>
        value!.trim().isEmpty ? l10n.required : null;
    return Scaffold(
      appBar: context.canPop() ? AppBar() : null,
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(Space.l),
            children: [
              const Align(
                alignment: Alignment.centerRight,
                child: LanguageSwitch(),
              ),
              const SizedBox(height: Space.m),
              const Align(
                alignment: Alignment.centerLeft,
                child: DogEar(
                  fold: Space.xl,
                  child: SizedBox.square(
                    dimension: _markSize,
                    child: ColoredBox(color: Palette.aubergine),
                  ),
                ),
              ),
              const SizedBox(height: Space.l),
              Text(l10n.appName, style: text.headlineMedium),
              const SizedBox(height: Space.s),
              Text(
                l10n.setupIntro,
                style: text.bodyLarge?.copyWith(color: Palette.muted),
              ),
              const SizedBox(height: Space.l),
              TextFormField(
                key: _urlField,
                controller: _url,
                keyboardType: TextInputType.url,
                autocorrect: false,
                validator: required,
                decoration: InputDecoration(
                  labelText: l10n.serverAddress,
                  hintText: l10n.serverAddressHint,
                ),
              ),
              const SizedBox(height: Space.m),
              FilledButton(
                onPressed: _busy == null ? _signIn : null,
                child: Text(
                  _busy == _Method.google
                      ? l10n.connecting
                      : l10n.signInWithGoogle,
                ),
              ),
              const SizedBox(height: Space.l),
              TextFormField(
                controller: _token,
                obscureText: true,
                autocorrect: false,
                validator: required,
                onFieldSubmitted: (_) => _connect(),
                decoration: InputDecoration(labelText: l10n.apiToken),
              ),
              if (_error case final error?) ...[
                const SizedBox(height: Space.m),
                Text(switch (error) {
                  _NoSignIn() => l10n.signInUnavailable,
                  FlutterAppAuthPlatformException() => l10n.signInFailed,
                  _ => errorText(l10n, error),
                }, style: const TextStyle(color: Palette.brick)),
              ],
              const SizedBox(height: Space.m),
              OutlinedButton(
                onPressed: _busy == null ? _connect : null,
                child: Text(
                  _busy == _Method.token ? l10n.connecting : l10n.connect,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
