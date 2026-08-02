import 'package:get_it/get_it.dart';
import '../data/repositories/expense_repository_impl.dart';
import '../presentation/bloc/expense_bloc/expense_bloc.dart';
import '../presentation/bloc/sync_bloc/sync_bloc.dart';
import '../presentation/bloc/auth_bloc/auth_bloc.dart';

final getIt = GetIt.instance;

Future<void> initDependencies() async {
  // Repositories
  getIt.registerLazySingleton<ExpenseRepository>(() => HiveExpenseRepository());

  // Blocs
  getIt.registerFactory(() => ExpenseBloc(getIt<ExpenseRepository>()));
  getIt.registerFactory(() => SyncBloc(getIt<ExpenseRepository>()));
  getIt.registerLazySingleton(() => AuthBloc());
}
