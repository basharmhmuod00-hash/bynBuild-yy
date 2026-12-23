import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/update_banner.dart';
import 'admin_screen.dart';
import 'custom_request_screen.dart';
import 'orders_screen.dart';
import 'product_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = '';
  String _category = '';
  bool _onlyFavs = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      floatingActionButton: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (!store.customOrderEnabled) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            backgroundColor: kGold,
            foregroundColor: const Color(0xFF1A1408),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CustomRequestScreen()),
              );
            },
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: const Text(
              'طلب خاص',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          );
        },
      ),
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final all = store.gifts;
            final cats = store.categories;
            var list = all.where((g) {
              if (_category.isNotEmpty && g.category != _category) return false;
              if (_onlyFavs && !store.isFavorite(g.id)) return false;
              if (_query.isNotEmpty &&
                  !g.title.contains(_query) &&
                  !g.desc.contains(_query) &&
                  !g.category.contains(_query)) {
                return false;
              }
              return true;
            }).toList();
            // المميز أولاً
            list.sort((a, b) => (b.featured ? 1 : 0).compareTo(a.featured ? 1 : 0));

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _header(context)),
                const SliverToBoxAdapter(child: UpdateBanner()),
                if (cats.isNotEmpty || store.favorites.isNotEmpty)
                  SliverToBoxAdapter(child: _chips(cats)),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: SectionTitle('تشكيلة الهدايا (${list.length})'),
                  ),
                ),
                if (list.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(
                        'لا توجد هدايا مطابقة',
                        style: TextStyle(color: Colors.white54),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 0.70,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => _GiftCard(gift: list[i]),
                        childCount: list.length,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _chips(List<String> cats) {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        children: [
          _chip(
            label: 'الكل',
            selected: _category.isEmpty && !_onlyFavs,
            onTap: () => setState(() {
              _category = '';
              _onlyFavs = false;
            }),
          ),
          for (final c in cats)
            _chip(
              label: c,
              selected: _category == c,
              onTap: () => setState(() {
                _category = _category == c ? '' : c;
                _onlyFavs = false;
              }),
            ),
          _chip(
            label: '❤ المفضلة',
            selected: _onlyFavs,
            onTap: () => setState(() {
              _onlyFavs = !_onlyFavs;
              _category = '';
            }),
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Material(
        color: selected ? kGold : kField,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: selected ? const Color(0xFF1A1408) : Colors.white70,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B1608), Color(0xFF0A0A0C)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        border: Border(
          bottom: BorderSide(color: kGold.withOpacity(0.28)),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onLongPress: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminScreen()),
                  );
                },
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: goldGradient,
                    boxShadow: [
                      BoxShadow(color: Color(0x66D4AF37), blurRadius: 16),
                    ],
                  ),
                  child: const Icon(
                    Icons.card_giftcard,
                    color: Color(0xFF1A1408),
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.shopName,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: kGoldLight,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      store.subtitle,
                      style: const TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'طلباتي',
                icon: const Icon(Icons.receipt_long_outlined, color: kGoldLight),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const OrdersScreen()),
                  );
                },
              ),
            ],
          ),
          if (store.announcement.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: kGold.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kGold.withOpacity(0.35)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.campaign_outlined, color: kGold, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      store.announcement,
                      style: const TextStyle(
                        color: kGoldLight,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            onChanged: (v) => setState(() => _query = v.trim()),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'ابحث عن هدية...',
              prefixIcon: const Icon(Icons.search, color: kGold),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: kGold.withOpacity(0.35)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: kGold.withOpacity(0.30)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GiftCard extends StatelessWidget {
  final Gift gift;
  const _GiftCard({required this.gift});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ProductScreen(gift: gift)),
          );
        },
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: goldBorderBox(radius: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: 'gift_${gift.id}',
                      child: giftImage(gift.image),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        height: 44,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xCC0A0A0C)],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          gradient: goldGradient,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.chat,
                                size: 12, color: Color(0xFF1A1408)),
                            SizedBox(width: 4),
                            Text(
                              'اطلب الآن',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1A1408),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (gift.badge.isNotEmpty || gift.featured)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xCC0A0A0C),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: kGold.withOpacity(0.6)),
                          ),
                          child: Text(
                            gift.badge.isNotEmpty
                                ? '${gift.featured ? '⭐ ' : ''}${gift.badge}'
                                : '⭐ مميز',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: kGoldLight,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 6,
                      right: 6,
                      child: ListenableBuilder(
                        listenable: store,
                        builder: (context, _) {
                          final fav = store.isFavorite(gift.id);
                          return GestureDetector(
                            onTap: () => store.toggleFavorite(gift.id),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xAA0A0A0C),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: kGold.withOpacity(0.35),
                                ),
                              ),
                              child: Icon(
                                fav ? Icons.favorite : Icons.favorite_border,
                                color: fav ? kDanger : kGoldLight,
                                size: 16,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      gift.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (store.showPrices)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              gift.price.isNotEmpty ? gift.price : 'السعر عند الطلب',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: kGold,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (gift.oldPrice.isNotEmpty)
                            Text(
                              gift.oldPrice,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.white38,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                        ],
                      )
                    else
                      Text(
                        gift.category.isNotEmpty ? gift.category : 'هدية',
                        style: const TextStyle(fontSize: 12, color: kGold),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
