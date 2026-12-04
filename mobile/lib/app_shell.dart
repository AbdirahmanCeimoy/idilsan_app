import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/app/app_strings.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_text_styles.dart';
import 'core/theme/idilsan_theme.dart';
import 'core/widgets/app_bottom_nav.dart';
import 'core/widgets/primary_gradient_button.dart';
import 'core/app/settings_provider.dart';
import 'features/addresses/addresses_screen.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/login_screen.dart';
import 'features/catalog/catalog_screen.dart';
import 'features/home/home_screen.dart';
import 'features/orders/orders_screen.dart';
import 'features/rentals/rentals_hub_screen.dart';
import 'features/vendor/vendor_dashboard_screen.dart';
import 'features/wishlist/wishlist_controller.dart';
import 'features/wishlist/wishlist_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final auth = ref.watch(authControllerProvider);
    final c = context.colors;

    final screens = <Widget>[
      const HomeScreen(),
      const CatalogScreen(),
      const OrdersScreen(),
      const RentalsHubScreen(),
      _ProfileTab(
        auth: auth,
        themeMode: settings.themeMode,
        language: settings.locale.languageCode,
        onSetTheme: (m) =>
            ref.read(settingsProvider.notifier).setThemeMode(m),
        onSetLanguage: (code) =>
            ref.read(settingsProvider.notifier).setLocale(code),
        onSignIn: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        ),
        onSignOut: () =>
            ref.read(authControllerProvider.notifier).logout(),
      ),
    ];

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(bottom: false, child: screens[_index]),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onChanged: (i) => setState(() => _index = i),
      ),
    );
  }
}

class _StubScreen extends StatelessWidget {
  final String title;
  final IconData icon;
  const _StubScreen({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 72, color: c.primary),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 6),
          Text(
            context.t('comingSoon'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  final AuthState auth;
  final ThemeMode themeMode;
  final String language;
  final ValueChanged<ThemeMode> onSetTheme;
  final ValueChanged<String> onSetLanguage;
  final VoidCallback onSignIn;
  final VoidCallback onSignOut;

  const _ProfileTab({
    required this.auth,
    required this.themeMode,
    required this.language,
    required this.onSetTheme,
    required this.onSetLanguage,
    required this.onSignIn,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('profile'),
              style: AppTextStyles.h2.copyWith(color: c.textPrimary)),
          AppSpacing.gapLg,
          // Header gradient card (brand — identical in both modes)
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              gradient: c.primaryGradient,
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.person, color: Colors.white, size: 32),
                ),
                AppSpacing.wMd,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        auth.user?.name ?? context.t('guest'),
                        style: AppTextStyles.h3.copyWith(color: Colors.white),
                      ),
                      Text(
                        auth.user?.phone ?? context.t('notSignedIn'),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      if (auth.user != null) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            auth.user!.role.toUpperCase(),
                            style: AppTextStyles.caption
                                .copyWith(color: Colors.white, fontSize: 10),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.gapLg,
          if (auth.user == null)
            PrimaryGradientButton(
              label: context.t('signInShop'),
              icon: Icons.login_rounded,
              onPressed: onSignIn,
              expand: true,
            )
          else
            SoftButton(
              label: context.t('signOut'),
              icon: Icons.logout_rounded,
              onPressed: onSignOut,
              expand: true,
              height: 52,
            ),
          AppSpacing.gapLg,
          _SettingsSection(
            title: 'ACCOUNT',
            icon: Icons.person_outline,
            child: Column(
              children: [
                if (auth.user?.role == 'vendor') ...[
                  _AccountRow(
                    icon: Icons.storefront_outlined,
                    label: context.t('vendorDashboard'),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const VendorDashboardScreen(),
                      ),
                    ),
                  ),
                ],
                if (auth.user != null)
                  _AccountRow(
                    icon: Icons.location_on_outlined,
                    label: context.t('myAddresses'),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AddressesScreen(),
                      ),
                    ),
                  ),
                Consumer(builder: (context, ref, _) {
                  final count =
                      ref.watch(wishlistControllerProvider).total;
                  return _AccountRow(
                    icon: Icons.bookmark_border_rounded,
                    label: context.t('mySaved'),
                    trailing: count > 0
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: c.primarySoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$count',
                              style: AppTextStyles.caption.copyWith(
                                color: c.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        : null,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const WishlistScreen()),
                    ),
                  );
                }),
              ],
            ),
          ),
          AppSpacing.gapLg,
          _SettingsSection(
            title: context.t('appearance'),
            icon: Icons.palette_outlined,
            child: Column(
              children: [
                _ChoiceRow(
                  label: context.t('themeSystem'),
                  icon: Icons.brightness_auto_outlined,
                  selected: themeMode == ThemeMode.system,
                  onTap: () => onSetTheme(ThemeMode.system),
                ),
                Divider(height: 1, color: c.border),
                _ChoiceRow(
                  label: context.t('themeLight'),
                  icon: Icons.light_mode_outlined,
                  selected: themeMode == ThemeMode.light,
                  onTap: () => onSetTheme(ThemeMode.light),
                ),
                Divider(height: 1, color: c.border),
                _ChoiceRow(
                  label: context.t('themeDark'),
                  icon: Icons.dark_mode_outlined,
                  selected: themeMode == ThemeMode.dark,
                  onTap: () => onSetTheme(ThemeMode.dark),
                ),
              ],
            ),
          ),
          AppSpacing.gapLg,
          _SettingsSection(
            title: context.t('language'),
            icon: Icons.language,
            child: Column(
              children: [
                _ChoiceRow(
                  label: context.t('english'),
                  icon: Icons.translate,
                  selected: language == 'en',
                  onTap: () => onSetLanguage('en'),
                ),
                Divider(height: 1, color: c.border),
                _ChoiceRow(
                  label: context.t('somali'),
                  icon: Icons.translate,
                  selected: language == 'so',
                  onTap: () => onSetLanguage('so'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _SettingsSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Icon(icon, size: 18, color: c.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: c.textSecondary,
                    fontSize: 13,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: c.border),
          child,
        ],
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceRow({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: selected ? c.primary : c.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 18,
                color: selected ? c.textOnPrimary : c.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.labelLarge.copyWith(color: c.textPrimary),
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? c.primary : Colors.transparent,
                border: Border.all(
                  color: selected ? c.primary : c.border,
                  width: 2,
                ),
              ),
              child: selected
                  ? Icon(Icons.check, size: 14, color: c.textOnPrimary)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback onTap;

  const _AccountRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: c.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: c.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.labelLarge
                    .copyWith(color: c.textPrimary),
              ),
            ),
            if (trailing != null) ...[
              trailing!,
              const SizedBox(width: 8),
            ],
            Icon(Icons.chevron_right_rounded, color: c.textSecondary),
          ],
        ),
      ),
    );
  }
}
