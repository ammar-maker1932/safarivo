import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../services/wishlist_service.dart';
import '../tours/tour_details_screen.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  late final WishlistService _service;
  final ScrollController _scrollController = ScrollController(
    keepScrollOffset: false,
  );

  @override
  void initState() {
    super.initState();
    _service = WishlistService.instance;
    _service.addListener(_onWishlistChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _service.load();
    });
  }

  void _onWishlistChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _service.removeListener(_onWishlistChanged);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = _service;
    final tours = service.items;
    debugPrint('[WishlistScreen] Rendering ${tours.length} saved trips');
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Saved Trips',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.bold,
            fontFamily: 'serif',
          ),
        ),
        centerTitle: false,
      ),
      body: tours.isEmpty
          ? _buildEmptyState(service)
          : ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: tours.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final tour = tours[index];
                return Card(
                  color: Colors.white,
                  elevation: 1,
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.lightGreenPill,
                      child: Icon(
                        Icons.landscape_rounded,
                        color: AppColors.forestGreen,
                      ),
                    ),
                    title: Text(
                      tour['name'] ?? 'Saved trip',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      [tour['location'], tour['price']]
                          .whereType<String>()
                          .where((value) => value.isNotEmpty)
                          .join(' · '),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    trailing: IconButton(
                      tooltip: 'Remove from saved trips',
                      icon: const Icon(
                        Icons.favorite_rounded,
                        color: Colors.redAccent,
                      ),
                      onPressed: () async {
                        try {
                          await _service.removeTour(tour);
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Could not remove this saved trip. Try again.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TourDetailsScreen(tour: tour),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildEmptyState(WishlistService service) {
    final title = service.isLoading
        ? 'Loading your saved trips…'
        : service.loadError != null
        ? 'Could not load saved trips'
        : 'Your saved trips list is empty';
    final subtitle = service.isLoading
        ? 'Checking your account for saved tours.'
        : service.loadError ??
              'Save the tours you love and find them here anytime.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 90,
              width: 90,
              decoration: const BoxDecoration(
                color: AppColors.lightGreenPill,
                shape: BoxShape.circle,
              ),
              child: service.isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(28),
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : Icon(
                      service.loadError == null
                          ? Icons.favorite_border_rounded
                          : Icons.cloud_off_rounded,
                      size: 42,
                      color: AppColors.forestGreen,
                    ),
            ),
            const SizedBox(height: 22),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            if (service.loadError != null && !service.isLoading) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: service.load,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
