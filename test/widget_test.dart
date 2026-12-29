import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:vibranza_staff_app/app.dart';
import 'package:vibranza_staff_app/core/config/app_config.dart';
import 'package:vibranza_staff_app/core/network/api_client.dart';
import 'package:vibranza_staff_app/core/storage/token_storage.dart';

class MemoryTokenStorage implements TokenStorage {
  String? token;
  String? themeMode;

  @override
  Future<void> deleteToken() async => token = null;

  @override
  Future<String?> readThemeMode() async => themeMode;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeThemeMode(String mode) async => themeMode = mode;

  @override
  Future<void> writeToken(String token) async => this.token = token;
}

Map<String, dynamic> _sampleEventJson({
  required int id,
  required String name,
  required int day,
  bool allowsSpot = true,
  double? fee = 100,
}) {
  return {
    'id': id,
    'slug': 'event-$id',
    'event_name': name,
    'title': name,
    'day': day,
    'event_date': day == 1 ? '2027-01-15' : '2027-01-16',
    'date_display': day == 1 ? '15 Jan 2027' : '16 Jan 2027',
    'time': '10:00 AM',
    'venue': 'Main Auditorium',
    'category': 'TECHNICAL',
    'program_group': day == 1 ? 'inter_school' : 'inter_collegiate',
    'audience_mode': day == 1 ? 'SCHOOL' : 'COLLEGE',
    'participation_type': 'INDIVIDUAL',
    'registration_mode': 'SOLO',
    'min_team_size': 1,
    'max_team_size': 1,
    'is_fixed_team_size': true,
    'registration_fee': fee,
    'fee_note': fee == 0 ? 'Free Entry' : '',
    'is_visible': true,
    'is_registration_open': true,
    'is_spot_registration_only': false,
    'spot_registration': allowsSpot ? 'Available' : 'Not available',
    'allows_spot_registration': allowsSpot,
    'payment_required': day == 2,
    'registration_count': 10,
    'checked_in_count': 4,
  };
}

Widget _stubScanner(BuildContext context, void Function(String rawValue) onDetect) {
  return SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Stub QR Camera'),
          const SizedBox(height: 12),
          ElevatedButton(
            key: const Key('stub_emit_qr_valid'),
            onPressed: () => onDetect('valid-qr-token'),
            child: const Text('Emit Valid QR'),
          ),
          ElevatedButton(
            key: const Key('stub_emit_qr_already'),
            onPressed: () => onDetect('already-qr-token'),
            child: const Text('Emit Already QR'),
          ),
          ElevatedButton(
            key: const Key('stub_emit_qr_invalid'),
            onPressed: () => onDetect('bad-qr-token'),
            child: const Text('Emit Invalid QR'),
          ),
          ElevatedButton(
            key: const Key('stub_emit_kitchen_free'),
            onPressed: () => onDetect('kitchen-free-qr'),
            child: const Text('Emit Kitchen Free'),
          ),
          ElevatedButton(
            key: const Key('stub_emit_kitchen_paid'),
            onPressed: () => onDetect('kitchen-paid-qr'),
            child: const Text('Emit Kitchen Paid'),
          ),
          ElevatedButton(
            key: const Key('stub_emit_kitchen_ineligible'),
            onPressed: () => onDetect('kitchen-ineligible-qr'),
            child: const Text('Emit Kitchen Ineligible'),
          ),
          ElevatedButton(
            key: const Key('stub_emit_kitchen_claimed'),
            onPressed: () => onDetect('kitchen-claimed-qr'),
            child: const Text('Emit Kitchen Claimed'),
          ),
        ],
      ),
    ),
  );
}

