// lib/pages/StoreOrdersPage.dart
import 'dart:convert'; // Still needed for jsonDecode for local map operations if any, though less directly
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../widgets/designer_order_tile.dart';
import '../widgets/order_action_buttons.dart';
import '../widgets/order_group_tile.dart';
import '../services/order_service.dart'; // Import the new service

class StoreOrdersPage extends StatefulWidget {
  final Map<String, dynamic> store;

  const StoreOrdersPage({super.key, required this.store});

  @override
  State<StoreOrdersPage> createState() => _StoreOrdersPageState();
}

class _StoreOrdersPageState extends State<StoreOrdersPage> {
  Map<int, List<Map<String, dynamic>>> groupedRegularOrders = {};
  List<Map<String, dynamic>> designerOrders = [];
  bool loading = true;
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? currentlyPlayingUrl;
  Set<int> expandedRegularGroups = {};
  Set<int> expandedDesignerOrders = {};

  final OrderService _orderService = OrderService(); // Initialize the service

  // Polling timer setup
  // This is a simple polling mechanism. For robust real-time, consider WebSockets.
  // Using a Timer object for more control, though Future.doWhile is also fine.
  // Timer? _pollingTimer; // Not needed if using Future.doWhile

  @override
  void initState() {
    super.initState();
    fetchOrders(); // Initial fetch
    // _startPolling();
  }

  // void _startPolling() {
  //   // This will keep running every 30 seconds as long as the widget is mounted.
  //   Future.doWhile(() async {
  //     await Future.delayed(const Duration(seconds: 30));
  //     if (mounted) {
  //       print('Polling for new orders...'); // For debugging
  //       await fetchOrders();
  //     }
  //     return mounted; // Continue polling if widget is still mounted
  //   });
  // }

  Future<void> fetchOrders() async {
    if (!mounted) return; // Prevent setState if widget is disposed
    setState(() {
      loading = true; // Show loading indicator on manual refresh/polling too
    });

    try {
      final orderData = await _orderService.fetchAllOrders();
      // These are already List<Map<String, dynamic>> from OrderService
      final List<Map<String, dynamic>> designerList = orderData['designerOrders']!;
      final List<Map<String, dynamic>> regularList = orderData['regularOrders']!;

      final tempDesignerOrders = designerList
          .where((o) => o['user_id'] == widget.store['id'])
          .map((o) {
        String fixUrl(String? url) {
          if (url == null || url.isEmpty) return '';
          if (url.startsWith('http')) return url;
          return 'http://backend.royalbakers.co.in:8004/${url.startsWith('/') ? url.substring(1) : url}';
        }

        return {
          ...o,
          'type': 'designer',
          'design_image': fixUrl(o['design_image']),
          'print_image': fixUrl(o['print_image']),
          'audio_instruction': fixUrl(o['audio_instruction']),
        };
      }).toList();

      final Map<int, List<Map<String, dynamic>>> tempGroupedRegular = {};

      for (var order in regularList) {
        // Ensure 'cakes' is indeed a List of Maps.
        final List<dynamic> rawCakes = order['cakes'] as List<dynamic>;
        final int mainOrderId = order['main_order_id'];
        final String orderCreatedAt = order['created_at'];

        final filtered = rawCakes
            .cast<Map<String, dynamic>>() // Cast each cake item
            .where((c) => c['user_id'] == widget.store['id'])
            .map((c) => {
          ...c,
          'type': 'regular',
          'main_order_id': mainOrderId,
          'created_at': orderCreatedAt
        })
            .toList();

        if (filtered.isNotEmpty) {
          tempGroupedRegular[mainOrderId] = filtered;
        }
      }

      if (mounted) {
        setState(() {
          designerOrders = tempDesignerOrders;
          groupedRegularOrders = tempGroupedRegular;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        // Print to console for full error inspection
        print("❌ Failed to update order status");
        print("Error: $e");


        SnackBar(
          content: Text("❌ ${e.toString().replaceFirst('Exception: ', '')}"),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        );


  }
    }

  }

  Future<void> updateOrderStatus({
    required String type,
    required int id,
    required String action,
    required int? mainOrderId,
  }) async {
    try {
      final message = await _orderService.updateOrderStatus(
        type: type,
        id: id,
        action: action,
        mainOrderId: mainOrderId,
      );

      if (!mounted) return;

      // ✅ Update locally without full fetch
      setState(() {
        if (type == 'designer') {
          final index = designerOrders.indexWhere((o) => o['designer_order_id'] == id);
          if (index != -1) designerOrders[index]['order_status'] = action == 'accept' ? 'ACCEPTED' : 'REJECTED';
        } else if (type == 'regular') {
          final cakes = groupedRegularOrders[mainOrderId];
          if (cakes != null) {
            final index = cakes.indexWhere((o) => o['cake_order_id'] == id);
            if (index != -1) cakes[index]['order_status'] = action == 'accept' ? 'ACCEPTED' : 'REJECTED';
          }
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("✅ $message")));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("❌ ${e.toString().replaceFirst('Exception: ', '')}"),
          ),
        );
      }
    }
  }


