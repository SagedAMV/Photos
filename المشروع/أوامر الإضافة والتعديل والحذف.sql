-- =====================================================================
-- قاعدة بيانات مكتبة جامعية - الخطوة 4: أوامر الإضافة والتعديل والحذف
-- Library Database - Step 4: INSERT, UPDATE, DELETE
-- Dialect: MySQL 8+
-- يجب تنفيذ ملف الإنشاء أولاً، ثم ملف البيانات التجريبية، ثم هذا الملف.
--
-- ملاحظات مهمة:
-- 1) كل سيناريو تعديل أو حذف موضوع داخل معاملة (TRANSACTION) وينتهي بـ ROLLBACK،
--    حتى تبقى البيانات التجريبية كما هي ويمكن إعادة تشغيل الملف.
--    لتطبيق أي عملية فعلياً، استبدل ROLLBACK بـ COMMIT.
-- 2) الأمثلة التي يُفترض أن تفشل موجودة في الجزء الرابع معلّقة (commented)،
--    فعّل مثالاً واحداً في كل مرة لترى رسالة الخطأ.
-- 3) في InnoDB لا يرجع عداد AUTO_INCREMENT بعد ROLLBACK، لذلك قد تلاحظ
--    قفزة في أرقام المفاتيح بعد تشغيل هذا الملف.
--
-- ملخص سلوك الحذف حسب قيود ملف الإنشاء:
--   الأب (الجدول الذي نحذف منه)  | الأبناء المرتبطون                | النتيجة
--   ----------------------------- | -------------------------------- | -----------------
--   Publishers / Categories       | Books                            | RESTRICT: ممنوع إذا وُجدت كتب
--   Books                         | Book_Copies                      | RESTRICT: ممنوع إذا وُجدت نسخ
--   Books                         | Book_Authors, Reservations       | CASCADE: تُحذف معه
--   Authors                       | Book_Authors                     | CASCADE: تُحذف معه
--   Book_Copies                   | Loans                            | RESTRICT: ممنوع إذا وُجدت إعارات
--   Members                       | Loans                            | RESTRICT: ممنوع إذا وُجدت إعارات
--   Members                       | Library_Cards, Reservations      | CASCADE: تُحذف معه
--   Loans                         | Fines                            | CASCADE: تُحذف معه
-- =====================================================================

USE library_db;

-- =====================================================================
-- الجزء الأول: INSERT (الإضافة)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1.1 سيناريو: إضافة كتاب جديد مع نسخه ومؤلفيه وعضو جديد وبطاقته
--     الترتيب مهم: الجداول المرجعية أولاً (الناشر والتصنيف)، ثم الكتاب،
--     ثم النسخ وجدول الربط. لو أدخلنا نسخة قبل الكتاب لفشل الإدخال
--     بسبب المفتاح الأجنبي fk_copy_book.
-- ---------------------------------------------------------------------
START TRANSACTION;

-- (أ) ناشر جديد. لا نكتب publisher_id لأنه AUTO_INCREMENT.
INSERT INTO Publishers (name, country)
VALUES ('Springer', 'Germany');

-- (ب) كتاب جديد. المفاتيح الأجنبية لا نكتب أرقامها يدوياً،
--     بل نجلبها بالاسم عبر استعلام فرعي (subquery) حتى لا نعتمد على ترقيم معيّن.
INSERT INTO Books (isbn, title, publication_year, edition, publisher_id, category_id)
VALUES (
    '978-0000000011',
    'Database Design Patterns',
    2025,
    '1st',
    (SELECT publisher_id FROM Publishers WHERE name = 'Springer'),
    (SELECT category_id FROM Categories WHERE name = 'علوم الحاسب')
);

-- (ج) نسختان من الكتاب. عمود status لم نذكره فيأخذ القيمة الافتراضية 'available'.
INSERT INTO Book_Copies (book_id, barcode, shelf_location)
VALUES
    ((SELECT book_id FROM Books WHERE isbn = '978-0000000011'), 'B011-01', 'A2-01'),
    ((SELECT book_id FROM Books WHERE isbn = '978-0000000011'), 'B011-02', 'A2-01');

