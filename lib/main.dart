import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:get_it/get_it.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_event.dart';

import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'presentation/bloc/expense_bloc/expense_bloc.dart';
import 'presentation/bloc/sync_bloc/sync_bloc.dart';
import 'presentation/bloc/auth_bloc/auth_bloc.dart';
import 'presentation/bloc/auth_bloc/auth_event.dart';
import 'presentation/screens/splash/splash_screen.dart';
import 'injection/dependency_injection.dart';
import 'data/models/expense.dart';
import 'core/navigation/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize Firebase without App Check
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: "AIzaSyAEgajers1arckwr3q7tSCQbTsJ0Qgw398",
          appId: "1:704403606528:android:952669cf74f9df61969ce5",
          messagingSenderId: "704403606528",
          projectId: "pindpanda",
          storageBucket: "pindpanda.firebasestorage.app",
          databaseURL: "https://pindpanda-default-rtdb.asia-southeast1.firebasedatabase.app",
        ),
      );
      debugPrint('Firebase initialized successfully');
    }

  } catch (e) {
    if (!e.toString().contains('duplicate-app')) {
      debugPrint("Firebase initialization error: $e");
    }
  }

  // Initialize Hive
  await Hive.initFlutter();
  Hive.registerAdapter(ExpenseCategoryAdapter());
  Hive.registerAdapter(ExpenseAdapter());
  await Hive.openBox<Expense>('expenses');

  // Initialize dependencies
  await initDependencies();

  runApp(const GauravExpenseTracker());
}

class GauravExpenseTracker extends StatelessWidget {
  const GauravExpenseTracker({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ExpenseBloc>(
          create: (context) => GetIt.I<ExpenseBloc>()..add(LoadExpensesEvent()),
        ),
        BlocProvider<SyncBloc>(
          create: (context) => GetIt.I<SyncBloc>(),
        ),
        BlocProvider<AuthBloc>(
          create: (context) => GetIt.I<AuthBloc>()..add(CheckAuthStatusEvent()),
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) {
          return MaterialApp.router(
            title: AppConstants.appName,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.system,
            debugShowCheckedModeBanner: false,
            routerConfig: AppRouter.router,
          );
        },
      ),
    );
  }
}