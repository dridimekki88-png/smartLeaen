import 'package:flutter/material.dart';
import '../data/db.dart';
import '../services/prefs.dart';
import '../widgets/ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _key = GlobalKey<FormState>();
  final _name = TextEditingController(), _email = TextEditingController(), _pw = TextEditingController();
  bool _register = false, _busy = false, _hide = true;

  Future<void> _submit() async {
    if (!_key.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      Map<String, Object?>? u;
      if (_register) {
        final id = await AppDb.register(_name.text.trim(), _email.text.trim(), _pw.text);
        u = {'id': id, 'name': _name.text.trim(), 'email': _email.text.trim()};
      } else {
        u = await AppDb.login(_email.text.trim(), _pw.text);
        if (u == null) {
          if (mounted) snack(context, 'E-mail ou mot de passe incorrect', error: true);
          return;
        }
      }
      await Prefs.login(u['id'] as int, u['name'] as String, u['email'] as String);
      if (mounted) Navigator.pushReplacementNamed(context, '/levels');
    } catch (e) {
      if (mounted) snack(context, _register ? 'Cet e-mail est déjà utilisé' : 'Erreur : $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _key,
                child: Column(children: [
                  Image.asset('assets/logo.png', height: 110),
                  const SizedBox(height: 8),
                  Text('SmartLearn', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const Text('Apprends. Teste-toi. Progresse.'),
                  const SizedBox(height: 24),
                  if (_register) ...[
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(labelText: 'Nom', prefixIcon: Icon(Icons.person)),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Nom obligatoire' : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'E-mail', prefixIcon: Icon(Icons.email)),
                    validator: (v) => (v == null || !v.contains('@')) ? 'E-mail invalide' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _pw,
                    obscureText: _hide,
                    decoration: InputDecoration(
                      labelText: 'Mot de passe',
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                          icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _hide = !_hide)),
                    ),
                    validator: (v) => (v == null || v.length < 6) ? '6 caractères minimum' : null,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(_register ? 'Créer mon compte' : 'Se connecter'),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _register = !_register),
                    child: Text(_register ? 'J\'ai déjà un compte' : 'Pas de compte ? S\'inscrire'),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}