-- (د) ربط الكتاب بمؤلفين موجودين مسبقاً (Many-to-Many عبر جدول الربط).
--     INSERT ... SELECT يولّد صفاً لكل مؤلف يطابق الأسماء.
INSERT INTO Book_Authors (book_id, author_id)
SELECT b.book_id, a.author_id
FROM Books AS b
JOIN Authors AS a ON a.full_name IN ('John Carter', 'Maria Lopez')
WHERE b.isbn = '978-0000000011';

-- (هـ) عضو جديد، ثم بطاقته (One-to-One: member_id في Library_Cards فريد).
--     عمود status في البطاقة يأخذ القيمة الافتراضية 'active'.
INSERT INTO Members (full_name, email, phone, member_type)
VALUES ('نور الدين', 'n.aldin@uni.edu', '0500000021', 'student');

INSERT INTO Library_Cards (member_id, card_number, issue_date, expiry_date)
VALUES (
    (SELECT member_id FROM Members WHERE email = 'n.aldin@uni.edu'),
    'LIB-2026-021',
    '2026-12-03',
    '2027-12-03'
);

-- التحقق من النتائج داخل المعاملة قبل التراجع
SELECT * FROM Books WHERE isbn = '978-0000000011';
SELECT * FROM Book_Copies WHERE barcode LIKE 'B011-%';
SELECT * FROM Book_Authors
WHERE book_id = (SELECT book_id FROM Books WHERE isbn = '978-0000000011');
SELECT * FROM Library_Cards WHERE card_number = 'LIB-2026-021';

ROLLBACK;

-- =====================================================================
-- الجزء الثاني: UPDATE (التعديل)
-- دائماً نضع WHERE تستهدف المفتاح الأساسي أو شرطاً محدداً.
-- بدون WHERE يتم تعديل كل صفوف الجدول.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 2.1 سيناريو: إرجاع كتاب في موعده
--     الإرجاع يحتاج تعديلين في جدولين مختلفين (Loans و Book_Copies)،
--     لذلك نضعهما في معاملة واحدة: إما ينجحان معاً أو لا يتغير شيء.
--     إعارة رقم 2 لنسخة رقم 3، والعضو رقم 5، وموعدها 2026-12-12.
-- ---------------------------------------------------------------------
START TRANSACTION;

UPDATE Loans
SET return_date = '2026-12-03'
WHERE loan_id = 2
  AND return_date IS NULL;   -- الشرط يمنع إرجاع الإعارة مرتين

UPDATE Book_Copies
SET status = 'available'
WHERE copy_id = 3;

SELECT * FROM Loans WHERE loan_id = 2;
SELECT * FROM Book_Copies WHERE copy_id = 3;

-- ملاحظة: لو كان الإرجاع متأخراً، يجب إضافة صف في Fines للإعارة نفسها،
-- لأن loan_id في Fines فريد (One-to-One).

ROLLBACK;

-- ---------------------------------------------------------------------
-- 2.2 سيناريو: دفع غرامة
--     تعديل صف واحد عبر المفتاح الأساسي، لذلك يتغير صف واحد فقط.
-- ---------------------------------------------------------------------
START TRANSACTION;

UPDATE Fines
SET is_paid = TRUE
WHERE fine_id = 1;

SELECT * FROM Fines WHERE fine_id = 1;

ROLLBACK;

