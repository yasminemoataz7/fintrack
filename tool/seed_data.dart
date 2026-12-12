// Writes SQL that fills one account with demo data.
//
//   fvm dart run tool/seed_data.dart <account email> [output file]
//
// Then paste the file into Supabase → SQL Editor and run it.
import 'dart:io';

import 'package:fintrack/features/categories/data/mock_category_repository.dart';
import 'package:fintrack/features/transactions/data/demo_data.dart';

/// Demo wallets, by mock wallet id: name, type and balance after the history.
const _wallets = {
  'w-cash': ('Demo Cash', 'cash', 850),
  'w-bank': ('Demo CIB Card', 'bank', 2400),
  'w-voda': ('Demo Vodafone Cash', 'mobile', 300),
};

String _quote(String text) => "'${text.replaceAll("'", "''")}'";

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('Usage: dart run tool/seed_data.dart <account email> [output file]');
    exitCode = 64;
    return;
  }
  final output = File(args.length > 1 ? args[1] : 'build/seed_demo.sql');
  final categories = {for (final c in defaultCategories) c.id: c.name};
  final transactions = demoTransactions(DateTime.now());

  // One id per account and wallet, so the transactions can point at it.
  String walletId(String key) => "md5(uid::text || '$key')::uuid";

  final sql = StringBuffer()
    ..writeln('-- Demo data: ${transactions.length} transactions. Does nothing if already added.')
    ..writeln(r'do $$')
    ..writeln('declare')
    ..writeln('  uid uuid;')
    ..writeln('begin')
    ..writeln('  select id into uid from auth.users where email = ${_quote(args.first)};')
    ..writeln('  if uid is null then')
    ..writeln("    raise exception 'No account with that email';")
    ..writeln('  end if;')
    ..writeln('  if exists (select 1 from public.wallets where id = ${walletId('w-cash')}) then')
    ..writeln("    raise notice 'Demo data is already there';")
    ..writeln('    return;')
    ..writeln('  end if;')
    ..writeln()
    ..writeln('  insert into public.wallets (id, user_id, name, type, balance) values');
  sql.writeln(
    '${_wallets.entries.map((w) {
      final (name, type, balance) = w.value;
      return '    (${walletId(w.key)}, uid, ${_quote(name)}, ${_quote(type)}, $balance)';
    }).join(',\n')};',
  );
  sql
    ..writeln()
    ..writeln('  insert into public.transactions')
    ..writeln('    (user_id, wallet_id, category_id, type, amount, note, occurred_at)')
    ..writeln('  select uid, md5(uid::text || v.wallet)::uuid, c.id, c.type, v.amount, v.note, v.at')
    ..writeln('  from (values');
  sql.writeln(
    transactions
        .map(
          (t) => '    (${_quote(t.walletId)}, ${_quote(categories[t.categoryId]!)}, '
              '${t.amount}, ${_quote(t.note!)}, '
              "timestamptz '${t.occurredAt.toUtc().toIso8601String()}')",
        )
        .join(',\n'),
  );
  sql
    ..writeln('  ) as v (wallet, category, amount, note, at)')
    ..writeln('  join public.categories c on c.user_id is null and c.name = v.category;')
    ..writeln(r'end $$;');

  output.parent.createSync(recursive: true);
  output.writeAsStringSync(sql.toString());
  stdout.writeln('Wrote ${transactions.length} transactions to ${output.path}');
}
