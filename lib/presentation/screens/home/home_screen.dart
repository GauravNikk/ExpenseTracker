import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_zoom_drawer/flutter_zoom_drawer.dart';
import 'package:go_router/go_router.dart';
import 'package:tracker/presentation/bloc/auth_bloc/auth_bloc.dart';
import 'package:tracker/presentation/bloc/auth_bloc/auth_state.dart';
import 'package:tracker/presentation/bloc/auth_bloc/auth_event.dart';
import 'package:tracker/presentation/screens/auth/login_screen.dart';
import 'package:tracker/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:tracker/presentation/screens/insights/insights_screen.dart';
import 'package:tracker/presentation/screens/sync/sync_screen.dart';
import 'package:tracker/presentation/screens/profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  final int initialTab;
  const HomeScreen({super.key, this.initialTab = 0});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _drawerController = ZoomDrawerController();
  late Widget _currentScreen;
  late int _selectedMenuItemIndex;

  @override
  void initState() {
    super.initState();
    _selectedMenuItemIndex = widget.initialTab;
    _updateCurrentScreen(widget.initialTab);
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab) {
      setState(() {
        _selectedMenuItemIndex = widget.initialTab;
        _updateCurrentScreen(widget.initialTab);
      });
    }
  }

  void _updateCurrentScreen(int index) {
    switch (index) {
      case 0:
        _currentScreen = const DashboardScreen();
        break;
      case 1:
        _currentScreen = const InsightsScreen();
        break;
      case 2:
        _currentScreen = const SyncScreen();
        break;
      case 3:
        _currentScreen = const ProfileScreen();
        break;
      default:
        _currentScreen = const DashboardScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is Authenticated || state is AuthBypassed) {
          final String name = (state is Authenticated) ? state.name : 'Guest User';
          final String email = (state is Authenticated) ? state.email : '';
          final bool isGuest = state is AuthBypassed;

          return PopScope(
            canPop: _selectedMenuItemIndex == 0 && !(_drawerController.isOpen?.call() ?? false),
            onPopInvoked: (didPop) {
              if (didPop) return;
              
              // If drawer is open, close it
              if (_drawerController.isOpen?.call() ?? false) {
                _drawerController.close?.call();
                return;
              }

              // Otherwise, switch to Dashboard
              setState(() {
                _selectedMenuItemIndex = 0;
                _currentScreen = const DashboardScreen();
              });
            },
            child: Scaffold(
              body: ZoomDrawer(
                controller: _drawerController,
                menuScreen: _MenuScreen(
                  name: name,
                  email: email,
                  isGuest: isGuest,
                  selectedIndex: _selectedMenuItemIndex,
                  onMenuItemSelected: (index) {
                    if ((index == 2 || index == 3) && state is AuthBypassed) {
                      _showLoginRequiredDialog(context);
                      return;
                    }
                    setState(() {
                      _selectedMenuItemIndex = index;
                      switch (index) {
                        case 0:
                          _currentScreen = const DashboardScreen();
                          break;
                        case 1:
                          _currentScreen = const InsightsScreen();
                          break;
                        case 2:
                          _currentScreen = const SyncScreen();
                          break;
                        case 3:
                          _currentScreen = const ProfileScreen();
                          break;
                      }
                    });
                    _drawerController.close?.call();
                  },
                ),
                mainScreen: _currentScreen,
                borderRadius: 24.0,
                showShadow: true,
                angle: -12.0,
                slideWidth: MediaQuery.of(context).size.width * 0.75,
                menuBackgroundColor: const Color(0xFF1E3A8A),
              ),
            ),
          );
        }

        if (state is AuthInitial) {
          return Scaffold(
            body: Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).colorScheme.primary),
              ),
            ),
          );
        }

        // Show LoginScreen for Unauthenticated, AuthLoading, AuthFailure, TOTPVerificationRequired
        _currentScreen = const DashboardScreen();
        _selectedMenuItemIndex = 0;
        return const LoginScreen();
      },
    );
  }


  void _showLoginRequiredDialog(BuildContext context) {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.4),
      builder: (dialogContext) {
        return Material(
          type: MaterialType.transparency,
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20.r),
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: 10,
                  sigmaY: 10,
                ),
                child: Container(
                  padding: EdgeInsets.all(24.w),
                  decoration: BoxDecoration(
                    color: theme.brightness == Brightness.light
                        ? Colors.white.withOpacity(0.88)
                        : Colors.black.withOpacity(0.80),
                    borderRadius: BorderRadius.circular(20.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(.08),
                        blurRadius: 15,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.colorScheme.primary.withOpacity(.1),
                        ),
                        child: Icon(
                          Icons.lock_outline,
                          size: 32.sp,
                          color: theme.colorScheme.primary,
                        ),
                      ),

                      SizedBox(height: 16.h),

                      Text(
                        "Login Required",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                          decoration: TextDecoration.none,
                        ),
                      ),

                      SizedBox(height: 12.h),

                      Text(
                        "You need to be logged in to access this feature. Would you like to log in now?",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.sp,
                          height: 1.5,
                          color: theme.colorScheme.onSurface.withOpacity(.7),
                          decoration: TextDecoration.none,
                        ),
                      ),

                      SizedBox(height: 24.h),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(dialogContext).pop(),
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.symmetric(vertical: 14.h),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                              child: Text(
                                "Cancel",
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                          ),

                          SizedBox(width: 12.w),

                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.of(dialogContext).pop();
                                context
                                    .read<AuthBloc>()
                                    .add(ShowLoginEvent());
                              },
                              style: ElevatedButton.styleFrom(
                                padding: EdgeInsets.symmetric(vertical: 14.h),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                              child: Text(
                                "Login",
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MenuScreen extends StatelessWidget {
  final String name;
  final String email;
  final bool isGuest;
  final int selectedIndex;
  final ValueChanged<int> onMenuItemSelected;

  const _MenuScreen({
    required this.name,
    required this.email,
    required this.isGuest,
    required this.selectedIndex,
    required this.onMenuItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    final menuItems = [
      _MenuItem(title: 'Dashboard', icon: Icons.dashboard_outlined),
      _MenuItem(title: 'Insights', icon: Icons.bar_chart_outlined),
      _MenuItem(title: 'Sync Status', icon: Icons.sync_outlined),
      _MenuItem(title: 'My Profile', icon: Icons.person_outline),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF1E3A8A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white24,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'G',
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (!isGuest && email.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            email,
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 60),
              Expanded(
                child: ListView.builder(
                  itemCount: menuItems.length,
                  itemBuilder: (context, index) {
                    final item = menuItems[index];
                    final isSelected = selectedIndex == index;
                    return InkWell(
                      onTap: () => onMenuItemSelected(index),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: isSelected
                            ? BoxDecoration(
                                color: Colors.white12,
                                borderRadius: BorderRadius.circular(12),
                              )
                            : null,
                        child: Row(
                          children: [
                            Icon(item.icon, color: isSelected ? Colors.white : Colors.white60),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                item.title,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : Colors.white60,
                                  fontSize: 16,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                leading: Icon(
                  isGuest ? Icons.login : Icons.logout,
                  color: Colors.white60,
                ),
                title: Text(
                  isGuest ? 'SIGN IN' : 'SIGN OUT',
                  style: const TextStyle(color: Colors.white60, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                ),
                onTap: () {
                  if (isGuest) {
                    context.read<AuthBloc>().add(ShowLoginEvent());
                  } else {
                    context.read<AuthBloc>().add(LogoutEvent());
                  }
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuItem {
  final String title;
  final IconData icon;

  _MenuItem({required this.title, required this.icon});
}
