# Runbook: Üretim Ortamı

Backend'in canlı ortamda nasıl çalıştığı, gizli bilgilerin nerede durduğu ve
sık yapılan işlemler.

## Genel bakış

```
Mobil uygulama ──HTTPS──▶ Caddy (80/443) ──HTTP──▶ API (8080)
                                                      │
                                     ┌────────────────┴───────────────┐
                                     ▼                                ▼
                               PostgreSQL 17                       Redis 7
```

- Hepsi tek sunucuda, Docker Compose ile çalışır (`infra/docker-compose.prod.yml`).
- Dışarıya yalnızca Caddy açıktır. API, PostgreSQL ve Redis yalnızca Docker'ın
  iç ağlarında erişilebilir.
- Caddy, Let's Encrypt sertifikasını kendisi alır ve yeniler.
- Her deploy'da önce `migrator` container'ı EF Core migration'larını uygular;
  API ancak bu başarılı olursa başlar.

## Sunucu

| | |
|---|---|
| Sağlayıcı | Google Cloud, Free Tier (proje: `lean-assistant`) |
| Makine | `lean-assistant-prod`, e2-micro (2 vCPU paylaşımlı, 1 GB RAM + 2 GB swap) |
| Bölge | `us-east1` (South Carolina) |
| İşletim sistemi | Ubuntu 24.04 LTS |
| IP | `35.211.36.195` (statik, adı `lean-assistant-ip`) |
| Adres | `https://35-211-36-195.sslip.io` (domain alınana kadar) |
| Uygulama klasörü | `/opt/lean-assistant` |
| Açık portlar | 22 (SSH), 80, 443 (Google Cloud firewall) |

SSH yalnızca anahtarla çalışır; şifreyle giriş kapalıdır.

| Kullanıcı | Kim kullanır | Yetki |
|---|---|---|
| `alicaner` | Proje sahibi, elle bakım için | `sudo` |
| `deploy` | Yalnızca GitHub Actions | `docker` grubu, `/opt/lean-assistant` |

> `docker` grubu pratikte root yetkisi demektir. Bu yüzden `deploy` hesabına
> yalnızca GitHub Actions'ın anahtarı girebilir.

## Gizli bilgiler nerede, kim erişebilir?

| Gizli bilgi | Nerede | Kim erişebilir |
|---|---|---|
| PostgreSQL ve Redis şifreleri, JWT imzalama anahtarı, bootstrap admin ve demo şifreleri | Sunucuda `/opt/lean-assistant/.env` (izin `600`, sahibi `deploy`) | `deploy` kullanıcısı ve `sudo` yetkisi olan `alicaner` |
| Bootstrap admin ve demo şifreleri (kopya) | Proje sahibinin parola yöneticisi | Proje sahibi |
| Deploy SSH anahtarı (gizli) | GitHub → Settings → Environments → `production` → `DEPLOY_SSH_KEY` | Bu environment'ı kullanan workflow'lar; repo yöneticisi değiştirebilir ama okuyamaz |
| Sunucunun parmak izi | `production` → `DEPLOY_KNOWN_HOSTS` | Aynı |
| GHCR erişimi | GitHub'ın her çalışmada ürettiği `GITHUB_TOKEN` (iş bitince geçersiz olur) | Yalnızca o çalışma |
| Kişisel SSH anahtarı (`alicaner`) | Proje sahibinin bilgisayarı, passphrase ile korunur | Proje sahibi |
| Google Cloud hesabı | Google hesabı, iki adımlı doğrulama açık | Proje sahibi |

Kurallar:

- `.env` dosyaları asla repoya girmez (`.gitignore`). Şablon:
  `infra/.env.prod.example`.
- Şifreler sunucuda `openssl rand -hex ...` ile üretildi; hiçbir yere
  kopyalanmadı.
- Gizli olmayan ayarlar (`DEPLOY_HOST`, `SITE_ADDRESS`) `production`
  environment'ında **variable** olarak durur.

## Deploy nasıl çalışır?

`.github/workflows/deploy.yml`, `main`'e yapılan her push'ta (backend ya da
`infra/` dosyaları değiştiyse) çalışır. Elle çalıştırmak için:
Actions → Deploy → Run workflow.

1. **Build and push images:** API ve migrator image'larını derler, GHCR'a
   `:<commit-sha>` ve `:latest` etiketleriyle gönderir.
