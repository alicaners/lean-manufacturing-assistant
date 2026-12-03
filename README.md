# Yalın Üretim Asistanı (Lean Manufacturing Assistant)

[![Backend CI](https://github.com/alicaners/lean-manufacturing-assistant/actions/workflows/backend-ci.yml/badge.svg?branch=main)](https://github.com/alicaners/lean-manufacturing-assistant/actions/workflows/backend-ci.yml)
[![Mobile CI](https://github.com/alicaners/lean-manufacturing-assistant/actions/workflows/mobile-ci.yml/badge.svg?branch=main)](https://github.com/alicaners/lean-manufacturing-assistant/actions/workflows/mobile-ci.yml)
[![Main CI](https://github.com/alicaners/lean-manufacturing-assistant/actions/workflows/main-ci.yml/badge.svg?branch=main)](https://github.com/alicaners/lean-manufacturing-assistant/actions/workflows/main-ci.yml)

Kaizen, 5S ve Andon süreçlerini kâğıttan çıkarıp tek bir mobil uygulamada
birleştiren, offline çalışabilen bir fabrika uygulaması.

A mobile app that digitizes Kaizen, 5S and Andon lean manufacturing processes,
built with Flutter and ASP.NET Core.

> 🚧 Geliştirme aşamasında / Work in progress


## İndir / Download

[![Latest release](https://img.shields.io/github/v/release/alicaners/lean-manufacturing-assistant)](https://github.com/alicaners/lean-manufacturing-assistant/releases/latest)

📱 **[Son sürümü indir / Download the latest APK](https://github.com/alicaners/lean-manufacturing-assistant/releases/latest/download/lean-assistant.apk)** (Android)

- Uygulama canlı API'ye bağlanır / The app talks to the live API: `https://api.alicanersezer.dev`
- APK'yı kurmak için telefonda "bilinmeyen kaynaklardan yükleme" izni gerekir. / Installing the APK requires allowing installs from unknown sources.
- Her `main` merge'ünde imzalı yeni bir sürüm otomatik yayınlanır. / Every merge to `main` publishes a new signed release.

## Teknolojiler / Tech stack

- **Mobil:** Flutter, Bloc, drift (offline), Firebase Cloud Messaging
- **Backend:** ASP.NET Core (.NET 10), Clean Architecture, modüler monolit
- **Veri:** PostgreSQL, Redis, MinIO
- **DevOps:** Docker, GitHub Actions

## Repo yapısı / Repository structure

| Klasör | İçerik |
| --- | --- |
| `mobile/` | Flutter uygulaması |
| `backend/` | ASP.NET Core API |
| `infra/` | Docker Compose ve altyapı ayarları |
| `load-tests/` | k6 yük testleri |
| `docs/` | Mimari, iş kuralları ve mimari karar kayıtları (ADR) |