-- ---------------------------------------------------------------------
-- 2.3 سيناريو: تعديل متعدد الصفوف
--     الناشرون الأمريكيون الثلاثة (Pearson و Wiley و O'Reilly) يتغيّر
--     اسم بلدهم من 'USA' إلى 'United States'. يجب أن تتأثر 3 صفوف.
-- ---------------------------------------------------------------------
START TRANSACTION;

UPDATE Publishers
SET country = 'United States'
WHERE country = 'USA';

SELECT publisher_id, name, country FROM Publishers;

ROLLBACK;

-- ---------------------------------------------------------------------
-- 2.4 سيناريو: تغيير المفتاح الأساسي لناشر، وتأثيره على الكتب
--     Books.publisher_id مُعرّف بـ ON UPDATE CASCADE، لذلك عند تغيير
--     publisher_id في Publishers تتغير قيمته تلقائياً في Books.
--     الكتابان 4 و 8 مرتبطان بالناشر رقم 6 (دار العبيكان).
-- ---------------------------------------------------------------------
START TRANSACTION;

UPDATE Publishers
SET publisher_id = 70
WHERE publisher_id = 6;

SELECT book_id, title, publisher_id FROM Books WHERE publisher_id = 70;

ROLLBACK;

-- =====================================================================
-- الجزء الثالث: DELETE (الحذف)
-- الحذف يتأثر بقيود المفاتيح الأجنبية: إما يُمنع (RESTRICT)
-- أو يحذف الأبناء معه (CASCADE). راجع الجدول أعلى الملف.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 3.1 سيناريو: حذف حجوزات ملغاة
--     لا يوجد جدول يعتمد على Reservations، لذلك الحذف ينجح مباشرة.
--     (عملياً قد تحتفظ المكتبة بالحجوزات الملغاة للسجل التاريخي.)
-- ---------------------------------------------------------------------
START TRANSACTION;

DELETE FROM Reservations
WHERE status = 'cancelled';

SELECT reservation_id, book_id, member_id, status FROM Reservations;

ROLLBACK;

-- ---------------------------------------------------------------------
-- 3.2 سيناريو: حذف عضو يؤدي إلى حذف بطاقته ومحجوزاته (CASCADE)
--     ننشئ عضواً جديداً بلا إعارات داخل المعاملة نفسها، ثم نحذفه.
--     البطاقة (ON DELETE CASCADE) والحجز (ON DELETE CASCADE) تُحذف تلقائياً.
-- ---------------------------------------------------------------------
START TRANSACTION;

INSERT INTO Members (full_name, email, phone, member_type)
VALUES ('عضو تجريبي للحذف', 'temp.delete@uni.edu', '0500000099', 'student');

INSERT INTO Library_Cards (member_id, card_number, issue_date, expiry_date)
VALUES (
    (SELECT member_id FROM Members WHERE email = 'temp.delete@uni.edu'),
    'LIB-2026-099', '2026-12-03', '2027-12-03'
);

INSERT INTO Reservations (book_id, member_id, reserved_date)
VALUES (
    1,
    (SELECT member_id FROM Members WHERE email = 'temp.delete@uni.edu'),
    '2026-12-03'
);

SELECT COUNT(*) AS cards_before FROM Library_Cards WHERE card_number = 'LIB-2026-099';

DELETE FROM Members
WHERE email = 'temp.delete@uni.edu';

SELECT COUNT(*) AS cards_after FROM Library_Cards WHERE card_number = 'LIB-2026-099';
SELECT COUNT(*) AS reservations_after FROM Reservations WHERE reserved_date = '2026-12-03';

ROLLBACK;

-- ---------------------------------------------------------------------
-- 3.3 سيناريو: حذف كتاب يؤدي إلى حذف مؤلفيه وحجوزاته (CASCADE)
--     لا يمكن حذف كتاب له نسخ (RESTRICT)، لذلك ننشئ كتاباً بلا نسخ
--     داخل المعاملة، ثم نربطه بمؤلف وبحجز، ثم نحذفه.
-- ---------------------------------------------------------------------
START TRANSACTION;

INSERT INTO Books (isbn, title, publisher_id, category_id)
VALUES (
    '978-0000000099',
    'كتاب تجريبي للحذف',
    1,
    1
);

INSERT INTO Book_Authors (book_id, author_id)
VALUES ((SELECT book_id FROM Books WHERE isbn = '978-0000000099'), 1);

INSERT INTO Reservations (book_id, member_id, reserved_date)
VALUES ((SELECT book_id FROM Books WHERE isbn = '978-0000000099'), 1, '2026-12-03');

DELETE FROM Books
WHERE isbn = '978-0000000099';

-- يجب أن يكون الناتج 0 في الاستعلامين الآتيين
SELECT COUNT(*) AS orphan_author_links
FROM Book_Authors
WHERE book_id NOT IN (SELECT book_id FROM Books);

SELECT COUNT(*) AS orphan_reservations
FROM Reservations
WHERE book_id NOT IN (SELECT book_id FROM Books);

ROLLBACK;

-- ---------------------------------------------------------------------
-- 3.4 سيناريو: حذف إعارة يؤدي إلى حذف غرامتها (CASCADE)
--     عادةً لا تُحذف الإعارات لأنها سجل تاريخي، لكن هذا المثال يوضح
--     سلوك ON DELETE CASCADE بين Loans و Fines.
--     الإعارة رقم 8 لها الغرامة رقم 4.
-- ---------------------------------------------------------------------
START TRANSACTION;

SELECT * FROM Fines WHERE loan_id = 8;

DELETE FROM Loans
WHERE loan_id = 8;

SELECT COUNT(*) AS fines_left FROM Fines WHERE loan_id = 8;   -- يجب أن يكون 0

ROLLBACK;

-- =====================================================================
-- الجزء الرابع: أمثلة يُفترض أن تفشل (معلّقة)
-- فعّل مثالاً واحداً في كل مرة (أزل علامات التعليق عنه فقط).
-- الخطأ المكتوب فوق كل مثال هو الخطأ المتوقع من MySQL 8.
-- =====================================================================

-- F1) ناشر غير موجود: المفتاح الأجنبي publisher_id لا يطابق أي صف في Publishers
-- ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails
-- INSERT INTO Books (isbn, title, publisher_id, category_id)
-- VALUES ('978-0000000012', 'كتاب بناشر وهمي', 999, 1);

