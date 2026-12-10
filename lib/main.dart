import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const SpendWiseApp());

const _green = Color(0xFF059669);
const _ink = Color(0xFF0B3B2E);

class SpendWiseApp extends StatelessWidget {
  const SpendWiseApp({super.key, this.skipSplash = false});
  final bool skipSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpendWise',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: _green),
        scaffoldBackgroundColor: const Color(0xFFF2F7F5),
      ),
      home: skipSplash ? const HomeShell() : const SplashScreen(),
    );
  }
}

// ---------------------------------------------------------------- Splash

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1700), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, a, _) =>
            FadeTransition(opacity: a, child: const HomeShell()),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _ink,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1000),
          curve: Curves.easeOutCubic,
          builder: (_, v, child) => Opacity(
            opacity: v,
            child: Transform.translate(
                offset: Offset(0, 30 * (1 - v)), child: child),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 92,
                height: 92,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                      colors: [Color(0xFF34D399), Color(0xFF059669)]),
                ),
                child: const Icon(Icons.account_balance_wallet_rounded,
                    color: Colors.white, size: 46),
              ),
              const SizedBox(height: 20),
              RichText(
                text: const TextSpan(
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
                  children: [
                    TextSpan(
                        text: 'Spend', style: TextStyle(color: Colors.white)),
                    TextSpan(
                        text: 'Wise',
                        style: TextStyle(color: Color(0xFF34D399))),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              const Text('Every cedi, accounted for.',
                  style: TextStyle(color: Colors.white60)),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Model

class Category {
  const Category(this.name, this.icon, this.color);
  final String name;
  final IconData icon;
  final Color color;
}

const expenseCategories = [
  Category('Food', Icons.restaurant_rounded, Color(0xFFF97316)),
  Category('Transport', Icons.directions_bus_rounded, Color(0xFF3B82F6)),
  Category('Shopping', Icons.shopping_bag_rounded, Color(0xFFEC4899)),
  Category('Bills', Icons.receipt_long_rounded, Color(0xFF8B5CF6)),
  Category('Health', Icons.favorite_rounded, Color(0xFFEF4444)),
  Category('Education', Icons.school_rounded, Color(0xFF0EA5E9)),
  Category('Fun', Icons.sports_esports_rounded, Color(0xFFEAB308)),
  Category('Other', Icons.more_horiz_rounded, Color(0xFF64748B)),
];

const incomeCategories = [
  Category('Salary', Icons.work_rounded, Color(0xFF059669)),
  Category('Allowance', Icons.card_giftcard_rounded, Color(0xFF10B981)),
  Category('Business', Icons.storefront_rounded, Color(0xFF14B8A6)),
  Category('Other income', Icons.savings_rounded, Color(0xFF22C55E)),
];

Category categoryByName(String name) => [
      ...expenseCategories,
      ...incomeCategories
    ].firstWhere((c) => c.name == name, orElse: () => expenseCategories.last);

class Txn {
  Txn({
    required this.id,
    required this.amount,
    required this.isIncome,
    required this.category,
    required this.note,
    required this.date,
  });
  final String id;
  final double amount;
  final bool isIncome;
  final String category;
  final String note;
  final DateTime date;

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'isIncome': isIncome,
        'category': category,
        'note': note,
        'date': date.toIso8601String(),
      };

  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
        id: j['id'] as String,
        amount: (j['amount'] as num).toDouble(),
        isIncome: j['isIncome'] as bool,
        category: j['category'] as String,
        note: (j['note'] ?? '') as String,
        date: DateTime.parse(j['date'] as String),
      );
}

class Store {
  static const _txKey = 'spendwise.txns.v1';
  static const _curKey = 'spendwise.currency';

  static Future<List<Txn>> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_txKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Txn.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> save(List<Txn> t) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_txKey, jsonEncode(t.map((e) => e.toJson()).toList()));
  }

  static Future<String> currency() async =>
      (await SharedPreferences.getInstance()).getString(_curKey) ?? 'GH₵';

  static Future<void> setCurrency(String c) async =>
      (await SharedPreferences.getInstance()).setString(_curKey, c);
}

String money(double v, String cur) {
  final neg = v < 0;
  final parts = v.abs().toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  return '${neg ? '-' : ''}$cur $whole.${parts[1]}';
}

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December'
];

String shortDate(DateTime d) => '${_months[d.month - 1].substring(0, 3)} ${d.day}';

