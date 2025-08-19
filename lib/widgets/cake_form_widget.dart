import 'package:flutter/material.dart';

class CakeFormWidget extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final bool submitting;
  final String weight;
  final String category;
  final Function(String) onNameSaved;
  final Function(double) onPriceSaved;
  final Function(String) onWeightChanged;
  final Function(String) onCategorySaved;
  final VoidCallback onSubmit;

  const CakeFormWidget({
    super.key,
    required this.formKey,
    required this.submitting,
    required this.weight,
    required this.category,
    required this.onNameSaved,
    required this.onPriceSaved,
    required this.onWeightChanged,
    required this.onCategorySaved,
    required this.onSubmit,
  });

  @override
  State<CakeFormWidget> createState() => _CakeFormWidgetState();
}

class _CakeFormWidgetState extends State<CakeFormWidget> {
  String? selectedCategory;
  String? selectedWeight;

  final List<String> categories = ['Cake', 'Snacks', 'Pastry', 'Cookies', 'Misc'];

  List<String> getWeightOptions(String? category) {
    switch (category) {
      case 'Cake':
        return ['1 lbs', '2 lbs', '3 lbs', '4 lbs'];
      case 'Pastry':
        return ['block'];
      default:
        return ['jar', 'packet', 'piece', 'Kg'];
    }
  }

  @override
  void initState() {
    super.initState();
    selectedCategory = widget.category;
    selectedWeight = widget.weight;
  }

  @override
  Widget build(BuildContext context) {
    final weightOptions = getWeightOptions(selectedCategory);
    final String? safeWeight =
    weightOptions.contains(selectedWeight) ? selectedWeight : null;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: widget.formKey,
          child: Column(
            children: [
              Text('Add New Products', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),

              // Product Name
              TextFormField(
                decoration: const InputDecoration(labelText: 'Product Name'),
                validator: (value) =>
                value == null || value.isEmpty ? 'Enter product name' : null,
                onSaved: (value) => widget.onNameSaved(value!),
              ),
              const SizedBox(height: 10),

              // Category Dropdown
              DropdownButtonFormField<String>(
                value: selectedCategory,
                decoration: const InputDecoration(labelText: 'Category'),
                items: categories
                    .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                    .toList(),
                onChanged: (val) {
                  setState(() {
                    selectedCategory = val;
                    selectedWeight = null; // Reset weight on category change
                  });
                  widget.onCategorySaved(val!);
                },
                validator: (val) =>
                val == null || val.isEmpty ? 'Select category' : null,
              ),
              const SizedBox(height: 10),

              // Weight Dropdown (Dynamic)
              DropdownButtonFormField<String>(
                value: safeWeight,
                decoration: const InputDecoration(labelText: 'Weight'),
                items: weightOptions
                    .map((wt) => DropdownMenuItem(value: wt, child: Text(wt)))
                    .toList(),
                onChanged: (val) {
                  setState(() => selectedWeight = val);
                  widget.onWeightChanged(val!);
                },
                validator: (val) =>
                val == null || val.isEmpty ? 'Select weight' : null,
              ),
              const SizedBox(height: 10),

              // Price
              TextFormField(
                decoration: const InputDecoration(labelText: 'Price (₹)'),
                keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  final val = double.tryParse(value ?? '');
                  if (val == null || val <= 0) return 'Enter valid price';
                  return null;
                },
                onSaved: (value) => widget.onPriceSaved(double.parse(value!)),
              ),
              const SizedBox(height: 16),

              // Submit Button
              ElevatedButton.icon(
                icon: widget.submitting
                    ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Icon(Icons.add, color: Colors.white),
                label: const Text('Add Product', style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
                onPressed: widget.submitting
                    ? null
                    : () {
                  if (widget.formKey.currentState!.validate()) {
                    widget.formKey.currentState!.save();
                    widget.onSubmit();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
