# Mimari

Bu belge sistemin parçalarını, birbirleriyle nasıl konuştuklarını ve neden bu şekilde
tasarlandıklarını anlatır. Kararların ayrıntılı gerekçeleri `docs/adr/` klasöründedir.

## 1. Genel bakış

```mermaid
flowchart TB
  M["Mobil uygulama (Flutter)<br/>Bloc · Clean Architecture<br/>drift yerel DB + outbox"]
  F["Firebase<br/>FCM push · Crashlytics"]
  C["Caddy<br/>HTTPS + yük dengeleyici"]
  A1["API kopyası 1<br/>ASP.NET Core · durumsuz"]
  A2["API kopyası 2<br/>aynı kod, aynı imaj"]
  P[("PostgreSQL<br/>ana veritabanı")]
  R[("Redis<br/>önbellek + SignalR backplane")]
  O[("MinIO<br/>fotoğraflar")]
  I["İzleme<br/>Prometheus + Grafana"]

  M -->|"REST + SignalR"| C
  C --> A1
  C --> A2
  A1 --> P & R & O & I
  A2 --> P & R & O & I
  A1 & A2 -->|"push isteği"| F
  F -->|"bildirim"| M
  M -->|"presigned URL ile doğrudan yükleme"| O
```

| Parça | Görevi |
| --- | --- |
| Mobil uygulama | Kullanıcı arayüzü. İnternet yokken de çalışır; kayıtları önce telefona yazar. |
| Caddy | Tek giriş kapısı. HTTPS sağlar, istekleri API kopyalarına dağıtır. |
| API | İş kurallarının uygulandığı yer. Durumsuzdur; istediğimiz kadar kopyası çalışabilir. |
| PostgreSQL | Tüm kalıcı verinin tutulduğu ana veritabanı. |
| Redis | Sık okunan verilerin önbelleği ve SignalR mesajlarını API kopyaları arasında taşıyan köprü. |
| MinIO | Fotoğrafların tutulduğu nesne depolama (S3 uyumlu). |
| Firebase | Uygulama kapalıyken telefona push bildirim gönderir; çökme raporlarını toplar. |
| İzleme | İstek süreleri, hata oranları ve sistem sağlığını gösteren panolar. |

## 2. Önemli akışlar

### Duruş bildirimi

1. Operatör duruşu bildirir. Kayıt önce telefondaki yerel veritabanına ve gönderim kuyruğuna yazılır; isteğe benzersiz bir `Idempotency-Key` eklenir.
2. İnternet varsa kayıt API'ye gönderilir; yoksa bağlantı gelince otomatik gönderilir. Cevap gelmeden bağlantı koparsa aynı anahtarla tekrar gönderilir; API işlemi ikinci kez yapmaz, ilk cevabı döner.
3. API iş kurallarını kontrol eder (yetki, tek aktif duruş) ve kaydı PostgreSQL'e yazar.
4. Aynı işlemde duruşun ürettiği olay (`DowntimeStatusChanged`) da `OutboxMessages` tablosuna yazılır (transactional outbox). Kayıt başarısız olursa olay da yazılmaz.
5. Her API kopyasında çalışan outbox işçisi bekleyen olayları alır (`FOR UPDATE SKIP LOCKED`, böylece iki kopya aynı olayı almaz) ve olayın işleyicilerine verir:
   - açık ekranlara SignalR ile "duruş değişti" haberi (Redis backplane sayesinde hangi kopyaya bağlı olursa olsun),
   - kapalı telefonlara Firebase ile push,
   - duruş açıldıysa eskalasyonların Hangfire'a planlanması.
6. Bir işleyici başarısız olursa olay artan beklemeyle (2 sn … 5 dk, 10 deneme) yeniden işlenir. Bu yüzden işleyiciler aynı olayı iki kez görmeye dayanıklı yazılır.

### Eskalasyon

