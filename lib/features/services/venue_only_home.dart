import 'reservation_counter.dart';
import 'universal_search_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../auth/presentation/controllers/auth_controller.dart';
import '../venues/presentation/pages/venue_list.dart';
import '../../shared/presentation/widgets/cafe_logo.dart';
import 'reservations_page.dart';

class VenueOnlyHome extends ConsumerStatefulWidget {
  const VenueOnlyHome({super.key});
  @override
  ConsumerState<VenueOnlyHome> createState() => _VenueOnlyHomeState();
}

class _VenueOnlyHomeState extends ConsumerState<VenueOnlyHome> {
  int index = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      actions: [
        IconButton(
          tooltip: 'جست‌وجوی افراد و مکان‌ها',
          icon: const Icon(Icons.search),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const UniversalSearchPage()),
          ),
        ),
        TextButton.icon(
          onPressed: () => context.push('/services'),
          icon: const Icon(Icons.swap_horiz),
          label: const Text('مسیر مکان‌ها'),
        ),
      ],
      title: const Row(
        children: [CafeLogo(size: 36), SizedBox(width: 12), Text('کافه‌دیت')],
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (index == 0) ...[
          Text(
            'مکان مناسب برای برنامهٔ تو',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const Text('تولد، دورهمی، جلسه کاری و مناسبت‌های دیگر'),
          const SizedBox(height: 20),
          const VenueList(forDating: false),
        ],
        if (index == 1) const ReservationsList(venue: false),
        if (index == 2) ...[
          for (final a in const [
            (Icons.account_balance_wallet_outlined, 'کیف پول من', '/wallet'),
            (Icons.tune, 'تغییر مسیر خدمات', '/services'),
          ])
            Card(
              child: ListTile(
                leading: Icon(a.$1),
                title: Text(a.$2),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => context.push(a.$3),
              ),
            ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.privacy_tip_outlined),
              title: Text('حساب جست‌وجوی مکان'),
              subtitle: Text(
                'پروفایل آشنایی لازم نیست و در کشف افراد نمایش داده نمی‌شوی.',
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
            icon: const Icon(Icons.logout),
            label: const Text('خروج از حساب'),
          ),
        ],
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: index,
      onDestinationSelected: (i) => setState(() => index = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.location_on_outlined),
          label: 'مکان‌ها',
        ),
        NavigationDestination(
          icon: ReservationCountBadge(child: Icon(Icons.assignment_outlined)),
          label: 'درخواست‌ها',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          label: 'حساب من',
        ),
      ],
    ),
  );
}
