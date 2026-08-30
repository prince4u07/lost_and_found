import 'package:flutter/material.dart';

import '../../models/item.dart';
import '../../models/item_filters.dart';
import '../../widgets/async_state.dart';
import '../../widgets/item_card.dart';
import 'item_details_screen.dart';
import 'item_filter_screen.dart';

class FeedScreen extends StatefulWidget {
  final Stream<List<LostFoundItem>> itemsStream;

  const FeedScreen({super.key, required this.itemsStream});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  ItemFilters _filters = const ItemFilters();

  Future<void> _openFilters() async {
    final result = await Navigator.of(context).push<ItemFilters>(
      MaterialPageRoute(
          builder: (_) => ItemFilterScreen(initialFilters: _filters)),
    );
    if (result != null) {
      setState(() => _filters = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            onChanged: (value) =>
                setState(() => _filters = _filters.copyWith(query: value)),
            decoration: InputDecoration(
              hintText: 'Search item name',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: 'Filter listings',
                onPressed: _openFilters,
                icon: Badge(
                  isLabelVisible: _filters.hasAdvancedFilters,
                  child: const Icon(Icons.tune),
                ),
              ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SegmentedButton<ItemType?>(
            segments: const [
              ButtonSegment(value: null, label: Text('All')),
              ButtonSegment(value: ItemType.lost, label: Text('Lost')),
              ButtonSegment(value: ItemType.found, label: Text('Found')),
            ],
            selected: {_filters.type},
            onSelectionChanged: (selection) {
              final type = selection.first;
              setState(() {
                _filters = type == null
                    ? _filters.copyWith(clearType: true)
                    : _filters.copyWith(type: type);
              });
            },
          ),
        ),
        Expanded(
          child: StreamBuilder<List<LostFoundItem>>(
            stream: widget.itemsStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const ErrorState();
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final items = applyItemFilters(snapshot.data!, _filters);
              if (items.isEmpty) {
                return const EmptyState(
                  icon: Icons.search_off,
                  title: 'No matching items',
                  message: 'Try another search or report a new item.',
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Text(
                      '${items.length} item${items.length == 1 ? '' : 's'}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white60),
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async =>
                          Future<void>.delayed(const Duration(milliseconds: 300)),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return ItemCard(
                            item: item,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => ItemDetailsScreen(item: item)),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
