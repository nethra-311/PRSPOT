import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_constants.dart';
import '../models/booking.dart';
import '../providers/auth_provider.dart';
import '../providers/parking_provider.dart';
import '../themes/app_colors.dart';
import '../widgets/availability_badge.dart';

/// Displays booking history with status filters, detailed view, and
/// confirmation-guarded cancellation that updates persisted availability.
class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  BookingStatus? _selectedFilter;

  String _formatDate(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} $hour:$minute';
  }

  String _statusLabel(BookingStatus status) {
    return '${status.name[0].toUpperCase()}${status.name.substring(1)}';
  }

  Future<void> _confirmCancel(Booking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.cancel_outlined),
        title: const Text('Cancel Booking?'),
        content: Text(
          'Cancel reservation ${booking.referenceCode} for slot ${booking.slotLabel} at ${booking.locationName}? The slot will become available again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Booking'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel Booking'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<ParkingProvider>().cancelBooking(booking.id);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Cancelled ${booking.referenceCode}. Slot ${booking.slotLabel} is now available.',
              ),
            ),
          );
      }
    }
  }

  void _showBookingDetails(Booking booking, bool showUserName) {
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Booking Details',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                AvailabilityBadge(status: _statusLabel(booking.status)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _DetailRow(label: 'Booking ID', value: booking.referenceCode),
            _DetailRow(label: 'Location', value: booking.locationName),
            _DetailRow(label: 'Slot Number', value: booking.slotLabel),
            _DetailRow(label: 'Vehicle Number', value: booking.vehicleNumber),
            if (showUserName)
              _DetailRow(label: 'Booked By', value: booking.userName),
            const Divider(height: 20),
            _DetailRow(
              label: 'Booked On',
              value: _formatDate(booking.bookedAt),
            ),
            _DetailRow(
              label: 'Start Time',
              value: _formatDate(booking.startTime),
            ),
            _DetailRow(
              label: 'End Time',
              value: _formatDate(booking.endTime),
            ),
            _DetailRow(
              label: 'Duration',
              value:
                  '${booking.durationHours} hr${booking.durationHours == 1 ? '' : 's'}',
            ),
            const Divider(height: 20),
            _DetailRow(
              label: 'Hourly Rate',
              value:
                  '${AppConstants.currencySymbol}${booking.hourlyRate.toStringAsFixed(0)}/hr',
            ),
            _DetailRow(
              label: 'Estimated Charge',
              value:
                  '${AppConstants.currencySymbol}${booking.totalCost.toStringAsFixed(0)}',
              highlight: true,
            ),
            if (booking.canCancel) ...[
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                ),
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _confirmCancel(booking);
                },
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Cancel Booking'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.watch<AuthProvider>().currentUser;
    final parking = context.watch<ParkingProvider>();

    if (user == null) {
      return const SizedBox.shrink();
    }

    final allUserBookings = parking.bookingsForUser(user);
    final activeCount =
        allUserBookings.where((b) => b.status == BookingStatus.active).length;
    final completedCount = allUserBookings
        .where((b) => b.status == BookingStatus.completed)
        .length;
    final cancelledCount = allUserBookings
        .where((b) => b.status == BookingStatus.cancelled)
        .length;

    final visibleBookings = _selectedFilter == null
        ? allUserBookings
        : allUserBookings.where((b) => b.status == _selectedFilter).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(user.isAdmin ? 'All Bookings' : 'My Bookings'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('All (${allUserBookings.length})'),
                  selected: _selectedFilter == null,
                  onSelected: (_) => setState(() => _selectedFilter = null),
                ),
                const SizedBox(width: AppSpacing.sm),
                ChoiceChip(
                  label: Text('Active ($activeCount)'),
                  selected: _selectedFilter == BookingStatus.active,
                  onSelected: (_) =>
                      setState(() => _selectedFilter = BookingStatus.active),
                ),
                const SizedBox(width: AppSpacing.sm),
                ChoiceChip(
                  label: Text('Completed ($completedCount)'),
                  selected: _selectedFilter == BookingStatus.completed,
                  onSelected: (_) =>
                      setState(() => _selectedFilter = BookingStatus.completed),
                ),
                const SizedBox(width: AppSpacing.sm),
                ChoiceChip(
                  label: Text('Cancelled ($cancelledCount)'),
                  selected: _selectedFilter == BookingStatus.cancelled,
                  onSelected: (_) =>
                      setState(() => _selectedFilter = BookingStatus.cancelled),
                ),
              ],
            ),
          ),
          Expanded(
            child: visibleBookings.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer
                                  .withOpacity(0.5),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.receipt_long_outlined,
                              size: 48,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            _selectedFilter == null
                                ? 'No bookings yet'
                                : 'No ${_statusLabel(_selectedFilter!).toLowerCase()} bookings',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _selectedFilter == null
                                ? 'Reserve a parking slot from the Map or Availability tab.'
                                : 'Try switching to another filter to see more reservations.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (_selectedFilter != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            OutlinedButton(
                              onPressed: () =>
                                  setState(() => _selectedFilter = null),
                              child: const Text('Show All Bookings'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    itemCount: visibleBookings.length,
                    itemBuilder: (context, index) {
                      final booking = visibleBookings[index];

                      return Card(
                        elevation: 0,
                        color: theme.colorScheme.surface,
                        margin: const EdgeInsets.only(bottom: AppSpacing.md),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.cardRadius),
                          side: AppColors.cardBorder(context),
                        ),
                        child: InkWell(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.cardRadius),
                          onTap: () =>
                              _showBookingDetails(booking, user.isAdmin),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        booking.locationName,
                                        style: theme.textTheme.titleMedium,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    AvailabilityBadge(
                                      status: _statusLabel(booking.status),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'ID: ${booking.referenceCode}  •  ${booking.vehicleNumber}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Wrap(
                                  spacing: AppSpacing.sm,
                                  runSpacing: AppSpacing.xs,
                                  children: [
                                    Chip(
                                      avatar: const Icon(
                                        Icons.local_parking_rounded,
                                        size: 16,
                                      ),
                                      label: Text('Slot ${booking.slotLabel}'),
                                    ),
                                    Chip(
                                      avatar: const Icon(
                                        Icons.schedule_rounded,
                                        size: 16,
                                      ),
                                      label: Text('${booking.durationHours} hr'),
                                    ),
                                    Chip(
                                      avatar: Icon(
                                        Icons.payments_outlined,
                                        size: 16,
                                        color: theme.colorScheme.primary,
                                      ),
                                      label: Text(
                                        '${AppConstants.currencySymbol}${booking.totalCost.toStringAsFixed(0)}',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  '${user.isAdmin ? '${booking.userName}  •  ' : ''}${_formatDate(booking.bookedAt)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton.icon(
                                      onPressed: () => _showBookingDetails(
                                        booking,
                                        user.isAdmin,
                                      ),
                                      icon: const Icon(
                                        Icons.visibility_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Details'),
                                    ),
                                    if (booking.canCancel) ...[
                                      const SizedBox(width: AppSpacing.sm),
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            _confirmCancel(booking),
                                        icon: const Icon(
                                          Icons.cancel_outlined,
                                          size: 18,
                                        ),
                                        label: const Text('Cancel'),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: (highlight
                      ? theme.textTheme.titleMedium
                      : theme.textTheme.bodyMedium)
                  ?.copyWith(
                fontWeight: FontWeight.w700,
                color: highlight ? theme.colorScheme.primary : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
