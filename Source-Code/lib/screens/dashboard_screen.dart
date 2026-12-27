import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_constants.dart';
import '../providers/auth_provider.dart';
import '../providers/parking_provider.dart';
import '../themes/app_colors.dart';
import '../widgets/parking_filter_sheet.dart';
import '../widgets/parking_location_card.dart';
import '../widgets/parking_search_bar.dart';
import '../widgets/stat_card.dart';
import 'booking_screen.dart';

/// Parking availability dashboard with shared search, filters, and logout button.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.logout_rounded),
        title: const Text('Logout'),
        content: const Text(
          'Are you sure you want to log out and switch user?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<AuthProvider>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final parking = context.watch<ParkingProvider>();
    final user = auth.currentUser;
    final locations = parking.filteredLocations;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.local_parking_rounded,
                color: theme.colorScheme.onPrimary,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(AppConstants.appName),
                  if (user != null)
                    Text(
                      'Signed in as ${user.displayName}${user.isAdmin ? ' (Admin)' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: !parking.isInitialized
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withOpacity(0.45),
              borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
              border: Border.all(
                color: theme.colorScheme.primary.withOpacity(0.25),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Demo Data: Showing simulated parking availability around Coimbatore.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: 'Total Slots',
                  value: '${parking.totalSlots}',
                  icon: Icons.local_parking_rounded,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: StatCard(
                  label: 'Available',
                  value: '${parking.availableSlots}',
                  icon: Icons.check_circle_outline,
                  color: AppColors.statusAccent(context, 'available'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: StatCard(
                  label: 'Occupied',
                  value: '${parking.occupiedSlots}',
                  icon: Icons.directions_car_outlined,
                  color: AppColors.statusAccent(context, 'full'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const ParkingSearchBar(),
          const SizedBox(height: AppSpacing.sm + 2),
          const ParkingFilterBar(),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Nearby Parking',
                style: theme.textTheme.titleMedium,
              ),
              Text(
                '${locations.length} found',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          if (locations.isEmpty)
            Card(
              elevation: 0,
              color: theme.colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                side: AppColors.cardBorder(context),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 40,
                  horizontal: AppSpacing.lg,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.filter_list_off_rounded,
                      size: 48,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'No parking locations match your active filters.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (parking.hasActiveFilters) ...[
                      const SizedBox(height: AppSpacing.md),
                      OutlinedButton.icon(
                        onPressed: parking.resetFilters,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Reset Filters'),
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            for (final location in locations)
              ParkingLocationCard(
                location: location,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookingScreen(locationId: location.id),
                    ),
                  );
                },
              ),
        ],
      ),
    );
  }
}
