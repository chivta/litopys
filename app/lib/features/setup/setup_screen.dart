import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../api/providers.dart';
import '../../theme/theme.dart';
import '../../widgets/dog_ear.dart';

const _markSize = 96.0;

/// Asks for the server and token, and keeps them once the server accepts them.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _form = GlobalKey<FormState>();
  late final _url = TextEditingController(
    text: ref.read(connectionProvider)?.url,
  );
  late final _token = TextEditingController(
    text: ref.read(connectionProvider)?.token,
  );
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _url.dispose();
    _token.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (!_form.currentState!.validate()) return;
    var url = _url.text.trim();
    if (!url.contains('://')) url = 'http://$url';
    url = url.replaceAll(RegExp(r'/+$'), '');
    final connection = (url: url, token: _token.text.trim());
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Api(connection).goals();
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = errorText(error);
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
    String? required(String? value) =>
        value!.trim().isEmpty ? 'Required' : null;
    return Scaffold(
      appBar: context.canPop() ? AppBar() : null,
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(Space.l),
            children: [
              const SizedBox(height: Space.xl),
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
              Text('Litopys', style: text.headlineMedium),
              const SizedBox(height: Space.s),
              Text(
                'Your library lives on your own server. Point the app at it.',
                style: text.bodyLarge?.copyWith(color: Palette.muted),
              ),
              const SizedBox(height: Space.l),
              TextFormField(
                controller: _url,
                keyboardType: TextInputType.url,
                autocorrect: false,
                validator: required,
                decoration: const InputDecoration(
                  labelText: 'Server address',
                  hintText: 'http://100.64.0.1:3000',
                ),
              ),
              const SizedBox(height: Space.m),
              TextFormField(
                controller: _token,
                obscureText: true,
                autocorrect: false,
                validator: required,
                onFieldSubmitted: (_) => _connect(),
                decoration: const InputDecoration(labelText: 'API token'),
              ),
              if (_error case final error?) ...[
                const SizedBox(height: Space.m),
                Text(error, style: const TextStyle(color: Palette.brick)),
              ],
              const SizedBox(height: Space.l),
              FilledButton(
                onPressed: _busy ? null : _connect,
                child: Text(_busy ? 'Connecting' : 'Connect'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
