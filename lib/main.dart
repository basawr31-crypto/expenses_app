import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://fyemglryoqvkvrrbrgnp.supabase.co',
    anonKey: 'sb_publishable_yzYPVMvxr0YkdraUTfxlIw_QhN8Ggmn',
  );
  runApp(const MyApp());
}

final supabase = Supabase.instance.client;

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const ExpensesPage(),
    );
  }
}

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  List<Map<String, dynamic>> expenses = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadExpenses();
  }

  Future<void> loadExpenses() async {
    try {
      final data = await supabase.from('expenses').select().order('id');
      if (!mounted) return;
      setState(() {
        expenses = List<Map<String, dynamic>>.from(data);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e')),
      );
    }
  }

  int get total => expenses.fold(0, (sum, e) => sum + (e['amount'] as int));

  Future<void> deleteExpense(int id) async {
    await supabase.from('expenses').delete().eq('id', id);
    loadExpenses();
  }

  Future<void> openAddPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddExpensePage()),
    );
    loadExpenses();
  }

  void openDetails(Map<String, dynamic> e) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailsPage(expense: e)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('متابعة المصروف')),
      floatingActionButton: FloatingActionButton(
        onPressed: openAddPage,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: ListTile(
              leading: const Icon(Icons.account_balance_wallet),
              title: const Text('مجموع المصاريف'),
              trailing: Text(
                '$total IQD',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : expenses.isEmpty
                ? const Center(child: Text('لا توجد مصاريف'))
                : ListView.builder(
              itemCount: expenses.length,
              itemBuilder: (context, i) {
                final e = expenses[i];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.payments, color: Colors.teal),
                    title: Text('${e['title']}'),
                    subtitle: Text('${e['category'] ?? ''} | ${e['amount']} IQD'),
                    onTap: () => openDetails(e),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => deleteExpense(e['id']),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class AddExpensePage extends StatefulWidget {
  const AddExpensePage({super.key});

  @override
  State<AddExpensePage> createState() => _AddExpensePageState();
}

class _AddExpensePageState extends State<AddExpensePage> {
  final titleCtrl = TextEditingController();
  final amountCtrl = TextEditingController();
  final categoryCtrl = TextEditingController();
  bool saving = false;

  Future<void> save() async {
    final amount = int.tryParse(amountCtrl.text.trim());
    if (titleCtrl.text.trim().isEmpty || amount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتبي الاسم والمبلغ بشكل صحيح')),
      );
      return;
    }
    setState(() => saving = true);
    try {
      await supabase.from('expenses').insert({
        'title': titleCtrl.text.trim(),
        'amount': amount,
        'category': categoryCtrl.text.trim(),
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ بالحفظ: $e')),
      );
    }
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    amountCtrl.dispose();
    categoryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إضافة مصروف')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'الاسم'),
            ),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'المبلغ'),
            ),
            TextField(
              controller: categoryCtrl,
              decoration: const InputDecoration(labelText: 'الفئة (طعام، نقل...)'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: saving ? null : save,
              child: Text(saving ? 'جاري الحفظ...' : 'حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}

class DetailsPage extends StatelessWidget {
  final Map<String, dynamic> expense;
  const DetailsPage({super.key, required this.expense});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل المصروف')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.payments, size: 80, color: Colors.teal),
            Text('${expense['title']}', style: const TextStyle(fontSize: 26)),
            Text('المبلغ: ${expense['amount']} IQD'),
            Text('الفئة: ${expense['category'] ?? ''}'),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('رجوع'),
            ),
          ],
        ),
      ),
    );
  }
}