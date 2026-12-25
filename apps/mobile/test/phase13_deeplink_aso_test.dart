import 'package:flutter_test/flutter_test.dart';
import 'package:victorio_abc_mobile/core/services/app_state.dart';

void main() {
  group('Phase 5 Deep-Link & Notification Payload Routing', () {
    test('handleNotificationPayload routes pep_dose, appointment, and qr', () {
      final state = VabcAppState(startAuthenticated: true);
      expect(state.currentTab, 0);

      state.handleNotificationPayload('pep_dose:1');
      expect(state.currentTab, 2);

      state.setTab(0);
      state.handleNotificationPayload('appointment:2');
      expect(state.currentTab, 2);

      state.handleNotificationPayload('qr:pass');
      expect(state.currentTab, 1);

      state.handleNotificationPayload(null);
      expect(state.currentTab, 1);
      state.handleNotificationPayload('   ');
      expect(state.currentTab, 1);
    });

    test('handleDeepLinkUri routes /branches/baliwag, /visits, and /qr', () {
      final state = VabcAppState(startAuthenticated: true);
      state.setSelectedArea('Sta. Maria');
      state.setTab(3);

      state.handleDeepLinkUri(Uri.parse('https://victorioabc.ph/visits'));
      expect(state.currentTab, 2);

      state.handleDeepLinkUri(Uri.parse('https://victorioabc.ph/qr'));
      expect(state.currentTab, 1);

      state.handleDeepLinkUri(
        Uri.parse('https://victorioabc-coral.vercel.app/branches/baliwag'),
      );
      expect(state.currentTab, 0);
      expect(state.selectedArea, 'Baliwag');
    });
  });
}
