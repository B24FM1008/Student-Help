# api — 5 тусдаа API үйлчилгээ

Xcode дээр `api.xcodeproj` нээгээд MyApp scheme → iPhone Simulator эсвэл My Mac → Run.
Demo хэрэглэгч: `emilys` / `emilyspass`.

## Үйлчилгээнүүд

| API үйлчилгээ | Дэлгэц | Хандалт |
|---|---|---|
| Open-Meteo | Улаанбаатарын цаг агаар | Public |
| Frankfurter | USD валютын ханш | Public |
| DummyJSON | Профайл, бүтээгдэхүүн, нийтлэл, хийх ажил, сагс, жор; login, refresh | 6 серверээр хамгаалагдсан өгөгдлийн хүсэлт |
| Open Library | Програмчлалын номууд | Аппд нэвтэрсний дараа |
| PokéAPI | Pokémon жагсаалт | Аппд нэвтэрсний дараа |

Нийт **5 өөр API үйлчилгээ**, **2 public дэлгэц**, **8 login шаарддаг дэлгэц**.

Open Library, PokéAPI өөрсдөө public API. Эдгээрийн дэлгэцийг аппын login-оор хязгаарласан: өгөгдөл авахаас өмнө DummyJSON `/auth/me` дээр token-ийг шалгана. Тэдгээрийг серверийн хувьд private API гэж тооцоогүй. Анхны 6 `/auth/*` өгөгдлийн хүсэлт DummyJSON сервер дээр token шаарддаг хэвээр.

## Хүсэлтүүд

- `https://api.open-meteo.com/v1/forecast?latitude=47.92&longitude=106.92&current=temperature_2m,wind_speed_10m&timezone=Asia%2FUlaanbaatar`
- `https://api.frankfurter.dev/v1/latest?base=USD`
- `https://dummyjson.com/auth/me`
- `https://dummyjson.com/auth/products?limit=12`
- `https://dummyjson.com/auth/posts?limit=12`
- `https://dummyjson.com/auth/todos?limit=12`
- `https://dummyjson.com/auth/carts?limit=12`
- `https://dummyjson.com/auth/recipes?limit=12`
- `https://openlibrary.org/search.json?q=programming&limit=12&fields=key,title,author_name,first_publish_year`
- `https://pokeapi.co/api/v2/pokemon?limit=20`
- POST `https://dummyjson.com/auth/login`
- POST `https://dummyjson.com/auth/refresh`

Token зөвхөн DummyJSON руу явна. Бусад үйлчилгээ рүү token болон password дамжуулахгүй. Session санах ойд хадгалагдана, апп хаагдвал дахин нэвтэрнэ. 401 ирвэл token-ийг нэг удаа шинэчилж давтана. Logout хийхэд хувийн дэлгэцийн өгөгдлийг арилгана.

Цаг агаар нь Улаанбаатарын тогтмол координаттай; төхөөрөмжийн байршлыг ашиглахгүй. Валютын ханш нь буцаасан огнооны мэдээлэл бөгөөд дэлгэц дээр огноог харуулна. DummyJSON нь туршилтын өгөгдөлтэй.

## Эх сурвалж, attribution

- [DummyJSON docs](https://dummyjson.com/docs)
- [Weather data by Open-Meteo](https://open-meteo.com/), CC BY 4.0
- [Frankfurter](https://frankfurter.dev/)
- [Open Library Search API](https://openlibrary.org/dev/docs/api/search)
- [PokéAPI docs](https://pokeapi.co/docs/v2)

## Шалгалт

2026-11-06: macOS build амжилттай. Swift APIClient кодоор бүх 10 дэлгэцийн өгөгдөл болон 5 өөр үйлчилгээний хариуг шалгасан. Open Library, PokéAPI дэлгэцүүд token-гүй үед 401 өгч байгааг мөн шалгасан. Анхны DummyJSON login, refresh, 6 protected route-ийн HTTP 200 болон token-гүй HTTP 401 шалгалт өмнө нь амжилттай болсон.
