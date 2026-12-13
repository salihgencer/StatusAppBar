# AGENTS.md — StatusAppBar

Önce [`CLAUDE.md`](CLAUDE.md) dosyasını oku: komutlar, mimari ve proje kuralları oradadır.

## Ortak API (`app-platform`)

- Uygulama: StatusAppBar (macOS), Bundle ID: `com.salihgencer.statusappbar`, Planlanan slug: `statusappbar` (`/api/v1/statusappbar/...`).
- Ortak arka uç / API: `salihgencer/app-platform` (yerel repo: `/Users/salihgencer/developments/projects/app-platform`, üretim taban adresi: `https://app-api.salihgencer.com`).
- Bu uygulama şu an tamamen cihaz üzerinde çalışır (aktif özel sunucu uç noktası yoktur). Ancak ileride arka uç/API gerektiren herhangi bir özellik (abonelik doğrulama, push, uzaktan ayar, senkronizasyon, AI proxy vb.) eklendiğinde ayrı bir servis (Firebase, Convex, Worker, Node/Go/Rust) açılmaz; doğrudan `app-platform` üzerinde kendi uygulama öneki (`/api/v1/<slug>/...`) ve `X-App-Key` kiracı yalıtımıyla geliştirilir.
