import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/parking_provider.dart';

/// Shared search input synced with [ParkingProvider.searchQuery].
///
/// Reused by both the Availability and Map screens so search by parking
/// location name and address stays consistent with no duplicated logic.
class ParkingSearchBar extends StatefulWidget {
  const ParkingSearchBar({
    super.key,
    this.hintText = 'Search parking name or address...',
    this.focusNode,
    this.onChanged,
    this.onCleared,
    this.onSubmitted,
  });

  final String hintText;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onCleared;
  final ValueChanged<String>? onSubmitted;

  @override
  State<ParkingSearchBar> createState() => _ParkingSearchBarState();
}

class _ParkingSearchBarState extends State<ParkingSearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: context.read<ParkingProvider>().searchQuery,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = context.watch<ParkingProvider>().searchQuery;

    // Keep controller synchronized when search is cleared/reset externally.
    if (_controller.text != query) {
      _controller.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }

    return TextField(
      controller: _controller,
      focusNode: widget.focusNode,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: widget.hintText,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: query.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  _controller.clear();
                  context.read<ParkingProvider>().setSearchQuery('');
                  widget.onCleared?.call();
                },
                icon: const Icon(Icons.close_rounded),
              )
            : null,
      ),
      onChanged: (value) {
        context.read<ParkingProvider>().setSearchQuery(value);
        widget.onChanged?.call(value);
      },
      onSubmitted: widget.onSubmitted,
    );
  }
}
