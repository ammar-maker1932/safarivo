# safarivo

A travel booking platform where users can discover destinations, compare tour packages, book trips and get AI-powered travel assistance.

## Getting Started

This is the Safarivo Flutter travel app.

## Run the trained Safarivo AI

The AI assistant connects to the Flask service in `~/Documents/Safarivo-AI`.
Start it in a separate terminal:

```sh
cd ~/Documents/Safarivo-AI
source .venv/bin/activate
python app.py
```

Then run this Flutter app. Its default AI URL is the current Mac Wi-Fi address
(`http://192.168.10.14:5000`), so it can reach the Flask service from a phone on
the same Wi-Fi network.

If your computer's Wi-Fi IP changes, pass the new address when running Flutter:

```sh
flutter run --dart-define=SAFARIVO_AI_URL=http://YOUR_COMPUTER_IP:5000
```

Keep the phone and computer on the same Wi-Fi network. The Flask service must
remain running while you use the AI assistant. Check `http://192.168.10.14:5000/health`
in a browser on the phone; it should return a small JSON status response.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
