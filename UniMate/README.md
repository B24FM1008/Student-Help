# UniMate

UniMate.xcodeproj файлыг Xcode-д нээгээд iPhone simulator сонгож Run дарна. Эхний удаа Swift Package Manager Firebase SDK-г татахад интернэт хэрэгтэй. Тохиргооны plist байхгүй үед апп төхөөрөмж дээр хадгална.

## Firebase холбох

1. Firebase Console-д өөрийн төслийг сонгоод iOS app нэмнэ. Bundle ID нь mn.unimate.student.
2. GoogleService-Info.plist татаж App.swift-тэй нэг хавтаст хийнэ. Xcode-д UniMate target-д орсон эсэхийг шалгана.
3. Authentication → Sign-in method дотор Anonymous-г идэвхжүүлнэ. Апп төхөөрөмжийн хэрэглэгчид тусдаа UID үүсгэнэ.
4. Cloud Firestore → Create database сонгоно. Шинэ UniMate database ашиглаж байгаа бол firestore.rules файлын дүрмийг Rules табд нийтэлнэ. Хамтарсан төсөл ашиглаж байвал зөвхөн students/{student}/planner/{entry} хэсгийг одоогийн дүрэмтэй нэгтгэнэ.
5. Google Analytics-ийг төсөлдөө идэвхжүүлнэ. Аппыг ажиллуулаад бичлэг хадгалахад planner_item_saved үйл явдал илгээгдэнэ. Бичлэгийн гарчиг, тайлбарыг энэ үйл явдалд оруулаагүй.
6. Remote Config-д focus_message нэртэй String параметр үүсгэж нүүрэнд харуулах өгүүлбэрээ Publish хийнэ.
7. Аппыг дахин ажиллуулж даалгавар нэмнэ. Профайлд синк төлөвийг, Firestore-д students/{uid}/planner коллекцын өгөгдлийг шалгана.
