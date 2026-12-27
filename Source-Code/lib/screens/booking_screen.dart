import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_constants.dart';
import '../models/parking_location.dart';
import '../models/parking_slot.dart';
import '../providers/parking_provider.dart';
import '../themes/app_colors.dart';
import '../widgets/availability_badge.dart';
import 'booking_confirmation_screen.dart';

/// Parking slot selection and reservation screen.
///
/// Displays clear Available / Selected / Occupied states, prevents selecting
/// unavailable slots, shows the selected slot summary and charges, and updates
/// reactively whenever bookings are created or cancelled.
class BookingScreen extends StatefulWidget {
  const BookingScreen({
    super.key,
    required this.locationId,
  });

  final String locationId;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _vehicleController = TextEditingController();

  String? _selectedSlotId;
  int _selectedHours = 2;
  DateTime _startTime = DateTime.now();

  @override
  void dispose() {
    _vehicleController.dispose();
    super.dispose();
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startTime),
    );
    if (picked == null || !mounted) return;
    final now = DateTime.now();
    var candidate = DateTime(
      now.year,
      now.month,
      now.day,
      picked.hour,
      picked.minute,
    );
    if (candidate.isBefore(now.subtract(const Duration(minutes: 5)))) {
      candidate = candidate.add(const Duration(days: 1));
    }
    setState(() => _startTime = candidate);
  }

  void _onSlotTap(ParkingSlot slot) {
    if (!slot.isAvailable) {
      final reason = slot.status == SlotStatus.maintenance
          ? 'is under maintenance and unavailable.'
          : 'is currently occupied and cannot be selected.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Slot ${slot.label} $reason'),
            duration: const Duration(seconds: 2),
          ),
        );
      return;
    }

    setState(() {
      _selectedSlotId = _selectedSlotId == slot.id ? null : slot.id;
    });
  }

  void _reviewBooking(ParkingLocation location, ParkingSlot? selectedSlot) {
    if (selectedSlot == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Please select an available parking slot first.'),
          ),
        );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final endTime = _startTime.add(Duration(hours: _selectedHours));
    final parking = context.read<ParkingProvider>();
    if (parking.hasOverlappingBooking(
      locationId: location.id,
      slotId: selectedSlot.id,
      startTime: _startTime,
      endTime: endTime,
    )) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Slot ${selectedSlot.label} already has an overlapping booking for this time.',
            ),
          ),
        );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingConfirmationScreen(
          location: location,
          slot: selectedSlot,
          vehicleNumber: _vehicleController.text.trim().toUpperCase(),
          durationHours: _selectedHours,
          startTime: _startTime,
        ),
      ),
    );
  }

  Widget _slotLegend(BuildContext context, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final location =
        context.watch<ParkingProvider>().findById(widget.locationId);

    if (location == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Book Slot')),
        body: const Center(child: Text('Parking location not found.')),
      );
    }

    // Resolve the active selected slot and ensure occupied slots cannot stay selected.
    ParkingSlot? selectedSlot;
    if (_selectedSlotId != null) {
      for (final slot in location.slots) {
        if (slot.id == _selectedSlotId && !slot.isOccupied) {
          selectedSlot = slot;
          break;
        }
      }
      if (selectedSlot == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() => _selectedSlotId = null);
          }
        });
      }
    }

    final estimatedCost = location.hourlyRate * _selectedHours;
    final availableColor = AppColors.statusAccent(context, 'available');
    final occupiedColor = AppColors.statusAccent(context, 'full');

    return Scaffold(
      appBar: AppBar(
        title: Text(location.name),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          location.name,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      AvailabilityBadge(status: location.availabilityStatus),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          location.address,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${location.availableSlots} Available  •  ${location.occupiedSlots} Occupied',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${AppConstants.currencySymbol}${location.hourlyRate.toStringAsFixed(0)}/hr',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (location.availableSlots == 0) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.block_rounded,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'All slots are currently occupied. Please choose another location or check back later.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg + 4),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text('Select a Parking Slot', style: theme.textTheme.titleMedium),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  _slotLegend(context, availableColor, 'Free'),
                  _slotLegend(context, theme.colorScheme.primary, 'Selected'),
                  _slotLegend(context, occupiedColor, 'Occupied'),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: location.slots.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: AppSpacing.sm,
              crossAxisSpacing: AppSpacing.sm,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, index) {
              final slot = location.slots[index];
              final isSelected = selectedSlot?.id == slot.id;

              final Color bg;
              final Color fg;
              final Color borderColor;
              final IconData icon;

              if (slot.status == SlotStatus.maintenance) {
                final maintColor = AppColors.statusAccent(context, 'limited');
                bg = maintColor.withOpacity(0.14);
                fg = maintColor;
                borderColor = maintColor.withOpacity(0.5);
                icon = Icons.build_outlined;
              } else if (slot.isOccupied) {
                bg = occupiedColor.withOpacity(0.12);
                fg = occupiedColor;
                borderColor = occupiedColor.withOpacity(0.4);
                icon = Icons.block_rounded;
              } else if (isSelected) {
                bg = theme.colorScheme.primary;
                fg = theme.colorScheme.onPrimary;
                borderColor = theme.colorScheme.primary;
                icon = Icons.check_circle_rounded;
              } else {
                bg = availableColor.withOpacity(0.12);
                fg = availableColor;
                borderColor = availableColor.withOpacity(0.45);
                icon = slot.vehicleType == 'Bike'
                    ? Icons.two_wheeler_rounded
                    : Icons.directions_car_outlined;
              }

              return Semantics(
                button: true,
                enabled: !slot.isOccupied,
                selected: isSelected,
                label:
                    'Slot ${slot.label}, ${slot.isOccupied ? 'occupied' : 'available'}',
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
                  onTap: () => _onSlotTap(slot),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.controlRadius),
                      border: Border.all(
                        color: borderColor,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, color: fg, size: 16),
                        const SizedBox(height: 2),
                        Text(
                          slot.label,
                          style: TextStyle(
                            color: fg,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          slot.status == SlotStatus.maintenance
                              ? 'Maint.'
                              : (slot.isOccupied
                                  ? 'Occupied'
                                  : slot.vehicleType),
                          style: TextStyle(
                            color: fg,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          if (selectedSlot != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Card(
              elevation: 0,
              color: theme.colorScheme.primaryContainer.withOpacity(0.35),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                side: BorderSide(
                  color: theme.colorScheme.primary.withOpacity(0.35),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md + 2),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.local_parking_rounded,
                        color: theme.colorScheme.onPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selected: Slot ${selectedSlot.label} (${selectedSlot.vehicleType})',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${location.name}  •  ${AppConstants.currencySymbol}${location.hourlyRate.toStringAsFixed(0)}/hr',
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
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg + 4),
          Text('Booking Details', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm + 2),
          TextFormField(
            controller: _vehicleController,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Vehicle Number',
              hintText: 'e.g. TN 38 AB 1234',
              prefixIcon: Icon(Icons.directions_car_outlined),
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) {
                return 'Enter your vehicle number';
              }
              if (text.length < 4) {
                return 'Enter a valid vehicle number';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ActionChip(
                avatar: const Icon(Icons.schedule_rounded, size: 16),
                label: Text('Start: ${_formatTime(_startTime)}'),
                onPressed: _pickStartTime,
              ),
              ActionChip(
                label: const Text('Now'),
                onPressed: () => setState(() => _startTime = DateTime.now()),
              ),
              ActionChip(
                label: const Text('+1 hr'),
                onPressed: () => setState(
                  () => _startTime =
                      DateTime.now().add(const Duration(hours: 1)),
                ),
              ),
              ActionChip(
                label: const Text('+2 hr'),
                onPressed: () => setState(
                  () => _startTime =
                      DateTime.now().add(const Duration(hours: 2)),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg + 4),
          Text('Booking Duration', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm + 2),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final hours in AppConstants.bookingDurationsHours)
                ChoiceChip(
                  label: Text('$hours hr'),
                  selected: _selectedHours == hours,
                  onSelected: (_) => setState(() => _selectedHours = hours),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Card(
            elevation: 0,
            color: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              side: AppColors.cardBorder(context),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Applicable Charge',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$_selectedHours hr × ${AppConstants.currencySymbol}${location.hourlyRate.toStringAsFixed(0)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${AppConstants.currencySymbol}${estimatedCost.toStringAsFixed(0)}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: selectedSlot == null
                ? null
                : () => _reviewBooking(location, selectedSlot),
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text(
              selectedSlot == null
                  ? 'Select an Available Slot'
                  : 'Review Booking (${selectedSlot.label})',
            ),
          ),
        ],
      ),
      ),
    );
  }
}
