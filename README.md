# BLMPay Dart / Flutter SDK

> **Use API v2 HMAC.** The API v1 migration deadline was **10 December 2026 at 23:59 EAT**. Do not use the legacy Bearer mode for live integrations.

Official Dart and Flutter SDK for BLMPay API v2.

## Add from GitHub

Until the pub.dev release is published, add the official repository to `pubspec.yaml`:

```yaml
dependencies:
  blmpay:
    git:
      url: https://github.com/blmsoft/blmpay-sdk-flutter.git
      ref: main
```

Then run `flutter pub get` for a Flutter project or `dart pub get` for a Dart backend.

To run this repository’s read-only example from a trusted Dart server or development machine, provide `BLMPAY_API_KEY`, `BLMPAY_API_SECRET`, and `BLMPAY_INTEGRATION_ORIGIN` as runtime environment variables using your server's secret storage, then run `dart run example/main.dart`. The example calls the configured BLMPay API; do not use production credentials for testing.

Example (trusted Dart backend only; never compile merchant credentials into a Flutter client):

```dart
final blmpay = BlmPayClient(
  apiKey: backendApiKey, // loaded from server-side secrets only
  hmacSecret: backendHmacSecret,
  integrationOrigin: 'https://api.example.com',
);

final balance = await blmpay.getBalance();
```

## Domain-bound API keys

When `integrationOrigin` is set, the SDK automatically sends:

```http
X-BLMPay-Origin: https://api.example.com
```

Use the same HTTPS host saved on the API key in BLMPay. A mismatched host may return `403 integration_domain_not_allowed`; a restricted key without an identifiable origin may return `403 integration_origin_required`.

Restricted-domain checks remain active in API v2 as a secondary security layer.

## API v2 signing

API v2 uses HMAC-SHA256 with a timestamp, unique nonce and SHA-256 hash of the exact raw request body. The SDK generates and signs these values automatically.

New and migrated integrations must supply `hmacSecret`; the SDK defaults to v2 and rejects a missing secret before sending a request.

## Important mobile security

Do **not** hard-code a privileged live BLMPay merchant API key in an APK, IPA or public web build. For production customer-facing apps, the recommended architecture is:

1. Flutter app calls your secured backend.
2. Your backend stores the BLMPay API key and HMAC secret.
3. Your backend calls BLMPay and sends the configured `X-BLMPay-Origin` automatically via the SDK.

The BLMPay APK review workflow is an additional integration review layer; it does not make embedded secrets safe.

## API coverage

The SDK covers payments, balance, payment links, invoices, payouts, payout fee quotes, supported banks, recipient lookup, webhooks and USDT.

OpenAPI: https://github.com/blmsoft/blmpay-openapi
MCP: https://github.com/blmsoft/blmpay-mcp

MIT License. Powered by BLMSoft.

## Static and Dynamic Outbound IP (API v2)

Choose Static Outbound IP for a fixed server IP, or Dynamic Outbound IP for serverless backends such as Supabase Edge Functions and Lovable integrations. Dynamic access must be enabled by BLMPay administration and individually approved by a Super Admin. It requires an approved HTTPS integration origin and HMAC credentials. For payment collection, request the `collection:read` and `collection:create` scopes as needed. Dynamic keys do not allow payouts, recipient lookup, USDT withdrawals, or account-wide webhook management. For USDT deposits, verify the scopes actually approved on your key before integrating. Withdraw funds through the BLMPay dashboard. Never put the HMAC secret in frontend code, an APK or IPA. The API server enforces these restrictions; an SDK cannot grant additional scopes.

Send `Authorization: BLMPay-HMAC <public_key>` and the timestamp, nonce, signature and configured X-BLMPay-Origin headers over HTTPS. Do not follow redirects for signed requests: sign the exact transmitted path, query and raw UTF-8 body. If hmac_required occurs despite sending Authorization, check reverse proxy / Apache / PHP header forwarding; never switch to Bearer or disable TLS verification to work around it.
