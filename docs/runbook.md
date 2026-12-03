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

- Adres: **https://api.alicanersezer.dev**
- Hepsi tek sunucuda, Docker Compose ile çalışır (`infra/docker-compose.prod.yml`).
- Dışarıya yalnızca Caddy açıktır. API, PostgreSQL ve Redis yalnızca Docker'ın
  iç ağlarında erişilebilir.
- Caddy, Let's Encrypt sertifikasını kendisi alır ve yeniler.
- Her deploy'da önce `migrator` container'ı EF Core migration'larını uygular;
  API ancak bu başarılı olursa başlar.
- Sunucu yeniden başlarsa Docker ve bütün servisler kendiliğinden açılır
  (`restart: unless-stopped`); swap da kalıcıdır.

## Sunucu

| | |
|---|---|
| Sağlayıcı | Google Cloud, Free Tier (proje: `lean-assistant`) |
| Makine | `lean-assistant-prod`, e2-micro (2 vCPU paylaşımlı, 1 GB RAM + 2 GB swap) |
| Bölge | `us-east1` (South Carolina) |
| İşletim sistemi | Ubuntu 24.04 LTS |
| IP | `35.211.36.195` (statik, adı `lean-assistant-ip`) |
| Uygulama klasörü | `/opt/lean-assistant` |
| Açık portlar | 22 (SSH), 80, 443 (Google Cloud firewall) |

SSH yalnızca anahtarla çalışır; şifreyle giriş kapalıdır.

| Kullanıcı | Kim kullanır | Yetki |
|---|---|---|
| `alicaner` | Proje sahibi, elle bakım için | `sudo` |
| `deploy` | GitHub Actions ve uygulama klasöründeki işlemler | `docker` grubu, `/opt/lean-assistant` |

> `docker` grubu pratikte root yetkisi demektir. Bu yüzden `deploy` hesabına
> yalnızca deploy anahtarıyla girilebilir.
>
> `/opt/lean-assistant` yalnızca `deploy` kullanıcısına açıktır (izin `750`);
> `alicaner` oraya doğrudan giremez, önce `sudo -iu deploy` ile geçer.

## Domain

| | |
|---|---|
| Domain | `alicanersezer.dev` |
| Kayıt yeri | Name.com (GitHub Student Developer Pack, ilk yıl ücretsiz) |
| Bitiş | 2 Aralık 2027 |
| Otomatik yenileme | Kapalı (yenileme ücretlidir; karar bitişten önce verilecek) |
| WHOIS gizliliği | Açık |
| DNS | `A` kaydı: `api` → `35.211.36.195` (TTL 300) |

Ana adres (`alicanersezer.dev`) şimdilik boştur.

`.dev` uzantısı yalnızca HTTPS ile açılır (tarayıcılarda HSTS preload); Caddy
HTTPS'i otomatik kurduğu için ek bir işlem gerekmez.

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
| Name.com hesabı (domain) | Proje sahibinin parola yöneticisi | Proje sahibi |

Kurallar:

- `.env` dosyaları asla repoya girmez (`.gitignore`). Şablon:
  `infra/.env.prod.example`.
- Şifreler sunucuda `openssl rand -hex ...` ile üretildi; hiçbir yere
  kopyalanmadı.
- Gizli olmayan ayarlar (`DEPLOY_HOST`, `SITE_ADDRESS`) `production`
  environment'ında **variable** olarak durur.
- `production` environment'ı yalnızca `main` branch'inden kullanılabilir.
- Canlı ortamın şifreleri yerel geliştirme ortamından (User Secrets) ve yerel
  prod testinden (`infra/.env.prod`) ayrıdır; birinin şifresi diğerinde
  çalışmaz.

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
   - `https://<SITE_ADDRESS>/ready` cevap vermezse çalışma başarısız olur.

## Sık kullanılan komutlar

Sunucuya bağlanma (proje sahibinin bilgisayarından, Windows `cmd`):

