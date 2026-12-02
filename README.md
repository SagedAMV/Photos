# نظام إدارة مكتبة جامعية (University Library Database)

مشروع لمادة قواعد البيانات، يتضمن تصميم قاعدة بيانات متكاملة لمكتبة جامعية وتنفيذها باستخدام SQL.

---

## الفكرة العامة

نظام يدير مكتبة جامعية بشكل كامل، من فهرسة الكتب وتتبع نسخها، إلى تسجيل الأعضاء وإصدار بطاقاتهم، ومتابعة الإعارة والإرجاع والحجوزات، وحساب الغرامات عند التأخير.

## الأهداف والوظائف

- **إدارة الكتب:** تسجيل الكتب مع مؤلفيها وناشرها وتصنيفها، ومعرفة عدد النسخ المتاحة لكل كتاب.
- **إدارة الأعضاء:** تسجيل الطلاب وأعضاء هيئة التدريس والموظفين، وإصدار بطاقة مكتبة لكل عضو.
- **الإعارة والإرجاع:** تسجيل كل عملية استعارة مع تاريخ الاستحقاق، وتسجيل تاريخ الإرجاع.
- **الحجوزات:** يستطيع العضو حجز كتاب غير متاح.
- **الغرامات:** تسجيل غرامة عند تأخير الإرجاع، ومتابعة حالة دفعها.
- **الاستعلامات:** البحث عن الكتب بالعنوان أو المؤلف، وعرض الإعارات المتأخرة، وعرض الأعضاء الذين عليهم غرامات غير مدفوعة.

## الجداول

| الجدول | الوظيفة | المفتاح الأساسي | المفاتيح الأجنبية |
|---|---|---|---|
| Members | بيانات الأعضاء | member_id | - |
| Library_Cards | بطاقة العضوية | card_id | member_id (UNIQUE) |
| Publishers | دور النشر | publisher_id | - |
| Categories | تصنيفات الكتب | category_id | - |
| Authors | المؤلفون | author_id | - |
| Books | بيانات عنوان الكتاب | book_id | publisher_id, category_id |
| Book_Authors | ربط الكتب بمؤلفيها | (book_id, author_id) | book_id, author_id |
| Book_Copies | النسخ الفعلية على الرف | copy_id | book_id |
| Loans | عمليات الإعارة | loan_id | copy_id, member_id |
| Fines | الغرامات | fine_id | loan_id (UNIQUE) |
| Reservations | حجوزات الكتب | reservation_id | book_id, member_id |

## العلاقات

- **One-to-One:** Members ↔ Library_Cards، وLoans ↔ Fines.
- **One-to-Many:** Publishers → Books، وCategories → Books، وBooks → Book_Copies، وMembers → Loans، وBook_Copies → Loans، وMembers وBooks → Reservations.
- **Many-to-Many:** Books ↔ Authors عبر جدول الربط Book_Authors.

## مخطط قاعدة البيانات (ERD)

![مخطط ERD](المشروع/ERD.png)

مخطط Mermaid أدناه نسخة نصية من المخطط نفسه:

```mermaid
erDiagram
  Members ||--|| Library_Cards : has
  Publishers ||--o{ Books : publishes
  Categories ||--o{ Books : classifies
  Books ||--o{ Book_Authors : links
  Authors ||--o{ Book_Authors : links
  Books ||--o{ Book_Copies : has
  Book_Copies ||--o{ Loans : lent_in
  Members ||--o{ Loans : borrows
  Loans ||--o| Fines : incurs
  Members ||--o{ Reservations : makes
  Books ||--o{ Reservations : reserved_in
  Members {
    int member_id PK
    string full_name
    string email
    string member_type
  }
  Library_Cards {
    int card_id PK
    int member_id FK, UK
    string card_number
    date expiry_date
  }
  Publishers {
    int publisher_id PK
    string name
    string country
  }
  Categories {
    int category_id PK
    string name
  }
  Authors {
    int author_id PK
    string full_name
    string nationality
  }
  Books {
    int book_id PK
    string isbn
    string title
    int publisher_id FK
    int category_id FK
  }
  Book_Authors {
    int book_id PK, FK
    int author_id PK, FK
  }
  Book_Copies {
    int copy_id PK
    int book_id FK
    string barcode
    string status
  }
  Loans {
    int loan_id PK
    int copy_id FK
    int member_id FK
    date borrow_date
    date due_date
    date return_date
  }
  Fines {
    int fine_id PK
    int loan_id FK, UK
    decimal amount
    boolean is_paid
  }
  Reservations {
    int reservation_id PK
    int book_id FK
    int member_id FK
    date reserved_date
    string status
  }
```

