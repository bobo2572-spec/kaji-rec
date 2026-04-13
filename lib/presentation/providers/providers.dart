import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/supabase_chore_item_repository.dart';
import '../../data/repositories/supabase_member_repository.dart';
import '../../domain/models/chore_item.dart';
import '../../domain/models/member.dart';
import '../../domain/repositories/i_chore_item_repository.dart';
import '../../domain/repositories/i_member_repository.dart';
import 'session_provider.dart';

// ── Repositories（セッションの familyId で初期化）──────────────────────────

final memberRepositoryProvider = Provider<IMemberRepository>((ref) {
  final session = ref.watch(sessionProvider);
  return SupabaseMemberRepository(session?.familyId ?? '');
});

final choreItemRepositoryProvider = Provider<IChoreItemRepository>((ref) {
  final session = ref.watch(sessionProvider);
  return SupabaseChoreItemRepository(session?.familyId ?? '');
});

// ── Notifiers ────────────────────────────────────────────────────────────────

final membersNotifierProvider =
    AsyncNotifierProvider<MembersNotifier, List<Member>>(
  MembersNotifier.new,
);

final choreItemsNotifierProvider =
    AsyncNotifierProvider<ChoreItemsNotifier, List<ChoreItem>>(
  ChoreItemsNotifier.new,
);

// ── MembersNotifier ───────────────────────────────────────────────────────────

class MembersNotifier extends AsyncNotifier<List<Member>> {
  IMemberRepository get _repo => ref.read(memberRepositoryProvider);

  @override
  Future<List<Member>> build() {
    final session = ref.watch(sessionProvider);
    if (session == null || session.familyId.isEmpty) return Future.value([]);
    return ref.watch(memberRepositoryProvider).getAllMembers();
  }

  Future<void> add(String name) async {
    final repo = _repo;
    final currentList = state.value ?? [];
    final newMember = Member(name: name, displayOrder: currentList.length);
    try {
      await repo.addMember(newMember);
      state = AsyncData(await repo.getAllMembers());
    } catch (e, st) {
      debugPrint('[MembersNotifier.add] $e\n$st');
      rethrow;
    }
  }

  Future<void> rename(Member member, String newName) async {
    final repo = _repo;
    try {
      await repo.updateMember(member.copyWith(name: newName));
      state = AsyncData(await repo.getAllMembers());
    } catch (e, st) {
      debugPrint('[MembersNotifier.rename] $e\n$st');
      rethrow;
    }
  }

  Future<void> reorder(int oldIndex, int newIndex) async {
    final repo = _repo;
    final current = List<Member>.from(state.value ?? []);
    if (oldIndex < newIndex) newIndex--;
    final item = current.removeAt(oldIndex);
    current.insert(newIndex, item);
    final reordered = [
      for (var i = 0; i < current.length; i++)
        current[i].copyWith(displayOrder: i),
    ];
    state = AsyncData(reordered); // 楽観的更新
    try {
      await repo.updateMemberOrder(reordered);
    } catch (e, st) {
      debugPrint('[MembersNotifier.reorder] $e\n$st');
      state = AsyncData(await repo.getAllMembers()); // ロールバック
      rethrow;
    }
  }
}

// ── ChoreItemsNotifier ────────────────────────────────────────────────────────

class ChoreItemsNotifier extends AsyncNotifier<List<ChoreItem>> {
  IChoreItemRepository get _repo => ref.read(choreItemRepositoryProvider);

  @override
  Future<List<ChoreItem>> build() {
    final session = ref.watch(sessionProvider);
    if (session == null || session.familyId.isEmpty) return Future.value([]);
    return ref.watch(choreItemRepositoryProvider).getAllActiveChoreItems();
  }

  Future<void> add(String name, int points) async {
    final repo = _repo;
    final currentList = state.value ?? [];
    final newItem = ChoreItem(
      name: name,
      points: points,
      displayOrder: currentList.length,
    );
    try {
      await repo.addChoreItem(newItem);
      state = AsyncData(await repo.getAllActiveChoreItems());
    } catch (e, st) {
      debugPrint('[ChoreItemsNotifier.add] $e\n$st');
      rethrow;
    }
  }

  Future<void> editItem(ChoreItem item) async {
    final repo = _repo;
    try {
      await repo.updateChoreItem(item);
      state = AsyncData(await repo.getAllActiveChoreItems());
    } catch (e, st) {
      debugPrint('[ChoreItemsNotifier.editItem] $e\n$st');
      rethrow;
    }
  }

  Future<void> delete(int id) async {
    final repo = _repo;
    try {
      await repo.deleteChoreItem(id);
      state = AsyncData(await repo.getAllActiveChoreItems());
    } catch (e, st) {
      debugPrint('[ChoreItemsNotifier.delete] $e\n$st');
      rethrow;
    }
  }

  Future<void> reorder(int oldIndex, int newIndex) async {
    final repo = _repo;
    final current = List<ChoreItem>.from(state.value ?? []);
    if (oldIndex < newIndex) newIndex--;
    final item = current.removeAt(oldIndex);
    current.insert(newIndex, item);
    final reordered = [
      for (var i = 0; i < current.length; i++)
        current[i].copyWith(displayOrder: i),
    ];
    state = AsyncData(reordered);
    try {
      await repo.updateChoreItemOrder(reordered);
    } catch (e, st) {
      debugPrint('[ChoreItemsNotifier.reorder] $e\n$st');
      state = AsyncData(await repo.getAllActiveChoreItems());
      rethrow;
    }
  }
}
