import 'dart:async';
import 'package:folio/core/logging/app_log.dart';

import 'package:flutter/material.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/vault/domain/repositories/vault_repository.dart';
import 'package:local_auth/local_auth.dart';

enum VaultPinMode { create, unlock }

/// Teclado numérico do Cofre. Devolve `true` quando o PIN foi criado
/// ([VaultPinMode.create]) ou o acesso liberado por PIN ou digital.
class VaultPinScreen extends StatefulWidget {
  const VaultPinScreen({super.key, required this.mode, this.vault});

  final VaultPinMode mode;

  /// Para testes; por padrão usa o repositório registrado.
  final VaultRepository? vault;

  @override
  State<VaultPinScreen> createState() => _VaultPinScreenState();
}

class _VaultPinScreenState extends State<VaultPinScreen> {
  late final _vault = widget.vault ?? getIt<VaultRepository>();
  final _auth = LocalAuthentication();
  var _pin = '';
  var _length = minPinLength;
  String? _firstPin;
  String? _error;
  var _hasBiometrics = false;
  Duration _lock = Duration.zero;
  Timer? _lockTimer;

  bool get _isCreate => widget.mode == VaultPinMode.create;

  @override
  void initState() {
    super.initState();
    if (!_isCreate) {
      _initBiometrics();
      _vault.pinLength().then((n) {
        if (mounted) setState(() => _length = n);
      });
      _vault.lockRemaining().then(_startLock);
    }
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    super.dispose();
  }

  /// O tamanho só muda antes de digitar o primeiro PIN.
  bool get _canPickLength => _isCreate && _firstPin == null && _pin.isEmpty;

  bool get _isLocked => _lock > Duration.zero;

  /// Mostra a espera e a faz diminuir a cada segundo até liberar o teclado.
  void _startLock(Duration remaining) {
    _lockTimer?.cancel();
    if (!mounted || remaining <= Duration.zero) return;
    setState(() {
      _pin = '';
      _lock = remaining;
      _error = null;
    });
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final next = _lock - const Duration(seconds: 1);
      if (!mounted || next <= Duration.zero) {
        timer.cancel();
        if (mounted) setState(() => _lock = Duration.zero);
        return;
      }
      setState(() => _lock = next);
    });
  }

  static String _waitText(Duration wait) {
    final total = wait.inSeconds;
    if (total < 60) return '$total s';
    final minutes = total ~/ 60;
    final seconds = total % 60;
    return '$minutes min ${seconds.toString().padLeft(2, '0')} s';
  }

  Future<void> _initBiometrics() async {
    try {
      final supported =
          await _auth.canCheckBiometrics &&
          (await _auth.getAvailableBiometrics()).isNotEmpty;
      if (!mounted || !supported) return;
      setState(() => _hasBiometrics = true);
      await _authenticate();
    } catch (e, s) {
      AppLog.error('vault_pin_screen', e, s);
    }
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
    return _firstPin == null
        ? 'Crie um PIN de $_length dígitos'
        : 'Confirme o PIN';
  }

  void _digit(String digit) {
    if (_isLocked || _pin.length >= _length) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length == _length) _complete();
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
    final check = await _vault.verifyPin(pin);
    if (check.isOk) {
      if (mounted) Navigator.of(context).pop(true);
    } else if (mounted) {
      setState(() {
        _pin = '';
        _error = 'PIN incorreto';
      });
      _startLock(check.lockRemaining);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        // Rola se a tela for baixa (aviso longo + seletor de tamanho do PIN).
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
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
                              style: TextStyle(
                                fontSize: 16,
                                color: AppColors.text,
                              ),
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
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                        child: Text(
                          'Atenção: o PIN não pode ser recuperado e desinstalar o '
                          'app apaga para sempre os arquivos do Cofre. Faça cópia '
                          'do que for importante.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 40,
                      child: _canPickLength
                          ? SegmentedButton<int>(
                              showSelectedIcon: false,
                              segments: [
                                for (final n in pinLengthOptions)
                                  ButtonSegment(
                                    value: n,
                                    label: Text('$n dígitos'),
                                  ),
                              ],
                              selected: {_length},
                              onSelectionChanged: (s) =>
                                  setState(() => _length = s.first),
                            )
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      label: 'PIN: ${_pin.length} de $_length dígitos',
                      excludeSemantics: true,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: _length > 6 ? 14 : 24,
                        children: [
                          for (var i = 0; i < _length; i++)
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
                    ),
                    SizedBox(
                      height: 36,
                      child: Center(
                        child: Text(
                          _isLocked
                              ? 'Muitas tentativas. Tente de novo em ${_waitText(_lock)}'
                              : _error ?? '',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.danger,
                          ),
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
      label: '$n',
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
            label: 'Apagar',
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
  const _Key({required this.onTap, required this.label, required this.child});

  final VoidCallback onTap;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        radius: 40,
        child: Center(child: child),
      ),
    );
  }
}
