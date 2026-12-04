import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/auth/providers/auth_provider.dart';
import '../core/widgets/require_auth.dart';
import '../features/account/presentation/screens/account_screen.dart';
import '../features/cart/presentation/screens/cart_screen.dart';
import '../features/category/presentation/screens/category_browser_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/order/presentation/screens/order_history_screen.dart';
import 'routes.dart';
import 'theme.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  bool _roleRedirectScheduled = false;

  final List<Widget> _screens = const [
    HomeScreen(),
    CategoryBrowserScreen(),
    RequireAuth(child: CartScreen()),
    RequireAuth(child: OrderHistoryScreen()),
    RequireAuth(child: AccountScreen()),
  ];

  @override
  Widget build(BuildContext context) {
    final authenticatedHome = context.select<AuthProvider, String>(
      (auth) => AppRoutes.authenticatedHomeForUser(auth.currentUser),
    );

    if (authenticatedHome != AppRoutes.main) {
      if (!_roleRedirectScheduled) {
        _roleRedirectScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }

          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(authenticatedHome, (route) => false);
        });
      }

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    _roleRedirectScheduled = false;
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryBlue.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          backgroundColor: Colors.white,
          elevation: 8,
          selectedItemColor: AppTheme.primaryBlue,
          unselectedItemColor: AppTheme.textSecondary,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
          type: BottomNavigationBarType.fixed,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'Trang chủ',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.category_rounded),
              label: 'Danh mục',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart_rounded),
              label: 'Giỏ hàng',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_rounded),
              label: 'Đơn hàng',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              label: 'Tài khoản',
            ),
          ],
        ),
      ),
    );
  }
}
