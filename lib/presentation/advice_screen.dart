import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../l10n/app_strings.dart';

class AdviceScreen extends StatefulWidget {
  const AdviceScreen({super.key});

  @override
  State<AdviceScreen> createState() => _AdviceScreenState();
}

class _AdviceScreenState extends State<AdviceScreen> {
  late Future<List<Map<String, dynamic>>> _quotes = _loadQuotes();

  Future<List<Map<String, dynamic>>> _loadQuotes() async {
    final response = await http
        .get(Uri.https('dummyjson.com', '/quotes', {'limit': '12'}))
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw const FormatException('Quote service unavailable');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return (data['quotes'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
  }

  void _reload() => setState(() => _quotes = _loadQuotes());

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.tr('productivityTips')),
      actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))],
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _quotes,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(context.tr('errorGeneric')),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: _reload, child: Text(context.tr('retry'))),
              ],
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final quotes = snapshot.data!;
        if (quotes.isEmpty) return Center(child: Text(context.tr('noAdvice')));
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: quotes.length,
          itemBuilder: (context, index) {
            final item = quotes[index];
            return Card(
              child: ListTile(
                leading: CircleAvatar(child: Text('${index + 1}')),
                title: Text('“${item['quote']}”'),
                subtitle: Text(item['author']?.toString() ?? ''),
              ),
            );
          },
        );
      },
    ),
  );
}
