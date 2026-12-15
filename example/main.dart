import 'dart:io';

import 'package:blmpay/blmpay.dart';
import 'package:http/http.dart' as http;

String _requiredEnvironment(Map<String, String> environment, String name) {
  final value = environment[name]?.trim();
  if (value == null || value.isEmpty) {
    throw ArgumentError('Set $name in the trusted backend environment.');
  }
  return value;
}

/// Use only on a trusted Dart backend. Never bundle these values in Flutter.
BlmPayClient clientFromEnvironment(
  Map<String, String> environment, {
  http.Client? httpClient,
}) {
  return BlmPayClient(
    apiKey: _requiredEnvironment(environment, 'BLMPAY_API_KEY'),
    hmacSecret: _requiredEnvironment(environment, 'BLMPAY_API_SECRET'),
    integrationOrigin: _requiredEnvironment(
      environment,
      'BLMPAY_INTEGRATION_ORIGIN',
    ),
    httpClient: httpClient,
  );
}

Future<void> main() async {
  final blmpay = clientFromEnvironment(Platform.environment);
  try {
    final balance = await blmpay.getBalance();
    stdout.writeln(balance);
  } finally {
    blmpay.close();
  }
}
