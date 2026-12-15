import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/advice_service.dart';

class AdviceScreen extends StatefulWidget {
  const AdviceScreen({this.loadAdvice, super.key});

  final Future<List<Advice>> Function()? loadAdvice;

  @override
  State<AdviceScreen> createState() => _AdviceScreenState();
}

class _AdviceScreenState extends State<AdviceScreen> {
  late final _loadQuotes = widget.loadAdvice ?? AdviceService().fetchAdvice;
  late Future<List<Advice>> _quotes = _loadQuotes();

  void _reload() {
    final request = _loadQuotes();
    setState(() {
      _quotes = request;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.tr('productivityTips')),
      actions: [
        IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
      ],
    ),
    body: FutureBuilder<List<Advice>>(
      future: _quotes,
      builder: (context, snapshot) {
        // FutureBuilder retains old data/errors when the future changes.
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(context.tr('errorGeneric')),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _reload,
                  child: Text(context.tr('retry')),
                ),
              ],
            ),
          );
        }
        final quotes = snapshot.data ?? const <Advice>[];
        if (quotes.isEmpty) return Center(child: Text(context.tr('noAdvice')));
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: quotes.length,
          itemBuilder: (context, index) {
            final item = quotes[index];
            return Card(
              child: ListTile(
                leading: CircleAvatar(child: Text('${index + 1}')),
                title: Text('“${item.quote}”'),
                subtitle: Text(item.author),
              ),
            );
          },
        );
      },
    ),
  );
}
