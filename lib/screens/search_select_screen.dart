import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import '../utils/app_theme.dart';

class SearchSelectScreen<T> extends StatefulWidget {
  final Future<List<T>>? itemsFuture;
  final List<T>? items;
  final String title;
  final String Function(T) label;
  final String? searchHint;
  final bool showSelectedIndicator;
  final T? selectedItem;
  final bool allowEmpty;
  final Widget Function(T, bool isSelected)? itemBuilder;

  const SearchSelectScreen({
    super.key,
    this.itemsFuture,
    this.items,
    required this.title,
    required this.label,
    this.searchHint,
    this.showSelectedIndicator = false,
    this.selectedItem,
    this.allowEmpty = false,
    this.itemBuilder,
  }) : assert(itemsFuture != null || items != null);

  @override
  State<SearchSelectScreen<T>> createState() => _SearchSelectScreenState<T>();
}

class _SearchSelectScreenState<T> extends State<SearchSelectScreen<T>> {
  late final TextEditingController _searchController;
  final FocusNode _searchFocus = FocusNode();
  Timer? _debounceTimer;
  
  List<T> _allItems = [];
  List<T> _filteredItems = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _loadItems();
  }

  Future<void> _loadItems() async {
    try {
      if (widget.itemsFuture != null) {
        _allItems = await widget.itemsFuture!;
      } else {
        _allItems = widget.items!;
      }
      _filteredItems = _allItems;
      if (mounted) {
        setState(() => _isLoading = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _searchFocus.requestFocus();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      setState(() {
        _filteredItems = _allItems.where((item) {
          return widget.label(item).toLowerCase().contains(query.toLowerCase());
        }).toList();
      });
    });
  }

  void _selectFirst() {
    if (_filteredItems.isNotEmpty) {
      HapticFeedback.lightImpact();
      Navigator.pop(context, _filteredItems.first);
    }
  }

  void _handleSelect(T item) {
    HapticFeedback.lightImpact();
    Navigator.pop(context, item);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkSurface,
      appBar: AppBar(
        backgroundColor: AppTheme.darkSurface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppTheme.primaryColor),
            const SizedBox(height: 16),
            Text(
              'Loading...',
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppTheme.errorColor),
            const SizedBox(height: 16),
            Text(
              'Error loading data',
              style: TextStyle(color: Colors.grey[400], fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                setState(() => _isLoading = true);
                _loadItems();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.darkCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.grey[800]!.withValues(alpha: 0.3),
            ),
          ),
          child: TextField(
            controller: _searchController,
            focusNode: _searchFocus,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: widget.searchHint ?? 'Search...',
              hintStyle: TextStyle(color: Colors.grey[500]),
              prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.grey),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _filteredItems = _allItems;
                        });
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _selectFirst(),
          ),
        ),
        Expanded(child: _buildResultsList()),
        if (widget.allowEmpty) _buildClearButton(),
      ],
    );
  }

  Widget _buildResultsList() {
    if (_allItems.isEmpty) {
      return _buildEmptyState('No data available', Icons.inbox_outlined);
    }

    if (_filteredItems.isEmpty) {
      return _buildEmptyState('No results found', Icons.search_off);
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _filteredItems.length,
      itemBuilder: (context, index) {
        final item = _filteredItems[index];
        final isSelected = widget.showSelectedIndicator &&
            widget.selectedItem != null &&
            widget.label(item) == widget.label(widget.selectedItem!);

        if (widget.itemBuilder != null) {
          return widget.itemBuilder!(item, isSelected);
        }

        return _buildDefaultItem(item, isSelected);
      },
    );
  }

  Widget _buildDefaultItem(T item, bool isSelected) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected 
            ? AppTheme.primaryColor.withValues(alpha: 0.15)
            : AppTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected 
              ? AppTheme.primaryColor 
              : Colors.grey[800]!.withValues(alpha: 0.3),
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _handleSelect(item),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.label(item),
                    style: TextStyle(
                      color: isSelected ? AppTheme.primaryColor : Colors.white,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_circle,
                    color: AppTheme.primaryColor,
                    size: 22,
                  )
                else
                  Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.grey[600],
                    size: 16,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey[600]),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClearButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () => Navigator.pop(context, null),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.darkCard,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Clear Selection'),
        ),
      ),
    );
  }
}