```
ssh -i %USERPROFILE%\.ssh\lean_deploy deploy@35.211.36.195
```

`sudo` gereken işler için (reboot, paket güncellemesi) kişisel hesapla:

```
ssh -i %USERPROFILE%\.ssh\oracle_lean alicaner@35.211.36.195
sudo -iu deploy        # gerekirse deploy kullanıcısına geç
```

Sonraki komutlar `deploy` kullanıcısıyla, `/opt/lean-assistant` klasöründe
çalıştırılır:

```bash
cd /opt/lean-assistant
alias dc='docker compose -f docker-compose.prod.yml'

dc ps -a                 # servislerin durumu
dc logs api --tail 100   # API logları
dc logs -f caddy         # Caddy loglarını canlı izle
dc restart api           # API'yi yeniden başlat
```

> Tek bir servisi yeniden oluştururken `--no-deps` kullanın, ör.
> `dc up -d --no-deps caddy`. Aksi halde compose bağımlı servisleri (`api`,
> `migrator`) `:latest` image'larıyla yeniden başlatır.

Sağlık kontrolü (herhangi bir yerden):

```
curl https://api.alicanersezer.dev/health   # API ayakta mı?
curl https://api.alicanersezer.dev/ready    # PostgreSQL ve Redis'e bağlanabiliyor mu?
```

## Eski sürüme dönme

Actions → Deploy → çalışan son sürümün kaydı → **Re-run all jobs**. Workflow,
o çalışmanın commit'inin image'larıyla yeniden deploy eder.

> Migration'lar geri alınmaz. Şemayı değiştiren bir sürümden geri dönmek
> gerekirse önce veritabanı uyumluluğunu kontrol edin.

## Yedekleme

Veritabanı yedeği (sunucuda, `deploy` kullanıcısıyla):

```bash
cd /opt/lean-assistant
docker compose -f docker-compose.prod.yml exec -T postgres \
  sh -c 'pg_dump -U "$POSTGRES_USER" -Fc "$POSTGRES_DB"' > ~/lean-$(date +%F).dump
```

Otomatik yedekleme şu an yok; demo ortamı olduğu için kabul edildi.

## Demo veritabanını sıfırlama

