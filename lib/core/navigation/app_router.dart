import 'package:go_router/go_router.dart';
import 'package:tracker/data/models/expense.dart';
import 'package:tracker/presentation/screens/dashboard/date_wise_expenses_screen.dart';
import 'package:tracker/presentation/screens/dashboard/monthly_expenses_screen.dart';
import 'package:tracker/presentation/screens/home/home_screen.dart';

import '../../presentation/screens/add_expense/add_expense_screen.dart';
import '../../presentation/screens/insights/insights_screen.dart';
import '../../presentation/screens/splash/splash_screen.dart';
import '../../presentation/screens/sync/sync_screen.dart';


class AppRouter {
  static final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) {
          final tabStr = state.uri.queryParameters['tab'];
          final initialTab = int.tryParse(tabStr ?? '') ?? 0;
          return HomeScreen(initialTab: initialTab);
        },
      ),
      GoRoute(
        path: '/add-expense',
        name: 'add-expense',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final expense = extra?['expense'] as Expense?;
          final isScanned = extra?['isScanned'] as bool? ?? false;
          return AddExpenseScreen(expense: expense, isScanned: isScanned);
        },
      ),
      GoRoute(
        path: '/date-wise-expenses',
        name: 'date-wise-expenses',
        builder: (context, state) => const DateWiseExpensesScreen(),
      ),
      GoRoute(
        path: '/monthly-expenses',
        name: 'monthly-expenses',
        builder: (context, state) => const MonthlyExpensesScreen(),
      ),
      GoRoute(
        path: '/sync',
        name: 'sync',
        builder: (context, state) => const SyncScreen(),
      ),
      GoRoute(
        path: '/insights',
        name: 'insights',
        builder: (context, state) => const InsightsScreen(),
      ),
    ],
  );
}
