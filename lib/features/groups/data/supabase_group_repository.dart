import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'group_models.dart';
import 'group_repository.dart';

/// Groups straight from Supabase (online-only, see README section 6).
/// Every `watch…` stream loads once, then reloads after each change made
/// through this repository. Pull-to-refresh on the screens re-subscribes
/// to pick up changes made by other group members.
///
/// Uses the functions in `supabase/migrations/008_groups.sql`.
class SupabaseGroupRepository implements GroupRepository {
  SupabaseGroupRepository(this._client);

  final SupabaseClient _client;
  final _changes = StreamController<void>.broadcast();

  @override
  String get currentUserId => _client.auth.currentUser?.id ?? '';

  /// Loads now, then again after every write.
  Stream<T> _live<T>(Future<T> Function() load) async* {
    yield await _guard(load);
    await for (final _ in _changes.stream) {
      yield await _guard(load);
    }
  }

  void _changed() => _changes.add(null);

  /// Turns Supabase / network errors into a [GroupFailure].
  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on GroupFailure {
      rethrow;
    } on PostgrestException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('user_not_found')) throw const GroupFailure(GroupErrorCode.userNotFound);
      if (msg.contains('already_member') || e.code == '23505') {
        throw const GroupFailure(GroupErrorCode.alreadyMember);
      }
      if (msg.contains('not_allowed') || e.code == '42501') {
        throw const GroupFailure(GroupErrorCode.notAllowed);
      }
      throw const GroupFailure(GroupErrorCode.unknown);
    } catch (_) {
      // No internet, DNS failure, timeout…
      throw const GroupFailure(GroupErrorCode.offline);
    }
  }

  // ---- groups ----

  Future<List<Group>> _loadGroups() async {
    final rows = await _client
        .from('groups')
        .select()
        .isFilter('deleted_at', null)
        .order('created_at', ascending: false);
    return [for (final r in rows) Group.fromJson(r)];
  }

  @override
  Stream<List<Group>> watchGroups() => _live(_loadGroups);

  @override
  Future<Group> createGroup(String name) => _guard(() async {
        final row = await _client.from('groups').insert({'name': name.trim()}).select().single();
        _changed();
        return Group.fromJson(row);
      });

  @override
  Future<void> renameGroup(String groupId, String name) => _guard(() async {
        await _client.from('groups').update({'name': name.trim()}).eq('id', groupId);
        _changed();
      });

  @override
  Future<void> deleteGroup(String groupId) => _guard(() async {
        await _client
            .from('groups')
            .update({'deleted_at': DateTime.now().toUtc().toIso8601String()}).eq('id', groupId);
        _changed();
      });

  // ---- members ----

  Future<List<GroupMember>> _loadMembers(String groupId) async {
    final rows = await _client.rpc('group_member_list', params: {'p_group_id': groupId}) as List;
    return [
      for (final r in rows.cast<Map>())
        GroupMember(
          userId: r['user_id'] as String,
          name: (r['full_name'] as String?)?.trim().isNotEmpty == true
              ? r['full_name'] as String
              : (r['email'] as String? ?? 'Member'),
          email: r['email'] as String?,
        ),
    ];
  }

  @override
  Stream<List<GroupMember>> watchMembers(String groupId) => _live(() => _loadMembers(groupId));

  @override
  Future<GroupMember> addMemberByEmail(String groupId, String email) => _guard(() async {
        final row = await _client.rpc('add_group_member_by_email', params: {
          'p_group_id': groupId,
          'p_email': email.trim().toLowerCase(),
        }) as Map;
        _changed();
        return GroupMember(
          userId: row['user_id'] as String,
          name: (row['full_name'] as String?) ?? email,
          email: email.trim().toLowerCase(),
        );
      });

  @override
  Future<void> leaveGroup(String groupId) => _guard(() async {
        await _client
            .from('group_members')
            .delete()
            .eq('group_id', groupId)
            .eq('user_id', currentUserId);
        _changed();
      });

  // ---- expenses ----

  Future<List<SharedExpense>> _loadExpenses({String? groupId}) async {
    var query = _client.from('shared_expenses').select('*, expense_splits(*)').isFilter('deleted_at', null);
    if (groupId != null) query = query.eq('group_id', groupId);
    final rows = await query.order('occurred_at', ascending: false);
    return [for (final r in rows) SharedExpense.fromJson(r)];
  }

  @override
  Stream<List<SharedExpense>> watchExpenses(String groupId) =>
      _live(() => _loadExpenses(groupId: groupId));

  @override
  Stream<List<SharedExpense>> watchAllExpenses() => _live(_loadExpenses);

  @override
  Future<SharedExpense> addExpense(SharedExpense e) => _guard(() async {
        // One database function inserts the expense and its splits together
        // and checks the shares add up to the amount.
        final id = await _client.rpc('add_shared_expense', params: {
          'p_group_id': e.groupId,
          'p_paid_by': e.paidBy,
          'p_amount': e.amount,
          'p_description': e.description,
          'p_split_type': e.splitType.name,
          'p_occurred_at': e.occurredAt.toUtc().toIso8601String(),
          'p_splits': [for (final s in e.splits) s.toJson()],
        }) as String;
        _changed();
        return e.copyWith(id: id, createdBy: currentUserId);
      });

  @override
  Future<void> deleteExpense(String expenseId) => _guard(() async {
        await _client
            .from('shared_expenses')
            .update({'deleted_at': DateTime.now().toUtc().toIso8601String()}).eq('id', expenseId);
        _changed();
      });

  // ---- settlements ----

  Future<List<Settlement>> _loadSettlements({String? groupId}) async {
    var query = _client.from('settlements').select().isFilter('deleted_at', null);
    if (groupId != null) query = query.eq('group_id', groupId);
    final rows = await query.order('settled_at', ascending: false);
    return [for (final r in rows) Settlement.fromJson(r)];
  }

  @override
  Stream<List<Settlement>> watchSettlements(String groupId) =>
      _live(() => _loadSettlements(groupId: groupId));

  @override
  Stream<List<Settlement>> watchAllSettlements() => _live(_loadSettlements);

  @override
  Future<Settlement> addSettlement(Settlement s) => _guard(() async {
        final row = await _client
            .from('settlements')
            .insert({
              'group_id': s.groupId,
              'from_user': s.fromUser,
              'to_user': s.toUser,
              'amount': s.amount,
              'settled_at': s.settledAt.toUtc().toIso8601String(),
            })
            .select()
            .single();
        _changed();
        return Settlement.fromJson(row);
      });

  @override
  Future<void> deleteSettlement(String settlementId) => _guard(() async {
        await _client
            .from('settlements')
            .update({'deleted_at': DateTime.now().toUtc().toIso8601String()}).eq('id', settlementId);
        _changed();
      });
}