Test verisini temizlemek için (geri alınamaz; demo hesapları ve şifreleri
`.env`'den yeniden oluşur, sertifika korunur):

```bash
cd /opt/lean-assistant
docker compose -f docker-compose.prod.yml rm -sf api migrator postgres
docker volume rm lean-assistant-prod_postgres-data
```

Ardından Actions → Deploy → son çalışma → **Re-run all jobs**.

## Gizli bilgileri değiştirme

- **Deploy anahtarı:** Yeni anahtar üretin
  (`ssh-keygen -t ed25519 -f lean_deploy -N ""`), açık anahtarı sunucuda
  `/home/deploy/.ssh/authorized_keys`'e yazın, gizli anahtarı
  `DEPLOY_SSH_KEY`'e koyun, eski satırı `authorized_keys`'ten silin.
- **JWT imzalama anahtarı:** `.env`'de `AUTH_SIGNING_KEY`'i değiştirip
  `dc up -d --no-deps api` çalıştırın. Bütün kullanıcıların oturumu kapanır.
- **PostgreSQL şifresi:** Önce veritabanında değiştirin
  (`ALTER USER lean WITH PASSWORD '...'`), sonra `.env`'i güncelleyip
  `dc up -d` çalıştırın. Yalnızca `.env`'i değiştirmek yetmez; şifre ilk
  kurulumda veritabanına yazılır.

## Domain değiştirme

1. Yeni domain'in DNS'inde `A` kaydı → `35.211.36.195`.
   `nslookup <adres> 8.8.8.8` ile IP'nin döndüğünü kontrol edin.
2. Sunucuda `.env`'deki `SITE_ADDRESS`'i yeni adres yapın ve
   `dc up -d --no-deps caddy` çalıştırın. Caddy yeni adres için sertifika
   alır (`dc logs caddy`: "certificate obtained successfully").
3. GitHub'da `production` environment'ının `SITE_ADDRESS` variable'ını
   güncelleyin; yoksa sonraki deploy'un `/ready` kontrolü başarısız olur.
4. Mobil uygulamanın `API_BASE_URL` değerini güncelleyin.

## Mobil yayın (Android)

`.github/workflows/mobile-release.yml`, `mobile/` değişen her `main`
push'unda imzalı prod APK'yı derler ve GitHub Releases'a ekler.

- **Sürüm:** son `v*` tag'inden beri gelen commit'lere göre artar
  (`feat!`/`BREAKING CHANGE` → major, `feat` → minor, diğerleri → patch).
  Android build numarası `github.run_number`'dır. `pubspec.yaml` değişmez.
- **İndirme linki** (hep son sürüm):
  `https://github.com/alicaners/lean-manufacturing-assistant/releases/latest/download/lean-assistant.apk`
- **İmza doğrulaması:** workflow, APK'nın aşağıdaki sertifikayla imzalı
  olduğunu kontrol eder; değilse yayınlamaz.

| | |
|---|---|
| Keystore | `C:\Users\alica\keystores\lean-assistant-release.jks` (repo dışında) |
| Yedek | Proje sahibinin Google Drive'ı, `yedek-anahtarlar/` |
| Şifre | Proje sahibinin parola yöneticisi ("Lean Assistant – Android release keystore") |
| Alias | `lean-assistant` |
| Sertifika SHA-256 | `54:CA:FC:EC:1C:49:5A:93:1E:44:07:32:51:E9:62:31:85:9C:FE:4F:31:3F:76:D8:EF:4F:26:52:64:5D:E0:BE` |
| Sertifika SHA-1 | `90:45:A5:1B:2B:76:6B:F9:FD:33:F8:94:A9:F3:B7:5D:AD:79:41:FF` |
| GitHub | Environment `mobile-release` (yalnızca `main`): `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD` |
| Yerel derleme | `mobile/android/key.properties` (repoya girmez) |

> Keystore kaybolursa uygulama aynı kimlikle bir daha güncellenemez;
> kullanıcıların uygulamayı silip yeniden kurması gerekir.

**Firebase API anahtarı** (Google Cloud projesi `yalin-uretim-asistani`,
"Android key"), yalnızca şu Android uygulamalarından kullanılabilir:

| Paket | Sertifika |
|---|---|
| `com.alicaners.lean_assistant` | release (SHA-1 yukarıda) |
| `com.alicaners.lean_assistant` | geliştirici bilgisayarının debug keystore'u |
| `com.alicaners.lean_assistant.dev` | geliştirici bilgisayarının debug keystore'u |

Yeni bir bilgisayarda geliştirme yapılacaksa o bilgisayarın debug SHA-1'i de
eklenmelidir:
`keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android`

## Bilinen notlar

- **Google Cloud deneme süresi** 2 Mart 2027 civarı bitiyor. Hesap ücretli
  hesaba yükseltilmezse kapanır. Karar o tarihten önce verilecek.
- **Bütçe uyarısı:** ₺100/ay (%50, %90, %100'de e-posta). Uyarı harcamayı
  durdurmaz.
- **Statik IP**, makineye bağlı değilken daha pahalı ücretlendirilir. Makine
  silinirse IP de silinmeli.
- **Domain** 2 Aralık 2027'de bitiyor; otomatik yenileme kapalı.
- **Data Protection anahtarları** container içinde tutuluyor; container
  yenilenince kaybolur. API kimlik doğrulamada JWT kullandığı için şu an
  etkisi yok. Çerez tabanlı bir özellik eklenirse bir volume'e taşınmalı.
- Açılıştaki `Cannot load library libgssapi_krb5.so.2` mesajı zararsızdır
  (Npgsql Kerberos'u dener; şifre ile bağlanıyoruz).