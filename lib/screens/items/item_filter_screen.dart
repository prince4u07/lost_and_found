import 'package:flutter/material.dart';

import '../../models/item_filters.dart';
import '../../utils/constants.dart';

class ItemFilterScreen extends StatefulWidget {
  final ItemFilters initialFilters;

  const ItemFilterScreen({super.key, required this.initialFilters});

  @override
  State<ItemFilterScreen> createState() => _ItemFilterScreenState();
}

class _ItemFilterScreenState extends State<ItemFilterScreen> {
  late String _category;
  late ItemDateRange _dateRange;
  late final TextEditingController _locationController;

  @override
  void initState() {
    super.initState();
    _category = widget.initialFilters.category;
    _dateRange = widget.initialFilters.dateRange;
    _locationController =
        TextEditingController(text: widget.initialFilters.locationQuery);
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  void _apply() {
    Navigator.of(context).pop(
      widget.initialFilters.copyWith(
        category: _category,
        locationQuery: _locationController.text,
        dateRange: _dateRange,
      ),
    );
  }

  void _clear() {
    Navigator.of(context).pop(
      widget.initialFilters.copyWith(
        category: 'All',
        locationQuery: '',
        dateRange: ItemDateRange.anyTime,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Filters'),
        actions: [TextButton(onPressed: _clear, child: const Text('Clear'))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: ['All', ...kItemCategories]
                .map((category) =>
                    DropdownMenuItem(value: category, child: Text(category)))
                .toList(),
            onChanged: (value) => setState(() => _category = value ?? 'All'),
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 8),
          TextField(
            controller: _locationController,
            decoration: const InputDecoration(
              labelText: 'Location contains',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 8),
          Text('Date', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          RadioGroup<ItemDateRange>(
            groupValue: _dateRange,
            onChanged: (value) =>
                setState(() => _dateRange = value ?? ItemDateRange.anyTime),
            child: Column(
              children: ItemDateRange.values
                  .map(
                    (range) => RadioListTile<ItemDateRange>(
                      value: range,
                      contentPadding: EdgeInsets.zero,
                      title: Text(switch (range) {
                        ItemDateRange.anyTime => 'Any time',
                        ItemDateRange.today => 'Today',
                        ItemDateRange.last7Days => 'Last 7 days',
                        ItemDateRange.last30Days => 'Last 30 days',
                      }),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _apply, child: const Text('Apply filters')),
        ],
      ),
    );
  }
}
