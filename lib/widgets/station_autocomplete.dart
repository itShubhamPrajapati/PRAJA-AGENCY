import 'dart:async';
import 'package:flutter/material.dart';
import '../models/station.dart';
import '../services/station_service.dart';
import '../utils/app_theme.dart';

/// Station autocomplete widget with debounce for performance
/// Replaces manual station input fields with searchable dropdown
/// 
/// Features:
/// - Case-insensitive search matching
/// - Displays station name and code in suggestions
/// - Shows loading state while fetching data
/// - Handles errors gracefully with user-friendly messages
/// - Caches stations data after initial load
class StationAutocomplete extends StatefulWidget {
  final String label;
  final String? initialValue;
  final Function(String) onSelected;
  final String? Function(String?)? validator;
  final IconData icon;

  const StationAutocomplete({
    super.key,
    required this.label,
    this.initialValue,
    required this.onSelected,
    this.validator,
    required this.icon,
  });

  @override
  State<StationAutocomplete> createState() => _StationAutocompleteState();
}

class _StationAutocompleteState extends State<StationAutocomplete> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final LayerLink _layerLink = LayerLink();
  
  List<Station> _suggestions = [];
  bool _isLoading = false;
  bool _showSuggestions = false;
  bool _hasError = false;
  String _errorMessage = '';
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.initialValue ?? '';
    _focusNode.addListener(_onFocusChange);
    _initializeStations();
  }

  Future<void> _initializeStations() async {
    final service = StationService.instance;
    
    // If stations not loaded, trigger load
    if (!service.isLoaded && !service.isLoading) {
      setState(() => _isLoading = true);
      
      final success = await service.loadStations();
      
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = !success;
          _errorMessage = success ? '' : service.errorMessage ?? 'Failed to load stations';
        });
      }
    } else if (service.isLoading) {
      setState(() => _isLoading = true);
      // Wait for loading to complete
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = !service.isLoaded;
          _errorMessage = service.errorMessage ?? '';
        });
      }
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _controller.dispose();
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      // Delay hiding to allow tap on suggestions
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) {
          setState(() => _showSuggestions = false);
        }
      });
    } else {
      _loadSuggestions(_controller.text);
    }
  }

  void _onTextChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _loadSuggestions(value);
    });
  }

  void _loadSuggestions(String query) {
    final service = StationService.instance;
    
    // Don't search if still loading or has error
    if (!service.isLoaded) {
      return;
    }
    
    final results = service.searchStations(query, limit: 10);
    if (mounted) {
      setState(() {
        _suggestions = results;
        _showSuggestions = _focusNode.hasFocus;
      });
    }
  }

  void _selectStation(Station station) {
    _controller.text = station.displayName;
    widget.onSelected(station.name);
    _debounceTimer?.cancel();
    if (mounted) {
      setState(() {
        _showSuggestions = false;
        _suggestions = [];
      });
    }
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CompositedTransformTarget(
          link: _layerLink,
          child: TextFormField(
            controller: _controller,
            focusNode: _focusNode,
            decoration: InputDecoration(
              labelText: widget.label,
              prefixIcon: Icon(widget.icon),
              suffixIcon: _buildSuffixIcon(),
              errorText: _hasError ? _errorMessage : null,
            ),
            onChanged: _onTextChanged,
            validator: widget.validator,
            onTap: () {
              _loadSuggestions(_controller.text);
              setState(() => _showSuggestions = true);
            },
          ),
        ),
        _buildSuggestionsOverlay(),
      ],
    );
  }

  Widget? _buildSuffixIcon() {
    if (_isLoading) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: Padding(
          padding: EdgeInsets.all(12),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (_controller.text.isNotEmpty) {
      return IconButton(
        icon: const Icon(Icons.clear, size: 20),
        onPressed: () {
          _controller.clear();
          widget.onSelected('');
          setState(() {
            _suggestions = [];
            _hasError = false;
          });
        },
      );
    }
    return null;
  }

  Widget _buildSuggestionsOverlay() {
    if (!_showSuggestions) return const SizedBox.shrink();
    
    // Show loading state
    if (_isLoading) {
      return CompositedTransformFollower(
        link: _layerLink,
        targetAnchor: Alignment.bottomLeft,
        followerAnchor: Alignment.topLeft,
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: Theme.of(context).cardColor,
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 8),
                Text('Loading stations...', style: TextStyle(color: Colors.grey)),
              ],
            ),
          ),
        ),
      );
    }
    
    // Show error state
    if (_hasError) {
      return CompositedTransformFollower(
        link: _layerLink,
        targetAnchor: Alignment.bottomLeft,
        followerAnchor: Alignment.topLeft,
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: Theme.of(context).cardColor,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 20),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _errorMessage,
                    style: const TextStyle(color: Colors.red),
                    maxLines: 2,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    
    // Show suggestions
    if (_suggestions.isNotEmpty) {
      return CompositedTransformFollower(
        link: _layerLink,
        targetAnchor: Alignment.bottomLeft,
        followerAnchor: Alignment.topLeft,
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            constraints: const BoxConstraints(maxHeight: 250),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: Theme.of(context).cardColor,
            ),
            child: ListView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: _suggestions.length,
              itemBuilder: (context, index) {
                final station = _suggestions[index];
                return ListTile(
                  dense: true,
                  leading: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      station.code,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                  title: Text(
                    station.name,
                    style: const TextStyle(fontSize: 14),
                  ),
                  onTap: () => _selectStation(station),
                );
              },
            ),
          ),
        ),
      );
    }
    
    // Show no results
    if (_controller.text.isNotEmpty && !_hasError) {
      return CompositedTransformFollower(
        link: _layerLink,
        targetAnchor: Alignment.bottomLeft,
        followerAnchor: Alignment.topLeft,
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: Theme.of(context).cardColor,
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.search_off, color: Colors.grey, size: 20),
                SizedBox(width: 8),
                Text(
                  'No stations found',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      );
    }
    
    return const SizedBox.shrink();
  }
}
