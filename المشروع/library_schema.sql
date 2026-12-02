-- =====================================================================
-- قاعدة بيانات مكتبة جامعية - الخطوة 2: إنشاء الجداول (CREATE TABLE)
-- Library Database - Step 2: Table creation with keys and constraints
-- Dialect: MySQL 8+
-- =====================================================================

DROP DATABASE IF EXISTS library_db;
CREATE DATABASE library_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE library_db;

-- ---------------------------------------------------------------------
-- 1) Publishers: دور النشر
-- ---------------------------------------------------------------------
CREATE TABLE Publishers (
    publisher_id INT AUTO_INCREMENT PRIMARY KEY,
    name         VARCHAR(150) NOT NULL,
    country      VARCHAR(80)
);

-- ---------------------------------------------------------------------
-- 2) Categories: تصنيفات الكتب
-- ---------------------------------------------------------------------
CREATE TABLE Categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(100) NOT NULL UNIQUE
);

-- ---------------------------------------------------------------------
-- 3) Authors: المؤلفون
-- ---------------------------------------------------------------------
CREATE TABLE Authors (
    author_id   INT AUTO_INCREMENT PRIMARY KEY,
    full_name   VARCHAR(150) NOT NULL,
    nationality VARCHAR(80)
);

-- ---------------------------------------------------------------------
-- 4) Members: الأعضاء
-- ---------------------------------------------------------------------
CREATE TABLE Members (
    member_id   INT AUTO_INCREMENT PRIMARY KEY,
    full_name   VARCHAR(150) NOT NULL,
    email       VARCHAR(150) NOT NULL UNIQUE,
    phone       VARCHAR(20),
    member_type VARCHAR(20)  NOT NULL,
    CONSTRAINT chk_member_type CHECK (member_type IN ('student', 'faculty', 'staff'))
);

-- ---------------------------------------------------------------------
-- 5) Books: بيانات العنوان (وليس النسخة)
--    One-to-Many: Publishers -> Books, Categories -> Books
-- ---------------------------------------------------------------------
CREATE TABLE Books (
    book_id          INT AUTO_INCREMENT PRIMARY KEY,
    isbn             VARCHAR(20)  NOT NULL UNIQUE,
    title            VARCHAR(255) NOT NULL,
    publication_year INT,
    edition          VARCHAR(30),
    publisher_id     INT NOT NULL,
    category_id      INT NOT NULL,
    CONSTRAINT fk_books_publisher FOREIGN KEY (publisher_id)
        REFERENCES Publishers (publisher_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_books_category  FOREIGN KEY (category_id)
        REFERENCES Categories (category_id)  ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ---------------------------------------------------------------------
-- 6) Book_Authors: جدول الربط (Many-to-Many: Books <-> Authors)
--    المفتاح الأساسي مركب من المفتاحين الأجنبيين
-- ---------------------------------------------------------------------
CREATE TABLE Book_Authors (
    book_id   INT NOT NULL,
    author_id INT NOT NULL,
    PRIMARY KEY (book_id, author_id),
    CONSTRAINT fk_ba_book   FOREIGN KEY (book_id)
        REFERENCES Books (book_id)     ON DELETE CASCADE,
    CONSTRAINT fk_ba_author FOREIGN KEY (author_id)
        REFERENCES Authors (author_id) ON DELETE CASCADE
);

-- ---------------------------------------------------------------------
-- 7) Book_Copies: النسخ الفعلية على الرف
--    One-to-Many: Books -> Book_Copies
-- ---------------------------------------------------------------------
CREATE TABLE Book_Copies (
    copy_id        INT AUTO_INCREMENT PRIMARY KEY,
    book_id        INT         NOT NULL,
    barcode        VARCHAR(30) NOT NULL UNIQUE,
    shelf_location VARCHAR(30),
    status         VARCHAR(20) NOT NULL DEFAULT 'available',
    CONSTRAINT chk_copy_status CHECK (status IN ('available', 'borrowed', 'reserved', 'lost', 'damaged')),
    CONSTRAINT fk_copy_book FOREIGN KEY (book_id)
        REFERENCES Books (book_id) ON DELETE RESTRICT
);

-- ---------------------------------------------------------------------
-- 8) Library_Cards: بطاقة العضوية
--    One-to-One: Members <-> Library_Cards (member_id UNIQUE)
-- ---------------------------------------------------------------------
CREATE TABLE Library_Cards (
    card_id     INT AUTO_INCREMENT PRIMARY KEY,
    member_id   INT         NOT NULL UNIQUE,
    card_number VARCHAR(20) NOT NULL UNIQUE,
    issue_date  DATE        NOT NULL,
    expiry_date DATE        NOT NULL,
    status      VARCHAR(10) NOT NULL DEFAULT 'active',
    CONSTRAINT chk_card_status CHECK (status IN ('active', 'expired', 'blocked')),
    CONSTRAINT chk_card_dates  CHECK (expiry_date > issue_date),
    CONSTRAINT fk_card_member FOREIGN KEY (member_id)
        REFERENCES Members (member_id) ON DELETE CASCADE
);

-- ---------------------------------------------------------------------
-- 9) Loans: عمليات الإعارة
--    One-to-Many: Members -> Loans, Book_Copies -> Loans
-- ---------------------------------------------------------------------
CREATE TABLE Loans (
    loan_id     INT AUTO_INCREMENT PRIMARY KEY,
    copy_id     INT  NOT NULL,
    member_id   INT  NOT NULL,
    borrow_date DATE NOT NULL,
    due_date    DATE NOT NULL,
    return_date DATE,
    CONSTRAINT chk_loan_due CHECK (due_date >= borrow_date),
    CONSTRAINT fk_loan_copy   FOREIGN KEY (copy_id)
        REFERENCES Book_Copies (copy_id) ON DELETE RESTRICT,
    CONSTRAINT fk_loan_member FOREIGN KEY (member_id)
        REFERENCES Members (member_id)   ON DELETE RESTRICT
);

-- ---------------------------------------------------------------------
-- 10) Fines: الغرامات
--     One-to-One: Loans <-> Fines (loan_id UNIQUE)
-- ---------------------------------------------------------------------
CREATE TABLE Fines (
    fine_id INT AUTO_INCREMENT PRIMARY KEY,
    loan_id INT           NOT NULL UNIQUE,
    amount  DECIMAL(8, 2) NOT NULL,
    is_paid BOOLEAN       NOT NULL DEFAULT FALSE,
    CONSTRAINT chk_fine_amount CHECK (amount >= 0),
    CONSTRAINT fk_fine_loan FOREIGN KEY (loan_id)
        REFERENCES Loans (loan_id) ON DELETE CASCADE
);

-- ---------------------------------------------------------------------
-- 11) Reservations: حجوزات الكتب
--     One-to-Many: Books -> Reservations, Members -> Reservations
-- ---------------------------------------------------------------------
CREATE TABLE Reservations (
    reservation_id INT AUTO_INCREMENT PRIMARY KEY,
    book_id        INT         NOT NULL,
    member_id      INT         NOT NULL,
    reserved_date  DATE        NOT NULL,
    status         VARCHAR(10) NOT NULL DEFAULT 'pending',
    CONSTRAINT chk_res_status CHECK (status IN ('pending', 'fulfilled', 'cancelled')),
    CONSTRAINT fk_res_book   FOREIGN KEY (book_id)
        REFERENCES Books (book_id)     ON DELETE CASCADE,
    CONSTRAINT fk_res_member FOREIGN KEY (member_id)
        REFERENCES Members (member_id) ON DELETE CASCADE
);
