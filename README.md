# safarivo

A travel booking platform where users can discover destinations, compare tour packages, book trips and get AI-powered travel assistance.

## Getting Started

This is the Safarivo Flutter travel app.

## Account data

Firebase Auth identifies each account. Firestore stores the profile and notification preferences at `users/{uid}`, with saved tours and bookings in that account's `wishlist` and `bookings` subcollections. The rules in `firestore.rules` restrict those records to their owner.

## Live destination data

The Explore screen loads current model-based weather for Hunza, Skardu, Naran, Swat, and Murree from [Open-Meteo](https://open-meteo.com/en/docs), with attribution shown in the app. Its free endpoint is for non-commercial use; commercial use requires a paid plan. Tour packages and prices in `lib/data/tour_data.dart` are still sample data because no tour operator inventory/API is connected.

## Run the trained Safarivo AI

The AI assistant connects to the Flask service in `~/Documents/Safarivo-AI`.
Start it in a separate terminal:

```sh
cd ~/Documents/Safarivo-AI
source .venv/bin/activate
python app.py
```

Then run this Flutter app. The Flask service listens on port `5001`. The app's
current default AI URL is
`http://10.19.14.68:5001`, the Mac's current Wi-Fi address. Both the phone and
Mac must stay on the same Wi-Fi network.

If your computer's Wi-Fi IP changes, pass the new address when running Flutter:

```sh
flutter run --dart-define=SAFARIVO_AI_URL=http://YOUR_COMPUTER_IP:5001
```

To find the Mac's current Wi-Fi address, run `ipconfig getifaddr en0`. If it
changes, replace the default address above (or use the `--dart-define` command).
The Flask service must remain running while you use the AI assistant. Check
`http://YOUR_COMPUTER_IP:5001/health` in the phone's browser; it should return
JSON with `"status": "ok"`.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
