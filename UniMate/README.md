# UniMate — Оюутны туслах апп (SwiftUI, iOS 17+)

Inspo: pastel lavender / mint / butter картууд, том bold гарчиг, хар pill товч, календарь хуваарь, progress баганууд, хөвөгч хар таб.

## Нэвтрэх урсгал
Welcome (“Сурахаа өнөөдөр эхлүүл”) → **Нэвтрэх** / **Бүртгүүлэх** (нэр, сургууль, мэргэжил, курс, имэйл, нууц үг) → үндсэн апп. “Зочноор үргэлжлүүлэх” сонголттой. Алдааны мессежүүд монголоор.

**Профайл:** аватар, сургууль/мэргэжил/курс/оюутны код, GPA · ирц · дууссан даалгаврын статистик, профайл засах, cloud синк, нууц үг солих, гарах. Нүүрний аватар эсвэл Бусад → Профайл.

## Боломжууд
| Таб | Юу хийх вэ |
|---|---|
| 🏠 Нүүр | 📅 Өнөөдрийн хичээл, 📝 Даалгавар, ⏰ Ойрын deadline, 📊 Ирц, цаг агаар |
| 📅 Хуваарь | Сарын календарь, өдөр сонгоход тухайн өдрийн хичээл + deadline, хичээл нэмэх/засах |
| 📝 Даалгавар | Нэмэх, дууссан болгох, deadline reminder (локал мэдэгдэл) |
| ✅ Ирц | Ирсэн / Хоцорсон / Тасалсан / Чөлөөтэй, хичээл бүрийн ирцийн хувь |
| ▦ Бусад | GPA тооцоолуур (100 оноо → 4.0), Тэмдэглэл, Англи толь, Профайл |

## Firebase (4 үйлчилгээ)
1. **Authentication** — Login / Signup дэлгэц, нууц үг сэргээх, профайл (`users/{uid}`)
2. **Cloud Firestore** — `users/{uid}/courses|assignments|grades|notes|attendance` руу автомат синк, шинэ утсан дээр “Татах”
3. **Cloud Messaging (FCM)** — push мэдэгдэл, token `users/{uid}.fcmTokens`-д хадгалагдана
4. **Analytics** — дэлгэц, даалгавар нэмэх/дуусгах, ирц бүртгэх г.м. event-үүд

## API (2)
1. **Open-Meteo** — Улаанбаатарын цаг агаар (key хэрэггүй)
2. **Free Dictionary API** — англи үгийн тайлбар, жишээ, ойролцоо үг (key хэрэггүй)

## Ажиллуулах
1. `UniMate.xcodeproj`-ийг **Xcode 16.2+** дээр нээнэ. Firebase SDK (SPM) автоматаар татагдана.
2. Target → Signing & Capabilities → өөрийн **Team** сонгож, Bundle ID-г (`com.unimate.app`) өөрийнхөөрөө солино.
3. [Firebase Console](https://console.firebase.google.com) → шинэ project → iOS апп нэмэх (ижил Bundle ID) → **GoogleService-Info.plist** татаж `UniMate/` хавтас руу чирж оруулна.
4. Console дээр: Authentication → Email/Password идэвхжүүлэх; Firestore Database үүсгэх.
5. Push-д: Apple Developer дээр APNs key (.p8) үүсгээд Firebase → Project settings → Cloud Messaging руу upload хийнэ. Push жинхэнэ утсан дээр л ажиллана.
6. ▶︎ Run. (plist байхгүй бол апп локал горимд ажиллаж, Firebase хэсгүүд унтарна.)

### Firestore rules (санал болгох)
```
rules_version = '2';
service cloud.firestore {
  match /databases/{db}/documents {
    match /users/{uid}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```

Туршихдаа: Бусад → **Жишээ өгөгдөл нэмэх**.
