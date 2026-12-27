import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/features/workbench/infrastructure/bridge/shengyu_js_bridge_protocol.dart';

void main() {
  group('ShengyuJsBridgeRegistry', () {
    test('allows exact and wildcard whitelisted origins and authorized methods', () async {
      final registry = ShengyuJsBridgeRegistry();
      registry.register(
        ShengyuJsBridgeMethods.uiSetTitle,
        (req) async => JsBridgeResponse.ok(req.callId, {'title': req.params['title']}),
      );

      final okExact = await registry.dispatch(
        const JsBridgeRequest(
          callId: 'c1',
          method: ShengyuJsBridgeMethods.uiSetTitle,
          params: {'title': '报销单'},
          origin: 'https://app.shengyukj.top',
        ),
        domainWhitelist: const ['app.shengyukj.top'],
        authorizedMethods: const [ShengyuJsBridgeMethods.uiSetTitle],
      );
      expect(okExact.code, 0);

      final okWildcard = await registry.dispatch(
        const JsBridgeRequest(
          callId: 'c2',
          method: ShengyuJsBridgeMethods.uiSetTitle,
          origin: 'https://crm.shengyukj.top',
        ),
        domainWhitelist: const ['*.shengyukj.top'],
        authorizedMethods: const [ShengyuJsBridgeMethods.uiSetTitle],
      );
      expect(okWildcard.code, 0);
    });

    test('denies non-whitelisted origin and unauthorized method', () async {
      final registry = ShengyuJsBridgeRegistry();

      final deniedOrigin = await registry.dispatch(
        const JsBridgeRequest(
          callId: 'c3',
          method: ShengyuJsBridgeMethods.authGetAuthCode,
          origin: 'https://evil.example.com',
        ),
        domainWhitelist: const ['*.shengyukj.top'],
        authorizedMethods: const [ShengyuJsBridgeMethods.authGetAuthCode],
      );
      expect(deniedOrigin.code, 403);

      final deniedMethod = await registry.dispatch(
        const JsBridgeRequest(
          callId: 'c4',
          method: ShengyuJsBridgeMethods.deviceScanQrCode,
          origin: 'https://crm.shengyukj.top',
        ),
        domainWhitelist: const ['*.shengyukj.top'],
        authorizedMethods: const [ShengyuJsBridgeMethods.uiSetTitle],
      );
      expect(deniedMethod.code, 403);
    });
  });
}