http.Response _jsonResp(Map<String, dynamic> body, [int statusCode = 200]) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    statusCode,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  testWidgets(
      'Login, permission-gated dashboard, event dropdown, QR states, and automatic spot registration',
      (WidgetTester tester) async {
    final storage = MemoryTokenStorage();
    var spotSubmitted = false;

    final mockHttp = MockClient((request) async {
      final path = request.url.path;
      final body = request.body.isNotEmpty
          ? jsonDecode(request.body) as Map<String, dynamic>
          : <String, dynamic>{};

      if (path.endsWith('/staff-app/auth/login/')) {
        if (body['password'] != 'secret123') {
          return http.Response(
            jsonEncode({'detail': 'Invalid group username or password.'}),
            401,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'token': 'group-token-123',
            'group': {
              'id': 7,
              'name': 'Stage Desk A',
              'username': 'stage_a',
              'can_day1_kitchen': false,
              'can_day2_kitchen': false,
              'can_kitchen_duty': false,
              'is_active': true,
              'assigned_events': [
                _sampleEventJson(id: 23, name: 'Project Victor', day: 2, allowsSpot: true),
                _sampleEventJson(id: 24, name: 'Spider Sense Improv', day: 2, allowsSpot: false),
              ],
            },
          }),
          200,
        );
      }

      if (path.endsWith('/staff-app/events/')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'events': [
              _sampleEventJson(id: 23, name: 'Project Victor', day: 2, allowsSpot: true),
              _sampleEventJson(id: 24, name: 'Spider Sense Improv', day: 2, allowsSpot: false),
            ],
          }),
          200,
        );
      }

      if (path.endsWith('/staff-app/attendance/scan/')) {
        final qr = body['qr_payload'];
        if (qr == 'valid-qr-token') {
          return http.Response(
            jsonEncode({
              'success': true,
              'status': 'valid',
              'message': 'Attendance marked successfully',
              'participant': {
                'name': 'Asha Nair',
                'ticket_id': 'VB27-E23-11223344',
                'institution_name': 'Christ College',
              },
              'event': {'id': 23, 'name': 'Project Victor'},
              'checked_in_at': '2027-01-16T10:15:00+05:30',
            }),
            200,
          );
        }
        if (qr == 'already-qr-token') {
          return http.Response(
            jsonEncode({
              'success': false,
              'status': 'already_checked_in',
              'message': 'Participant has already checked in.',
              'participant': {
                'name': 'Rahul K',
                'ticket_id': 'VB27-E23-99887766',
              },
              'checked_in_at': '2027-01-16T09:45:00+05:30',
              'checked_in_by': 'Stage Desk A',
            }),
            409,
          );
        }
        return http.Response(
          jsonEncode({
            'success': false,
            'status': 'invalid',
            'reason': 'unpaid_registration',
            'message': 'Payment is not verified for this ticket.',
            'participant': {
              'name': 'Unpaid Student',
              'ticket_id': 'VB27-E23-00001111',
            },
          }),
          400,
        );
      }

      if (path.endsWith('/staff-app/spot-registration/')) {
        spotSubmitted = true;
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Spot registration completed & attendance marked',
            'calculated_fee': '100.00',
            'payment_status': 'SPOT_PAID',
            'attendance_status': 'PRESENT',
            'email_sent': true,
            'email_message': 'Ticket confirmed',
            'registration': {
              'ticket_id': 'VB27-E23-SPOT001',
              'leader_name': body['full_name'],
              'payment_status': 'SPOT_PAID',
              'attendance_status': 'PRESENT',
              'event': {'title': 'Project Victor'},
            },
          }),
          201,
        );
      }

      return http.Response('{}', 404);
    });

    final apiClient = ApiClient(
      httpClient: mockHttp,
      baseUrl: 'https://test.vibranza.local/api',
    );
    await tester.pumpWidget(
      VibranzaStaffApp.createDefault(
        apiClient: apiClient,
        tokenStorage: storage,
        scannerBuilder: _stubScanner,
      ),
    );
    await tester.pumpAndSettle();

    // 0. Gear settings button must not exist on LoginScreen
    expect(find.byIcon(Icons.settings_outlined), findsNothing);

    // 1. Invalid login displays clear error
    await tester.enterText(find.byKey(const Key('login_username_field')), 'stage_a');
    await tester.enterText(find.byKey(const Key('login_password_field')), 'wrong');
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();
    expect(find.text('Invalid group username or password.'), findsOneWidget);
    expect(storage.token, isNull);

    // 2. Valid login with Event Duty (no kitchen flags)
    await tester.enterText(find.byKey(const Key('login_password_field')), 'secret123');
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(storage.token, 'group-token-123');
    expect(find.text('Stage Desk A'), findsWidgets);
    expect(find.byKey(const Key('module_event_duty')), findsOneWidget);
    expect(find.byKey(const Key('module_kitchen_duty')), findsNothing);

    // 3. Open Event Duty -> Spot Registration appears automatically for enabled event
    await tester.tap(find.byKey(const Key('module_event_duty')));
    await tester.pumpAndSettle();
    expect(find.text('Project Victor'), findsWidgets);
    expect(find.byKey(const Key('open_spot_registration_button')), findsOneWidget);

    // Switch to Spider Sense Improv (allowsSpot=false) -> Spot Registration hidden
    await tester.tap(find.byKey(const Key('assigned_event_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Spider Sense Improv').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('open_spot_registration_button')), findsNothing);
    expect(find.text('Spot registration is disabled or closed for this event.'), findsOneWidget);

    // Switch back to Project Victor
    await tester.tap(find.byKey(const Key('assigned_event_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Project Victor').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('open_spot_registration_button')), findsOneWidget);

    // 4. Scan Valid QR -> Green VALID result screen
    await tester.tap(find.byKey(const Key('scan_qr_attendance_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stub_emit_qr_valid')));
    await tester.pumpAndSettle();

    expect(find.text('VALID'), findsOneWidget);
    expect(find.text('Attendance Confirmed'), findsOneWidget);
    expect(find.text('Asha Nair'), findsOneWidget);
    expect(find.text('VB27-E23-11223344'), findsOneWidget);

    // 5. Tap Scan Next QR -> emits Already Checked In QR
    await tester.tap(find.byKey(const Key('scan_next_qr_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stub_emit_qr_already')));
    await tester.pumpAndSettle();

    expect(find.text('ALREADY CHECKED IN'), findsOneWidget);
    expect(find.text('Rahul K'), findsOneWidget);

    // 6. Tap Scan Next QR -> emits Invalid/Unpaid QR
    await tester.tap(find.byKey(const Key('scan_next_qr_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stub_emit_qr_invalid')));
    await tester.pumpAndSettle();

    expect(find.text('INVALID'), findsOneWidget);
    expect(find.text('Payment is not verified for this ticket.'), findsOneWidget);

    await tester.tap(find.text('Back to Event'));
    await tester.pumpAndSettle();

    // 7. Spot Registration flow -> verifies automatic PRESENT badge
    await tester.tap(find.byKey(const Key('open_spot_registration_button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Full Name *'), 'Diya Spot');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email Address *'), 'diya@col.edu');
    await tester.enterText(find.widgetWithText(TextFormField, 'WhatsApp Number *'), '9876543210');
    await tester.enterText(find.widgetWithText(TextFormField, 'College Name *'), 'Christ College');
    await tester.enterText(find.widgetWithText(TextFormField, 'Course / Department *'), 'BCA');
    await tester.tap(find.text('Year / Semester *'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2nd Year').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('submit_spot_registration_button')));
    await tester.tap(find.byKey(const Key('submit_spot_registration_button')));
    await tester.pumpAndSettle();

    expect(spotSubmitted, isTrue);
    expect(find.text('VB27-E23-SPOT001'), findsOneWidget);
    expect(find.text('ATTENDANCE: PRESENT'), findsOneWidget);
  });

  testWidgets(
      'Dynamic Day 2-only Kitchen UI, eligibility states, Confirm Meal Given, duplicate claim, and 401 expiry',
      (WidgetTester tester) async {
    final storage = MemoryTokenStorage()..token = 'kitchen-token';
    var mealClaimed = false;
    var expireNextRequest = false;

    final mockHttp = MockClient((request) async {
      if (expireNextRequest) {
        return _jsonResp(
          {'detail': 'Session token expired. Please sign in again.'},
          401,
        );
      }
      final path = request.url.path;
      final body = request.body.isNotEmpty
          ? jsonDecode(request.body) as Map<String, dynamic>
          : <String, dynamic>{};

      if (path.endsWith('/staff-app/auth/me/')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'group': {
              'id': 8,
              'name': 'Kitchen Crew Day 2',
              'username': 'kitchen_d2',
              'can_day1_kitchen': false,
              'can_day2_kitchen': true,
              'can_kitchen_duty': true,
              'is_active': true,
              'assigned_events': [],
            },
          }),
          200,
        );
      }

      if (path.endsWith('/staff-app/kitchen/config/')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'config': {
              'can_day1_kitchen': false,
              'can_day2_kitchen': true,
              'day1_school_entry_fee': '100.00',
              'day1_school_meal_policy': 'PAID_ONLY',
              'day2_free_meal_min_competitions': 2,
              'day2_free_concert_min_competitions': 3,
              'day2_paid_meal_allowed_for_below_threshold': true,
              'days': [
                {
                  'day': 2,
                  'title': 'Day 2 – College Festival',
                  'date': '2027-01-16',
                  'level': 'COLLEGE',
                },
              ],
            },
          }),
          200,
        );
      }

      if (path.endsWith('/staff-app/kitchen/validate/')) {
        expect(body['day'], 2);
        expect(body.containsKey('member_index'), isFalse);
        final qr = body['qr_payload'];
        if (qr == 'kitchen-free-qr') {
          return _jsonResp({
            'success': true,
            'status': mealClaimed ? 'already_claimed' : 'free_meal',
            'message': mealClaimed
                ? 'Day 2 meal has already been claimed.'
                : 'Eligible for FREE food coupon & FREE concert entry.',
            'day': body['day'],
            'day_label': 'Day 2 – College Festival',
            'festival_level': 'COLLEGE',
            'ticket_id': 'VB27-E23-FREE1',
            'event_name': 'Project Victor',
            'participant': {
              'id': 1,
              'name': 'Neha Menon',
              'institution_name': 'Christ College',
              'ticket_id': 'VB27-E23-FREE1',
            },
            'competition_count': 3,
            'competitions': [
              {'event_id': 23, 'event_name': 'Project Victor', 'ticket_id': 'VB27-E23-FREE1'},
            ],
            'free_food_coupon': true,
            'free_concert_entry': true,
            'can_confirm': !mealClaimed,
            'already_claimed': mealClaimed,
            'claimed_at': mealClaimed ? '2027-01-16T13:05:00+05:30' : null,
            'claimed_by_group': mealClaimed ? 'Kitchen Crew Day 2' : null,
          });
        }
        if (qr == 'kitchen-paid-qr') {
          return _jsonResp({
            'success': true,
            'status': 'paid_meal',
            'message': 'Paid Meal — Concert-only registration does not qualify for free food.',
            'day': body['day'],
            'day_label': 'Day 2 – College Festival',
            'festival_level': 'COLLEGE',
            'ticket_id': 'VB27-E40-CONCERT',
            'participant': {
              'name': 'Paid Student',
              'ticket_id': 'VB27-E40-CONCERT',
            },
            'competition_count': 0,
            'free_food_coupon': false,
            'free_concert_entry': false,
            'can_confirm': false,
            'already_claimed': false,
          });
        }
        if (qr == 'kitchen-ineligible-qr') {
          return _jsonResp({
            'success': true,
            'status': 'not_eligible',
            'message': 'Day 2 Kitchen Duty applies only to College-level participants.',
            'day': body['day'],
            'day_label': 'Day 2 – College Festival',
            'festival_level': 'SCHOOL',
            'ticket_id': 'VB27-E15-SCH1',
            'participant': {
              'name': 'School Kid',
              'ticket_id': 'VB27-E15-SCH1',
            },
            'can_confirm': false,
          });
        }
        return _jsonResp({
          'success': false,
          'status': 'already_claimed',
          'message': 'Day 2 meal has already been claimed.',
          'day': body['day'],
          'day_label': 'Day 2 – College Festival',
          'ticket_id': 'VB27-E23-DUP1',
          'participant': {
            'name': 'Duplicate Diner',
            'ticket_id': 'VB27-E23-DUP1',
          },
          'already_claimed': true,
          'claimed_at': '2027-01-16T12:30:00+05:30',
          'claimed_by_group': 'Kitchen Crew Day 2',
        }, 409);
      }

      if (path.endsWith('/staff-app/kitchen/confirm-meal/')) {
        if (mealClaimed) {
          return _jsonResp({
            'success': false,
            'status': 'already_claimed',
            'message': 'Day 2 meal has already been claimed.',
            'day': body['day'],
            'day_label': 'Day 2 – College Festival',
            'ticket_id': 'VB27-E23-FREE1',
            'participant': {'name': 'Neha Menon', 'ticket_id': 'VB27-E23-FREE1'},
            'already_claimed': true,
            'claimed_at': '2027-01-16T13:05:00+05:30',
            'claimed_by_group': 'Kitchen Crew Day 2',
          }, 409);
        }
        mealClaimed = true;
        return _jsonResp({
          'success': true,
          'status': 'claimed',
          'message': 'Day 2 meal confirmed for Neha Menon.',
          'day': body['day'],
          'day_label': 'Day 2 – College Festival',
          'festival_level': 'COLLEGE',
          'ticket_id': 'VB27-E23-FREE1',
          'participant': {
            'name': 'Neha Menon',
            'ticket_id': 'VB27-E23-FREE1',
          },
          'competition_count': 3,
          'free_food_coupon': true,
          'free_concert_entry': true,
          'can_confirm': false,
          'already_claimed': true,
          'claimed_at': '2027-01-16T13:05:00+05:30',
          'claimed_by_group': 'Kitchen Crew Day 2',
        });
      }

      return http.Response('{}', 404);
    });

    final apiClient = ApiClient(
      httpClient: mockHttp,
      baseUrl: 'https://test.vibranza.local/api',
    );
    await tester.pumpWidget(
      VibranzaStaffApp.createDefault(
        apiClient: apiClient,
        tokenStorage: storage,
        scannerBuilder: _stubScanner,
      ),
    );
    await tester.pumpAndSettle();

    // Auto-restores session with Kitchen Duty Day 2 ONLY
    expect(find.byKey(const Key('module_kitchen_duty')), findsOneWidget);
    expect(find.byKey(const Key('module_event_duty')), findsNothing);
    expect(find.text('DAY 2 • COLLEGE'), findsOneWidget);

    await tester.tap(find.byKey(const Key('module_kitchen_duty')));
    await tester.pumpAndSettle();

    // Day 2 UI is dynamically shown without Day 1 card or day selector
    expect(find.text('Day 2 Kitchen Duty'), findsOneWidget);
    expect(find.byKey(const Key('kitchen_day_1_card')), findsNothing);
    expect(find.byKey(const Key('kitchen_day_2_card')), findsOneWidget);
    expect(find.text('SCAN TICKET (DAY 2)'), findsOneWidget);

    // 1. Free Meal -> no team switcher -> Confirm Meal Given -> claimed
    await tester.tap(find.byKey(const Key('scan_kitchen_ticket_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stub_emit_kitchen_free')));
    await tester.pumpAndSettle();

    expect(find.text('TEAM PASS — SELECT MEMBER'), findsNothing);
    expect(find.text('FREE MEAL'), findsOneWidget);
    expect(find.text('Neha Menon'), findsOneWidget);
    expect(find.byKey(const Key('confirm_meal_given_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirm_meal_given_button')));
    await tester.pumpAndSettle();
    expect(find.text('MEAL GIVEN'), findsOneWidget);
    expect(find.byKey(const Key('confirm_meal_given_button')), findsNothing);

    // 2. Paid Meal -> NO Confirm Meal Given button
    await tester.tap(find.byKey(const Key('kitchen_scan_next_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stub_emit_kitchen_paid')));
    await tester.pumpAndSettle();
    expect(find.text('PAID MEAL'), findsOneWidget);
    expect(find.byKey(const Key('confirm_meal_given_button')), findsNothing);

    // 3. Not Eligible
    await tester.tap(find.byKey(const Key('kitchen_scan_next_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stub_emit_kitchen_ineligible')));
    await tester.pumpAndSettle();
    expect(find.text('NOT ELIGIBLE'), findsOneWidget);

    // 4. Already Claimed
    await tester.tap(find.byKey(const Key('kitchen_scan_next_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stub_emit_kitchen_claimed')));
    await tester.pumpAndSettle();
    expect(find.text('ALREADY CLAIMED'), findsOneWidget);
    expect(find.text('Duplicate Diner'), findsOneWidget);

    // 5. Token expiration (401) returns cleanly to LoginScreen
    expireNextRequest = true;
    await tester.tap(find.byKey(const Key('kitchen_scan_next_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stub_emit_kitchen_free')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    expect(storage.token, isNull);
  });

  testWidgets('Dynamic Day 1-only Kitchen UI hides Day 2 card and targets Day 1',
      (WidgetTester tester) async {
    final storage = MemoryTokenStorage()..token = 'kitchen-d1-token';
    final mockHttp = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/staff-app/auth/me/')) {
        return _jsonResp({
          'success': true,
          'group': {
            'id': 9,
            'name': 'Kitchen Crew Day 1',
            'username': 'kitchen_d1',
            'can_day1_kitchen': true,
            'can_day2_kitchen': false,
            'can_kitchen_duty': true,
            'is_active': true,
            'assigned_events': [],
          },
        });
      }
      if (path.endsWith('/staff-app/kitchen/config/')) {
        return _jsonResp({
          'success': true,
          'config': {
            'can_day1_kitchen': true,
            'can_day2_kitchen': false,
            'day1_school_entry_fee': '100.00',
            'day1_school_meal_policy': 'FREE_FOR_VERIFIED_ENTRY',
            'day2_free_meal_min_competitions': 2,
            'day2_free_concert_min_competitions': 3,
            'day2_paid_meal_allowed_for_below_threshold': true,
            'days': [
              {
                'day': 1,
                'title': 'Day 1 – School Festival',
                'date': '2027-01-15',
                'level': 'SCHOOL',
              },
            ],
          },
        });
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      VibranzaStaffApp.createDefault(
        apiClient: ApiClient(
          httpClient: mockHttp,
          baseUrl: 'https://test.vibranza.local/api',
        ),
        tokenStorage: storage,
        scannerBuilder: _stubScanner,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DAY 1 • SCHOOL'), findsOneWidget);
    await tester.tap(find.byKey(const Key('module_kitchen_duty')));
    await tester.pumpAndSettle();

    expect(find.text('Day 1 Kitchen Duty'), findsOneWidget);
    expect(find.byKey(const Key('kitchen_day_1_card')), findsOneWidget);
    expect(find.byKey(const Key('kitchen_day_2_card')), findsNothing);
    expect(find.text('SCAN TICKET (DAY 1)'), findsOneWidget);
  });

  testWidgets('Both Day 1 and Day 2 kitchen flags show interactive day selector',
      (WidgetTester tester) async {
    final storage = MemoryTokenStorage()..token = 'kitchen-both-token';
    final mockHttp = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/staff-app/auth/me/')) {
        return _jsonResp({
          'success': true,
          'group': {
            'id': 10,
            'name': 'Kitchen Crew All',
            'username': 'kitchen_all',
            'can_day1_kitchen': true,
            'can_day2_kitchen': true,
            'can_kitchen_duty': true,
            'is_active': true,
            'assigned_events': [],
          },
        });
      }
      if (path.endsWith('/staff-app/kitchen/config/')) {
        return _jsonResp({
          'success': true,
          'config': {
            'can_day1_kitchen': true,
            'can_day2_kitchen': true,
            'day1_school_entry_fee': '100.00',
            'day1_school_meal_policy': 'PAID_ONLY',
            'day2_free_meal_min_competitions': 2,
            'day2_free_concert_min_competitions': 3,
            'day2_paid_meal_allowed_for_below_threshold': true,
            'days': [
              {'day': 1, 'title': 'Day 1 – School Festival', 'date': '2027-01-15', 'level': 'SCHOOL'},
              {'day': 2, 'title': 'Day 2 – College Festival', 'date': '2027-01-16', 'level': 'COLLEGE'},
            ],
          },
        });
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      VibranzaStaffApp.createDefault(
        apiClient: ApiClient(
          httpClient: mockHttp,
          baseUrl: 'https://test.vibranza.local/api',
        ),
        tokenStorage: storage,
        scannerBuilder: _stubScanner,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DAY 1 & DAY 2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('module_kitchen_duty')));
    await tester.pumpAndSettle();

    expect(find.text('SELECT FESTIVAL DAY'), findsOneWidget);
    expect(find.byKey(const Key('kitchen_day_1_card')), findsOneWidget);
    expect(find.byKey(const Key('kitchen_day_2_card')), findsOneWidget);
    expect(find.text('SCAN TICKET (DAY 1)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('kitchen_day_2_card')));
    await tester.pumpAndSettle();
    expect(find.text('SCAN TICKET (DAY 2)'), findsOneWidget);
  });

  testWidgets('Network error shows user-friendly offline message on login',
      (WidgetTester tester) async {
    final storage = MemoryTokenStorage();
    final mockHttp = MockClient((_) async {
      throw const SocketException('Connection refused');
    });

    await tester.pumpWidget(
      VibranzaStaffApp.createDefault(
        apiClient: ApiClient(
          httpClient: mockHttp,
          baseUrl: 'https://test.vibranza.local/api',
        ),
        tokenStorage: storage,
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login_username_field')), 'stage_a');
    await tester.enterText(find.byKey(const Key('login_password_field')), 'secret123');
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Cannot connect to the VIBRANZA server'),
      findsOneWidget,
    );
  });

  testWidgets('Empty AppConfig.apiBaseUrl shows helpful setup error instead of crashing',
      (WidgetTester tester) async {
    expect(AppConfig.apiBaseUrl, isEmpty);
    final storage = MemoryTokenStorage();
    final mockHttp = MockClient((_) async => _jsonResp({}, 500));

    await tester.pumpWidget(
      VibranzaStaffApp.createDefault(
        apiClient: ApiClient(httpClient: mockHttp),
        tokenStorage: storage,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Server URL not configured in this CI/CD build.'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('login_username_field')), 'stage_a');
    await tester.enterText(find.byKey(const Key('login_password_field')), 'secret123');
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Backend Server URL is not configured in this build.'),
      findsOneWidget,
    );
  });
}
