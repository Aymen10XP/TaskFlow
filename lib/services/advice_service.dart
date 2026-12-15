import 'dart:convert';

import 'package:http/http.dart' as http;

class Advice {
  const Advice({required this.quote, required this.author});

  final String quote;
  final String author;

  factory Advice.fromJson(Object? json) {
    if (json is! Map<String, dynamic> ||
        json['quote'] is! String ||
        (json['quote'] as String).trim().isEmpty ||
        json['author'] is! String) {
      throw const FormatException('Invalid quote');
    }
    return Advice(
      quote: json['quote'] as String,
      author: json['author'] as String,
    );
  }
}

class AdviceService {
  AdviceService({this.client});

  // A supplied client belongs to the caller; the default uses http.get.
  final http.Client? client;

  Future<List<Advice>> fetchAdvice() async {
    final uri = Uri.https('dummyjson.com', '/quotes', {'limit': '12'});
    final response = await (client?.get(uri) ?? http.get(uri)).timeout(
      const Duration(seconds: 12),
    );
    if (response.statusCode != 200) {
      throw const FormatException('Quote service unavailable');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map<String, dynamic> || data['quotes'] is! List) {
      throw const FormatException('Invalid quote response');
    }
    return (data['quotes'] as List).map(Advice.fromJson).toList();
  }
}