2. **Deploy to server:**
   - `deploy` kullanıcısıyla SSH ile bağlanır.
   - `docker-compose.prod.yml` ve `Caddyfile`'ı sunucuya kopyalar. Sunucudaki
     bu iki dosya her deploy'da üzerine yazılır; **elle değiştirmeyin**.
   - Commit'in image'larını indirir, `docker compose up -d` çalıştırır.
   - Caddy'ye yeni ayarı yükletir.
   - `https://<adres>/ready` cevap vermezse çalışma başarısız olur.

## Sık kullanılan komutlar

Sunucuya bağlanma (proje sahibinin bilgisayarından):

```
ssh -i ~/.ssh/oracle_lean alicaner@35.211.36.195
```

Sonraki komutlar `/opt/lean-assistant` klasöründe ve `sudo -u deploy` ile
çalıştırılır:

```bash
cd /opt/lean-assistant
alias dc='sudo -u deploy docker compose -f docker-compose.prod.yml'

dc ps -a                 # servislerin durumu
dc logs api --tail 100   # API logları
dc logs -f caddy         # Caddy loglarını canlı izle
dc restart api           # API'yi yeniden başlat
```

Sağlık kontrolü (herhangi bir yerden):

```
curl https://35-211-36-195.sslip.io/health   # API ayakta mı?
curl https://35-211-36-195.sslip.io/ready    # PostgreSQL ve Redis'e bağlanabiliyor mu?
```

## Eski sürüme dönme

Actions → Deploy → çalışan son sürümün kaydı → **Re-run all jobs**. Workflow,
o çalışmanın commit'inin image'larıyla yeniden deploy eder.

> Migration'lar geri alınmaz. Şemayı değiştiren bir sürümden geri dönmek
> gerekirse önce veritabanı uyumluluğunu kontrol edin.

## Yedekleme

Veritabanı yedeği (sunucuda):

```bash
cd /opt/lean-assistant
sudo -u deploy docker compose -f docker-compose.prod.yml exec -T postgres \
  sh -c 'pg_dump -U "$POSTGRES_USER" -Fc "$POSTGRES_DB"' > ~/lean-$(date +%F).dump
```

Otomatik yedekleme şu an yok; demo ortamı olduğu için kabul edildi.

## Gizli bilgileri değiştirme

- **Deploy anahtarı:** Yeni anahtar üretin
  (`ssh-keygen -t ed25519 -f lean_deploy -N ""`), açık anahtarı sunucuda
  `/home/deploy/.ssh/authorized_keys`'e yazın, gizli anahtarı
  `DEPLOY_SSH_KEY`'e koyun, eski satırı `authorized_keys`'ten silin.
- **JWT imzalama anahtarı:** `.env`'de `AUTH_SIGNING_KEY`'i değiştirip
  `dc up -d api` çalıştırın. Bütün kullanıcıların oturumu kapanır.
- **PostgreSQL şifresi:** Önce veritabanında değiştirin
  (`ALTER USER lean WITH PASSWORD '...'`), sonra `.env`'i güncelleyip
  `dc up -d` çalıştırın. Yalnızca `.env`'i değiştirmek yetmez; şifre ilk
  kurulumda veritabanına yazılır.

## Domain değiştirme

1. Domain'in DNS'inde `A` kaydı → `35.211.36.195`.
2. `.env`'de `SITE_ADDRESS`'i yeni adres yapın, `dc up -d caddy` çalıştırın.
3. GitHub'da `production` environment'ının `SITE_ADDRESS` variable'ını
   güncelleyin.
4. Mobil uygulamanın API adresini güncelleyin.

## Bilinen notlar

- **Google Cloud deneme süresi** 2 Mart 2027 civarı bitiyor. Hesap ücretli
  hesaba yükseltilmezse kapanır. Karar o tarihten önce verilecek.
- **Bütçe uyarısı:** ₺100/ay (%50, %90, %100'de e-posta). Uyarı harcamayı
  durdurmaz.
- **Statik IP**, makineye bağlı değilken daha pahalı ücretlendirilir. Makine
  silinirse IP de silinmeli.
- **Data Protection anahtarları** container içinde tutuluyor; container
  yenilenince kaybolur. API kimlik doğrulamada JWT kullandığı için şu an
  etkisi yok. Çerez tabanlı bir özellik eklenirse bir volume'e taşınmalı.
- Açılıştaki `Cannot load library libgssapi_krb5.so.2` mesajı zararsızdır
  (Npgsql Kerberos'u dener; şifre ile bağlanıyoruz).