## ما تم إنجازه

- [x] تحديد فكرة المشروع ونطاقه ووظائفه.
- [x] تصميم الجداول الأحد عشر مع تحديد الحقول والمفاتيح الأساسية والأجنبية.
- [x] تطبيق أنواع العلاقات الثلاثة: One-to-One وOne-to-Many وMany-to-Many.
- [x] رسم مخطط ERD يوضح الجداول والعلاقات.
- [x] كتابة ملف `قاعدة بيانات مكتبة الجامعة.sql` لإنشاء قاعدة البيانات والجداول مع القيود (PRIMARY KEY وFOREIGN KEY وUNIQUE وCHECK).
- [x] اختبار ملف الإنشاء على SQLite للتأكد من صحة الجداول والقيود، حيث رفضت القاعدة البيانات الخاطئة كما هو متوقع.
- [x] كتابة ملف البيانات التجريبية `البيانات التجريبية.sql`، ويشمل 10 كتب تقريباً، و20 عضواً، وعدداً من الإعارات والغرامات والحجوزات.
- [x] كتابة ملف `أوامر الإضافة والتعديل والحذف.sql` مع شرح كل سيناريو، وتوضيح تأثير قيود المفاتيح الأجنبية (RESTRICT وCASCADE وON UPDATE CASCADE)، مع أمثلة فاشلة معلّقة لعرض أخطاء القيود. تم اختباره على SQLite (كل السيناريوهات تعمل، والأمثلة الفاشلة ترفضها القاعدة كما هو متوقع).
- [x] كتابة ملف `استعلامات الاختيار.sql` بستة استعلامات SELECT مع JOIN: الكتب مع مؤلفيها، والكتب المتاحة لكل تصنيف، والإعارات المتأخرة، والأعضاء الذين عليهم غرامات غير مدفوعة، والبحث عن كتب مؤلف، والكتب الأكثر استعارة. تم اختبارها على SQLite وتطابق النتائج المتوقعة المكتوبة في التعليقات. 

## ما هو متبقٍ

- [ ] تجربة تشغيل الملف على MySQL 8، لأن الاختبار الحالي تم على SQLite فقط.
- [x] تصدير مخطط ERD كصورة (PNG) لاستخدامه في العرض، وتوجد الصورة في `المشروع/ERD.png`.
- [ ] إعداد العرض التقديمي (PowerPoint أو PDF) أو الشرح المباشر.
- [ ] مراجعة المشروع مع كل أعضاء المجموعة، والتأكد من أن كل عضو قادر على شرح الجداول والعلاقات والأكواد والإجابة عن الأسئلة، لأن جودة الشرح هي المعيار الأهم في التقييم.
- [ ] (اختياري) إضافة Views، أو Triggers لحساب الغرامة تلقائياً عند الإرجاع المتأخر.

## طريقة التشغيل

بعد تثبيت MySQL 8 يمكن تنفيذ ملف الإنشاء بالأمر التالي:

```bash
mysql -u root -p < "المشروع/قاعدة بيانات مكتبة الجامعة.sql"
mysql -u root -p < "المشروع/البيانات التجريبية.sql"
mysql -u root -p < "المشروع/أوامر الإضافة والتعديل والحذف.sql"
mysql -u root -p < "المشروع/استعلامات الاختيار.sql"
```

## الملفات

| الملف | الوصف |
|---|---|
| `المشروع/قاعدة بيانات مكتبة الجامعة.sql` | إنشاء قاعدة البيانات والجداول والقيود |
| `المشروع/البيانات التجريبية.sql` | بيانات تجريبية للجداول كلها |
| `المشروع/أوامر الإضافة والتعديل والحذف.sql` | أوامر INSERT وUPDATE وDELETE مع الشرح وأمثلة الأخطاء المتوقعة |
| `المشروع/استعلامات الاختيار.sql` | ستة استعلامات SELECT مع JOIN مع شرح كل واحد |
| `المشروع/ERD.png` | صورة مخطط ERD للعرض |
| `المشروع/المشروع.md` | مستند المشروع |
| `المشروع/تقرير.md` | مستند التقرير |
| `README.md` | وصف المشروع وحالته |

## أعضاء المجموعة

- الاسم الأول
- الاسم الثاني
- الاسم الثالث
