import 'package:flutter/material.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/vault/domain/repositories/vault_repository.dart';
import 'package:local_auth/local_auth.dart';

enum VaultPinMode { create, unlock }

const _pinLength = 4;

/// Teclado numérico do Cofre. Devolve `true` quando o PIN foi criado
/// ([VaultPinMode.create]) ou o acesso liberado por PIN ou digital.
class VaultPinScreen extends StatefulWidget {
  const VaultPinScreen({super.key, required this.mode});

  final VaultPinMode mode;

  @override
  State<VaultPinScreen> createState() => _VaultPinScreenState();
}

class _VaultPinScreenState extends State<VaultPinScreen> {
  final _vault = getIt<VaultRepository>();
  final _auth = LocalAuthentication();
  var _pin = '';
  String? _firstPin;
  String? _error;
  var _hasBiometrics = false;

  bool get _isCreate => widget.mode == VaultPinMode.create;

  @override
  void initState() {
    super.initState();
    if (!_isCreate) _initBiometrics();
  }

  Future<void> _initBiometrics() async {
    try {
      final supported =
          await _auth.canCheckBiometrics &&
          (await _auth.getAvailableBiometrics()).isNotEmpty;
      if (!mounted || !supported) return;
      setState(() => _hasBiometrics = true);
      await _authenticate();
    } catch (_) {}
  }

  Future<void> _authenticate() async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: 'Desbloqueie o Cofre',
        biometricOnly: true,
      );
      if (ok && mounted) Navigator.of(context).pop(true);
    } on LocalAuthException {
      // Cancelou ou falhou: segue no PIN.
    }
  }

  String get _title {
    if (!_isCreate) return 'Utilize PIN ou impressão digital';
    return _firstPin == null ? 'Crie um PIN de 4 dígitos' : 'Confirme o PIN';
  }

  void _digit(String digit) {
    if (_pin.length >= _pinLength) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length == _pinLength) _complete();
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _complete() async {
    final pin = _pin;
    if (_isCreate) {
      final first = _firstPin;
      if (first == null) {
        setState(() {
          _firstPin = pin;
          _pin = '';
        });
      } else if (first == pin) {
        await _vault.setPin(pin);
        if (mounted) Navigator.of(context).pop(true);
      } else {
        setState(() {
          _firstPin = null;
          _pin = '';
          _error = 'Os PINs não coincidem. Tente de novo.';
        });
      }
      return;
    }
    if (await _vault.verifyPin(pin)) {
      if (mounted) Navigator.of(context).pop(true);
    } else if (mounted) {
      setState(() {
        _pin = '';
        _error = 'PIN incorreto';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              SizedBox(
                height: 64,
                child: Row(
                  children: [
                    const Text(
                      'Cofre',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(top: 10),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(
                        'Fechar',
                        style: TextStyle(fontSize: 16, color: AppColors.text),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.secContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isCreate ? Icons.lock_outline : Icons.fingerprint,
                  size: 48,
                  color: AppColors.onSecContainer,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (_isCreate)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Desinstalar o app apaga os arquivos do Cofre.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 24,
                children: [
                  for (var i = 0; i < _pinLength; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < _pin.length
                            ? AppColors.accent
                            : AppColors.dotIdle,
                      ),
                    ),
                ],
              ),
              SizedBox(
                height: 36,
                child: Center(
                  child: Text(
                    _error ?? '',
                    style: TextStyle(fontSize: 14, color: AppColors.danger),
                  ),
                ),
              ),
              const Spacer(),
              _Keypad(
                onDigit: _digit,
                onBackspace: _backspace,
                onBiometrics: _hasBiometrics ? _authenticate : null,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.onDigit,
    required this.onBackspace,
    required this.onBiometrics,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometrics;

  @override
  Widget build(BuildContext context) {
    Widget row(List<Widget> keys) => SizedBox(
      height: 76,
      child: Row(children: [for (final key in keys) Expanded(child: key)]),
    );
    Widget digit(int n) => _Key(
      onTap: () => onDigit('$n'),
      child: Text(
        '$n',
        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
      ),
    );
    return Column(
      children: [
        row([digit(1), digit(2), digit(3)]),
        row([digit(4), digit(5), digit(6)]),
        row([digit(7), digit(8), digit(9)]),
        row([
          const SizedBox.shrink(),
          digit(0),
          _Key(
            onTap: onBackspace,
            child: Icon(Icons.backspace, size: 30, color: AppColors.text),
          ),
        ]),
        SizedBox(
          height: 88,
          child: onBiometrics == null
              ? null
              : Center(
                  child: IconButton(
                    tooltip: 'Usar impressão digital',
                    iconSize: 40,
                    onPressed: onBiometrics,
                    icon: Icon(Icons.fingerprint, color: AppColors.accent),
                  ),
                ),
        ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      radius: 40,
      child: Center(child: child),
    );
  }
}
