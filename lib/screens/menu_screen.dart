import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/menu_provider.dart';
import '../theme.dart';
import '../widgets/notification_bell.dart';
import '../widgets/product_sheet.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    // Lấy từ khóa hiện có của provider để ô tìm kiếm luôn khớp bộ lọc.
    _search = TextEditingController(text: context.read<MenuProvider>().query);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Nút + trên thẻ món: thêm nhanh 1 ly size S (bánh thì không có size).
  void _quickAdd(Product product) {
    context.read<CartProvider>().add(
      product,
      size: product.hasSize ? 'S' : null,
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã thêm ${product.name} vào giỏ'),
          duration: const Duration(milliseconds: 1300),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.dark,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final menu = context.watch<MenuProvider>();
    final favs = context.watch<FavoritesProvider>();
    final name = context.watch<AuthProvider>().displayName;
    final products = menu.filtered(favs.ids);
    final topSellers = menu.topSellerIds;

    final noFavoritesYet =
        menu.onlyFavorites && favs.ids.isEmpty && menu.query.trim().isEmpty;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.isEmpty ? 'Xin chào!' : 'Xin chào, $name',
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Hôm nay bạn muốn uống gì?',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.dark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const NotificationBell(color: AppColors.dark),
                ],
              ),
            ),

            // Ô tìm kiếm + lọc yêu thích + sắp xếp
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: (v) =>
                          context.read<MenuProvider>().setQuery(v),
                      decoration: InputDecoration(
                        hintText: 'Tìm món...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: menu.query.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  _search.clear();
                                  context.read<MenuProvider>().setQuery('');
                                },
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Chỉ hiện món yêu thích',
                    isSelected: menu.onlyFavorites,
                    onPressed: () =>
                        context.read<MenuProvider>().toggleOnlyFavorites(),
                    icon: const Icon(Icons.favorite_border),
                    selectedIcon: const Icon(
                      Icons.favorite,
                      color: AppColors.error,
                    ),
                  ),
                  PopupMenuButton<SortMode>(
                    tooltip: 'Sắp xếp',
                    initialValue: menu.sort,
                    icon: Icon(
                      Icons.sort,
                      color: menu.sort == SortMode.none
                          ? AppColors.dark
                          : AppColors.brown,
                    ),
                    onSelected: (m) => context.read<MenuProvider>().setSort(m),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: SortMode.none,
                        child: Text('Mặc định'),
                      ),
                      PopupMenuItem(
                        value: SortMode.sold,
                        child: Text('Bán chạy nhất'),
                      ),
                      PopupMenuItem(
                        value: SortMode.priceAsc,
                        child: Text('Giá tăng dần'),
                      ),
                      PopupMenuItem(
                        value: SortMode.priceDesc,
                        child: Text('Giá giảm dần'),
                      ),
                      PopupMenuItem(
                        value: SortMode.name,
                        child: Text('Tên A → Z'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Nhóm món
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: menu.categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final c = menu.categories[i];
                  final selected = c.id == menu.selected.id;
                  return Center(
                    child: ChoiceChip(
                      label: Text(c.name),
                      selected: selected,
                      onSelected: (_) => context.read<MenuProvider>().select(c),
                      selectedColor: AppColors.cream,
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: selected ? AppColors.brown : AppColors.border,
                      ),
                      labelStyle: const TextStyle(color: AppColors.dark),
                      showCheckmark: false,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // Danh sách món
            Expanded(
              child: products.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            noFavoritesYet ? '💔' : '🔍',
                            style: const TextStyle(fontSize: 48),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            noFavoritesYet
                                ? 'Bạn chưa có món yêu thích nào'
                                : 'Không tìm thấy món phù hợp',
                            style: const TextStyle(
                              fontSize: 16,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      itemCount: products.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final p = products[i];
                        final fav = favs.isFavorite(p.id);
                        final hot = topSellers.contains(p.id);
                        return GestureDetector(
                          onTap: () => showProductSheet(context, p),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.line),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppColors.cream,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    p.icon,
                                    style: const TextStyle(fontSize: 32),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              p.name,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.text,
                                              ),
                                            ),
                                          ),
                                          if (hot)
                                            Container(
                                              margin: const EdgeInsets.only(
                                                left: 6,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFFEBE0),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: const Text(
                                                '🔥 Bán chạy',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.warning,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        p.description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        p.priceText,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.brown,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 36,
                                  ),
                                  onPressed: () => context
                                      .read<FavoritesProvider>()
                                      .toggle(p.id),
                                  icon: Icon(
                                    fav
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: fav
                                        ? AppColors.error
                                        : AppColors.muted,
                                  ),
                                ),
                                IconButton.filled(
                                  onPressed: () => _quickAdd(p),
                                  icon: const Icon(Icons.add),
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.brown,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
