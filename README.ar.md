<div dir="rtl">

# Store API - شرح بالعربي

واجهة برمجية (REST API) مبنية بـ **ASP.NET Core 8** و**SQL Server**، وموثّقة بـ **Swagger**.
بتدير التصنيفات والمنتجات والطلبات، مع تسجيل دخول بـ **JWT** وصلاحيات (Admin / User).

> English version: [README.md](README.md)

## اللي في المشروع

- تصميم قاعدة بيانات بعلاقات ومفاتيح أساسية وأجنبية وقيود (الرسم في [docs/ERD.md](docs/ERD.md))
- سكربت SQL لإنشاء قاعدة البيانات وسكربت تاني للبيانات التجريبية (فولدر `database`)
- **إضافة وتعديل وحذف وعرض** للتصنيفات والمنتجات، وإنشاء الطلبات
- بحث وفلترة وتقسيم صفحات في `GET /api/products`
- تسجيل دخول بـ **JWT** وصلاحيات: أي حد يقدر يشوف المنتجات، الأدمن بس يعدّل، والطلب لازم تسجيل دخول
- كلمات السر بتتخزن مشفّرة (PBKDF2) مش نص عادي
- الطلب بيقلل المخزون في transaction واحدة، وفيه حماية من بيع نفس القطعة لاتنين في نفس اللحظة
- Swagger فيه شرح لكل endpoint وزر **Authorize** للتوكن

## المتطلبات

- [.NET 8 SDK](https://dotnet.microsoft.com/download/dotnet/8.0) وVisual Studio (workload اسمه *ASP.NET and web development*)
- SQL Server (نسخة Express أو Developer مجانية) + برنامج SSMS

## خطوات التشغيل

**1) افتح الحل:** فك الضغط عن المشروع وافتح الملف `StoreApi.sln` بـ Visual Studio.

**2) أنشئ قاعدة البيانات:** افتح SSMS، وافتح الملف `database/01_schema.sql` واضغط **Execute (F5)**، بعدها نفس الحاجة مع `database/02_seed.sql` (بيانات تجريبية).

**3) عدّل الـ connection string:** في الملف `src/StoreApi/appsettings.json`، غيّر `Server=` لاسم السيرفر عندك. أمثلة:

| النوع | القيمة |
|---|---|
| SQL Express (الافتراضي) | `Server=.\SQLEXPRESS;Database=StoreDb;Trusted_Connection=True;TrustServerCertificate=True;` |
| LocalDB | `Server=(localdb)\MSSQLLocalDB;Database=StoreDb;Trusted_Connection=True;TrustServerCertificate=True;` |

**4) شغّل المشروع:** اختار `StoreApi` كـ Startup Project واضغط **F5**. المتصفح هيفتح على صفحة Swagger تلقائياً (`http://localhost:5080/swagger`).

> مفتاح الـ JWT الموجود في `appsettings.Development.json` للتجربة المحلية بس. في أي استخدام حقيقي استخدم `dotnet user-secrets` وماترفعوش على GitHub.

## الحسابات التجريبية

| المستخدم | كلمة السر | الصلاحية |
|---|---|---|
| `admin` | `Admin@123` | Admin |
| `demo` | `Demo@123` | User |

## خطوات الاختبار (من Swagger)

1. افتح `/swagger`.
2. افتح **POST /api/auth/login** واضغط **Try it out** وابعت: `{"username":"admin","password":"Admin@123"}`.
3. انسخ قيمة `token` من الرد.
4. اضغط زر **Authorize** فوق، والصق التوكن (من غير كلمة `Bearer`)، وبعدين **Authorize**.
5. جرّب الـ endpoints بالترتيب ده:

| # | الطلب | النتيجة المتوقعة |
|---|---|---|
| 1 | `GET /api/categories` | `200` وفيه 4 تصنيفات (من غير توكن) |
| 2 | `POST /api/categories` `{"name":"Toys"}` | `201` |
| 3 | نفس الطلب تاني | `409` الاسم موجود |
| 4 | `POST /api/products` بـ `categoryId` صحيح | `201` |
| 5 | `POST /api/products` بـ `categoryId: 999` | `400` |
| 6 | `GET /api/products?search=mouse` | `200` نتيجة بحث |
| 7 | `DELETE /api/categories/1` | `409` لأن فيه منتجات |
| 8 | سجّل دخول بـ `demo` ثم `POST /api/orders` `{"items":[{"productId":1,"quantity":2}]}` | `201` والمخزون بيقل |
| 9 | بصلاحية `demo`: `POST /api/categories` | `403` |
| 10 | من غير توكن: `POST /api/categories` | `401` |
| 11 | بصلاحية `admin`: `PUT /api/orders/{id}/status` `{"status":"Cancelled"}` | `200` والمخزون يرجع |

خد screenshots للخطوات دي وحطها في `docs/screenshots` علشان تظهر في المعرض.

**طريقة تانية:** افتح الملف `src/StoreApi/StoreApi.http` في Visual Studio واضغط **Send request** فوق كل طلب.

## قائمة الـ Endpoints

| الطريقة | المسار | مين يقدر | الوظيفة |
|---|---|---|---|
| POST | `/api/auth/register` | الكل | إنشاء حساب |
| POST | `/api/auth/login` | الكل | تسجيل دخول وإرجاع JWT |
| GET | `/api/auth/me` | مسجّل دخول | بيانات المستخدم الحالي |
| GET | `/api/categories` و `/api/categories/{id}` | الكل | عرض التصنيفات |
| POST / PUT / DELETE | `/api/categories` | Admin | إضافة / تعديل / حذف تصنيف |
| GET | `/api/products` و `/api/products/{id}` | الكل | عرض المنتجات (بحث + صفحات) |
| POST / PUT / DELETE | `/api/products` | Admin | إضافة / تعديل / حذف منتج |
| GET | `/api/orders` و `/api/orders/{id}` | مسجّل دخول | طلباتي (الأدمن يشوف الكل) |
| POST | `/api/orders` | مسجّل دخول | إنشاء طلب |
| PUT | `/api/orders/{id}/status` | Admin | تغيير حالة الطلب |

## لو حصلت مشكلة

| المشكلة | الحل |
|---|---|
| خطأ اتصال بـ SQL Server | اتأكد إن خدمة SQL Server شغّالة وإن اسم الـ instance في الـ connection string صح |
| `Cannot open database "StoreDb"` | شغّل `01_schema.sql` الأول |
| كل الطلبات المحمية بترجع `401` | اضغط **Authorize** والصق التوكن بس من غير `Bearer`، والتوكن بينتهي بعد ساعة |
| تحذير شهادة HTTPS | نفّذ `dotnet dev-certs https --trust` |
| SDK مش لاقيه | نزّل .NET 8 SDK |

</div>
