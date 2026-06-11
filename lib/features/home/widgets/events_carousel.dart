import 'package:flutter/material.dart';

class HomeEventsCarousel extends StatefulWidget {
  const HomeEventsCarousel({super.key});

  @override
  State<HomeEventsCarousel> createState() => _HomeEventsCarouselState();
}

class _HomeEventsCarouselState extends State<HomeEventsCarousel> {
  final ValueNotifier<int> _currentPageNotifier = ValueNotifier<int>(0);
  final PageController _controller = PageController();

  static const List<Map<String, dynamic>> _promoEvents = [
    {
      'title': 'Зуны флэш SALE',
      'subtitle': '70% хүртэл хямдрал • Хугацаа хязгаарлагдмал',
      'badge': 'FLASH SALE',
      'timeLabel': '02:47:18 үлдлээ',
      'gradStart': Color(0xFFB91C1C),
      'gradEnd': Color(0xFFF97316),
      'shadowColor': Color(0x59B91C1C), // Baked 35% alpha
      'icon': Icons.local_fire_department_rounded,
    },
    {
      'title': 'BRS Concert 2025',
      'subtitle': 'Улаанбаатар • 2025 оны 8-р сар',
      'badge': 'ТАСАЛБАР',
      'timeLabel': '24 өдөр үлдлээ',
      'gradStart': Color(0xFF5B21B6),
      'gradEnd': Color(0xFFDB2777),
      'shadowColor': Color(0x595B21B6),
      'icon': Icons.confirmation_number_rounded,
    },
    {
      'title': 'Технологийн баяр',
      'subtitle': 'Гар утас • Компьютер • Дагалдах хэрэгсэл',
      'badge': '50% OFF',
      'timeLabel': '7 өдөр үлдлээ',
      'gradStart': Color(0xFF0369A1),
      'gradEnd': Color(0xFF0891B2),
      'shadowColor': Color(0x590369A1),
      'icon': Icons.devices_rounded,
    },
    {
      'title': 'Наадам 2025',
      'subtitle': 'Үндэсний их баяр • Тасалбар захиалах',
      'badge': 'EVENT',
      'timeLabel': '1 сар үлдлээ',
      'gradStart': Color(0xFF064E3B),
      'gradEnd': Color(0xFF0D9488),
      'shadowColor': Color(0x59064E3B),
      'icon': Icons.stadium_rounded,
    },
    {
      'title': 'Хоолны хямдрал',
      'subtitle': 'Хоол хүргэлт • 30 минутын дотор',
      'badge': 'FOOD DEAL',
      'timeLabel': 'Өдөр бүр',
      'gradStart': Color(0xFFEA580C),
      'gradEnd': Color(0xFFFBBF24),
      'shadowColor': Color(0x59EA580C),
      'icon': Icons.restaurant_rounded,
    },
    {
      'title': 'Гоёл загварын баяр',
      'subtitle': 'Шилдэг брэндүүдийн шинэ цуглуулга',
      'badge': 'NEW SEASON',
      'timeLabel': '3 өдөр үлдлээ',
      'gradStart': Color(0xFF9D174D),
      'gradEnd': Color(0xFFEC4899),
      'shadowColor': Color(0x599D174D),
      'icon': Icons.checkroom_rounded,
    },
    {
      'title': 'Тоглоомын турнир',
      'subtitle': 'Онлайн тэмцээн • 1,000,000₮ шагнал',
      'badge': 'GAMING',
      'timeLabel': '5 өдөр үлдлээ',
      'gradStart': Color(0xFF1E1B4B),
      'gradEnd': Color(0xFF4F46E5),
      'shadowColor': Color(0x591E1B4B),
      'icon': Icons.sports_esports_rounded,
    },
    {
      'title': 'Аялал жуулчлал',
      'subtitle': 'Эко аялал • Монгол нутаг',
      'badge': 'TRAVEL',
      'timeLabel': '14 өдөр үлдлээ',
      'gradStart': Color(0xFF166534),
      'gradEnd': Color(0xFF16A34A),
      'shadowColor': Color(0x59166534),
      'icon': Icons.flight_rounded,
    },
    {
      'title': 'Ном & Боловсрол',
      'subtitle': 'Сурах бичиг 40% хямдрал',
      'badge': 'BOOK FAIR',
      'timeLabel': '10 өдөр үлдлээ',
      'gradStart': Color(0xFF92400E),
      'gradEnd': Color(0xFFD97706),
      'shadowColor': Color(0x5992400E),
      'icon': Icons.menu_book_rounded,
    },
    {
      'title': 'Спорт & Фитнесс',
      'subtitle': 'Дасгалын хэрэгсэл • Хямдрал',
      'badge': 'SPORT',
      'timeLabel': '20 өдөр үлдлээ',
      'gradStart': Color(0xFF0C4A6E),
      'gradEnd': Color(0xFF0284C7),
      'shadowColor': Color(0x590C4A6E),
      'icon': Icons.fitness_center_rounded,
    },
  ];

  @override
  void dispose() {
    _controller.dispose();
    _currentPageNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final titleColor = Theme.of(context).textTheme.titleMedium?.color;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: const Color(0xFFDBEAFE),
                borderRadius: BorderRadius.circular(7),
              ),
              child: const Icon(Icons.campaign_rounded, size: 14, color: Color(0xFF2563EB)),
            ),
            const SizedBox(width: 8),
            Text(
              'Урамшуулал & Эвэнт',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: titleColor),
            ),
            const Spacer(),
            // Only rebuild the fractional page indicator text
            ValueListenableBuilder<int>(
              valueListenable: _currentPageNotifier,
              builder: (_, page, __) {
                return Text(
                  '${page + 1}/${_promoEvents.length}',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600),
                );
              },
            ),
          ]),
        ),
        SizedBox(
          height: 136,
          child: PageView.builder(
            controller: _controller,
            itemCount: _promoEvents.length,
            onPageChanged: (i) => _currentPageNotifier.value = i,
            itemBuilder: (_, i) {
              final ev = _promoEvents[i];
              
              return RepaintBoundary(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [ev['gradStart'] as Color, ev['gradEnd'] as Color],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: ev['shadowColor'] as Color,
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: Stack(children: [
                      Positioned(
                        right: -15,
                        top: -20,
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0x12FFFFFF), 
                          ),
                        ),
                      ),
                      Positioned(
                        right: 40,
                        bottom: -25,
                        child: Container(
                          width: 70,
                          height: 70,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0x0DFFFFFF), 
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0x40FFFFFF),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  ev['badge'] as String,
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                                ),
                              ),
                            ]),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ev['title'] as String, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 2),
                                Text(ev['subtitle'] as String, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 11)),
                                const SizedBox(height: 6),
                                Row(children: [
                                  const Icon(Icons.timer_outlined, size: 12, color: Color(0xBFFFFFFF)),
                                  const SizedBox(width: 4),
                                  Text(
                                    ev['timeLabel'] as String,
                                    style: const TextStyle(color: Color(0xD9FFFFFF), fontSize: 11, fontWeight: FontWeight.w600),
                                  ),
                                ]),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 16,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: Icon(ev['icon'] as IconData, color: const Color(0x33FFFFFF), size: 56),
                        ),
                      ),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<int>(
          valueListenable: _currentPageNotifier,
          builder: (_, currentPage, _) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_promoEvents.length, (i) {
                final isSelected = currentPage == i;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 50),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: isSelected ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            );
          },
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}