import '../../../services/reservation_counter.dart';
import '../../../profile/presentation/widgets/like_notification_listener.dart';
import '../../../profile/presentation/widgets/received_likes_panel.dart';
import '../../../services/universal_search_page.dart';
import '../../../services/service_preferences_page.dart';
import '../../../services/service_support.dart';
import '../../../services/venue_only_home.dart';
import '../../../services/reservations_page.dart';
import '../../../venues/presentation/pages/owner_advertising.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/presentation/widgets/cafe_logo.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../profile/providers/profile_providers.dart';
import '../../../profile/presentation/widgets/profile_summary_card.dart';
import '../../../profile/presentation/widgets/discovery_list.dart';
import '../../../profile/presentation/widgets/subscription_panel.dart';
import '../../../venues/presentation/pages/venue_list.dart';
import '../../../venues/presentation/pages/owner_offer.dart';
import '../../../venues/presentation/pages/owner_dashboard.dart';
import '../../../venues/presentation/pages/owner_schedule.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int selected = 0;
  @override
  void initState() {
    super.initState();
    selected = widget.initialTab;
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) selected = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider).asData?.value;
    final business = auth?.user?.isVenueOwner == true;
    if (!business) {
      final prefs = ref.watch(servicePreferencesProvider);
      if (prefs.isLoading)
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      if (prefs.hasError)
        return Scaffold(
          body: Center(
            child: ServiceFailure(
              error: prefs.error!,
              retry: () => ref.invalidate(servicePreferencesProvider),
            ),
          ),
        );
      if (prefs.asData?.value['hasSelectedServices'] != true) {
        return const ServicePreferencesPage();
      }
      if (prefs.asData?.value['discoveryEnabled'] != true)
        return const VenueOnlyHome();
    }
    final destinations = business
        ? const [
            (title: 'داشبورد', icon: Icons.dashboard_rounded),
            (title: 'آفرها', icon: Icons.card_giftcard_rounded),
            (title: 'درخواست‌ها', icon: Icons.assignment_outlined),
            (title: 'تبلیغات', icon: Icons.campaign_outlined),
            (title: 'مکان من', icon: Icons.storefront_rounded),
          ]
        : const [
            (title: 'کشف', icon: Icons.favorite_outline_rounded),
            (title: 'لایک‌ها', icon: Icons.favorite_border),
            (title: 'قرارها', icon: Icons.event_note_outlined),
            (title: 'مکان‌های قرار', icon: Icons.location_on_outlined),
            (title: 'پروفایل', icon: Icons.person_outline_rounded),
          ];
    final index = selected < destinations.length ? selected : 0;
    final likeEnabled =
        !business &&
        ref.watch(profileProvider).asData?.value?['profileDetails'] != null;
    final page = Scaffold(
      appBar: AppBar(
        actions: [
          if (likeEnabled)
            IconButton(
              tooltip: 'گفتگوها',
              icon: const Icon(Icons.chat_bubble_outline),
              onPressed: () => context.push('/chat'),
            ),
          if (!business)
            IconButton(
              tooltip: 'جست‌وجوی افراد و مکان‌ها',
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const UniversalSearchPage()),
              ),
            ),
        ],
        toolbarHeight: 84,
        titleSpacing: 20,
        title: Row(
          children: [
            const CafeLogo(size: 42),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'کافه‌دیت',
                    style: TextStyle(
                      color: CafeColors.accent,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'آدم مناسب، قرار مناسب',
                    style: TextStyle(color: CafeColors.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: CafeColors.accentSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                business ? 'همکار تجاری' : 'مسیر آشنایی',
                style: const TextStyle(fontSize: 11, color: CafeColors.accent),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              key: ValueKey('$business/$index'),
              padding: const EdgeInsets.all(20),
              children: [
                if (!business || index != 0) ...[
                  Text(
                    destinations[index].title,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                if (business) ...[
                  if (index == 0) const OwnerDashboard(),
                  if (index == 1) const OwnerOffer(),
                  if (index == 2) const ReservationsList(venue: true),
                  if (index == 3) const OwnerAdvertising(),
                  if (index == 4) ...[
                    _Action(
                      icon: Icons.verified_user_outlined,
                      title: 'هویت، ظرفیت و پذیرش مکان',
                      onTap: () => context.push('/venue-services'),
                    ),
                    _Action(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'کیف پول مکان',
                      onTap: () => context.push('/wallet'),
                    ),
                    _Action(
                      icon: Icons.event_available_outlined,
                      title: 'ساعت کاری و تعطیلی‌ها',
                      onTap: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (sheet) => SafeArea(
                          child: SizedBox(
                            height: MediaQuery.sizeOf(sheet).height * .85,
                            child: const SingleChildScrollView(
                              padding: EdgeInsets.all(22),
                              child: OwnerSchedule(),
                            ),
                          ),
                        ),
                      ),
                    ),
                    _Action(
                      icon: Icons.storefront_outlined,
                      title: 'اطلاعات و تصاویر مکان',
                      onTap: () => context.push('/place'),
                    ),
                    _Action(
                      icon: Icons.badge_outlined,
                      title: 'مشخصات مسئول مکان',
                      onTap: () => context.push('/owner-profile'),
                    ),
                    _Action(
                      icon: Icons.logout_rounded,
                      title: 'خروج از حساب',
                      onTap: auth?.busy == true
                          ? null
                          : () => ref
                                .read(authControllerProvider.notifier)
                                .logout(),
                    ),
                  ],
                ] else ...[
                  if (index == 0) const DiscoveryList(),
                  if (index == 1) const ReceivedLikesPanel(),
                  if (index == 2)
                    const _Upcoming(
                      title: 'قرارها',
                      icon: Icons.event_note_outlined,
                    ),
                  if (index == 3) ...[
                    const Text(
                      'بعد از آشنایی، مکان مناسب قرارت را انتخاب کن.',
                      style: TextStyle(color: CafeColors.muted),
                    ),
                    const SizedBox(height: 16),
                    const VenueList(),
                  ],
                  if (index == 4) ...[
                    _Action(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'کیف پول من',
                      onTap: () => context.push('/wallet'),
                    ),
                    _Action(
                      icon: Icons.tune,
                      title: 'مسیر خدمات من',
                      onTap: () => context.push('/services'),
                    ),
                    _Action(
                      icon: Icons.assignment_outlined,
                      title: 'درخواست‌های رزرو من',
                      reservationCounter: true,
                      onTap: () => context.push('/reservations'),
                    ),
                    _Action(
                      icon: Icons.bolt_outlined,
                      title: 'بسته‌های بوست پروفایل',
                      onTap: () => context.push('/shop?kind=boost'),
                    ),
                    _Action(
                      icon: Icons.workspace_premium_outlined,
                      title: 'خرید اشتراک با کیف پول',
                      onTap: () => context.push('/shop'),
                    ),
                    ref
                        .watch(profileProvider)
                        .when(
                          loading: () => const LinearProgressIndicator(),
                          error: (_, _) => TextButton(
                            onPressed: () => ref.invalidate(profileProvider),
                            child: const Text('دریافت پروفایل؛ تلاش دوباره'),
                          ),
                          data: (profile) => profile == null
                              ? _Action(
                                  icon: Icons.person_add_alt,
                                  title: 'تکمیل پروفایل',
                                  onTap: () => context.push('/profile'),
                                )
                              : InkWell(
                                  onTap: () => context.push('/my-profile'),
                                  borderRadius: BorderRadius.circular(26),
                                  child: ProfileSummaryCard(
                                    profile: profile,
                                    onEdit: () => context.push('/profile'),
                                  ),
                                ),
                        ),
                    const SizedBox(height: 24),
                    _Action(
                      icon: Icons.workspace_premium_outlined,
                      title: 'اشتراک و پلن‌ها',
                      onTap: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (context) => SafeArea(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight:
                                    MediaQuery.sizeOf(context).height * .8,
                              ),
                              child: const SingleChildScrollView(
                                child: SubscriptionPanel(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    _Action(
                      icon: Icons.shield_outlined,
                      title: 'راهنمای امنیت و اعتماد',
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('قرار امن‌تر'),
                          content: const Text(
                            'برای قرار اول، مکان عمومی انتخاب کنید. زمان و محل قرار را به فرد مورد اعتماد اطلاع دهید و اطلاعات حساس یا مالی خود را به اشتراک نگذارید.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('متوجه شدم'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    _Action(
                      icon: Icons.logout_rounded,
                      title: 'خروج از حساب',
                      onTap: auth?.busy == true
                          ? null
                          : () => ref
                                .read(authControllerProvider.notifier)
                                .logout(),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: CafeColors.surface,
        indicatorColor: CafeColors.accentSoft,
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => selected = i),
        destinations: [
          for (var i = 0; i < destinations.length; i++)
            NavigationDestination(
              icon: business && i == 2
                  ? ReservationCountBadge(
                      venue: true,
                      child: Icon(
                        destinations[i].icon,
                        color: index == i
                            ? CafeColors.accent
                            : CafeColors.muted,
                      ),
                    )
                  : likeEnabled && i == 1
                  ? LikeReceivedBadge(
                      child: Icon(
                        destinations[i].icon,
                        color: index == i
                            ? CafeColors.accent
                            : CafeColors.muted,
                      ),
                    )
                  : Icon(
                      destinations[i].icon,
                      color: index == i ? CafeColors.accent : CafeColors.muted,
                    ),
              label: destinations[i].title,
            ),
        ],
      ),
    );
    return LikeNotificationListener(
      enabled: likeEnabled,
      viewingLikes: index == 1,
      onOpenLikes: () => setState(() => selected = 1),
      child: page,
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.title,
    this.onTap,
    this.reservationCounter = false,
  });
  final IconData icon;
  final String title;
  final VoidCallback? onTap;
  final bool reservationCounter;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      leading: Icon(icon, color: CafeColors.accent),
      title: Text(title),
      trailing: const Icon(Icons.chevron_left, color: CafeColors.muted),
      onTap: onTap,
    ),
  );
}

class _Upcoming extends StatelessWidget {
  const _Upcoming({required this.title, required this.icon});
  final String title;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Column(
        children: [
          Icon(icon, size: 56, color: CafeColors.accent),
          const SizedBox(height: 20),
          Text('$title به‌زودی', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          const Text(
            'این بخش در حال آماده‌سازی است.',
            style: TextStyle(color: CafeColors.muted),
          ),
        ],
      ),
    ),
  );
}
