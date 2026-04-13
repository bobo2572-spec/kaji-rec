import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/app_constants.dart';
import '../../../domain/models/member.dart';
import '../../providers/providers.dart';
import '../../widgets/error_fallback.dart';

class MemberManagementScreen extends ConsumerWidget {
  const MemberManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(membersNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('メンバー管理')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context, ref),
        child: const Icon(Icons.person_add),
      ),
      body: membersAsync.when(
        data: (members) {
          if (members.isEmpty) {
            return const Center(child: Text('メンバーがいません'));
          }
          return ReorderableListView.builder(
            itemCount: members.length,
            onReorder: (oldIndex, newIndex) => ref
                .read(membersNotifierProvider.notifier)
                .reorder(oldIndex, newIndex),
            itemBuilder: (context, index) {
              final member = members[index];
              return ListTile(
                key: ValueKey(member.id),
                leading: const Icon(Icons.person),
                title: Text(member.name),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: '名前変更',
                      onPressed: () =>
                          _showRenameDialog(context, ref, member),
                    ),
                    const Icon(Icons.drag_handle),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => ErrorFallback(error: e, stackTrace: st),
      ),
    );
  }

  Future<void> _showAddDialog(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('メンバー追加'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            maxLength: AppConstants.maxNameLength,
            decoration: const InputDecoration(labelText: '名前'),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? '名前を入力してください' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              await _execute(
                context,
                () => ref
                    .read(membersNotifierProvider.notifier)
                    .add(controller.text.trim()),
              );
            },
            child: const Text('追加'),
          ),
        ],
      ),
    );
  }

  Future<void> _showRenameDialog(
      BuildContext context, WidgetRef ref, Member member) async {
    final controller = TextEditingController(text: member.name);
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('名前変更'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            maxLength: AppConstants.maxNameLength,
            decoration: const InputDecoration(labelText: '名前'),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? '名前を入力してください' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              await _execute(
                context,
                () => ref
                    .read(membersNotifierProvider.notifier)
                    .rename(member, controller.text.trim()),
              );
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  Future<void> _execute(
      BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (!context.mounted) return;
      final msg = e.toString().contains('UNIQUE')
          ? '同じ名前のメンバーが既に存在します'
          : '処理に失敗しました。再度お試しください';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg)));
    }
  }
}
