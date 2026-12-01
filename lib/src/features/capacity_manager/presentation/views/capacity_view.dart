import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/core/constants/app_radius.dart';
import 'package:greenwashco_vendor/core/widgets/app_loading_state.dart';
import '../controllers/capacity_controller.dart';

class CapacityView extends ConsumerStatefulWidget {
  const CapacityView({super.key});

  @override
  ConsumerState<CapacityView> createState() => _CapacityViewState();
}

class _CapacityViewState extends ConsumerState<CapacityView> {
  late TextEditingController _maxKgController;
  late TextEditingController _machineController;

  @override
  void initState() {
    super.initState();
    _maxKgController = TextEditingController();
    _machineController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(capacityControllerProvider.notifier).fetchCapacity();
    });
  }

  @override
  void dispose() {
    _maxKgController.dispose();
    _machineController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(capacityControllerProvider);

    if (_maxKgController.text.isEmpty && state.maxKg > 0) {
      _maxKgController.text = state.maxKg.toStringAsFixed(0);
      _machineController.text = state.machineCount.toString();
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('Processing Capacity'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: state.isLoading
          ? const AppLoadingState()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Capacity bar card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: AppRadius.xl2Br,
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Today's Load", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${state.usedKg.toStringAsFixed(1)} kg used',
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                            Text('${state.maxKg.toStringAsFixed(0)} kg max',
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: state.usagePercent,
                            minHeight: 14,
                            backgroundColor: AppColors.slate200,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              state.usagePercent > 0.9 ? AppColors.error : state.usagePercent > 0.7 ? AppColors.warning : AppColors.success,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${(state.usagePercent * 100).toStringAsFixed(0)}% capacity used  •  ${state.machineCount} machine(s)',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Update settings
                  const Text('Update Capacity', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _maxKgController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Max capacity (kg/day)',
                      border: OutlineInputBorder(borderRadius: AppRadius.lgBr),
                      suffixText: 'kg',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _machineController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Number of machines',
                      border: OutlineInputBorder(borderRadius: AppRadius.lgBr),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final maxKg = double.tryParse(_maxKgController.text) ?? state.maxKg;
                        final machines = int.tryParse(_machineController.text) ?? state.machineCount;
                        ref.read(capacityControllerProvider.notifier).updateCapacity(maxKg, machines);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Capacity updated'), backgroundColor: AppColors.success),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgBr),
                      ),
                      child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
