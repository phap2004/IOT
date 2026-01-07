import 'package:flutter/material.dart';
import 'package:doaniot/core/theme/app_colors.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SmartCameraControl extends StatefulWidget {
  const SmartCameraControl({super.key});

  @override
  State<SmartCameraControl> createState() => _SmartCameraControlState();
}

class _SmartCameraControlState extends State<SmartCameraControl> {
  bool _isPlaying = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Camera View
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          height: 250,
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(20),
            image: const DecorationImage(
              image: AssetImage(
                "assets/cam_view_mock.png",
              ), // We need to handle if this asset lacks
              fit: BoxFit.cover,
            ),
          ),
          child: Stack(
            children: [
              // Placeholder for image if asset missing
              Center(
                child: Icon(
                  _isPlaying ? Icons.videocam_off : Icons.play_circle_outline,
                  color: Colors.white24,
                  size: 50,
                ),
              ),
              // Live Indicator (Only show if playing?)
              if (_isPlaying)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.circle, color: Colors.white, size: 8),
                        SizedBox(width: 4),
                        Text(
                          'Live',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 32),

        // Function Grid
        Expanded(
          child: GridView.count(
            crossAxisCount: 4,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            mainAxisSpacing: 24,
            crossAxisSpacing: 16,
            childAspectRatio: 0.8, // Fix overflow by giving more height
            children: [
              _buildBtn(SvgPicture.asset("assets/1.svg"), "Playback"),
              _buildBtn(SvgPicture.asset("assets/2.svg"), "Snapshot"),
              _buildBtn(SvgPicture.asset("assets/micico.svg"), "Speak"),
              _buildBtn(SvgPicture.asset("assets/4.svg"), "Record"),
              _buildBtn(SvgPicture.asset("assets/picture.svg"), "Gallery"),
              _buildBtn(
                SvgPicture.asset("assets/6.svg"),
                "Private Mode",
              ), // Fixed typo/consistency
              _buildBtn(SvgPicture.asset("assets/7.svg"), "Night Mode"),
              _buildBtn(SvgPicture.asset("assets/8.svg"), "More"),
            ],
          ),
        ),

        // Directional Control (Bottom)
        Container(
          height: 80,
          margin: const EdgeInsets.only(bottom: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
              ),
              const SizedBox(width: 20),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _isPlaying = !_isPlaying;
                  });
                },
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isPlaying ? Icons.pause : Icons.play_arrow,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.arrow_forward_ios_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBtn(SvgPicture icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Container(
          width: 50,
          height: 50, // Fixed size container
          decoration: BoxDecoration(
            color: Colors.grey[100],
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: icon,
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11, // Slightly larger for readability
            color: AppColors.textSecondary,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}
