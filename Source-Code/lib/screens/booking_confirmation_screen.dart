import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_constants.dart';
import '../models/parking_location.dart';
import '../models/parking_slot.dart';
import '../providers/auth_provider.dart';
import '../providers/parking_provider.dart';
import '../themes/app_colors.dart';

/// Review and confirmation page shown before a booking is saved locally.
class BookingConfirmationScreen extends StatefulWidget {
  const BookingConfirmationScreen({
    super.key,
    required this.location,
    required this.slot,
    required this.vehicleNumber,
    required this.durationHours,
    required this.startTime,
  });

  final ParkingLocation location;
  final ParkingSlot slot;
  final String vehicleNumber;
  final int durationHours;
  final DateTime startTime;

  @override
  State<BookingConfirmationScreen> createState() =>
      _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  bool _saving = false;

  String _formatDateTime(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year}  $hour:$minute';
  }

  Future<void> _confirmAndSave() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    setState(() => _saving = true);
    final parking = context.read<ParkingProvider>();
    final booking = await parking.bookSlot(
      user: user,
      locationId: widget.location.id,
      slotId: widget.slot.id,
      durationHours: widget.durationHours,
      vehicleNumber: widget.vehicleNumber,
      startTime: widget.startTime,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (booking != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Booking confirmed! Ref: ${booking.referenceCode} • Slot ${booking.slotLabel}',
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      final message = parking.lastBookingError ??
          'Unable to complete booking. Please try again.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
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
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final endTime = widget.startTime.add(Duration(hours: widget.durationHours));
    final totalCost = widget.location.hourlyRate * widget.durationHours;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirm Booking'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Card(
            elevation: 0,
            color: theme.colorScheme.primaryContainer.withOpacity(0.35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              side: BorderSide(
                color: theme.colorScheme.primary.withOpacity(0.28),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.assignment_turned_in_outlined,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Review Before Saving',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'A unique booking reference will be generated when you confirm.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            elevation: 0,
            color: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              side: AppColors.cardBorder(context),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reservation Details',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _detailRow(context, 'Facility', widget.location.name),
                  _detailRow(context, 'Address', widget.location.address),
                  _detailRow(
                    context,
                    'Parking Slot',
                    '${widget.slot.label} (${widget.slot.vehicleType})',
                  ),
                  _detailRow(
                    context,
                    'Vehicle Number',
                    widget.vehicleNumber.trim().toUpperCase(),
                  ),
                  const Divider(height: 20),
                  _detailRow(
                    context,
                    'Start Time',
                    _formatDateTime(widget.startTime),
                  ),
                  _detailRow(
                    context,
                    'End Time',
                    _formatDateTime(endTime),
                  ),
                  _detailRow(
                    context,
                    'Duration',
                    '${widget.durationHours} hour${widget.durationHours == 1 ? '' : 's'}',
                  ),
                  const Divider(height: 20),
                  _detailRow(
                    context,
                    'Hourly Rate',
                    '${AppConstants.currencySymbol}${widget.location.hourlyRate.toStringAsFixed(0)}/hr',
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Estimated Total',
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          '${AppConstants.currencySymbol}${totalCost.toStringAsFixed(0)}',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton.icon(
            onPressed: _saving ? null : _confirmAndSave,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline_rounded),
            label: Text(_saving ? 'Saving...' : 'Confirm & Save Booking'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _saving ? null : () => Navigator.pop(context),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit Details'),
          ),
        ],
      ),
    );
  }
}