// ---------------------------------------------------------------- Shell

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  List<Txn> _txns = [];
  String _currency = 'GH₵';
  bool _loading = true;
  int _tab = 0;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void initState() {
    super.initState();
    Future.wait([Store.load(), Store.currency()]).then((r) {
      if (!mounted) return;
      setState(() {
        _txns = r[0] as List<Txn>;
        _currency = r[1] as String;
        _loading = false;
      });
    });
  }

  List<Txn> get _monthTxns => _txns
      .where((t) => t.date.year == _month.year && t.date.month == _month.month)
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));

  Future<void> _add() async {
    final t = await showModalBottomSheet<Txn>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => AddTxnSheet(currency: _currency),
    );
    if (t == null) return;
    setState(() => _txns.add(t));
    Store.save(_txns);
  }

  void _delete(Txn t) {
    setState(() => _txns.remove(t));
    Store.save(_txns);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: const Text('Transaction deleted'),
        action: SnackBarAction(
            label: 'UNDO',
            onPressed: () {
              setState(() => _txns.add(t));
              Store.save(_txns);
            }),
      ));
  }

  void _shiftMonth(int d) =>
      setState(() => _month = DateTime(_month.year, _month.month + d));

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final txns = _monthTxns;
    final pages = [
      TransactionsPage(
        txns: txns,
        allTxns: _txns,
        currency: _currency,
        month: _month,
        onShift: _shiftMonth,
        onDelete: _delete,
      ),
      SummaryPage(
          txns: txns, currency: _currency, month: _month, onShift: _shiftMonth),
    ];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('SpendWise',
            style: TextStyle(fontWeight: FontWeight.w800, color: _ink)),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Currency',
            icon: const Icon(Icons.currency_exchange_rounded),
            onSelected: (c) {
              setState(() => _currency = c);
              Store.setCurrency(c);
            },
            itemBuilder: (_) => ['GH₵', '\$', '€', '£', '₦', 'KSh']
                .map((c) => CheckedPopupMenuItem(
                    value: c, checked: c == _currency, child: Text(c)))
                .toList(),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: KeyedSubtree(key: ValueKey(_tab), child: pages[_tab]),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _add,
        tooltip: 'Add transaction',
        backgroundColor: _green,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Transactions'),
          NavigationDestination(
              icon: Icon(Icons.pie_chart_outline),
              selectedIcon: Icon(Icons.pie_chart),
              label: 'Summary'),
        ],
      ),
    );
  }
}

class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({super.key, required this.month, required this.onShift});
  final DateTime month;
  final ValueChanged<int> onShift;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
            tooltip: 'Previous month',
            onPressed: () => onShift(-1),
            icon: const Icon(Icons.chevron_left)),
        Expanded(
          child: Text('${_months[month.month - 1]} ${month.year}',
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
        IconButton(
            tooltip: 'Next month',
            onPressed: () => onShift(1),
            icon: const Icon(Icons.chevron_right)),
      ],
    );
  }
}

// ---------------------------------------------------------------- Transactions

class TransactionsPage extends StatelessWidget {
  const TransactionsPage({
    super.key,
    required this.txns,
    required this.allTxns,
    required this.currency,
    required this.month,
    required this.onShift,
    required this.onDelete,
  });
  final List<Txn> txns;
  final List<Txn> allTxns;
  final String currency;
  final DateTime month;
  final ValueChanged<int> onShift;
  final ValueChanged<Txn> onDelete;

