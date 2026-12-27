import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:provider/provider.dart';

import '../constants/app_constants.dart';
import '../models/parking_location.dart';
import '../providers/parking_provider.dart';
import '../themes/app_colors.dart';
import '../widgets/availability_badge.dart';
import '../widgets/parking_filter_sheet.dart';
import '../widgets/parking_search_bar.dart';
import 'booking_screen.dart';

/// Interactive OpenStreetMap view of parking locations around Coimbatore, TN.
///
/// Features visually distinct Available/Limited/Full markers, smooth camera
/// movement, zoom controls, an interactive floating info panel, and tile
/// loading/error recovery states.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  final FocusNode _searchFocusNode = FocusNode();

  late final AnimationController _cameraAnimController;
  Animation<double>? _latAnim;
  Animation<double>? _lngAnim;
  Animation<double>? _zoomAnim;

  String? _selectedLocationId;
  bool _showSearchResults = false;
  bool _mapReady = false;
  int _tileErrorCount = 0;
  int _tileReloadKey = 0;

  @override
  void initState() {
    super.initState();
    _cameraAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addListener(_onCameraTick);
  }

  @override
  void dispose() {
    _cameraAnimController
      ..removeListener(_onCameraTick)
      ..dispose();
    _searchFocusNode.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _onCameraTick() {
    if (!_mapReady) return;
    final lat = _latAnim?.value;
    final lng = _lngAnim?.value;
    final zoom = _zoomAnim?.value;
    if (lat != null && lng != null && zoom != null) {
      _mapController.move(LatLng(lat, lng), zoom);
    }
  }

  void _animateTo(LatLng target, double targetZoom) {
    if (!_mapReady) return;
    final camera = _mapController.camera;
    final clampedZoom = targetZoom.clamp(
      AppConstants.minMapZoom,
      AppConstants.maxMapZoom,
    );

    final curve = CurvedAnimation(
      parent: _cameraAnimController,
      curve: Curves.easeInOutCubic,
    );
    _latAnim = Tween<double>(
      begin: camera.center.latitude,
      end: target.latitude,
    ).animate(curve);
    _lngAnim = Tween<double>(
      begin: camera.center.longitude,
      end: target.longitude,
    ).animate(curve);
    _zoomAnim = Tween<double>(
      begin: camera.zoom,
      end: clampedZoom,
    ).animate(curve);

    _cameraAnimController.forward(from: 0);
  }

  void _zoomBy(double delta) {
    if (!_mapReady) return;
    final camera = _mapController.camera;
    _animateTo(camera.center, camera.zoom + delta);
  }

  void _recenterMap() {
    setState(() => _selectedLocationId = null);
    _animateTo(
      const LatLng(
        AppConstants.defaultMapLat,
        AppConstants.defaultMapLng,
      ),
      AppConstants.defaultMapZoom,
    );
  }

  void _retryTiles() {
    setState(() {
      _tileErrorCount = 0;
      _tileReloadKey++;
    });
  }

  void _handleTileError() {
    if (!mounted) return;
    if (_tileErrorCount < 3) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() => _tileErrorCount++);
        }
      });
    }
  }

  void _onMarkerTap(ParkingLocation location) {
    _searchFocusNode.unfocus();
    setState(() {
      _selectedLocationId = location.id;
      _showSearchResults = false;
    });
    _animateTo(
      LatLng(location.latitude, location.longitude),
      (_mapReady ? _mapController.camera.zoom : AppConstants.defaultMapZoom)
          .clamp(13.8, 16.0),
    );
  }

  void _selectSearchResult(ParkingLocation location) {
    _searchFocusNode.unfocus();
    setState(() {
      _selectedLocationId = location.id;
      _showSearchResults = false;
    });
    _animateTo(LatLng(location.latitude, location.longitude), 15.0);
  }

  void _openDetails(ParkingLocation location) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingScreen(locationId: location.id),
      ),
    );
  }

  Widget _legendItem(
    BuildContext context, {
    required String label,
    required String status,
    required IconData icon,
  }) {
    final color = AppColors.statusAccent(context, status);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 15),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }

  Widget _mapControlButton({
    required BuildContext context,
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: AppColors.cardBorder(context),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: theme.colorScheme.primary),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parking = context.watch<ParkingProvider>();
    final locations = parking.filteredLocations;
    final searchMatches = locations;
    final hasQuery = parking.searchQuery.trim().isNotEmpty;

    ParkingLocation? selectedLocation;
    if (_selectedLocationId != null) {
      for (final loc in locations) {
        if (loc.id == _selectedLocationId) {
          selectedLocation = loc;
          break;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Coimbatore Parking Map'),
        actions: [
          IconButton(
            tooltip: 'Recenter map',
            onPressed: _recenterMap,
            icon: const Icon(Icons.my_location_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(
                AppConstants.defaultMapLat,
                AppConstants.defaultMapLng,
              ),
              initialZoom: AppConstants.defaultMapZoom,
              minZoom: AppConstants.minMapZoom,
              maxZoom: AppConstants.maxMapZoom,
              onMapReady: () {
                if (mounted) {
                  setState(() => _mapReady = true);
                }
              },
              onTap: (_, __) {
                _searchFocusNode.unfocus();
                if (_selectedLocationId != null || _showSearchResults) {
                  setState(() {
                    _selectedLocationId = null;
                    _showSearchResults = false;
                  });
                }
              },
            ),
            children: [
              TileLayer(
                key: ValueKey(_tileReloadKey),
                urlTemplate: AppConstants.osmTileUrl,
                userAgentPackageName: AppConstants.packageName,
                tileDisplay: const TileDisplay.fadeIn(),
                errorTileCallback: (tile, error, stackTrace) =>
                    _handleTileError(),
              ),
              MarkerLayer(
                markers: [
                  for (final location in locations)
                    Marker(
                      point: LatLng(location.latitude, location.longitude),
                      width: _selectedLocationId == location.id ? 72 : 58,
                      height: _selectedLocationId == location.id ? 74 : 62,
                      alignment: Alignment.topCenter,
                      child: _ParkingMarker(
                        location: location,
                        isSelected: _selectedLocationId == location.id,
                        onTap: () => _onMarkerTap(location),
                      ),
                    ),
                ],
              ),
            ],
          ),
          Positioned(
            top: AppSpacing.md,
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Material(
                  elevation: 3,
                  borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
                  color: theme.colorScheme.surface,
                  child: ParkingSearchBar(
                    focusNode: _searchFocusNode,
                    onChanged: (value) {
                      setState(
                        () => _showSearchResults = value.trim().isNotEmpty,
                      );
                    },
                    onCleared: () {
                      _searchFocusNode.unfocus();
                      setState(() => _showSearchResults = false);
                    },
                    onSubmitted: (_) {
                      if (searchMatches.isNotEmpty) {
                        _selectSearchResult(searchMatches.first);
                      }
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: ParkingFilterBar(compact: true),
                ),
                if (!_showSearchResults &&
                    locations.isEmpty &&
                    parking.hasActiveFilters) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    elevation: 3,
                    color: theme.colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppSpacing.controlRadius),
                      side: AppColors.cardBorder(context),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.filter_list_off_rounded,
                            size: 18,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'No map locations match your active filters.',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          TextButton(
                            onPressed: parking.resetFilters,
                            child: const Text('Reset Filters'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (_showSearchResults && hasQuery) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: Card(
                      elevation: 4,
                      color: theme.colorScheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppSpacing.cardRadius),
                        side: AppColors.cardBorder(context),
                      ),
                      child: searchMatches.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.search_off_rounded,
                                    color: theme.colorScheme.outline,
                                    size: 32,
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    'No parking found for "${parking.searchQuery.trim()}"',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  TextButton.icon(
                                    onPressed: () {
                                      parking.setSearchQuery('');
                                      setState(
                                        () => _showSearchResults = false,
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Clear search'),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.xs,
                              ),
                              itemCount: searchMatches.length,
                              separatorBuilder: (_, __) => Divider(
                                height: 1,
                                color: theme.colorScheme.outlineVariant
                                    .withOpacity(0.5),
                              ),
                              itemBuilder: (context, index) {
                                final loc = searchMatches[index];
                                return ListTile(
                                  dense: true,
                                  leading: Icon(
                                    Icons.location_on_outlined,
                                    color: AppColors.statusAccent(
                                      context,
                                      loc.availabilityStatus,
                                    ),
                                  ),
                                  title: Text(
                                    loc.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  subtitle: Text(
                                    '${loc.address}  •  ${loc.availableSlots}/${loc.totalSlots} free',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  trailing: Text(
                                    '${AppConstants.currencySymbol}${loc.hourlyRate.toStringAsFixed(0)}/hr',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: theme.colorScheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  onTap: () => _selectSearchResult(loc),
                                );
                              },
                            ),
                    ),
                  ),
                ],
                if (!_mapReady) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    elevation: 2,
                    color: theme.colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppSpacing.badgeRadius),
                    ),
                    child: const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text('Loading map...'),
                        ],
                      ),
                    ),
                  ),
                ],
                if (_tileErrorCount > 0) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    elevation: 2,
                    color: theme.colorScheme.errorContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppSpacing.controlRadius),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.wifi_off_rounded,
                            size: 18,
                            color: theme.colorScheme.onErrorContainer,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Some map tiles failed to load. Check internet connection.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onErrorContainer,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _retryTiles,
                            child: Text(
                              'Retry',
                              style: TextStyle(
                                color: theme.colorScheme.onErrorContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            right: AppSpacing.lg,
            bottom: selectedLocation != null ? 248 : 84,
            child: Column(
              children: [
                _mapControlButton(
                  context: context,
                  icon: Icons.add_rounded,
                  tooltip: 'Zoom in',
                  onPressed: () => _zoomBy(1.0),
                ),
                const SizedBox(height: AppSpacing.sm),
                _mapControlButton(
                  context: context,
                  icon: Icons.remove_rounded,
                  tooltip: 'Zoom out',
                  onPressed: () => _zoomBy(-1.0),
                ),
                const SizedBox(height: AppSpacing.sm),
                _mapControlButton(
                  context: context,
                  icon: Icons.my_location_rounded,
                  tooltip: 'Center on Coimbatore',
                  onPressed: _recenterMap,
                ),
              ],
            ),
          ),
          Positioned(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom: AppSpacing.md,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.12),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: selectedLocation != null
                      ? _ParkingInfoPanel(
                          key: ValueKey(selectedLocation.id),
                          location: selectedLocation,
                          onClose: () =>
                              setState(() => _selectedLocationId = null),
                          onViewDetails: () => _openDetails(selectedLocation!),
                        )
                      : Card(
                          key: const ValueKey('legend'),
                          elevation: 2,
                          color: theme.colorScheme.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppSpacing.badgeRadius),
                            side: AppColors.cardBorder(context),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: 10,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _legendItem(
                                  context,
                                  label: 'Available',
                                  status: 'available',
                                  icon: Icons.local_parking_rounded,
                                ),
                                _legendItem(
                                  context,
                                  label: 'Limited',
                                  status: 'limited',
                                  icon: Icons.hourglass_bottom_rounded,
                                ),
                                _legendItem(
                                  context,
                                  label: 'Full',
                                  status: 'full',
                                  icon: Icons.block_rounded,
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 4),
                Text(
                  '© OpenStreetMap contributors',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    backgroundColor: theme.colorScheme.surface.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Visually distinct marker widget for Available, Limited, and Full states.
class _ParkingMarker extends StatelessWidget {
  const _ParkingMarker({
    required this.location,
    required this.isSelected,
    required this.onTap,
  });

  final ParkingLocation location;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = location.availabilityStatus;
    final statusColor = AppColors.statusAccent(context, status);

    final (IconData icon, String label, BorderRadius radius) = switch (status) {
      'Available' => (
          Icons.local_parking_rounded,
          '${location.availableSlots}',
          BorderRadius.circular(999),
        ),
      'Limited' => (
          Icons.hourglass_bottom_rounded,
          '${location.availableSlots}',
          BorderRadius.circular(14),
        ),
      _ => (
          Icons.block_rounded,
          'FULL',
          BorderRadius.circular(10),
        ),
    };

    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: isSelected ? 1.15 : 1.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: isSelected ? 52 : 46,
              height: isSelected ? 52 : 46,
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: radius,
                border: Border.all(
                  color: isSelected ? theme.colorScheme.primary : Colors.white,
                  width: isSelected ? 3.5 : 2.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? theme.colorScheme.primary.withOpacity(0.45)
                        : Colors.black26,
                    blurRadius: isSelected ? 12 : 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 17),
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
            CustomPaint(
              size: const Size(12, 7),
              painter: _PinPointerPainter(
                color: isSelected ? theme.colorScheme.primary : statusColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinPointerPainter extends CustomPainter {
  const _PinPointerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PinPointerPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Non-modal floating info panel so the user can keep interacting with the map.
class _ParkingInfoPanel extends StatelessWidget {
  const _ParkingInfoPanel({
    super.key,
    required this.location,
    required this.onClose,
    required this.onViewDetails,
  });

  final ParkingLocation location;
  final VoidCallback onClose;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor =
        AppColors.statusAccent(context, location.availabilityStatus);
    final occupancyPct = (location.occupancyRatio * 100).round();

    return Card(
      elevation: 4,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius + 4),
        side: AppColors.cardBorder(context),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        location.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              location.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                AvailabilityBadge(status: location.availabilityStatus),
                const SizedBox(width: 2),
                IconButton(
                  tooltip: 'Close panel',
                  visualDensity: VisualDensity.compact,
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            LinearProgressIndicator(
              value: location.occupancyRatio,
              minHeight: 7,
              color: statusColor,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppSpacing.badgeRadius),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.sm,
              children: [
                _InfoMetric(
                  label: 'Total Slots',
                  value: '${location.totalSlots}',
                ),
                _InfoMetric(
                  label: 'Available',
                  value: '${location.availableSlots}',
                  valueColor: statusColor,
                ),
                _InfoMetric(
                  label: 'Occupancy',
                  value: '$occupancyPct%',
                ),
                _InfoMetric(
                  label: 'Charge',
                  value:
                      '${AppConstants.currencySymbol}${location.hourlyRate.toStringAsFixed(0)}/hr',
                  valueColor: theme.colorScheme.primary,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: onViewDetails,
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('View Parking Details'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoMetric extends StatelessWidget {
  const _InfoMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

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
        const SizedBox(height: 1),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