  Future<void> updateOrderQuantity(int cakeOrderId, int newQty) async {
    try {
      final message = await _orderService.updateOrderQuantity(cakeOrderId, newQty);

      if (!mounted) return;

      setState(() {
        groupedRegularOrders.forEach((key, cakes) {
          final index = cakes.indexWhere((c) => c['cake_order_id'] == cakeOrderId);
          if (index != -1) {
            cakes[index]['quantity'] = newQty;
          }
        });
      });

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("✅ $message")));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("❌ ${e.toString()}")));
      }
    }
  }

  void showQuantityModal(BuildContext context, int cakeOrderId, int currentQty) {
    final controller = TextEditingController(text: currentQty.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Update Quantity"),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: "New Quantity",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            child: const Text("Cancel"),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
            child: const Text("Update"),
            onPressed: () async {
              final newQty = int.tryParse(controller.text);
              if (newQty == null || newQty <= 0) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("❌ Enter valid quantity")),
                  );
                }
                return;
              }

              if (mounted) Navigator.pop(context);
              await updateOrderQuantity(cakeOrderId, newQty);
            },
          ),
        ],
      ),
    );
  }

  Widget buildCakeTile(Map<String, dynamic> order) {
    // Fallback if IDs are null, though they should be present
    final id = order['designer_order_id'] ?? order['cake_order_id'] ?? -1;
    final type = order['type'];
    final mainOrderId = order['main_order_id'];
    final audioUrl = order['audio_instruction'];
    final originalQty = order['quantity'] as num? ?? 1; // Handle quantity as num for safety

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    type == 'designer' ? "🎨 Theme: ${order['theme']}" : order['cake_name'],
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (type == 'regular')
                    Row(
                      children: [
                        const Icon(Icons.shopping_bag, size: 16, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text("Qty: ${originalQty.toInt()}"),
                        if ((order['order_status'] ?? '') == 'PLACED') ...[
                          const SizedBox(width: 10),
                          ElevatedButton.icon(
                            onPressed: () => showQuantityModal(context, id, originalQty.toInt()),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            ),
                            icon: const Icon(Icons.edit, size: 18),
                            label: const Text("Edit", style: TextStyle(fontSize: 13)),
                          ),
                        ],
                      ],
                    ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.scale, size: 12, color: Colors.grey),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          "Weight: ${order['weight'] ?? 'N/A'}",
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.local_shipping, size: 12, color: Colors.grey),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          "Status: ${order['order_status'] ?? 'UNKNOWN'}",
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: (order['order_status'] == 'SHIPPED') ? Colors.green : Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (type == 'designer' && order['message_on_cake']?.toString().isNotEmpty == true)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        "🎂 Message: ${order['message_on_cake']}",
                        style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic),
                      ),
                    ),
                  if (type == 'designer' && audioUrl?.isNotEmpty == true)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: TextButton.icon(
                        icon: Icon(
                          _audioPlayer.playing && currentlyPlayingUrl == audioUrl
                              ? Icons.pause_circle
                              : Icons.play_circle,
                        ),
                        label: const Text("Play Audio"),
                        onPressed: () async {
                          try {
                            if (_audioPlayer.playing && currentlyPlayingUrl == audioUrl) {
                              await _audioPlayer.pause();
                              currentlyPlayingUrl = null;
                            } else {
                              await _audioPlayer.stop(); // Stop any previously playing audio
                              await _audioPlayer.setUrl(audioUrl);
                              await _audioPlayer.play();
                              currentlyPlayingUrl = audioUrl;
                            }
                            if (mounted) setState(() {}); // Update button icon
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('⚠️ Failed to play audio: ${e.toString()}')),
                              );
                            }
                          }
                        },
                      ),
                    ),
                  // Display design and print images for designer orders
                  if (type == 'designer' && (order['design_image']?.isNotEmpty == true || order['print_image']?.isNotEmpty == true))
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Wrap(
                        spacing: 8.0, // horizontal gap
                        runSpacing: 8.0, // vertical gap
                        children: [
                          if (order['design_image']?.isNotEmpty == true)
                            InkWell(
                              onTap: () => _showImageDialog(context, order['design_image']),
                              child: Hero(
                                tag: order['design_image'],
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8.0),
                                  child: CachedNetworkImage(
                                    imageUrl: order['design_image'],
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                                    errorWidget: (context, url, error) => const Icon(Icons.image_not_supported),
                                  ),
                                ),
                              ),
                            ),
                          if (order['print_image']?.isNotEmpty == true)
                            InkWell(
                              onTap: () => _showImageDialog(context, order['print_image']),
                              child: Hero(
                                tag: order['print_image'], // Unique tag for animation
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8.0),
                                  child: CachedNetworkImage(
                                    imageUrl: order['print_image'],
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                                    errorWidget: (context, url, error) => const Icon(Icons.image_not_supported),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                OrderActionButtons(
                  orderStatus: order['order_status'],
                  onAccept: order['order_status'] == 'PLACED'
                      ? () async {
                    await updateOrderStatus(
                      type: type,
                      id: id,
                      action: 'accept',
                      mainOrderId: mainOrderId,
                    );
                  }
                      : null,
                  onShip: null, // 👈 Explicitly pass null to disable ship
                ),
                if (type == 'regular' && order['order_status'] == 'PLACED')
                  TextButton.icon(
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          title: const Text("Reject Order", style: TextStyle(fontWeight: FontWeight.bold)),
                          content: const Text("Are you sure you want to reject this order?"),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text("Cancel"),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                              child: const Text("Reject"),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await updateOrderStatus(
                          type: type,
                          id: id,
                          action: 'reject',
                          mainOrderId: mainOrderId,
                        );
                      }
                    },
                    icon: const Icon(Icons.cancel, color: Colors.red),
                    label: const Text("Reject", style: TextStyle(color: Colors.red)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showImageDialog(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (ctx) => Scaffold(
        backgroundColor: Colors.black.withOpacity(0.95),
        body: Stack(
          children: [
            Center(
              child: Hero(
                tag: imageUrl, // same tag as used in InkWell
                child: InteractiveViewer(
                  panEnabled: true,
                  minScale: 1,
                  maxScale: 5,
                  child: CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.contain,
                    placeholder: (context, url) => const CircularProgressIndicator(),
                    errorWidget: (context, url, error) =>
                    const Icon(Icons.broken_image, size: 100, color: Colors.white),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 40,
              right: 20,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(ctx),
              ),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool hasRegularOrders = groupedRegularOrders.isNotEmpty;
    bool hasDesignerOrders = designerOrders.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F9),
      appBar: AppBar(
        title: Text("Orders - ${widget.store['name'] ?? 'Store'}"), // Handle null store name
        backgroundColor: Colors.teal[600],
      ),
      body: RefreshIndicator(
        onRefresh: fetchOrders,
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : (hasRegularOrders || hasDesignerOrders)
            ? ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (hasRegularOrders) ...[
              const Padding(
                padding: EdgeInsets.only(left: 8.0, bottom: 6),
                child: Text("📦 Regular Orders",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.teal)),
              ),
              ...groupedRegularOrders.entries
                  .toList()
                  .sorted((a, b) => b.key.compareTo(a.key)) // Descending by main_order_id
                  .map((entry) {
                final id = entry.key;
                final cakes = [...entry.value];
                cakes.sort((a, b) => (a['order_status'] as String? ?? '').compareTo(b['order_status'] as String? ?? ''));
                final totalQty = cakes.fold<int>(0, (sum, item) => sum + (item['quantity'] as num? ?? 0).toInt());

                // Corrected totalPrice calculation - now robust for various price types
                final totalPrice = cakes.fold(0.0, (sum, item) {
                  final dynamic priceValue = item['price'];
                  final dynamic qtyValue = item['quantity'];

                  final price = (priceValue is num)
                      ? priceValue.toDouble()
                      : double.tryParse(priceValue.toString()) ?? 0.0;

                  final quantity = (qtyValue is num)
                      ? qtyValue.toInt()
                      : int.tryParse(qtyValue.toString()) ?? 1;

                  return sum + (price * quantity);
                });

                final isExpanded = expandedRegularGroups.contains(id);
                // Ensure all required fields for canShipAll are not null before checking status
                final canShipAll = cakes.isNotEmpty && cakes.every((c) => (c['order_status'] as String?) == 'ACCEPTED');

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: OrderGroupTile(
                    orderId: id,
                    totalQty: totalQty,
                    totalPrice: totalPrice,
                    isExpanded: isExpanded,
                    onToggle: () {
                      setState(() {
                        isExpanded ? expandedRegularGroups.remove(id) : expandedRegularGroups.add(id);
                      });
                    },
                    rawCakes: cakes, // Pass raw cakes for potential internal use in OrderGroupTile
                    cakeTiles: cakes.map(buildCakeTile).toList(),
                      onAcceptAll: () async {
                        int successCount = 0;
                        int failCount = 0;

                        for (final cake in cakes) {
                          if (cake['order_status'] == 'PLACED') {
                            try {
                              await updateOrderStatus(
                                type: 'regular',
                                id: cake['cake_order_id'],
                                action: 'accept',
                                mainOrderId: id,
                              );
                              successCount++;
                            } catch (e) {
                              failCount++;
                              final message = e.toString().replaceFirst('Exception: ', '');
                              print("❌ Failed to accept cake ID ${cake['cake_order_id']}: $message");
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text("❌ $message"),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          }
                        }

                        // Debug log
                        print("✅ Success Count: $successCount");
                        print("❌ Fail Count: $failCount");

                        if (mounted) {
                          await fetchOrders();

                          if (successCount > 0 && failCount == 0) {
                            // ScaffoldMessenger.of(context).showSnackBar(
                            //   // const SnackBar(
                            //   //   // content: Text("✅ All items accepted."),
                            //   //   backgroundColor: Colors.green,
                            //   // ),
                            // );
                          } else if (successCount > 0 && failCount > 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("⚠️ Some items accepted, some failed."),
                                backgroundColor: Colors.orange,
                              ),
                            );
                          } else if (failCount > 0 && successCount == 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("❌ No items accepted."),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },


                    onShipAll: canShipAll
                        ? () => updateOrderStatus(
                      type: 'regular',
                      id: id, // For group ship, id is the main_order_id
                      action: 'ship',
                      mainOrderId: id,
                    )
                        : null, // Disable if not all are accepted
                    createdAt: cakes.first['created_at'], // Assuming 'created_at' is always present in the first cake
                  ),
                );
              }),
            ],
            if (hasRegularOrders && hasDesignerOrders) ...[
              const SizedBox(height: 20),
              Divider(thickness: 2, color: Colors.grey.shade400),
            ],
            if (hasDesignerOrders) ...[
              const Padding(
                padding: EdgeInsets.only(left: 8.0, bottom: 6, top: 8),
                child: Text("🎂 Designer Orders",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
              ),
              ...designerOrders
                  .sorted((a, b) => (b['designer_order_id'] as int).compareTo(a['designer_order_id'] as int)) // Descending by ID
                  .map((dOrder) {
                final id = dOrder['designer_order_id'];
                final isExpanded = expandedDesignerOrders.contains(id);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: DesignerOrderTile(
                    orderId: id,
                    status: dOrder['order_status'],
                    isExpanded: isExpanded,
                    onToggle: () {
                      setState(() {
                        isExpanded ? expandedDesignerOrders.remove(id) : expandedDesignerOrders.add(id);
                      });
                    },
                    cakeTile: buildCakeTile(dOrder),
                    designImage: dOrder['design_image'],
                    printImage: dOrder['print_image'],
                    createdAt: dOrder['created_at'],
                  ),
                );
              }),
            ],
          ],
        )
            : const Center(
          child: SingleChildScrollView( // Allow scrolling for small screens
            physics: AlwaysScrollableScrollPhysics(), // Ensures pull-to-refresh works even when content is small
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.inbox_outlined, size: 80, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  "No orders found for this store.",
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8),
                Text(
                  "Pull down to refresh",
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    // The Future.doWhile loop implicitly stops when 'mounted' becomes false.
    super.dispose();
  }
}

// Extension for sorting (already present)
extension SortList<T> on Iterable<T> {
  List<T> sorted([int Function(T a, T b)? compare]) {
    final list = toList();
    list.sort(compare);
    return list;
  }
}