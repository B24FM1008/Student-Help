# API Explorer

Xcode дээр `api.xcodeproj` файлыг нээгээд MyApp scheme → My Mac эсвэл iPhone Simulator сонгон Run хийнэ.

Энэ нь нээлттэй Untitled Project-ийн хуулбар. Эх төсөлд бичих эрх олгогдоогүй тул шинэчлэлүүд зөвхөн энэ хуулбарт орсон.

## Нэвтрэх

Demo мэдээллийг бөглөх товчийг дарна. Хэрэглэгч `emilys`, нууц үг `emilyspass`.
Эдгээр нь DummyJSON-ийн нийтэд нээлттэй туршилтын хэрэглэгчийн мэдээлэл.

## API хүсэлтүүд

Үндсэн хаяг: https://dummyjson.com

| Хүсэлт | Хандалт |
|---|---|
| GET /products?limit=12 | Public |
| GET /recipes?limit=12 | Public |
| GET /auth/me | Login required |
| GET /auth/products?limit=12 | Login required |
| GET /auth/posts?limit=12 | Login required |
| GET /auth/todos?limit=12 | Login required |
| GET /auth/carts?limit=12 | Login required |
| GET /auth/recipes?limit=12 | Login required |
| POST /auth/login | Login |
| POST /auth/refresh | Refresh session |

Нийт 8 өгөгдлийн endpoint, login болон refresh гэсэн 2 нэмэлт хүсэлттэй. Нэг API үйлчилгээ ашигласан; 5 өөр үйлчилгээ гэсэн шаардлагыг энэ хувилбар хамрахгүй.

401 ирвэл refresh token-оор нэг удаа шинэчлээд хүсэлтийг давтана. Session санах ойд хадгалагдана; аппыг хаахад дахин нэвтэрнэ. Logout хийхэд хувийн өгөгдлийг дэлгэцээс арилгана. Хүсэлтүүд 25 секундийн timeout, ачаалах төлөв, алдаа болон дахин оролдох товчтой.

## Шалгалт

2026-11-06: login, 2 public, 6 protected endpoint болон refresh бодит сервер дээр HTTP 200 буцаасан. Хамгаалагдсан 6 endpoint бүгд token-гүй HTTP 401, буруу нууц үг HTTP 400 буцаасан.

DummyJSON нь сургалт, туршилтын өгөгдлийн үйлчилгээ. Хувийн хэсгийн өгөгдөл нь бодит хэрэглэгчийн хувийн өгөгдөл биш.

Баримт бичиг: https://dummyjson.com/docs болон https://dummyjson.com/docs/auth
