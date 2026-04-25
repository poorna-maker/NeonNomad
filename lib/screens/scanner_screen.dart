import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_swift/controllers/home_controller.dart';
import 'package:flutter_swift/core/providers.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';

import '../core/app_colors.dart';

class PriceTag {
  final String text;
  final Rect boundingBox;

  PriceTag({required this.text, required this.boundingBox});
}

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  CameraController? cameraController;

  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  bool _isBusy = false;
  List<PriceTag> _priceTag = [];
  Size _absoluteImageSize = Size.zero;

  bool isCameraInitialized = false;
  bool _isPaused = false;

  Future<void> initializeCamera() async {
    final status = await Permission.camera.request();

    if (status.isGranted) {
      final cameras = await availableCameras();

      if (cameras.isNotEmpty) {
        final backCamera = cameras.firstWhere(
          (cam) => cam.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        );
        cameraController = CameraController(
          backCamera,
          ResolutionPreset.max,
          enableAudio: false,
          imageFormatGroup: Platform.isAndroid
              ? ImageFormatGroup.nv21
              : ImageFormatGroup.bgra8888,
        );

        await cameraController?.initialize();

        cameraController?.startImageStream(_processCameraFrame);

        if (mounted) {
          setState(() {
            isCameraInitialized = true;
          });
        }
      } else {
        throw Exception("No Camera Found!");
      }
    } else {
      throw Exception("Camera Permission Denied!");
    }
  }

  @override
  void initState() {
    super.initState();
    initializeCamera();
  }

  @override
  void dispose() {
    cameraController?.stopImageStream();
    _textRecognizer.close();
    cameraController?.dispose();
    super.dispose();
  }

  Future<void> _togglePause() async {
    if (cameraController == null || !isCameraInitialized) return;

    if (_isPaused) {
      await cameraController!.resumePreview();
    } else {
      await cameraController!.pausePreview();
    }

    setState(() {
      _isPaused = !_isPaused;
    });
  }

  Future<void> _processCameraFrame(CameraImage image) async {
    if (_isBusy || _isPaused) return;
    _isBusy = true;

    final homeState = ref.read(homeControllerProvider);
    double currentRate = 0.0;
    String targetSymbol = "\$";

    homeState.whenData((state) {
      currentRate = state.liveRates[state.targetCurrency] ?? 0.0;
      targetSymbol = state.targetSymbol;
    });

    try {
      final WriteBuffer allBytes = WriteBuffer();
      for (final Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final Size imageSize = Size(
        image.width.toDouble(),
        image.height.toDouble(),
      );

      final imageRotation =
          InputImageRotationValue.fromRawValue(
            cameraController!.description.sensorOrientation,
          ) ??
          InputImageRotation.rotation0deg;

      final inputImageFormat =
          InputImageFormatValue.fromRawValue(image.format.raw) ??
          (Platform.isAndroid
              ? InputImageFormat.nv21
              : InputImageFormat.bgra8888);

      final inputImageData = InputImageMetadata(
        size: imageSize,
        rotation: imageRotation,
        format: inputImageFormat,
        bytesPerRow: image.planes[0].bytesPerRow,
      );

      final bool isRotated =
          imageRotation == InputImageRotation.rotation90deg ||
          imageRotation == InputImageRotation.rotation270deg;

      final Size currentGridSize = isRotated
          ? Size(image.height.toDouble(), image.width.toDouble())
          : Size(image.width.toDouble(), image.height.toDouble());

      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: inputImageData,
      );

      final RecognizedText recognizedText = await _textRecognizer.processImage(
        inputImage,
      );

      final priceRegEx = RegExp(r'\d+([.,]\d+)?');
      List<PriceTag> foundTags = [];

      for (TextBlock block in recognizedText.blocks) {
        for (TextLine line in block.lines) {
          if (priceRegEx.hasMatch(line.text)) {
            String rawText = line.text;
            String cleanNumberString = rawText.replaceAll(
              RegExp(r'[^0-9.]'),
              '',
            );
            double? originalPrice = double.tryParse(cleanNumberString);

            if (originalPrice != null) {
              double translatedPrice = originalPrice * currentRate;
              String finalString =
                  "$targetSymbol${translatedPrice.toStringAsFixed(2)}";
              foundTags.add(
                PriceTag(text: finalString, boundingBox: line.boundingBox),
              );
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          _priceTag = foundTags;
          _absoluteImageSize = currentGridSize;
        });
      }
    } catch (e) {
      print("AI Error: $e");
    } finally {
      _isBusy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (cameraController == null || !cameraController!.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;

    final dynamicAspectRatio = isPortrait
        ? 1 / cameraController!.value.aspectRatio
        : cameraController!.value.aspectRatio;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          "Scanner",
          style: TextStyle(
            fontFamily: "monospace",
            fontSize: 16,
            color: AppColors.primary,
            letterSpacing: 2.0,
          ),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: isCameraInitialized
          ? Center(
              child: AspectRatio(
                aspectRatio: dynamicAspectRatio,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CameraPreview(cameraController!),
                    if (_absoluteImageSize != Size.zero)
                      CustomPaint(
                        painter: ARPricePainter(
                          priceTags: _priceTag,
                          imageSize: _absoluteImageSize,
                        ),
                      ),
                  ],
                ),
              ),
            )
          : const Center(child: CircularProgressIndicator(color: Colors.white)),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: GestureDetector(
        onTap: _togglePause,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surface.withOpacity(0.9),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _isPaused ? AppColors.danger : AppColors.primary,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: _isPaused
                    ? AppColors.danger.withOpacity(0.4)
                    : AppColors.primary.withOpacity(0.4),
                blurRadius: 15,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _isPaused ? Icons.play_arrow : Icons.pause,
                color: _isPaused ? AppColors.danger : AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                _isPaused ? "RESUME_LINK" : "FREEZE_FRAME",
                style: TextStyle(
                  fontFamily: 'monospace',
                  color: _isPaused ? AppColors.danger : AppColors.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2.0,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ARPricePainter extends CustomPainter {
  final List<PriceTag> priceTags;
  final Size imageSize;

  ARPricePainter({required this.priceTags, required this.imageSize});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint bgPaint = Paint()
      ..color = AppColors.surface.withOpacity(0.9)
      ..style = PaintingStyle.fill;

    final Paint borderPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final double scaleX = size.width / imageSize.width;
    final double scaleY = size.height / imageSize.height;

    for (var tag in priceTags) {
      final textSpan = TextSpan(
        text: tag.text,
        style: const TextStyle(
          fontFamily: 'monospace',
          color: AppColors.primary,
          fontSize: 16,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        ),
      );

      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();

      final double originalCenterX =
          (tag.boundingBox.left + tag.boundingBox.right) / 2 * scaleX;
      final double originalCenterY =
          (tag.boundingBox.top + tag.boundingBox.bottom) / 2 * scaleY;

      const double paddingX = 12.0;
      const double paddingY = 6.0;

      final double boxWidth = textPainter.width + (paddingX * 2);
      final double boxHeight = textPainter.height + (paddingY * 2);

      final bgRect = Rect.fromCenter(
        center: Offset(originalCenterX, originalCenterY),
        width: boxWidth,
        height: boxHeight,
      );

      final rRect = RRect.fromRectAndRadius(bgRect, const Radius.circular(6));

      canvas.drawRRect(
        rRect.shift(const Offset(2, 2)),
        Paint()..color = Colors.black54,
      );
      canvas.drawRRect(rRect, bgPaint);
      canvas.drawRRect(rRect, borderPaint);

      final textOffset = Offset(bgRect.left + paddingX, bgRect.top + paddingY);
      textPainter.paint(canvas, textOffset);
    }
  }

  @override
  bool shouldRepaint(covariant ARPricePainter oldDelegate) => true;
}
