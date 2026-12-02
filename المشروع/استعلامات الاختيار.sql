-- =====================================================================
-- قاعدة بيانات مكتبة جامعية - الخطوة 5: استعلامات الاختيار (SELECT + JOIN)
-- Library Database - Step 5: SELECT queries with JOIN
-- Dialect: MySQL 8+
-- يجب تنفيذ ملف الإنشاء وملف البيانات التجريبية أولاً.
--
-- ملاحظات:
-- 1) الاستعلام 3 يعتمد على تاريخ اليوم (CURRENT_DATE). النتائج المكتوبة في
--    التعليقات محسوبة على تاريخ 2026-12-03 كما هو في البيانات التجريبية.
-- 2) نوع الـ JOIN مكتوب مع كل استعلام، مع سبب اختياره.
-- =====================================================================

USE library_db;

-- =====================================================================
-- 1) الكتب مع أسماء مؤلفيها
--    المسار: Books -> Book_Authors -> Authors (علاقة Many-to-Many)
--    INNER JOIN: كل صف في جدول الربط يطابق كتاباً ومؤلفاً موجودين.
--    الكتاب الذي له ثلاثة مؤلفين يظهر في ثلاثة صفوف، وهذا متوقع.
--    النتيجة المتوقعة: 17 صفاً (مجموع صفوف Book_Authors).
-- =====================================================================
SELECT b.title, a.full_name AS author
FROM Books AS b
JOIN Book_Authors AS ba ON ba.book_id = b.book_id
JOIN Authors AS a ON a.author_id = ba.author_id
ORDER BY b.title, a.full_name;

-- =====================================================================
-- 2) الكتب المتاحة لكل تصنيف
-- =====================================================================

-- 2a) عدد النسخ المتاحة لكل تصنيف.
--     LEFT JOIN مع شرط الحالة داخل ON (وليس في WHERE)، حتى تظهر التصنيفات
--     التي ليس فيها نسخ متاحة بقيمة 0 بدلاً من أن تختفي.
--     النتيجة المتوقعة: الأدب العربي 2، التاريخ 1، الرياضيات 1، علوم الحاسب 6، الهندسة 1.
SELECT c.name AS category, COUNT(bc.copy_id) AS available_copies
FROM Categories AS c
LEFT JOIN Books AS b ON b.category_id = c.category_id
LEFT JOIN Book_Copies AS bc ON bc.book_id = b.book_id AND bc.status = 'available'
GROUP BY c.category_id, c.name
ORDER BY c.name;

-- 2b) عناوين الكتب المتاحة داخل كل تصنيف.
--     INNER JOIN: الكتاب الذي ليس له نسخة متاحة يُستبعد تلقائياً.
--     النتيجة المتوقعة: 9 صفوف (الكتاب رقم 4 مستبعد لأن نسخه مستعارة أو مفقودة).
SELECT c.name AS category, b.title, COUNT(bc.copy_id) AS available_copies
FROM Categories AS c
JOIN Books AS b ON b.category_id = c.category_id
JOIN Book_Copies AS bc ON bc.book_id = b.book_id AND bc.status = 'available'
GROUP BY c.name, b.title
ORDER BY c.name, b.title;

-- =====================================================================
-- 3) الإعارات المتأخرة (لم تُرجع وتجاوزت تاريخ الاستحقاق)
--    المسار: Loans -> Members, Loans -> Book_Copies -> Books
--    INNER JOIN لأن كل إعارة لها عضو ونسخة وكتاب بالضرورة.
--    النتيجة المتوقعة: 4 صفوف، مرتبة من الأكثر تأخيراً.
--      محمد علي (9 أيام)، مريم الأحمد (30 يوماً)، Omar Khaled (45 يوماً)،
--      نادية الفهد (171 يوماً، نسخة مفقودة).
-- =====================================================================
SELECT m.full_name AS member,
       b.title,
       l.due_date,
       DATEDIFF(CURRENT_DATE, l.due_date) AS days_late
FROM Loans AS l
JOIN Members AS m ON m.member_id = l.member_id
JOIN Book_Copies AS bc ON bc.copy_id = l.copy_id
JOIN Books AS b ON b.book_id = bc.book_id
WHERE l.return_date IS NULL
  AND l.due_date < CURRENT_DATE
ORDER BY days_late DESC;

-- =====================================================================
-- 4) الأعضاء الذين عليهم غرامات غير مدفوعة، مع مجموع ما عليهم
--    المسار: Members -> Loans -> Fines (Fines مرتبط بـ Loans بعلاقة One-to-One)
--    INNER JOIN: نريد فقط الأعضاء الذين لهم غرامات.
--    الشرط is_paid = FALSE يُطبق قبل التجميع، لذلك لا تُحسب الغرامات المدفوعة.
--    النتيجة المتوقعة: 6 أعضاء، أعلاهم نادية الفهد (50.00).
-- =====================================================================
SELECT m.full_name AS member,
       COUNT(f.fine_id) AS unpaid_fines,
       SUM(f.amount) AS total_unpaid
FROM Members AS m
JOIN Loans AS l ON l.member_id = m.member_id
JOIN Fines AS f ON f.loan_id = l.loan_id
WHERE f.is_paid = FALSE
GROUP BY m.member_id, m.full_name
ORDER BY total_unpaid DESC;

-- =====================================================================
-- 5) البحث عن كتب مؤلف معين
--    المسار: Authors -> Book_Authors -> Books
--    غيّر القيمة داخل % % للبحث عن أي جزء من الاسم، مثلاً '%الحسيني%'.
--    النتيجة المتوقعة مع '%Carter%': كتابان (2019 و 2016)، مرتبان من الأحدث.
-- =====================================================================
SELECT b.title, b.publication_year, a.full_name AS author
FROM Authors AS a
JOIN Book_Authors AS ba ON ba.author_id = a.author_id
JOIN Books AS b ON b.book_id = ba.book_id
WHERE a.full_name LIKE '%Carter%'
ORDER BY b.publication_year DESC;

-- =====================================================================
-- 6) الكتب الأكثر استعارة
--    المسار: Loans -> Book_Copies -> Books (كل إعارة تُنسب إلى كتاب عبر نسخته)
--    GROUP BY على الكتاب، ثم LIMIT لأخذ أول 5.
--    في بيانات التجربة تتعادل معظم الكتب بإعارتين لكل كتاب، لذلك يُرتب ثانوياً بالعنوان.
--    النتيجة المتوقعة: الكتاب 'SQL for Beginners' له إعارة واحدة فقط،
--    وباقي الكتب لها إعارتان.
-- =====================================================================
SELECT b.title, COUNT(l.loan_id) AS times_borrowed
FROM Loans AS l
JOIN Book_Copies AS bc ON bc.copy_id = l.copy_id
JOIN Books AS b ON b.book_id = bc.book_id
GROUP BY b.book_id, b.title
ORDER BY times_borrowed DESC, b.title
LIMIT 5;
