#!/bin/bash
# Jalankan TechnoCare di Google Chrome atau peramban lokal
if [ ! -f supabase.config.json ]; then
  echo "supabase.config.json belum ada. Salin dari supabase.config.example.json lalu isi URL dan key project Supabase."
  exit 1
fi
echo "Menjalankan TechnoCare Universitas Mulia..."
flutter run -d chrome --dart-define-from-file=supabase.config.json
