import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../views/check_in_screen.dart';
import '../../views/event_detail_screen.dart';
import '../../views/event_list_screen.dart';
import '../../views/event_tickets_screen.dart';
import '../../views/purchase_screen.dart';
import '../../views/sales_report_screen.dart';
import '../../views/splash_screen.dart';
import '../../views/ticket_detail_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/events',
        builder: (context, state) => const EventListScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final eventId = state.pathParameters['id'] ?? '';
              return EventDetailScreen(eventId: eventId);
            },
            routes: [
              GoRoute(
                path: 'tickets',
                builder: (context, state) {
                  final eventId = state.pathParameters['id'] ?? '';
                  return EventTicketsScreen(eventId: eventId);
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/tickets/:code',
        builder: (context, state) {
          final ticketCode = Uri.decodeComponent(state.pathParameters['code'] ?? '');
          return TicketDetailScreen(ticketCode: ticketCode);
        },
      ),
      GoRoute(
        path: '/purchase',
        builder: (context, state) {
          final eventId = state.uri.queryParameters['eventId'];
          final categoryId = state.uri.queryParameters['categoryId'];
          return PurchaseScreen(
            initialEventId: eventId,
            initialCategoryId: categoryId,
          );
        },
      ),
      GoRoute(
        path: '/checkin',
        builder: (context, state) => const CheckInScreen(),
      ),
      GoRoute(
        path: '/reports',
        builder: (context, state) => const SalesReportScreen(),
      ),
    ],
  );
});