-- F2) ISBN مكرر: العمود isbn فريد (UNIQUE)
-- ERROR 1062 (23000): Duplicate entry '978-0000000001' for key 'Books.isbn'
-- INSERT INTO Books (isbn, title, publisher_id, category_id)
-- VALUES ('978-0000000001', 'نسخة مكررة', 1, 1);

-- F3) نوع عضوية غير مسموح: قيد CHECK على member_type
-- ERROR 3819 (HY000): Check constraint 'chk_member_type' is violated.
-- INSERT INTO Members (full_name, email, member_type)
-- VALUES ('ضيف', 'guest@uni.edu', 'guest');

-- F4) إعارة لنسخة غير موجودة: المفتاح الأجنبي copy_id
-- ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails
-- INSERT INTO Loans (copy_id, member_id, borrow_date, due_date)
-- VALUES (999, 1, '2026-12-03', '2026-12-17');

-- F5) عضو لديه بطاقة بالفعل: member_id فريد في Library_Cards (One-to-One)
-- ERROR 1062 (23000): Duplicate entry '1' for key 'Library_Cards.member_id'
-- INSERT INTO Library_Cards (member_id, card_number, issue_date, expiry_date)
-- VALUES (1, 'LIB-2026-901', '2026-12-03', '2027-12-03');

-- F6) تاريخ الاستحقاق قبل تاريخ الاستعارة: قيد chk_loan_due
-- ERROR 3819 (HY000): Check constraint 'chk_loan_due' is violated.
-- INSERT INTO Loans (copy_id, member_id, borrow_date, due_date)
-- VALUES (9, 2, '2026-12-03', '2026-12-01');

-- F7) غرامة سالبة: قيد chk_fine_amount
-- ERROR 3819 (HY000): Check constraint 'chk_fine_amount' is violated.
-- UPDATE Fines SET amount = -5 WHERE fine_id = 1;

-- F8) حذف ناشر له كتب: ON DELETE RESTRICT
-- ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails
-- DELETE FROM Publishers WHERE publisher_id = 1;

-- F9) حذف نسخة لها إعارات تاريخية: ON DELETE RESTRICT (النسخة 20 لها الإعارة 17)
-- ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails
-- DELETE FROM Book_Copies WHERE copy_id = 20;

-- F10) حذف عضو له إعارات: ON DELETE RESTRICT على Loans، رغم أن البطاقة تُحذف تلقائياً
-- ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails
-- DELETE FROM Members WHERE member_id = 1;
