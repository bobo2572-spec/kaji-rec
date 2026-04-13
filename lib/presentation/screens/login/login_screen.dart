import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/supabase_service.dart';
import '../../providers/session_provider.dart';
import '../home/home_screen.dart';
import 'member_select_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _codeCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _onNext() async {
    final code = _codeCtrl.text.trim();
    if (code.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final family = await SupabaseService.instance.findFamily(code);
      if (!mounted) return;

      if (family == null) {
        setState(() {
          _error = '家族コードが見つかりません';
          _loading = false;
        });
        return;
      }

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MemberSelectScreen(
            familyId: family['id'] as String,
            familyCode: code,
            adminPin: family['admin_pin'] as String,
          ),
        ),
      );

      // メンバー選択後にセッションが設定されていれば完了
      if (ref.read(sessionProvider) != null) {
        setState(() => _loading = false);
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'エラーが発生しました: $e';
        _loading = false;
      });
    }
  }

  Future<void> _onCreate() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _CreateFamilyScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Family Pay',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                '家事ポイント管理アプリ',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 48),
              TextField(
                controller: _codeCtrl,
                decoration: InputDecoration(
                  labelText: '家族コード',
                  hintText: '例：123',
                  border: const OutlineInputBorder(),
                  errorText: _error,
                ),
                keyboardType: TextInputType.number,
                maxLength: 3,
                onSubmitted: (_) => _onNext(),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loading ? null : _onNext,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('次へ'),
              ),
              const SizedBox(height: 24),
              TextButton(
                onPressed: _onCreate,
                child: const Text('家族を新規作成する'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── 家族新規作成画面 ──────────────────────────────────────────────────────────

class _CreateFamilyScreen extends ConsumerStatefulWidget {
  const _CreateFamilyScreen();

  @override
  ConsumerState<_CreateFamilyScreen> createState() =>
      _CreateFamilyScreenState();
}

class _CreateFamilyScreenState extends ConsumerState<_CreateFamilyScreen> {
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _pinConfirmCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _pinCtrl.dispose();
    _pinConfirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _onCreate() async {
    final name = _nameCtrl.text.trim();
    final code = _codeCtrl.text.trim();
    final pin = _pinCtrl.text.trim();
    final pinConfirm = _pinConfirmCtrl.text.trim();

    if (name.isEmpty || code.isEmpty || pin.isEmpty) {
      setState(() => _error = '全て入力してください');
      return;
    }
    if (code.length != 3 || int.tryParse(code) == null) {
      setState(() => _error = '家族コードは数字3桁で入力してください');
      return;
    }
    if (pin != pinConfirm) {
      setState(() => _error = 'PINが一致しません');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await SupabaseService.instance.createFamily(
        familyName: name,
        familyCode: code,
        adminPin: pin,
      );

      if (!mounted) return;

      // 管理者としてセッション設定
      ref.read(sessionProvider.notifier).state =
          await SupabaseService.instance.loginAsAdmin(
        familyCode: code,
        pin: pin,
      );

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().contains('既に使われています')
            ? 'その家族コードは既に使われています'
            : '作成に失敗しました: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('家族を新規作成')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: '家族名',
                hintText: '例：山田家',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _codeCtrl,
              decoration: const InputDecoration(
                labelText: '家族コード（数字3桁）',
                hintText: '例：123',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              maxLength: 3,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _pinCtrl,
              decoration: const InputDecoration(
                labelText: '管理者PIN（数字4桁）',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
            ),
            TextField(
              controller: _pinConfirmCtrl,
              decoration: InputDecoration(
                labelText: '管理者PIN（確認）',
                border: const OutlineInputBorder(),
                errorText: _error,
              ),
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _loading ? null : _onCreate,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('作成する'),
            ),
          ],
        ),
      ),
    );
  }
}
