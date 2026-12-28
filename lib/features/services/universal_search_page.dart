import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../profile/presentation/widgets/discovery_list.dart';
import '../venues/presentation/pages/venue_list.dart';
import 'service_support.dart';

class UniversalSearchPage extends ConsumerStatefulWidget {
  const UniversalSearchPage({super.key});
  @override
  ConsumerState<UniversalSearchPage> createState() =>
      _UniversalSearchPageState();
}

class _UniversalSearchPageState extends ConsumerState<UniversalSearchPage> {
  final input = TextEditingController();
  String term = '';
  bool people = false;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(servicePreferencesProvider);
    final discovery = prefs.asData?.value['discoveryEnabled'] == true;
    return Scaffold(
      appBar: AppBar(title: const Text('جست‌وجو در کافه‌دیت')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: input,
            maxLength: 100,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => setState(() => term = input.text.trim()),
            decoration: InputDecoration(
              labelText: 'نام کاربری، نام شخص یا نام مکان',
              suffixIcon: IconButton(
                icon: const Icon(Icons.search),
                onPressed: () => setState(() => term = input.text.trim()),
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('مکان‌ها'),
                selected: !people || !discovery,
                onSelected: (_) => setState(() => people = false),
              ),
              if (discovery)
                ChoiceChip(
                  label: const Text('افراد'),
                  selected: people,
                  onSelected: (_) => setState(() => people = true),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (prefs.isLoading)
            const LinearProgressIndicator()
          else if (prefs.hasError)
            ServiceFailure(
              error: prefs.error!,
              retry: () => ref.invalidate(servicePreferencesProvider),
            )
          else if (term.isEmpty)
            const Text(
              'نام را وارد کن و جست‌وجو را بزن؛ فیلترهای شهر و فاصله هم در نتایج در دسترس‌اند.',
            )
          else if (people && discovery)
            DiscoveryList(key: ValueKey('people/$term'), initialSearch: term)
          else
            VenueList(
              key: ValueKey('venues/$term/$discovery'),
              initialSearch: term,
              forDating: discovery,
            ),
        ],
      ),
    );
  }
}
