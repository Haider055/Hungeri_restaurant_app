import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import 'common.dart';

/// A photo from the gallery, shrunk to fit the server's 2 MB limit.
Future<File?> pickPhoto({double maxSide = 1600}) async {
  try {
    final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: maxSide,
        maxHeight: maxSide,
        imageQuality: 85);
    return picked == null ? null : File(picked.path);
  } catch (_) {
    Get.snackbar('Could not open your photos',
        'Allow access to photos in your phone’s settings, then try again.',
        snackPosition: SnackPosition.BOTTOM);
    return null;
  }
}

/// A photo with Change and Remove.
class PhotoField extends StatelessWidget {
  final String label;
  final String hint;
  final String? url;
  final double aspect;
  final double width;
  final bool busy;
  final ValueChanged<File> onPicked;
  final VoidCallback onRemove;
  const PhotoField({
    super.key,
    required this.label,
    required this.hint,
    required this.url,
    required this.aspect,
    required this.width,
    required this.busy,
    required this.onPicked,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final has = url?.isNotEmpty == true;
    final blank = Container(
      color: const Color(MyColors.grey100),
      alignment: Alignment.center,
      child: const Icon(Icons.add_photo_alternate_outlined,
          color: Color(MyColors.grey500)),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: SizedBox(
              width: width,
              height: width / aspect,
              child: has
                  ? CachedNetworkImage(
                      imageUrl: url!,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => blank)
                  : blank,
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.bodyMid),
                Text(hint, style: AppText.caption),
                Wrap(
                  children: [
                    TextButton(
                      onPressed: busy
                          ? null
                          : () async {
                              final file = await pickPhoto();
                              if (file != null) onPicked(file);
                            },
                      child: Text(has ? 'Change' : 'Add'),
                    ),
                    if (has)
                      TextButton(
                        onPressed: busy
                            ? null
                            : () async {
                                if (await confirm(
                                    title: 'Remove this photo?',
                                    message: 'You can add another at any time.',
                                    action: 'Remove')) {
                                  onRemove();
                                }
                              },
                        style: TextButton.styleFrom(
                            foregroundColor: const Color(MyColors.error)),
                        child: const Text('Remove'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
