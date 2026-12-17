import '../../../profile/presentation/widgets/profile_summary_card.dart';
import '../../../profile/presentation/widgets/discovery_list.dart';
import '../../../venues/presentation/pages/venue_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../profile/providers/profile_providers.dart';
import '../../../../shared/presentation/widgets/failure_banner.dart';
import '../../../../shared/presentation/widgets/cafe_logo.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});
  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int selected = 0;
  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider).asData?.value;
    final business = auth?.user?.roles.contains('BusinessOwner') == true;
    final destinations = business
        ? const [
            _Destination('داشبورد', Icons.dashboard_rounded),
            _Destination('آفرها', Icons.card_giftcard_rounded),
            _Destination('اسکن QR', Icons.qr_code_scanner_rounded),
            _Destination('آمار', Icons.bar_chart_rounded),
            _Destination('مکان من', Icons.storefront_rounded),
          ]
        : const [
            _Destination('کشف', Icons.favorite_rounded),
            _Destination('مچ‌ها', Icons.people_alt_rounded),
            _Destination('قرارها', Icons.event_note_rounded),
            _Destination('مکان‌ها', Icons.location_on_rounded),
            _Destination('پروفایل', Icons.person_rounded),
          ];
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(76),
        child: Container(
          color: CafeColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SafeArea(
            child: Row(
              children: [
                const CafeLogo(size: 42),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'کافه‌دیت',
                        style: TextStyle(
                          color: CafeColors.accent,
                          fontSize: 20,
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
                if (business)
                  const _Tag('همکار تجاری')
                else
                  const Icon(Icons.shield_outlined, color: CafeColors.accent),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (!business && selected == 4) ...[
                  const _Title('پروفایل'),
                  ref
                      .watch(profileProvider)
                      .when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (_, _) => ProfileSummaryCard(
                          profile: {'firstName': auth?.user?.userName ?? ''},
                          onEdit: () => context.push('/profile'),
                        ),
                        data: (profile) => ProfileSummaryCard(
                          profile:
                              profile ??
                              {'firstName': auth?.user?.userName ?? ''},
                          onEdit: () => context.push('/profile'),
                        ),
                      ),
                  const SizedBox(height: 24),
                  const _Title('تنظیمات'),
                  _ActionCard(
                    icon: Icons.location_on_outlined,
                    title: 'استان‌ها و شهرها',
                    onTap: () => context.push('/locations'),
                  ),
                  const SizedBox(height: 10),
                  _ActionCard(
                    icon: Icons.logout_rounded,
                    title: 'خروج از حساب',
                    onTap: auth?.busy == true
                        ? null
                        : () => ref
                              .read(authControllerProvider.notifier)
                              .logout(),
                  ),
                ] else if (business && selected == 4) ...[
                  const _Title('مکان من'),
                  _ActionCard(
                    icon: Icons.storefront_rounded,
                    title: 'ثبت یا ویرایش اطلاعات مکان',
                    onTap: () => context.push('/place'),
                  ),
                  const SizedBox(height: 12),
                  _ActionCard(
                    icon: Icons.person_outline_rounded,
                    title: 'پروفایل حساب',
                    onTap: () => context.push('/profile'),
                  ),
                  const SizedBox(height: 12),
                  _ActionCard(
                    icon: Icons.logout_rounded,
                    title: 'خروج از حساب',
                    onTap: auth?.busy == true
                        ? null
                        : () => ref
                              .read(authControllerProvider.notifier)
                              .logout(),
                  ),
                ] else ...[
                  _Title(destinations[selected].title),
                  if (!business && selected == 0) ...[
                    const DiscoveryList(),
                  ] else if (business && selected == 0) ...[
                    const Text(
                      'پرتال اختصاصی مکان‌های قرار',
                      style: TextStyle(color: CafeColors.accent),
                    ),
                    const SizedBox(height: 20),
                    _ActionCard(
                      icon: Icons.storefront_rounded,
                      title: 'اطلاعات مکان من',
                      onTap: () => context.push('/place'),
                    ),
                  ] else if (!business && selected == 3) ...[
                    const Text(
                      'مکان‌ها و آفرهای قرار',
                      style: TextStyle(color: CafeColors.muted),
                    ),
                    const SizedBox(height: 18),
                    _ActionCard(
                      icon: Icons.location_on_outlined,
                      title: 'مشاهده استان‌ها و شهرها',
                      onTap: () => context.push('/locations'),
                    ),
                    const SizedBox(height: 18),
                    const VenueList(),
                  ] else ...[
                    const SizedBox(height: 18),
                    _EmptyCard(
                      icon: destinations[selected].icon,
                      text: 'این بخش در حال آماده‌سازی است.',
                    ),
                  ],
                ],
                if (auth?.failure != null) ...[
                  const SizedBox(height: 16),
                  FailureBanner(failure: auth?.failure),
                ],
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: CafeColors.surface),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              for (var index = 0; index < destinations.length; index++)
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => selected = index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 58,
                            height: 34,
                            decoration: BoxDecoration(
                              color: selected == index
                                  ? const Color(0xff4a1427)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Icon(
                              destinations[index].icon,
                              size: 23,
                              color: selected == index
                                  ? CafeColors.accent
                                  : CafeColors.muted,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            destinations[index].title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: selected == index
                                  ? CafeColors.accent
                                  : CafeColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Destination {
  const _Destination(this.title, this.icon);
  final String title;
  final IconData icon;
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Text(
      text,
      style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800),
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xff4a1427),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      text,
      style: const TextStyle(color: Color(0xffffb3c5), fontSize: 11),
    ),
  );
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: CafeColors.surface,
    borderRadius: BorderRadius.circular(18),
    child: ListTile(
      onTap: onTap,
      leading: Icon(icon, color: CafeColors.accent),
      title: Text(title),
      trailing: const Icon(Icons.chevron_left_rounded, color: CafeColors.muted),
    ),
  );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 50, horizontal: 20),
    decoration: BoxDecoration(
      color: CafeColors.surface,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      children: [
        Icon(icon, color: CafeColors.accent, size: 42),
        const SizedBox(height: 16),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: CafeColors.muted),
        ),
      ],
    ),
  );
}
