import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../constants/app_constants.dart';
import '../models/booking.dart';
import '../models/parking_location.dart';
import '../models/parking_slot.dart';
import '../providers/auth_provider.dart';
import '../providers/parking_provider.dart';
import '../themes/app_colors.dart';
import '../widgets/availability_badge.dart';
import '../widgets/stat_card.dart';

/// Admin management dashboard showing live analytics, occupancy charts,
/// booking summaries, quick actions, and full facility/slot controls.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _scrollController = ScrollController();
  final _locationsKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToLocations() {
    final targetContext = _locationsKey.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  Future<void> _showLocationDialog(
    BuildContext context, {
    ParkingLocation? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: existing?.name ?? '');
    final addressController =
        TextEditingController(text: existing?.address ?? '');
    final latController = TextEditingController(
      text: (existing?.latitude ?? AppConstants.defaultMapLat)
          .toStringAsFixed(4),
    );
    final lngController = TextEditingController(
      text: (existing?.longitude ?? AppConstants.defaultMapLng)
          .toStringAsFixed(4),
    );
    final rateController = TextEditingController(
      text: existing != null ? existing.hourlyRate.toStringAsFixed(0) : '40',
    );
    final slotsController = TextEditingController(
      text: existing != null ? '${existing.totalSlots}' : '10',
    );
    final descController =
        TextEditingController(text: existing?.description ?? '');
    var selectedCategory =
        existing?.category ?? AppConstants.parkingCategories.first;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          icon: Icon(
            existing == null
                ? Icons.add_location_alt_outlined
                : Icons.edit_location_alt_outlined,
          ),
          title: Text(existing == null ? 'Add Location' : 'Edit Location'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration:
                        const InputDecoration(labelText: 'Location Name'),
                    validator: (value) {
                      if (value == null || value.trim().length < 2) {
                        return 'Enter a valid location name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  TextFormField(
                    controller: addressController,
                    decoration: const InputDecoration(labelText: 'Address'),
                    validator: (value) {
                      if (value == null || value.trim().length < 4) {
                        return 'Enter a valid address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: latController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration:
                              const InputDecoration(labelText: 'Latitude'),
                          validator: (value) {
                            final parsed = double.tryParse(value?.trim() ?? '');
                            if (parsed == null || parsed < -90 || parsed > 90) {
                              return '-90 to 90';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: TextFormField(
                          controller: lngController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration:
                              const InputDecoration(labelText: 'Longitude'),
                          validator: (value) {
                            final parsed = double.tryParse(value?.trim() ?? '');
                            if (parsed == null ||
                                parsed < -180 ||
                                parsed > 180) {
                              return '-180 to 180';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  DropdownButtonFormField<String>(
                    value: selectedCategory,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: [
                      for (final category in AppConstants.parkingCategories)
                        DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => selectedCategory = value);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: rateController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText:
                                'Rate (${AppConstants.currencySymbol}/hr)',
                          ),
                          validator: (value) {
                            final parsed = double.tryParse(value?.trim() ?? '');
                            if (parsed == null || parsed <= 0) {
                              return 'Rate > 0';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: TextFormField(
                          controller: slotsController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Capacity'),
                          validator: (value) {
                            final parsed = int.tryParse(value?.trim() ?? '');
                            if (parsed == null || parsed < 1 || parsed > 200) {
                              return '1 to 200';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  TextFormField(
                    controller: descController,
                    decoration: const InputDecoration(
                      labelText: 'Description (optional)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && context.mounted) {
      final name = nameController.text.trim();
      final address = addressController.text.trim();
      final latitude = double.parse(latController.text.trim());
      final longitude = double.parse(lngController.text.trim());
      final rate = double.parse(rateController.text.trim());
      final totalSlots = int.parse(slotsController.text.trim());

      final provider = context.read<ParkingProvider>();
      if (existing == null) {
        await provider.addLocation(
          name: name,
          address: address,
          latitude: latitude,
          longitude: longitude,
          hourlyRate: rate,
          totalSlots: totalSlots,
          category: selectedCategory,
          description: descController.text,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text('Added $name.')));
        }
      } else {
        await provider.updateLocation(
          locationId: existing.id,
          name: name,
          address: address,
          latitude: latitude,
          longitude: longitude,
          hourlyRate: rate,
          totalSlots: totalSlots,
          category: selectedCategory,
          description: descController.text,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text('Updated $name.')));
        }
      }
    }

    nameController.dispose();
    addressController.dispose();
    latController.dispose();
    lngController.dispose();
    rateController.dispose();
    slotsController.dispose();
    descController.dispose();
  }

  Future<void> _showUpdateChargeDialog(BuildContext context) async {
    final provider = context.read<ParkingProvider>();
    if (provider.locations.isEmpty) return;

    var selected = provider.locations.first;
    final rateController = TextEditingController(
      text: selected.hourlyRate.toStringAsFixed(0),
    );

    final updated = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          icon: const Icon(Icons.payments_outlined),
          title: const Text('Update Parking Charges'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selected.id,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Location'),
                items: [
                  for (final loc in provider.locations)
                    DropdownMenuItem(
                      value: loc.id,
                      child: Text(loc.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (id) {
                  final match = provider.findById(id ?? '');
                  if (match != null) {
                    setDialogState(() {
                      selected = match;
                      rateController.text =
                          match.hourlyRate.toStringAsFixed(0);
                    });
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: rateController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText:
                      'New Hourly Rate (${AppConstants.currencySymbol})',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );

    if (updated == true && context.mounted) {
      final newRate = double.tryParse(rateController.text.trim());
      if (newRate != null && newRate > 0) {
        await provider.updateLocation(
          locationId: selected.id,
          name: selected.name,
          address: selected.address,
          hourlyRate: newRate,
          totalSlots: selected.totalSlots,
          category: selected.category,
          description: selected.description,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  'Updated ${selected.name} rate to ${AppConstants.currencySymbol}${newRate.toStringAsFixed(0)}/hr.',
                ),
              ),
            );
        }
      }
    }

    rateController.dispose();
  }

  Future<void> _showSlotDialog(
    BuildContext context, {
    required ParkingLocation location,
    ParkingSlot? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final labelController = TextEditingController(text: existing?.label ?? '');
    var vehicleType = existing?.vehicleType ?? 'Car';
    var status = existing?.status ?? SlotStatus.available;
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          icon: Icon(
            existing == null
                ? Icons.add_box_outlined
                : Icons.edit_outlined,
          ),
          title: Text(
            existing == null
                ? 'Add Slot to ${location.name}'
                : 'Manage Slot ${existing.label}',
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: labelController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Slot Label',
                      hintText: 'e.g. GP-13',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter a slot label';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  DropdownButtonFormField<String>(
                    value: vehicleType,
                    decoration:
                        const InputDecoration(labelText: 'Vehicle Type'),
                    items: const [
                      DropdownMenuItem(value: 'Car', child: Text('Car')),
                      DropdownMenuItem(value: 'Bike', child: Text('Bike')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => vehicleType = value);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  DropdownButtonFormField<SlotStatus>(
                    value: status,
                    decoration: const InputDecoration(
                      labelText: 'Availability State',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: SlotStatus.available,
                        child: Text('Available'),
                      ),
                      DropdownMenuItem(
                        value: SlotStatus.occupied,
                        child: Text('Occupied'),
                      ),
                      DropdownMenuItem(
                        value: SlotStatus.maintenance,
                        child: Text('Maintenance'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => status = value);
                      }
                    },
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      errorText!,
                      style: TextStyle(
                        color: Theme.of(dialogContext).colorScheme.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            if (existing != null)
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(dialogContext).colorScheme.error,
                ),
                onPressed: () async {
                  final err =
                      await context.read<ParkingProvider>().removeSlot(
                            locationId: location.id,
                            slotId: existing.id,
                          );
                  if (err != null) {
                    setDialogState(() => errorText = err);
                  } else if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }
                },
                child: const Text('Remove'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final provider = context.read<ParkingProvider>();
                final err = existing == null
                    ? await provider.addSlot(
                        locationId: location.id,
                        label: labelController.text,
                        vehicleType: vehicleType,
                        status: status,
                      )
                    : await provider.updateSlot(
                        locationId: location.id,
                        slotId: existing.id,
                        label: labelController.text,
                        vehicleType: vehicleType,
                        status: status,
                      );
                if (err != null) {
                  setDialogState(() => errorText = err);
                } else if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    labelController.dispose();
  }

  Future<void> _showBackupDialog(BuildContext context) async {
    final provider = context.read<ParkingProvider>();
    final exported = provider.exportBackupJson();
    final importController = TextEditingController();
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          icon: const Icon(Icons.backup_outlined),
          title: const Text('Backup & Restore Data'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All locations and bookings are stored offline on this device. Copy the JSON snapshot below to keep a backup.',
                  style: Theme.of(dialogContext).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: exported));
                    if (dialogContext.mounted) {
                      ScaffoldMessenger.of(dialogContext)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('Backup JSON copied to clipboard.'),
                          ),
                        );
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy Backup JSON'),
                ),
                const Divider(height: 24),
                TextField(
                  controller: importController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Restore from JSON',
                    hintText: 'Paste a ParkSpot backup JSON here...',
                  ),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    errorText!,
                    style: TextStyle(
                      color: Theme.of(dialogContext).colorScheme.error,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
            FilledButton(
              onPressed: () async {
                final text = importController.text.trim();
                if (text.isEmpty) {
                  setDialogState(
                    () => errorText = 'Paste a backup JSON before restoring.',
                  );
                  return;
                }
                final err = await provider.restoreBackupJson(text);
                if (err != null) {
                  setDialogState(() => errorText = err);
                } else if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text('ParkSpot data restored successfully.'),
                      ),
                    );
                }
              },
              child: const Text('Restore'),
            ),
          ],
        ),
      ),
    );

    importController.dispose();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ParkingLocation location,
  ) async {
    final bookingCount = context
        .read<ParkingProvider>()
        .allBookings
        .where((b) => b.locationId == location.id)
        .length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('Delete Location?'),
        content: Text(
          bookingCount > 0
              ? 'Remove ${location.name} (${location.totalSlots} slots) from the map and availability list? Its $bookingCount booking record(s) will remain safely preserved in Booking History.'
              : 'Remove ${location.name} and its ${location.totalSlots} slots from ParkSpot?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<ParkingProvider>().deleteLocation(location.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Deleted ${location.name}.')),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final parking = context.watch<ParkingProvider>();
    final locations = parking.locations;
    final bookings = parking.allBookings;

    if (!auth.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Dashboard')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Card(
                elevation: 0,
                color: theme.colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  side: AppColors.cardBorder(context),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.admin_panel_settings_outlined,
                          size: 40,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Admin Access Required',
                        style: theme.textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Sign out and log in with an admin account (e.g. admin / admin123) to add, edit, or manage parking locations.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      FilledButton.icon(
                        onPressed: () => auth.logout(),
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Switch to Admin Account'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final totalLocations = locations.length;
    final totalSlots = parking.totalSlots;
    final availableSlots = parking.availableSlots;
    final occupiedSlots = parking.occupiedSlots;
    final fullLocations =
        locations.where((loc) => loc.availableSlots == 0).length;
    final occupancyRatio = totalSlots == 0 ? 0.0 : occupiedSlots / totalSlots;

    final activeBookings =
        bookings.where((b) => b.status == BookingStatus.active).length;
    final cancelledBookings =
        bookings.where((b) => b.status == BookingStatus.cancelled).length;
    final estimatedRevenue = bookings
        .where((b) => b.status != BookingStatus.cancelled)
        .fold<double>(0, (sum, b) => sum + b.totalCost);

    final availableColor = AppColors.statusAccent(context, 'available');
    final occupiedColor = AppColors.statusAccent(context, 'full');
    final limitedColor = AppColors.statusAccent(context, 'limited');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showLocationDialog(context),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add Location'),
      ),
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          96,
        ),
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
                  Icons.tune_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Manual Demo Mode: Slot states configured here are simulated locally (not connected to live IoT sensors).',
                    style: theme.textTheme.bodySmall?.copyWith(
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
                  label: 'Locations',
                  value: '$totalLocations',
                  icon: Icons.location_city_rounded,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: StatCard(
                  label: 'Total Slots',
                  value: '$totalSlots',
                  icon: Icons.local_parking_rounded,
                  color: theme.colorScheme.secondary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: StatCard(
                  label: 'Full Lots',
                  value: '$fullLocations',
                  icon: Icons.warning_amber_rounded,
                  color: fullLocations > 0 ? occupiedColor : limitedColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: 'Available Slots',
                  value: '$availableSlots',
                  icon: Icons.check_circle_outline,
                  color: availableColor,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: StatCard(
                  label: 'Occupied Slots',
                  value: '$occupiedSlots',
                  icon: Icons.directions_car_outlined,
                  color: occupiedColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Quick Actions', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ActionChip(
                avatar: Icon(
                  Icons.add_location_alt_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                label: const Text('Add Location'),
                onPressed: () => _showLocationDialog(context),
              ),
              ActionChip(
                avatar: Icon(
                  Icons.grid_view_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                label: const Text('Manage Slots'),
                onPressed: _scrollToLocations,
              ),
              ActionChip(
                avatar: Icon(
                  Icons.payments_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                label: const Text('Update Charges'),
                onPressed: () => _showUpdateChargeDialog(context),
              ),
              ActionChip(
                avatar: Icon(
                  Icons.backup_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                label: const Text('Backup / Export'),
                onPressed: () => _showBackupDialog(context),
              ),
            ],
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
                  Text('Occupancy Overview', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      SizedBox(
                        width: 112,
                        height: 112,
                        child: CustomPaint(
                          painter: _OccupancyDonutPainter(
                            occupiedRatio: occupancyRatio,
                            occupiedColor: occupiedColor,
                            availableColor: availableColor,
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${(occupancyRatio * 100).round()}%',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Occupied',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ChartLegendRow(
                              color: occupiedColor,
                              label: 'Occupied',
                              value: '$occupiedSlots slots',
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _ChartLegendRow(
                              color: availableColor,
                              label: 'Available',
                              value: '$availableSlots slots',
                            ),
                            const Divider(height: 18),
                            _ChartLegendRow(
                              color: theme.colorScheme.primary,
                              label: 'Total Capacity',
                              value: '$totalSlots slots',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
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
                  Text('Booking Summary', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: AppSpacing.lg,
                    runSpacing: AppSpacing.sm,
                    children: [
                      _SummaryMetric(
                        label: 'Total',
                        value: '${bookings.length}',
                      ),
                      _SummaryMetric(
                        label: 'Active',
                        value: '$activeBookings',
                        color: availableColor,
                      ),
                      _SummaryMetric(
                        label: 'Cancelled',
                        value: '$cancelledBookings',
                        color: occupiedColor,
                      ),
                      _SummaryMetric(
                        label: 'Est. Revenue',
                        value:
                            '${AppConstants.currencySymbol}${estimatedRevenue.toStringAsFixed(0)}',
                        color: theme.colorScheme.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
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
                    'Facility Occupancy Chart',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final location in locations) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            location.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          '${location.occupiedSlots}/${location.totalSlots} (${AppConstants.currencySymbol}${location.hourlyRate.toStringAsFixed(0)}/hr)',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    LinearProgressIndicator(
                      value: location.occupancyRatio,
                      minHeight: 8,
                      color: AppColors.statusAccent(
                        context,
                        location.availabilityStatus,
                      ),
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.badgeRadius),
                    ),
                    const SizedBox(height: AppSpacing.sm + 2),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Manage Locations & Slots (${locations.length})',
            key: _locationsKey,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          for (final location in locations)
            Card(
              elevation: 0,
              color: theme.colorScheme.surface,
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                side: AppColors.cardBorder(context),
              ),
              child: ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                title: Text(
                  location.name,
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: Text(
                  '${location.category}  •  ${AppConstants.currencySymbol}${location.hourlyRate.toStringAsFixed(0)}/hr  •  ${location.availableSlots}/${location.totalSlots} free',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                trailing: AvailabilityBadge(status: location.availabilityStatus),
                childrenPadding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          location.address,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Coords: ${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}  •  Bookings: ${bookings.where((b) => b.locationId == location.id).length}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          '${location.totalSlots} total = ${location.availableSlots} free + ${location.occupiedSlots} occupied + ${location.maintenanceSlots} maint.',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Tap any slot to edit status or vehicle type:',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final slot in location.slots)
                        ActionChip(
                          avatar: Icon(
                            switch (slot.status) {
                              SlotStatus.available =>
                                Icons.check_circle_outline,
                              SlotStatus.occupied => Icons.block_rounded,
                              SlotStatus.maintenance => Icons.build_outlined,
                            },
                            size: 15,
                            color: switch (slot.status) {
                              SlotStatus.available => availableColor,
                              SlotStatus.occupied => occupiedColor,
                              SlotStatus.maintenance => limitedColor,
                            },
                          ),
                          label: Text(slot.label),
                          onPressed: () => _showSlotDialog(
                            context,
                            location: location,
                            existing: slot,
                          ),
                        ),
                      ActionChip(
                        avatar: Icon(
                          Icons.add_rounded,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        label: const Text('Add Slot'),
                        onPressed: () => _showSlotDialog(
                          context,
                          location: location,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            _showLocationDialog(context, existing: location),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                        ),
                        onPressed: () => _confirmDelete(context, location),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Delete'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _OccupancyDonutPainter extends CustomPainter {
  const _OccupancyDonutPainter({
    required this.occupiedRatio,
    required this.occupiedColor,
    required this.availableColor,
  });

  final double occupiedRatio;
  final Color occupiedColor;
  final Color availableColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 14.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(strokeWidth / 2);

    final bgPaint = Paint()
      ..color = availableColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final fgPaint = Paint()
      ..color = occupiedColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, 0, math.pi * 2, false, bgPaint);
    if (occupiedRatio > 0) {
      canvas.drawArc(
        arcRect,
        -math.pi / 2,
        math.pi * 2 * occupiedRatio.clamp(0.0, 1.0),
        false,
        fgPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OccupancyDonutPainter oldDelegate) {
    return oldDelegate.occupiedRatio != occupiedRatio ||
        oldDelegate.occupiedColor != occupiedColor ||
        oldDelegate.availableColor != availableColor;
  }
}

class _ChartLegendRow extends StatelessWidget {
  const _ChartLegendRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}
