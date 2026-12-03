import 'package:dropapk/dropapk.dart';
import 'package:test/test.dart';

void main() {
  group('TunnelService.extractTunnelUrl', () {
    test('extracts localhost.run URL and ignores admin URL', () {
      expect(
        TunnelService.extractTunnelUrl(
          'To set up and manage custom domains go to https://admin.localhost.run/',
        ),
        isNull,
      );
      expect(
        TunnelService.extractTunnelUrl(
          'ba1dfa2cc31717.app.lhr.life tunneled with tls termination, https://ba1dfa2cc31717.app.lhr.life',
        ),
        'https://ba1dfa2cc31717.app.lhr.life',
      );
    });

    test('extracts cloudflared trycloudflare.com URL', () {
      expect(
        TunnelService.extractTunnelUrl(
          '2026-12-03T08:15:00Z INF |  https://quick-test-123.trycloudflare.com  |',
        ),
        'https://quick-test-123.trycloudflare.com',
      );
    });
  });
}
