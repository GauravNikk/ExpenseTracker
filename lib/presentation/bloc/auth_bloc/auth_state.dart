import 'package:equatable/equatable.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class Authenticated extends AuthState {
  final String name;
  final String email;
  final String userId;

  const Authenticated({
    required this.name,
    required this.email,
    required this.userId,
  });

  @override
  List<Object?> get props => [name, email, userId];
}

class Unauthenticated extends AuthState {}

class AuthFailure extends AuthState {
  final String error;

  const AuthFailure({required this.error});

  @override
  List<Object?> get props => [error];
}

class AuthBypassed extends AuthState {
  const AuthBypassed();
}