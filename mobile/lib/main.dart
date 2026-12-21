import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const base =
    String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:3000/api');
void main() => runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'BrewFlow',
    theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff795548)),
        scaffoldBackgroundColor: const Color(0xfff8f5f0)),
    home: const Home()));
Future<dynamic> api(String path,
    {String method = 'GET', Map<String, dynamic>? body}) async {
  final req = http.Request(method, Uri.parse('$base/$path'));
  req.headers['Content-Type'] = 'application/json';
  if (body != null) req.body = jsonEncode(body);
  final r = await http.Response.fromStream(
      await req.send().timeout(const Duration(seconds: 10)));
  final data = jsonDecode(r.body);
  if (r.statusCode >= 400) throw Exception(data['error'] ?? 'Request failed');
  return data;
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _Home();
}

class _Home extends State<Home> {
  int tab = 0;
  bool busy = true;
  String? error;
  Map dash = {};
  List categories = [], products = [], orders = [];
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final a = await Future.wait([
        api('dashboard'),
        api('categories'),
        api('products'),
        api('orders')
      ]);
      if (!mounted) return;
      setState(() {
        dash = a[0];
        categories = a[1];
        products = a[2];
        orders = a[3];
      });
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save(String path, String method,
      [Map<String, dynamic>? body]) async {
    try {
      await api(path, method: method, body: body);
      await load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> remove(String table, Map row) async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) =>
            AlertDialog(title: const Text('Delete record?'), actions: [
              TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: const Text('Cancel')),
              FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('Delete'))
            ]));
    if (ok == true) await save('$table/${row['id']}', 'DELETE');
  }

  Future<void> edit(String table, [Map? row]) async {
    final name = TextEditingController(text: row?['name']?.toString() ?? '');
    final price = TextEditingController(text: row?['price']?.toString() ?? '');
    final desc =
        TextEditingController(text: row?['description']?.toString() ?? '');
    final qty = TextEditingController(text: '1');
    final options = table == 'products' ? categories : products;
    int? selected = table == 'products' ? (row?['category_id'] as int?) : null;
    selected ??= options.isEmpty ? null : options.first['id'] as int;
    String status = row?['status'] ?? 'Pending';
    String? warning;
    final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (c) => StatefulBuilder(
            builder: (c, update) => AlertDialog(
                    title: Text(row == null ? 'Add $table' : 'Edit $table'),
                    content: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      if (table != 'orders')
                        TextField(
                            controller: name,
                            decoration:
                                const InputDecoration(labelText: 'Name')),
                      if (table == 'products' ||
                          (table == 'orders' && row == null))
                        DropdownButtonFormField<int>(
                            initialValue: selected,
                            items: options
                                .map<DropdownMenuItem<int>>((x) =>
                                    DropdownMenuItem(
                                        value: x['id'], child: Text(x['name'])))
                                .toList(),
                            onChanged: (v) => update(() => selected = v),
                            decoration: InputDecoration(
                                labelText: table == 'products'
                                    ? 'Category'
                                    : 'Product')),
                      if (table == 'products') ...[
                        TextField(
                            controller: price,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Price (USD)')),
                        TextField(
                            controller: desc,
                            decoration:
                                const InputDecoration(labelText: 'Description'))
                      ],
                      if (table == 'orders' && row == null)
                        TextField(
                            controller: qty,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Quantity')),
                      if (table == 'orders')
                        DropdownButtonFormField<String>(
                            initialValue: status,
                            items: ['Pending', 'Preparing', 'Completed']
                                .map((s) =>
                                    DropdownMenuItem(value: s, child: Text(s)))
                                .toList(),
                            onChanged: (v) => update(() => status = v!)),
                      if (warning != null)
                        Text(warning!,
                            style: const TextStyle(color: Colors.red))
                    ])),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () {
                            Map<String, dynamic> b = {};
                            if (table != 'orders') {
                              if (name.text.trim().isEmpty) {
                                update(() => warning = 'Enter a name');
                                return;
                              }
                              b['name'] = name.text.trim();
                            }
                            if (table == 'products') {
                              final p = double.tryParse(price.text);
                              if (selected == null || p == null || p <= 0) {
                                update(() => warning =
                                    'Choose category and valid price');
                                return;
                              }
                              b.addAll({
                                'category_id': selected,
                                'price': p,
                                'description': desc.text
                              });
                            }
                            if (table == 'orders') {
                              b['status'] = status;
                              if (row == null) {
                                final q = int.tryParse(qty.text);
                                if (selected == null || q == null || q < 1) {
                                  update(() =>
                                      warning = 'Choose product and quantity');
                                  return;
                                }
                                b.addAll(
                                    {'product_id': selected, 'quantity': q});
                              }
                            }
                            Navigator.pop(c, b);
                          },
                          child: const Text('Save'))
                    ])));
    name.dispose();
    price.dispose();
    desc.dispose();
    qty.dispose();
    if (result != null) {
      await save(row == null ? table : '$table/${row['id']}',
          row == null ? 'POST' : 'PUT', result);
    }
  }

  Widget stat(String label, dynamic value, IconData icon) => Card(
      child: ListTile(
          leading: Icon(icon, size: 32),
          title: Text(label),
          subtitle: Text('$value',
              style:
                  const TextStyle(fontSize: 28, fontWeight: FontWeight.bold))));
  @override
  Widget build(BuildContext context) {
    final table = ['', 'products', 'categories', 'orders'][tab];
    final rows = tab == 1
        ? products
        : tab == 2
            ? categories
            : orders;
    return Scaffold(
        appBar: AppBar(
            title: const Text('BrewFlow  /  Cafe manager'),
            actions: [
              IconButton(onPressed: load, icon: const Icon(Icons.refresh))
            ]),
        body: busy
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(
                    child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('Connection failed. $error')))
                : tab == 0
                    ? ListView(padding: const EdgeInsets.all(16), children: [
                        Text('Today at your cafe',
                            style: Theme.of(context).textTheme.headlineMedium),
                        const SizedBox(height: 12),
                        stat('Menu products', dash['products'], Icons.coffee),
                        stat(
                            'Orders today', dash['orders'], Icons.receipt_long),
                        stat('Completed sales today', '\$${dash['revenue']}',
                            Icons.payments),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                            onPressed: () => edit('orders'),
                            icon: const Icon(Icons.add),
                            label: const Text('New order'))
                      ])
                    : rows.isEmpty
                        ? const Center(
                            child: Text('No records yet. Tap + to add.'))
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: rows.length,
                            itemBuilder: (c, i) {
                              final Map r = rows[i];
                              return Card(
                                  child: ListTile(
                                      leading: Icon(tab == 1
                                          ? Icons.local_cafe
                                          : tab == 2
                                              ? Icons.category
                                              : Icons.receipt),
                                      title: Text(
                                          '${r['name'] ?? r['product_name']}'),
                                      subtitle: Text(tab == 1
                                          ? '\$${r['price']}  ${r['description'] ?? ''}'
                                          : tab == 3
                                              ? '${r['quantity']} item(s)  â€¢  \$${r['total_price']}  â€¢  ${r['status']}'
                                              : 'Category #${r['id']}'),
                                      onTap: () => edit(table, r),
                                      trailing: IconButton(
                                          icon:
                                              const Icon(Icons.delete_outline),
                                          onPressed: () => remove(table, r))));
                            }),
        floatingActionButton: tab == 0
            ? null
            : FloatingActionButton(
                onPressed: () => edit(table), child: const Icon(Icons.add)),
        bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.dashboard), label: 'Home'),
              NavigationDestination(
                  icon: Icon(Icons.coffee), label: 'Products'),
              NavigationDestination(
                  icon: Icon(Icons.category), label: 'Categories'),
              NavigationDestination(
                  icon: Icon(Icons.receipt_long), label: 'Orders')
            ]));
  }
}
