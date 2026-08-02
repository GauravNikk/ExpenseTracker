import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_zoom_drawer/flutter_zoom_drawer.dart';
import 'dart:math';
import 'package:hive/hive.dart';
import 'package:tracker/data/models/expense.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_bloc.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_event.dart';
import 'package:tracker/core/constants/app_colors.dart';
import 'package:tracker/core/widgets/glass_toast.dart';
import 'package:tracker/presentation/bloc/auth_bloc/auth_bloc.dart';
import 'package:tracker/presentation/bloc/auth_bloc/auth_event.dart';
import 'package:tracker/presentation/bloc/auth_bloc/auth_state.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    final authState = context.read<AuthBloc>().state;
    if (authState is Authenticated) {
      _nameController.text = authState.name;
      _emailController.text = authState.email;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _updateProfile() async {
    if (_formKey.currentState!.validate()) {
      if (mounted) {
        context.read<AuthBloc>().add(UpdateProfileEvent(name: _nameController.text.trim()));
        setState(() {
          _isEditing = false;
        });
        GlassToast.success(context, 'Profile updated successfully!');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = context.watch<AuthBloc>().state;
    final isGuest = authState is AuthBypassed;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'My Profile',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: theme.colorScheme.onSurface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.menu, color: theme.colorScheme.onSurface, size: 24.sp),
          onPressed: () {
            ZoomDrawer.of(context)?.toggle();
          },
        ),
        actions: [
          if (!isGuest) ...[
            if (!_isEditing)
              IconButton(
                icon: Icon(Icons.edit, color: AppColors.primary, size: 20.sp),
                onPressed: () {
                  setState(() {
                    _isEditing = true;
                  });
                },
              )
            else ...[
              IconButton(
                icon: Icon(Icons.close, color: AppColors.error, size: 20.sp),
                onPressed: () {
                  setState(() {
                    _isEditing = false;
                    // reset fields
                    if (authState is Authenticated) {
                      _nameController.text = authState.name;
                      _emailController.text = authState.email;
                    }
                  });
                },
              ),
              IconButton(
                icon: Icon(Icons.check, color: AppColors.success, size: 20.sp),
                onPressed: _updateProfile,
              ),
            ]
          ]
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            if (state is Authenticated) {
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 32.h),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Center(
                        child: CircleAvatar(
                          radius: 60.r,
                          backgroundColor: AppColors.secondaryLight.withOpacity(0.1),
                          child: Text(
                            state.name.isNotEmpty ? state.name[0].toUpperCase() : 'G',
                            style: TextStyle(
                              fontSize: 48.sp,
                              fontWeight: FontWeight.bold,
                              color: AppColors.secondaryDark,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 24.h),
                      Text(
                        state.name,
                        style: TextStyle(
                          fontSize: 22.sp,
                          fontWeight: FontWeight.bold,
                          color: AppColors.gray900,
                        ),
                      ),
                      Text(
                        state.email,
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: AppColors.gray500,
                        ),
                      ),
                      SizedBox(height: 36.h),

                      TextFormField(
                        controller: _nameController,
                        enabled: _isEditing,
                        decoration: InputDecoration(
                          labelText: 'Display Name',
                          prefixIcon: const Icon(Icons.person_outline),
                          filled: true,
                          fillColor: _isEditing ? Colors.white : AppColors.gray50,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12.r),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Name cannot be empty';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: 16.h),

                      TextFormField(
                        controller: _emailController,
                        enabled: _isEditing,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: 'Email Address',
                          prefixIcon: const Icon(Icons.email_outlined),
                          filled: true,
                          fillColor: _isEditing ? Colors.white : AppColors.gray50,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12.r),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty || !value.contains('@')) {
                            return 'Please enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: 48.h),

                      SizedBox(
                        width: double.infinity,
                        height: 52.h,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            context.read<AuthBloc>().add(LogoutEvent());
                          },
                          icon: Icon(Icons.logout, color: AppColors.error, size: 20.sp),
                          label: Text(
                            'Logout',
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                              color: AppColors.error,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.error),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 16.h),
                      SizedBox(
                        width: double.infinity,
                        height: 52.h,
                        child: ElevatedButton.icon(
                          onPressed: () => _seedMockData(),
                          icon: Icon(Icons.playlist_add, color: theme.colorScheme.onSecondary, size: 20.sp),
                          label: Text(
                            'Seed Mock Expenses (Jan - Jul 2026)',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSecondary,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.secondary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (state is AuthBypassed) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(24.w),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 60.r,
                        backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                        child: Icon(
                          Icons.person_outline,
                          size: 60.sp,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      SizedBox(height: 24.h),
                      Text(
                        'Guest User',
                        style: TextStyle(
                          fontSize: 22.sp,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        'guest@example.com',
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: theme.colorScheme.onSurface.withOpacity(0.5),
                        ),
                      ),
                      SizedBox(height: 36.h),
                      Text(
                        'You are currently using the app as a Guest.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15.sp,
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                      SizedBox(height: 32.h),
                      SizedBox(
                        width: double.infinity,
                        height: 52.h,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            context.read<AuthBloc>().add(ShowLoginEvent());
                          },
                          icon: Icon(Icons.login, size: 20.sp),
                          label: Text(
                            'Log In / Register',
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 16.h),
                      SizedBox(
                        width: double.infinity,
                        height: 52.h,
                        child: ElevatedButton.icon(
                          onPressed: () => _seedMockData(),
                          icon: Icon(Icons.playlist_add, color: theme.colorScheme.onSecondary, size: 20.sp),
                          label: Text(
                            'Seed Mock Expenses (Jan - Jul 2026)',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSecondary,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.secondary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return const Center(child: CircularProgressIndicator());
          },
        ),
      ),
    );
  }
  Future<void> _seedMockData() async {
    final box = Hive.box<Expense>('expenses');
    
    // Clear old data to prevent mixing up
    await box.clear();

    final List<Map<String, dynamic>> templates = [
      {'title': 'Swiggy Dinner', 'category': ExpenseCategory.food, 'min': 150, 'max': 900},
      {'title': 'Swiggy Lunch', 'category': ExpenseCategory.food, 'min': 100, 'max': 500},
      {'title': 'Starbucks Coffee', 'category': ExpenseCategory.food, 'min': 200, 'max': 450},
      {'title': 'Pizza Party', 'category': ExpenseCategory.food, 'min': 400, 'max': 1200},
      {'title': 'Grocery Mart', 'category': ExpenseCategory.food, 'min': 300, 'max': 2500},
      {'title': 'Uber Ride', 'category': ExpenseCategory.transport, 'min': 80, 'max': 600},
      {'title': 'Ola Cab', 'category': ExpenseCategory.transport, 'min': 100, 'max': 500},
      {'title': 'Petrol Refuel', 'category': ExpenseCategory.transport, 'min': 500, 'max': 2000},
      {'title': 'Metro Smartcard', 'category': ExpenseCategory.transport, 'min': 100, 'max': 500},
      {'title': 'Amazon Shopping', 'category': ExpenseCategory.shopping, 'min': 250, 'max': 4000},
      {'title': 'Zara Jacket', 'category': ExpenseCategory.shopping, 'min': 1500, 'max': 6000},
      {'title': 'Flipkart Order', 'category': ExpenseCategory.shopping, 'min': 200, 'max': 3000},
      {'title': 'D-Mart Supermarket', 'category': ExpenseCategory.shopping, 'min': 800, 'max': 5000},
      {'title': 'Netflix Subscription', 'category': ExpenseCategory.entertainment, 'min': 199, 'max': 649},
      {'title': 'Cinema Tickets', 'category': ExpenseCategory.entertainment, 'min': 300, 'max': 800},
      {'title': 'Spotify Premium', 'category': ExpenseCategory.entertainment, 'min': 119, 'max': 119},
      {'title': 'Wifi Broadband Bill', 'category': ExpenseCategory.utilities, 'min': 499, 'max': 999},
      {'title': 'Electricity Payment', 'category': ExpenseCategory.utilities, 'min': 800, 'max': 4000},
      {'title': 'Mobile Recharge', 'category': ExpenseCategory.utilities, 'min': 299, 'max': 719},
      {'title': 'Udemy Course', 'category': ExpenseCategory.education, 'min': 389, 'max': 999},
      {'title': 'School Tuition Fees', 'category': ExpenseCategory.education, 'min': 3000, 'max': 12000},
      {'title': 'Notebooks & Pens', 'category': ExpenseCategory.education, 'min': 100, 'max': 400},
      {'title': 'Apollo Chemist', 'category': ExpenseCategory.healthcare, 'min': 50, 'max': 1500},
      {'title': 'Clinic Doctor Consultation', 'category': ExpenseCategory.healthcare, 'min': 300, 'max': 800},
      {'title': 'Laundry Service', 'category': ExpenseCategory.other, 'min': 100, 'max': 400},
      {'title': 'Miscellaneous Cash Spent', 'category': ExpenseCategory.other, 'min': 50, 'max': 500},
    ];

    final random = Random();
    final startDate = DateTime(2026, 1, 1);
    
    // Seed exactly 120 items distributed across the 212 days
    for (int i = 0; i < 120; i++) {
      final daysOffset = random.nextInt(212); // January 1 to July 31
      final date = startDate.add(Duration(days: daysOffset));
      
      final template = templates[random.nextInt(templates.length)];
      final min = template['min'] as int;
      final max = template['max'] as int;
      final double amount = (min + random.nextInt(max - min + 1)).toDouble();

      final expense = Expense(
        id: 'seed_${i}_${date.millisecondsSinceEpoch}',
        title: template['title'] as String,
        amount: amount,
        date: date,
        category: template['category'] as ExpenseCategory,
        note: 'Seeded test transaction.',
      );
      await box.put(expense.id, expense);
    }

    if (mounted) {
      context.read<ExpenseBloc>().add(LoadExpensesEvent());
      GlassToast.success(context, 'Successfully seeded 120 mock expenses!');
    }
  }
}
