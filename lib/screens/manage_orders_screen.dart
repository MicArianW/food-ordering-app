import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../models/order_plan.dart';

/// ManageOrdersScreen allows users to view, update, and delete order plans
class ManageOrdersScreen extends StatefulWidget {
  const ManageOrdersScreen({super.key});

  @override
  State<ManageOrdersScreen> createState() => _ManageOrdersScreenState();
}

class _ManageOrdersScreenState extends State<ManageOrdersScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<OrderPlan> _orderPlans = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOrderPlans();
  }

  /// Load all order plans from database
  Future<void> _loadOrderPlans() async {
    setState(() => _isLoading = true);
    final plans = await _dbHelper.getAllOrderPlans();
    setState(() {
      _orderPlans = plans;
      _isLoading = false;
    });
  }

  /// View order plan details
  Future<void> _viewOrderDetails(OrderPlan orderPlan) async {
    final result = await _dbHelper.getOrderPlanByDate(orderPlan.date);
    
    if (result == null || !mounted) return;
    
    List<FoodItem> foodItems = result['foodItems'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            
            // Header
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, color: Colors.blue),
                      const SizedBox(width: 8),
                      Text(
                        DateFormat('MMMM dd, yyyy').format(
                          DateTime.parse(orderPlan.date),
                        ),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildInfoChip(
                        'Target',
                        '\$${orderPlan.targetCost.toStringAsFixed(2)}',
                        Colors.blue,
                      ),
                      _buildInfoChip(
                        'Total',
                        '\$${orderPlan.totalCost.toStringAsFixed(2)}',
                        orderPlan.totalCost <= orderPlan.targetCost
                            ? Colors.green
                            : Colors.red,
                      ),
                      _buildInfoChip(
                        'Items',
                        '${foodItems.length}',
                        Colors.orange,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            const Divider(),
            
            // Food items list
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: foodItems.length,
                itemBuilder: (context, index) {
                  final item = foodItems[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.orange[100],
                        child: const Icon(Icons.restaurant, color: Colors.orange),
                      ),
                      title: Text(
                        item.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(item.category ?? 'Uncategorized'),
                      trailing: Text(
                        '\$${item.cost.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Edit order plan
  Future<void> _editOrderPlan(OrderPlan orderPlan) async {
    final result = await _dbHelper.getOrderPlanByDate(orderPlan.date);
    
    if (result == null || !mounted) return;
    
    List<FoodItem> currentFoodItems = result['foodItems'];
    List<FoodItem> allFoodItems = await _dbHelper.getAllFoodItems();
    
    final targetCostController = TextEditingController(
      text: orderPlan.targetCost.toStringAsFixed(2),
    );
    List<FoodItem> selectedItems = List.from(currentFoodItems);

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          double totalCost = selectedItems.fold(0.0, (sum, item) => sum + item.cost);

          return AlertDialog(
            title: Text('Edit Order - ${DateFormat('MMM dd, yyyy').format(DateTime.parse(orderPlan.date))}'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: targetCostController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Target Cost',
                      prefixIcon: Icon(Icons.attach_money),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: totalCost <= (double.tryParse(targetCostController.text) ?? double.infinity)
                          ? Colors.green[50]
                          : Colors.red[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total: \$${totalCost.toStringAsFixed(2)}'),
                        Text('Selected: ${selectedItems.length}'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Select Items:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: SizedBox(
                      height: 300,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: allFoodItems.length,
                        itemBuilder: (context, index) {
                          final item = allFoodItems[index];
                          final isSelected = selectedItems.any((e) => e.id == item.id);
                          
                          return CheckboxListTile(
                            value: isSelected,
                            onChanged: (bool? value) {
                              setDialogState(() {
                                if (value == true) {
                                  selectedItems.add(item);
                                } else {
                                  selectedItems.removeWhere((e) => e.id == item.id);
                                }
                              });
                            },
                            title: Text(item.name),
                            subtitle: Text('\$${item.cost.toStringAsFixed(2)}'),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (selectedItems.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please select at least one item'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  final targetCost = double.tryParse(targetCostController.text);
                  if (targetCost == null || targetCost <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please enter a valid target cost'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  Navigator.pop(context, true);
                },
                child: const Text('Update'),
              ),
            ],
          );
        },
      ),
    );

    if (saved == true) {
      try {
        double totalCost = selectedItems.fold(0.0, (sum, item) => sum + item.cost);
        double targetCost = double.parse(targetCostController.text);
        
        OrderPlan updatedPlan = orderPlan.copyWith(
          targetCost: targetCost,
          totalCost: totalCost,
        );
        
        await _dbHelper.updateOrderPlan(updatedPlan, selectedItems);
        _loadOrderPlans();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Order plan updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error updating order: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  /// Delete order plan with confirmation
  Future<void> _deleteOrderPlan(OrderPlan orderPlan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Order Plan'),
        content: Text(
          'Are you sure you want to delete the order plan for ${DateFormat('MMMM dd, yyyy').format(DateTime.parse(orderPlan.date))}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _dbHelper.deleteOrderPlan(orderPlan.id!);
        _loadOrderPlans();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Order plan deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting order: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Orders'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _orderPlans.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.inbox,
                        size: 80,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No order plans yet',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Create one from the home screen',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: _orderPlans.length,
                  itemBuilder: (context, index) {
                    final plan = _orderPlans[index];
                    final date = DateTime.parse(plan.date);
                    final isWithinBudget = plan.totalCost <= plan.targetCost;

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isWithinBudget ? Colors.green[100] : Colors.red[100],
                          child: Icon(
                            isWithinBudget ? Icons.check : Icons.warning,
                            color: isWithinBudget ? Colors.green : Colors.red,
                          ),
                        ),
                        title: Text(
                          DateFormat('MMMM dd, yyyy').format(date),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Total: \$${plan.totalCost.toStringAsFixed(2)} / \$${plan.targetCost.toStringAsFixed(2)}',
                        ),
                        trailing: PopupMenuButton(
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'view',
                              child: Row(
                                children: [
                                  Icon(Icons.visibility, color: Colors.blue),
                                  SizedBox(width: 8),
                                  Text('View Details'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit, color: Colors.orange),
                                  SizedBox(width: 8),
                                  Text('Edit'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete, color: Colors.red),
                                  SizedBox(width: 8),
                                  Text('Delete'),
                                ],
                              ),
                            ),
                          ],
                          onSelected: (value) {
                            if (value == 'view') {
                              _viewOrderDetails(plan);
                            } else if (value == 'edit') {
                              _editOrderPlan(plan);
                            } else if (value == 'delete') {
                              _deleteOrderPlan(plan);
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  /// Build info chip widget
  Widget _buildInfoChip(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