  @override
  Widget build(BuildContext context) {
    final income =
        txns.where((t) => t.isIncome).fold(0.0, (s, t) => s + t.amount);
    final expense =
        txns.where((t) => !t.isIncome).fold(0.0, (s, t) => s + t.amount);
    final balance = allTxns.fold(
        0.0, (s, t) => s + (t.isIncome ? t.amount : -t.amount));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_ink, Color(0xFF065F46)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Total balance',
                  style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 6),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: balance),
                duration: const Duration(milliseconds: 700),
                builder: (_, v, _) => Text(money(v, currency),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                    child: _Stat(
                        label: 'Income',
                        value: money(income, currency),
                        icon: Icons.south_west_rounded,
                        color: const Color(0xFF34D399))),
                const SizedBox(width: 12),
                Expanded(
                    child: _Stat(
                        label: 'Expenses',
                        value: money(expense, currency),
                        icon: Icons.north_east_rounded,
                        color: const Color(0xFFFCA5A5))),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 8),
        MonthSwitcher(month: month, onShift: onShift),
        if (txns.isEmpty)
          const _Empty(
              icon: Icons.receipt_long_rounded,
              title: 'No transactions this month',
              body: 'Tap + to record income or an expense.')
        else
          ...txns.map((t) {
            final c = categoryByName(t.category);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Dismissible(
                key: ValueKey(t.id),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => onDelete(t),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  decoration: BoxDecoration(
                      color: Colors.red.shade400,
                      borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    leading: CircleAvatar(
                      backgroundColor: c.color.withValues(alpha: 0.15),
                      child: Icon(c.icon, color: c.color),
                    ),
                    title: Text(t.note.isEmpty ? t.category : t.note,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${t.category} · ${shortDate(t.date)}'),
                    trailing: Text(
                      '${t.isIncome ? '+' : '-'}${money(t.amount, currency)}',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: t.isIncome ? _green : Colors.red.shade600),
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});
  final String label, value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(color: Colors.white60, fontSize: 12)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value,
                    style: TextStyle(
                        color: color, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title, body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(children: [
        Icon(icon, size: 64, color: _green.withValues(alpha: 0.4)),
        const SizedBox(height: 12),
        Text(title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(body,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600)),
      ]),
    );
  }
}

// ---------------------------------------------------------------- Summary

class SummaryPage extends StatelessWidget {
  const SummaryPage({
    super.key,
    required this.txns,
    required this.currency,
    required this.month,
    required this.onShift,
  });
  final List<Txn> txns;
  final String currency;
  final DateTime month;
  final ValueChanged<int> onShift;

  @override
  Widget build(BuildContext context) {
    final expenses = txns.where((t) => !t.isIncome).toList();
    final income =
        txns.where((t) => t.isIncome).fold(0.0, (s, t) => s + t.amount);
    final totalExp = expenses.fold(0.0, (s, t) => s + t.amount);
    final byCat = <String, double>{};
    for (final t in expenses) {
      byCat[t.category] = (byCat[t.category] ?? 0) + t.amount;
    }
    final entries = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final savingsRate =
        income <= 0 ? null : ((income - totalExp) / income * 100);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        MonthSwitcher(month: month, onShift: onShift),
        Row(children: [
          Expanded(
              child: _SummaryTile(
                  label: 'Spent',
                  value: money(totalExp, currency),
                  color: Colors.red.shade600)),
          const SizedBox(width: 12),
          Expanded(
              child: _SummaryTile(
                  label: 'Savings rate',
                  value: savingsRate == null
                      ? '—'
                      : '${savingsRate.toStringAsFixed(0)}%',
                  color: _green)),
        ]),
        const SizedBox(height: 20),
        const Text('Spending by category',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          const _Empty(
              icon: Icons.pie_chart_outline_rounded,
              title: 'Nothing to summarise',
              body: 'Expenses you add this month will be broken down here.')
        else ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 18,
              child: Row(
                children: entries
                    .map((e) => Expanded(
                          flex: (e.value / totalExp * 1000).round().clamp(1, 1000),
                          child: Container(color: categoryByName(e.key).color),
                        ))
                    .toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...entries.map((e) {
            final c = categoryByName(e.key);
            final pct = e.value / totalExp;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(children: [
                Row(children: [
                  Icon(c.icon, color: c.color),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(c.name,
                          style:
                              const TextStyle(fontWeight: FontWeight.w600))),
                  Text(money(e.value, currency),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 10),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: pct),
                  duration: const Duration(milliseconds: 600),
                  builder: (_, v, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: v,
                      minHeight: 8,
                      color: c.color,
                      backgroundColor: c.color.withValues(alpha: 0.12),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text('${(pct * 100).toStringAsFixed(1)}%',
                      style: TextStyle(
                          color: Colors.grey.shade600, fontSize: 12)),
                ),
              ]),
            );
          }),
        ],
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile(
      {required this.label, required this.value, required this.color});
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: Colors.grey.shade600)),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: color)),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- Add sheet

class AddTxnSheet extends StatefulWidget {
  const AddTxnSheet({super.key, required this.currency});
  final String currency;
  @override
  State<AddTxnSheet> createState() => _AddTxnSheetState();
}

class _AddTxnSheetState extends State<AddTxnSheet> {
  bool _income = false;
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String _category = expenseCategories.first.name;
  DateTime _date = DateTime.now();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final v = double.tryParse(_amount.text.replaceAll(',', '').trim());
    if (v == null || v <= 0) {
      setState(() => _error = 'Enter an amount greater than 0');
      return;
    }
    Navigator.pop(
      context,
      Txn(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        amount: v,
        isIncome: _income,
        category: _category,
        note: _note.text.trim(),
        date: _date,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cats = _income ? incomeCategories : expenseCategories;
    return Padding(
      padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                    value: false,
                    label: Text('Expense'),
                    icon: Icon(Icons.north_east)),
                ButtonSegment(
                    value: true,
                    label: Text('Income'),
                    icon: Icon(Icons.south_west)),
              ],
              selected: {_income},
              onSelectionChanged: (s) => setState(() {
                _income = s.first;
                _category =
                    (_income ? incomeCategories : expenseCategories).first.name;
              }),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('amountField'),
              controller: _amount,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              decoration: InputDecoration(
                prefixText: '${widget.currency} ',
                hintText: '0.00',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('noteField'),
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                  labelText: 'Note (optional)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cats
                  .map((c) => ChoiceChip(
                        avatar: Icon(c.icon,
                            size: 18,
                            color: _category == c.name ? Colors.white : c.color),
                        label: Text(c.name),
                        selected: _category == c.name,
                        selectedColor: c.color,
                        labelStyle: TextStyle(
                            color: _category == c.name ? Colors.white : null),
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _category = c.name),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (d != null) setState(() => _date = d);
              },
              icon: const Icon(Icons.event),
              label: Text('${shortDate(_date)}, ${_date.year}'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                  backgroundColor: _income ? _green : Colors.red.shade600,
                  padding: const EdgeInsets.symmetric(vertical: 16)),
              child: Text(_income ? 'Add income' : 'Add expense'),
            ),
          ],
        ),
      ),
    );
  }
}
