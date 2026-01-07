import 'package:flutter/material.dart';
import 'package:doaniot/core/theme/app_colors.dart';
import 'package:doaniot/core/data/home_data.dart';
import 'package:doaniot/features/device/presentation/pages/device_control_screen.dart';

class CategoryDevicesScreen extends StatefulWidget {
  final String categoryName;
  final String categoryTitle;

  const CategoryDevicesScreen({
    super.key,
    required this.categoryName,
    required this.categoryTitle, // e.g. "Lighting" vs "Lightning" if diff needed
  });

  @override
  State<CategoryDevicesScreen> createState() => _CategoryDevicesScreenState();
}

class _CategoryDevicesScreenState extends State<CategoryDevicesScreen> {
  // We can also make filters clickable if we want, but for now simple list
  // The design shows: Title (Count) and a Grid of devices

  @override
  Widget build(BuildContext context) {
    // Filter devices
    final devices = HomeData().devices
        .where((d) => d['category'] == widget.categoryName)
        .toList();
    final count = devices.length;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          '${widget.categoryTitle} ($count)',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: AppColors.textPrimary),
            onPressed: () {},
          ),
        ],
      ),
      body: devices.isEmpty
          ? const Center(child: Text("No devices found in this category."))
          : GridView.builder(
              padding: const EdgeInsets.all(24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 0.85,
              ),
              itemCount: devices.length,
              itemBuilder: (context, index) {
                final device = devices[index];
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            DeviceControlScreen(device: device),
                      ),
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Image.asset(
                              device['icon'] ?? "assets/den.png",
                              width: 40,
                              height: 40,
                            ),
                            Switch(
                              value: device['isOn'] ?? false,
                              activeColor: AppColors.primary,
                              onChanged: (val) {
                                setState(() {
                                  device['isOn'] = val;
                                });
                              },
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          device['name'],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          device['room'] ??
                              "Unknown Room", // We might want to save Room in HomeData too
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              (device['type'] == 'Wi-Fi' ||
                                      device['type'] == null)
                                  ? Icons.wifi
                                  : Icons.bluetooth,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              device['type'] ?? 'Wi-Fi',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