1. Duruş açılınca iki iş planlanır: fabrikanın süresi dolunca şef, iki katında yönetici için. Planlar PostgreSQL'de saklanır, sunucu yeniden başlasa da kaybolmaz.
2. Zamanı gelen iş duruşu yeniden okur. Duruş artık açık değilse hiçbir şey yapmaz.
3. Hâlâ açıksa `DowntimeEscalations` tablosuna bir kayıt ekler. Duruş ve seviye başına benzersiz indeks olduğu için iş iki kez çalışsa bile kayıt bir kez oluşur.
4. Kayıtla aynı işlemde yazılan olay, outbox üzerinden şeflere ya da yöneticilere push olarak gider.
5. Eskalasyon duruşun kendi satırına dokunmaz; bu yüzden aynı anda duruşu üstlenen teknisyen hiçbir zaman çakışma (409) almaz.

### Fotoğraf yükleme

1. Mobil uygulama API'den kısa süreli geçerli bir yükleme adresi (presigned URL) ister.
2. Fotoğrafı doğrudan MinIO'ya yükler. Büyük dosya API'den geçmez.
3. Kaydı oluştururken yalnızca fotoğrafın yolunu API'ye gönderir.

## 3. Backend katmanları (Clean Architecture)

| Katman | İçinde ne var | Neye bağımlı |
| --- | --- | --- |
| Domain | Varlıklar, durum makineleri, iş kuralları | Hiçbir şeye |
| Application | Kullanım senaryoları, arayüzler, doğrulama | Domain |
| Infrastructure | EF Core, Redis, MinIO, Firebase, Hangfire bağlantıları | Application, Domain |
| Api | Controller'lar, SignalR hub'ları, kimlik doğrulama | Hepsini birleştirir |

Bağımlılıklar her zaman **içe doğrudur**: iş kuralları veritabanını ya da arayüzü bilmez.
Bu kural mimari testlerle (NetArchTest) korunur.

## 4. Modüller (modüler monolit)

Backend tek bir uygulama olarak çalışır, ama içinde birbirinden ayrılmış beş modül vardır:

| Modül | Sahibi olduğu veri |
| --- | --- |
| Identity | Kullanıcılar, roller, teknisyen uzmanlıkları, refresh token'lar, cihaz (push) token'ları |
| Organization | Fabrika, bölüm, hat, makine, QR kodları |
| Andon | Duruşlar, eskalasyon kayıtları |
| Kaizen | Öneriler, onay geçmişi, kazanımlar |
| FiveS | Denetim şablonları ve versiyonları, denetimler, bulgular |

**Kurallar:**

- Bir modül başka bir modülün tablolarına doğrudan erişmez; o modülün arayüzünü çağırır ya da olayını dinler.
- Bir işlem tek bir modülün verisini değiştirir. Modüller arası etkiler olaylarla gerçekleşir.
- `SharedKernel` küçük tutulur ve iş kuralı içermez.

## 5. Mobil katmanları

Her özellik (`auth`, `andon`, `kaizen`, `audit_5s`, `dashboard`) kendi klasöründe üç katmana ayrılır:

| Katman | İçinde ne var |
| --- | --- |
| Presentation | Ekranlar, widget'lar, Bloc'lar |
| Domain | Varlıklar ve kullanım senaryoları (saf Dart) |
| Data | Repository'ler, API istemcisi, yerel veritabanı |

## 6. Güvenilirlik ilkeleri

- **Gerçek durum her zaman PostgreSQL'dedir.** SignalR mesajı yalnızca "bir şey değişti" haberidir; kaybolursa uygulama yeniden bağlanınca güncel durumu sunucudan çeker.
- **Hiçbir işlem iki kez uygulanmaz.** Her yazma isteği benzersiz bir `Idempotency-Key` taşır; sunucu aynı anahtarı ikinci kez görürse işlemi tekrarlamaz, ilk cevabı döner (idempotency).
- **Hiçbir bildirim kaybolmaz.** Bildirimler kaydın kendisiyle aynı transaction'da outbox'a yazılır ve gönderilene kadar yeniden denenir. Nadiren aynı bildirim iki kez gidebilir; kaybolmasındansa tekrarlanması tercih edilir (at-least-once).
- **Eşzamanlı değişiklikler sessizce ezilmez.** İki kişi aynı kaydı aynı anda değiştirirse ikincisi 409 Conflict alır (optimistic concurrency).
