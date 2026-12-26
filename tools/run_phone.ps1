# Runs Hidden Cairo in Chrome sized like a phone (412x915, Pixel-style).
# Usage:  .\tools\run_phone.ps1
flutter run -d chrome --dart-define-from-file=.env `
  --web-browser-flag="--window-size=412,915" `
  --web-browser-flag="--user-agent=Mozilla/5.0 (Linux; Android 14; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36"
