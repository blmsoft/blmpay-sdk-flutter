import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../example/main.dart';

void check(bool condition, String description) {
  if (!condition) throw StateError(description);
}

Future<void> main() async {
  const env = {
    'BLMPAY_API_KEY': 'test-public-key',
    'BLMPAY_API_SECRET': 'test-hmac-secret',
    'BLMPAY_INTEGRATION_ORIGIN': 'https://backend.example.com',
  };
  var callCount = 0;
  final transport = MockClient((request) async {
    callCount++;
    final headers = {
      for (final entry in request.headers.entries)
        entry.key.toLowerCase(): entry.value,
    };
    check(request.method == 'GET', 'Balance must use GET.');
    check(request.url.path == '/api/v2/balance', 'Expected v2 balance URL.');
    check(!request.followRedirects, 'Signed requests must not follow redirects.');
    check(headers['authorization'] == 'BLMPay-HMAC test-public-key',
        'Expected v2 authorization.');
    check(headers['x-blmpay-origin'] == env['BLMPAY_INTEGRATION_ORIGIN'],
        'Expected configured integration origin.');
    final timestamp = headers['x-blmpay-timestamp'];
    final nonce = headers['x-blmpay-nonce'];
    check(timestamp != null && int.tryParse(timestamp) != null,
        'Expected a Unix timestamp.');
    check(nonce != null && nonce.isNotEmpty, 'Expected a nonce.');
    final bodyHash = sha256.convert(request.bodyBytes).toString();
    final canonical = 'GET\n/api/v2/balance\n$timestamp\n$nonce\n$bodyHash';
    final expected = Hmac(sha256, utf8.encode(env['BLMPAY_API_SECRET']!))
        .convert(utf8.encode(canonical))
        .toString();
    check(headers['x-blmpay-signature'] == expected, 'Invalid HMAC signature.');
    return http.Response('{"success":true}', 200);
  });

  final incompleteEnv = Map<String, String>.of(env)..remove('BLMPAY_API_SECRET');
  try {
    clientFromEnvironment(incompleteEnv, httpClient: transport);
    throw StateError('Missing secret must fail fast.');
  } on ArgumentError catch (error) {
    check(error.message.toString().contains('BLMPAY_API_SECRET'),
        'Missing-secret error should identify the correct variable.');
  }
  check(callCount == 0, 'Missing secret must not make an HTTP call.');

  final client = clientFromEnvironment(env, httpClient: transport);
  try {
    final result = await client.getBalance();
    check(result['success'] == true, 'Expected decoded API response.');
    check(callCount == 1, 'Expected one mocked balance request.');
  } finally {
    client.close();
  }
}
