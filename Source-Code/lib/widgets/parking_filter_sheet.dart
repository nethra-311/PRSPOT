import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_constants.dart';
import '../providers/parking_provider.dart';
import '../themes/app_colors.dart';

/// Opens the shared Material 3 filter sheet used by Availability and Map screens.
Future<void> showParkingFilterSheet(BuildContext context) {
  final theme = Theme.of(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => const _ParkingFilterSheetContent(),
  );
}

class _ParkingFilterSheetContent extends StatelessWidget {
  const _ParkingFilterSheetContent();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parking = context.watch<ParkingProvider>();
    final matchCount = parking.filteredLocations.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Filter Parking',
                  style: theme.textTheme.titleLarge,
                ),
              ),
              if (parking.hasActiveFilters)
                TextButton.icon(
                  onPressed: parking.resetFilters,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Reset All'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Availability Status', style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: parking.selectedStatus == null,
                onSelected: (_) => parking.setSelectedStatus(null),
              ),
              for (final status in AppConstants.availabilityStatuses)
                ChoiceChip(
                  label: Text(status),
                  selected: parking.selectedStatus == status,
                  onSelected: (selected) {
                    parking.setSelectedStatus(selected ? status : null);
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Parking Category', style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: parking.selectedCategory == null,
                onSelected: (_) => parking.setSelectedCategory(null),
              ),
              for (final category in AppConstants.parkingCategories)
                ChoiceChip(
                  label: Text(category),
                  selected: parking.selectedCategory == category,
                  onSelected: (selected) {
                    parking.setSelectedCategory(selected ? category : null);
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Maximum Hourly Charge', style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ChoiceChip(
                label: const Text('Any Price'),
                selected: parking.maxHourlyRate == null,
                onSelected: (_) => parking.setMaxHourlyRate(null),
              ),
              for (final rate in AppConstants.maxRateFilterOptions)
                ChoiceChip(
                  label: Text(
                    '≤ ${AppConstants.currencySymbol}${rate.toInt()}/hr',
                  ),
                  selected: parking.maxHourlyRate == rate,
                  onSelected: (selected) {
                    parking.setMaxHourlyRate(selected ? rate : null);
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.check_rounded),
            label: Text(
              'Show $matchCount ${matchCount == 1 ? 'Location' : 'Locations'}',
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal bar displaying the Filters button (with active count badge),
/// removable active filter chips, and a Reset Filters action.
class ParkingFilterBar extends StatelessWidget {
  const ParkingFilterBar({
    super.key,
    this.compact = false,
  });

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parking = context.watch<ParkingProvider>();
    final activeCount = parking.activeFilterCount;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilterChip(
            avatar: Icon(
              Icons.tune_rounded,
              size: 18,
              color: activeCount > 0
                  ? theme.colorScheme.onPrimaryContainer
                  : theme.colorScheme.primary,
            ),
            label: Text(
              activeCount > 0 ? 'Filters ($activeCount)' : 'Filters',
            ),
            selected: activeCount > 0,
            backgroundColor: compact ? theme.colorScheme.surface : null,
            onSelected: (_) => showParkingFilterSheet(context),
          ),
          if (parking.selectedStatus != null) ...[
            const SizedBox(width: AppSpacing.sm),
            InputChip(
              label: Text(parking.selectedStatus!),
              backgroundColor: compact ? theme.colorScheme.surface : null,
              onDeleted: () => parking.setSelectedStatus(null),
            ),
          ],
          if (parking.selectedCategory != null) ...[
            const SizedBox(width: AppSpacing.sm),
            InputChip(
              label: Text(parking.selectedCategory!),
              backgroundColor: compact ? theme.colorScheme.surface : null,
              onDeleted: () => parking.setSelectedCategory(null),
            ),
          ],
          if (parking.maxHourlyRate != null) ...[
            const SizedBox(width: AppSpacing.sm),
            InputChip(
              label: Text(
                '≤ ${AppConstants.currencySymbol}${parking.maxHourlyRate!.toInt()}/hr',
              ),
              backgroundColor: compact ? theme.colorScheme.surface : null,
              onDeleted: () => parking.setMaxHourlyRate(null),
            ),
          ],
          if (parking.hasActiveFilters) ...[
            const SizedBox(width: AppSpacing.sm),
            ActionChip(
              avatar: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Reset Filters'),
              backgroundColor: compact ? theme.colorScheme.surface : null,
              onPressed: parking.resetFilters,
            ),
          ],
        ],
      ),
    );
  }
}
