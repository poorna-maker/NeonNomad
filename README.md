# LocaleSwift: AR-Powered Currency Scanner

This document outlines the technical implementation of the Augmented Reality (AR) currency scanner, detailing how we integrate the camera stream, AI text recognition, and real-time UI overlays.

## 🛠 Technical Stack
- **Camera:** `camera` package for high-speed frame streaming.
- **AI Engine:** `google_mlkit_text_recognition` for On-Device OCR.
- **UI Engine:** `CustomPainter` for the AR overlay.
- **State Management:** `Riverpod` for real-time exchange rate injection.

## 🔄 The Pipeline: From Pixel to Price

### 1. Camera Frame Acquisition
The `CameraController` is configured with `ResolutionPreset.max` and `ImageFormatGroup.nv21` (Android) or `bgra8888` (iOS). We utilize `startImageStream` to receive a continuous flow of `CameraImage` objects.

### 2. Processing & Normalization
Since camera sensor data is often rotated (landscape-to-portrait), we normalize the metadata:
- **Rotation:** We calculate the `InputImageRotation` based on the sensor orientation.
- **Size:** We adjust the aspect ratio to match the UI grid.

### 3. ML Kit Text Recognition
The raw bytes are passed to the `TextRecognizer`. We filter the results using a Regular Expression (`r'\d+([.,]\d+)?'`) to identify price-like patterns while discarding non-numeric text.

### 4. Real-time Currency Translation
Once a number is extracted:
1. We pull the **Live Exchange Rate** from the `HomeController`.
2. We calculate the converted price.
3. We store the result as a `PriceTag` object containing the `text` and the `boundingBox` (spatial coordinates).

### 5. AR Custom Painter Overlay
The `ARPricePainter` is the heart of the "AR" experience:
- It receives the list of `PriceTag` objects.
- It calculates the **Scale Factor** between the camera's internal resolution and the actual screen size.
- It uses `canvas.drawRRect` to draw cyberpunk-styled boxes directly over the coordinates where the text was detected.
- It uses `TextPainter` to render the converted price inside the box.

## 🚀 Performance Optimizations
- **Busy Flag:** We use an `_isBusy` boolean to drop frames if the AI is still processing the previous one, preventing memory lag.
- **Confidence Logic:** The UI only updates when frames are fully processed, ensuring a smooth 60FPS preview while the 5-10FPS AI works in the background.
