import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/family_session.dart';
import '../../../services/supabase_service.dart';
import '../../providers/session_provider.dart';
import '../home/home_screen.dart';

class MemberSelectScreen extends ConsumerStatefulWidget {
  const MemberSelectScreen({
    super.key,
    required this.familyId,
    required this.familyCode,
    required this.adminPin,
  });

  final String familyId;
  final String familyCode;
  final String adminPin;

  @override
  ConsumerState<MemberSelectScreen> createState() =>
      _MemberSelectScreenState();
}

class _MemberSelectScreenState extends ConsumerState<MemberSelectScreen> {
  List<Map<String, dynamic>> _members = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    final members =
        await SupabaseService.instance.getMembers(widget.familyId);
    if (mounted) {
      setState(() {
        _members = members;
        _loading = false;
      });
    }
  }

  void _selectMember(Map<String, dynamic> member) {
    ref.read(sessionProvider.notifier).state = FamilySession(
      familyId: widget.familyId,
      familyCode: widget.familyCode,
      memberId: member['id'] as int,
      memberName: member['name'] as String,
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  Future<void> _loginAsAdmin() async {
    final pinCtrl = TextEditingController();
    String? error;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('管理者PIN'),
          content: TextField(
            controller: pinCtrl,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 4,
            decoration: InputDecoration(
              labelText: 'PIN（4桁）',
              errorText: error,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('キャンセル'),
            ),
            FilledButton(
              onPressed: () {
                if (pinCtrl.text == widget.adminPin) {
                  ref.read(sessionProvider.notifier).state = FamilySession(
                    familyId: widget.familyId,
                    familyCode: widget.familyCode,
                    isAdmin: true,
                  );
                  Navigator.of(ctx).pop(); // PINダイアログを閉じる
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const HomeScreen()),
                    (route) => false,
                  );
                } else {
                  setDialogState(() => error = 'PINが違います');
                }
              },
              child: const Text('ログイン'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('メンバーを選択')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _members.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('メンバーがいません'),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _loginAsAdmin,
                        child: const Text('管理者としてログイン'),
                      ),
                    ],
                  ),
                )
              : ListView(
                  children: [
                    ..._members.map(
                      (m) => ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.person)),
                        title: Text(m['name'] as String),
                        onTap: () => _selectMember(m),
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Colors.teal,
                        child: Icon(Icons.admin_panel_settings,
                            color: Colors.white),
                      ),
                      title: const Text('管理者としてログイン'),
                      onTap: _loginAsAdmin,
                    ),
                  ],
                ),
    );
  }
}
