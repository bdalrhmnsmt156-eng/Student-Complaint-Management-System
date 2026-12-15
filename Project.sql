-- =====================================================================================
-- DATABASE SYSTEMS - PRACTICAL LAB PROJECT
-- Project      : Student Complaint Management System
-- Group        : Khaliha Ala Allah
-- Instructor   : Eng. Khalid Mohamed
-- DBMS         : Microsoft SQL Server (T-SQL, SQL Server 2017 or later)
-- Team members :
--   1. AbdUlrahman Osmat Mohammed   2503604   (Team Leader)
--   2. Mariam Alsaied Yosiff        2500754
--   3. Helana Hany Kamal            2500756
--   4. Reham Mahmoud Abdullah       2500721
--   5. Abdelrahman Momen            2500133
--   6. Mahmoud Sayed Nasr           2502922
--   7. Salah Malek Salah Aldein     2503610
-- -------------------------------------------------------------------------------------
-- HOW TO RUN : open this file in SQL Server Management Studio and press Execute (F5).
-- The script is ordered so that it runs top to bottom in one execution:
--    Phase 4.1  DDL     : database, tables, constraints, ALTER TABLE
--    Phase 4.2  DML     : INSERT, UPDATE, DELETE
--    Phase 4.3  QUERIES : 18 SELECT statements
-- =====================================================================================

-- =====================================================================================
-- PHASE 4.1 - DATABASE AND TABLE CREATION (DDL)
-- =====================================================================================

-- Step 1: switch to the system database and remove an older copy of the project
-- database, so the whole script can be executed again without errors.
USE master;
GO

IF DB_ID(N'UniversityComplaintDB') IS NOT NULL
BEGIN
    ALTER DATABASE UniversityComplaintDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE UniversityComplaintDB;
END
GO

-- Step 2: create the project database and start using it.
CREATE DATABASE UniversityComplaintDB;
GO

USE UniversityComplaintDB;
GO

-- -------------------------------------------------------------------------------------
-- Table 1: Department
-- Every student and every employee belongs to exactly one department, so Department
-- is created first: the other tables take a foreign key from it.
-- -------------------------------------------------------------------------------------
CREATE TABLE Department
(
    DeptID          INT             NOT NULL,
    DeptName        NVARCHAR(60)    NOT NULL,
    Building        NVARCHAR(40)    NOT NULL,
    PhoneNo         VARCHAR(15)     NOT NULL,
    CONSTRAINT PK_Department        PRIMARY KEY (DeptID),
    CONSTRAINT UQ_Department_Name   UNIQUE (DeptName),
    CONSTRAINT CK_Department_Phone  CHECK (LEN(PhoneNo) BETWEEN 8 AND 15)
);
GO

-- -------------------------------------------------------------------------------------
-- Table 2: Student  (strong entity)
-- FirstName + MiddleName + LastName are the pieces of the composite attribute
-- FullName of the ERD.  Age is a derived attribute, so it is NOT stored here; it is
-- calculated with DATEDIFF from BirthDate whenever it is needed.
-- -------------------------------------------------------------------------------------
CREATE TABLE Student
(
    StudentID       INT             NOT NULL,
    FirstName       NVARCHAR(30)    NOT NULL,
    MiddleName      NVARCHAR(30)    NULL,
    LastName        NVARCHAR(30)    NOT NULL,
    Email           VARCHAR(60)     NOT NULL,
    BirthDate       DATE            NOT NULL,
    GPA             DECIMAL(3,2)    NULL,
    Level           TINYINT         NOT NULL,
    EnrollDate      DATE            NOT NULL
                    CONSTRAINT DF_Student_EnrollDate DEFAULT CAST(GETDATE() AS DATE),
    DeptID          INT             NOT NULL,
    CONSTRAINT PK_Student           PRIMARY KEY (StudentID),
    CONSTRAINT UQ_Student_Email     UNIQUE (Email),
    CONSTRAINT CK_Student_GPA       CHECK (GPA IS NULL OR (GPA >= 0 AND GPA <= 4)),
    CONSTRAINT CK_Student_Level     CHECK (Level BETWEEN 1 AND 5),
    CONSTRAINT FK_Student_Dept      FOREIGN KEY (DeptID) REFERENCES Department (DeptID)
);
GO

-- -------------------------------------------------------------------------------------
-- Table 3: StudentPhone
-- Resolves the multivalued attribute Phone of Student.  A student can have more
-- than one phone number, so the primary key is the combination
-- (StudentID, PhoneNumber) and StudentID is also a foreign key to Student.
-- -------------------------------------------------------------------------------------
CREATE TABLE StudentPhone
(
    StudentID       INT             NOT NULL,
    PhoneNumber     VARCHAR(15)     NOT NULL,
    PhoneType       NVARCHAR(10)    NOT NULL
                    CONSTRAINT DF_StudentPhone_Type DEFAULT N'Mobile',
    CONSTRAINT PK_StudentPhone      PRIMARY KEY (StudentID, PhoneNumber),
    CONSTRAINT CK_StudentPhone_Type CHECK (PhoneType IN (N'Mobile', N'Home', N'Guardian')),
    CONSTRAINT FK_StudentPhone_Stu  FOREIGN KEY (StudentID)
                    REFERENCES Student (StudentID) ON DELETE CASCADE
);
GO

-- -------------------------------------------------------------------------------------
-- Table 4: Employee  (the staff members who handle the complaints)
-- -------------------------------------------------------------------------------------
CREATE TABLE Employee
(
    EmpID           INT             NOT NULL,
    EmpName         NVARCHAR(60)    NOT NULL,
    JobTitle        NVARCHAR(40)    NOT NULL,
    Email           VARCHAR(60)     NOT NULL,
    HireDate        DATE            NOT NULL,
    Salary          DECIMAL(10,2)   NOT NULL,
    DeptID          INT             NOT NULL,
    CONSTRAINT PK_Employee          PRIMARY KEY (EmpID),
    CONSTRAINT UQ_Employee_Email    UNIQUE (Email),
    CONSTRAINT CK_Employee_Salary   CHECK (Salary > 0),
    CONSTRAINT FK_Employee_Dept     FOREIGN KEY (DeptID) REFERENCES Department (DeptID)
);
GO

-- -------------------------------------------------------------------------------------
-- Table 5: Category  (complaint type, with the response time promised to students)
-- -------------------------------------------------------------------------------------
CREATE TABLE Category
(
    CategoryID      INT             NOT NULL,
    CategoryName    NVARCHAR(50)    NOT NULL,
    SLAHours        INT             NOT NULL
                    CONSTRAINT DF_Category_SLA DEFAULT 72,
    CONSTRAINT PK_Category          PRIMARY KEY (CategoryID),
    CONSTRAINT UQ_Category_Name     UNIQUE (CategoryName),
    CONSTRAINT CK_Category_SLA      CHECK (SLAHours > 0)
);
GO

-- -------------------------------------------------------------------------------------
-- Table 6: Complaint  (strong entity, the centre of the system)
-- StudentID is the foreign key produced by the 1:N relationship SUBMITS.
-- -------------------------------------------------------------------------------------
CREATE TABLE Complaint
(
    ComplaintID     INT             NOT NULL,
    Subject         NVARCHAR(100)   NOT NULL,
    Details         NVARCHAR(500)   NULL,
    SubmitDate      DATE            NOT NULL
                    CONSTRAINT DF_Complaint_SubmitDate DEFAULT CAST(GETDATE() AS DATE),
    CloseDate       DATE            NULL,
    Status          NVARCHAR(20)    NOT NULL
                    CONSTRAINT DF_Complaint_Status DEFAULT N'New',
    Priority        NVARCHAR(10)    NOT NULL
                    CONSTRAINT DF_Complaint_Priority DEFAULT N'Medium',
    StudentID       INT             NOT NULL,
    CONSTRAINT PK_Complaint         PRIMARY KEY (ComplaintID),
    CONSTRAINT CK_Complaint_Status  CHECK (Status IN (N'New', N'Assigned', N'In Progress',
                                                      N'Resolved', N'Closed', N'Rejected')),
    CONSTRAINT CK_Complaint_Prior   CHECK (Priority IN (N'Low', N'Medium', N'High', N'Critical')),
    CONSTRAINT CK_Complaint_Dates   CHECK (CloseDate IS NULL OR CloseDate >= SubmitDate),
    CONSTRAINT FK_Complaint_Student FOREIGN KEY (StudentID) REFERENCES Student (StudentID)
);
GO

-- -------------------------------------------------------------------------------------
-- Table 7: ComplaintCategory
-- Junction table of the M:N relationship CATEGORIZED_AS between Complaint and
-- Category.  One complaint can belong to several categories and one category
-- groups many complaints.
-- -------------------------------------------------------------------------------------
CREATE TABLE ComplaintCategory
(
    ComplaintID     INT             NOT NULL,
    CategoryID      INT             NOT NULL,
    TagDate         DATE            NOT NULL
                    CONSTRAINT DF_CC_TagDate DEFAULT CAST(GETDATE() AS DATE),
    CONSTRAINT PK_ComplaintCategory PRIMARY KEY (ComplaintID, CategoryID),
    CONSTRAINT FK_CC_Complaint      FOREIGN KEY (ComplaintID) REFERENCES Complaint (ComplaintID),
    CONSTRAINT FK_CC_Category       FOREIGN KEY (CategoryID)  REFERENCES Category (CategoryID)
);
GO

-- -------------------------------------------------------------------------------------
-- Table 8: ComplaintAssignment
-- Junction table of the M:N relationship HANDLES between Employee and Complaint.
-- WorkRole and AssignDate are the attributes that belong to the relationship itself.
-- -------------------------------------------------------------------------------------
CREATE TABLE ComplaintAssignment
(
    ComplaintID     INT             NOT NULL,
    EmpID           INT             NOT NULL,
    AssignDate      DATE            NOT NULL
                    CONSTRAINT DF_CA_AssignDate DEFAULT CAST(GETDATE() AS DATE),
    WorkRole        NVARCHAR(20)    NOT NULL
                    CONSTRAINT DF_CA_WorkRole DEFAULT N'Handler',
    CONSTRAINT PK_ComplaintAssign   PRIMARY KEY (ComplaintID, EmpID),
    CONSTRAINT CK_CA_WorkRole       CHECK (WorkRole IN (N'Handler', N'Reviewer', N'Escalation Officer')),
    CONSTRAINT FK_CA_Complaint      FOREIGN KEY (ComplaintID) REFERENCES Complaint (ComplaintID),
    CONSTRAINT FK_CA_Employee       FOREIGN KEY (EmpID)       REFERENCES Employee (EmpID)
);
GO

-- -------------------------------------------------------------------------------------
-- Table 9: ComplaintAttachment  (WEAK ENTITY)
-- A file has no meaning on its own: it exists only inside one complaint.
-- The key is (ComplaintID, AttachNo): ComplaintID is the owner, AttachNo is the
-- partial key that only distinguishes the files of the same complaint.
-- -------------------------------------------------------------------------------------
CREATE TABLE ComplaintAttachment
(
    ComplaintID     INT             NOT NULL,
    AttachNo        INT             NOT NULL,
    FileName        NVARCHAR(100)   NOT NULL,
    FileType        VARCHAR(10)     NOT NULL,
    FileSizeKB      INT             NOT NULL,
    UploadDate      DATE            NOT NULL
                    CONSTRAINT DF_CAtt_UploadDate DEFAULT CAST(GETDATE() AS DATE),
    CONSTRAINT PK_ComplaintAttach   PRIMARY KEY (ComplaintID, AttachNo),
    CONSTRAINT CK_CAtt_FileSize     CHECK (FileSizeKB > 0),
    CONSTRAINT FK_CAtt_Complaint    FOREIGN KEY (ComplaintID)
                    REFERENCES Complaint (ComplaintID) ON DELETE CASCADE
);
GO

-- -------------------------------------------------------------------------------------
-- Table 10: Feedback
-- Result of the 1:1 relationship RECEIVES.  UNIQUE (ComplaintID) is what makes the
-- relationship a real one-to-one: one complaint cannot receive two feedbacks.
-- -------------------------------------------------------------------------------------
CREATE TABLE Feedback
(
    FeedbackID      INT             NOT NULL,
    ComplaintID     INT             NOT NULL,
    Rating          TINYINT         NOT NULL,
    Comments        NVARCHAR(300)   NULL,
    FeedbackDate    DATE            NOT NULL
                    CONSTRAINT DF_Feedback_Date DEFAULT CAST(GETDATE() AS DATE),
    CONSTRAINT PK_Feedback          PRIMARY KEY (FeedbackID),
    CONSTRAINT UQ_Feedback_Complaint UNIQUE (ComplaintID),
    CONSTRAINT CK_Feedback_Rating   CHECK (Rating BETWEEN 1 AND 5),
    CONSTRAINT FK_Feedback_Complaint FOREIGN KEY (ComplaintID) REFERENCES Complaint (ComplaintID)
);
GO

-- -------------------------------------------------------------------------------------
-- ALTER TABLE - structural modification required by the project description.
-- After the tables were built we needed to record how many times a complaint was
-- escalated, so we add the column EscalationLevel to Complaint, with a DEFAULT value
-- and a CHECK constraint, without dropping and recreating the table.
-- -------------------------------------------------------------------------------------
ALTER TABLE Complaint
    ADD EscalationLevel TINYINT NOT NULL
        CONSTRAINT DF_Complaint_Escalation DEFAULT 0;
GO

ALTER TABLE Complaint
    ADD CONSTRAINT CK_Complaint_Escalation CHECK (EscalationLevel BETWEEN 0 AND 3);
GO

-- =====================================================================================
-- PHASE 4.2 - DATA INSERTION AND MODIFICATION (DML)
-- The INSERT order follows the CREATE order: every parent table is filled before
-- the child table that references it.
-- =====================================================================================

-- Departments of the faculty (6 rows)
INSERT INTO Department (DeptID, DeptName, Building, PhoneNo)
VALUES
    (1, N'Computer Science',        N'Building A', '01001234567'),
    (2, N'Information Systems',     N'Building B', '01002345678'),
    (3, N'Civil Engineering',       N'Building C', '01003456789'),
    (4, N'Mechanical Engineering',  N'Building D', '01004567890'),
    (5, N'Electrical Engineering',  N'Building E', '01005678901'),
    (6, N'Business Administration', N'Building F', '01006789012');
GO

-- Students who use the system (10 rows)
INSERT INTO Student (StudentID, FirstName, MiddleName, LastName, Email, BirthDate, GPA, Level, EnrollDate, DeptID)
VALUES
    (2503604, N'AbdUlrahman', N'Osmat',   N'Mohammed',  'a.osmat@su.edu.eg',    '2004-05-14', 3.42, 3, '2022-09-15', 1),
    (2500754, N'Mariam',      N'Alsaied', N'Yosiff',    'm.alsaied@su.edu.eg',  '2004-02-08', 3.71, 4, '2021-09-20', 2),
    (2500756, N'Helana',      N'Hany',    N'Kamal',     'h.hany@su.edu.eg',     '2004-11-30', 3.85, 4, '2021-09-20', 1),
    (2500721, N'Reham',       N'Mahmoud', N'Abdullah',  'r.mahmoud@su.edu.eg',  '2005-07-19', 3.10, 2, '2023-09-17', 6),
    (2500133, N'Abdelrahman', N'Momen',   N'Fathy',     'a.momen@su.edu.eg',    '2004-03-25', 2.88, 3, '2022-09-15', 3),
    (2502922, N'Mahmoud',     N'Sayed',   N'Nasr',      'm.sayed@su.edu.eg',    '2005-01-12', 2.64, 3, '2022-09-15', 4),
    (2503610, N'Salah',       N'Malek',   N'Aldein',    's.malek@su.edu.eg',    '2005-09-03', 3.35, 2, '2023-09-17', 5),
    (2501105, N'Nourhan',     N'Adel',    N'Ibrahim',   'n.adel@su.edu.eg',     '2006-04-21', 3.55, 1, '2024-09-22', 1),
    (2502480, N'Youssef',     NULL,       N'Hassan',    'y.tarek@su.edu.eg',    '2003-12-07', 2.95, 5, '2020-09-13', 2),
    (2501975, N'Omar',        N'Hisham',  N'Fathy',     'o.hisham@su.edu.eg',   '2006-08-16', 3.00, 1, '2024-09-22', 2);
GO

-- Phone numbers of the students (multivalued attribute resolved, 10 rows)
INSERT INTO StudentPhone (StudentID, PhoneNumber, PhoneType)
VALUES
    (2503604, '01012345678', N'Mobile'),
    (2503604, '01298765432', N'Guardian'),
    (2500754, '01112345678', N'Mobile'),
    (2500756, '01022334455', N'Mobile'),
    (2500721, '01233445566', N'Mobile'),
    (2500133, '01144556677', N'Mobile'),
    (2502922, '01055667788', N'Mobile'),
    (2503610, '01266778899', N'Mobile'),
    (2501105, '01077889900', N'Mobile'),
    (2502480, '01188990011', N'Home');
GO

-- Staff members who receive and handle the complaints (6 rows)
INSERT INTO Employee (EmpID, EmpName, JobTitle, Email, HireDate, Salary, DeptID)
VALUES
    (1, N'Karim Fouad El-Sayed', N'Complaint Officer',      'k.fouad@su.edu.eg',  '2019-03-01', 12500.00, 1),
    (2, N'Dina Samir Attia',     N'Complaint Officer',      'd.samir@su.edu.eg',  '2020-08-15', 11800.00, 2),
    (3, N'Ahmed Nabil Hosny',    N'Department Manager',     'a.nabil@su.edu.eg',  '2015-01-10', 21000.00, 1),
    (4, N'Mona Khalil Ragab',    N'Department Manager',     'm.khalil@su.edu.eg', '2016-06-05', 20500.00, 4),
    (5, N'Tarek Abdelaziz Amin', N'System Administrator',   't.abdelaziz@su.edu.eg','2017-11-20', 18000.00, 2),
    (6, N'Salma Hussein Adel',   N'Student Affairs Officer','s.hussein@su.edu.eg', '2021-02-01', 13500.00, 3);
GO

-- Complaint categories and the response time promised for each one (6 rows)
INSERT INTO Category (CategoryID, CategoryName, SLAHours)
VALUES
    (1, N'Academic Advising',        48),
    (2, N'Registration and Exams',   24),
    (3, N'Grade Objection',          72),
    (4, N'Facilities Maintenance',  120),
    (5, N'Library Services',         96),
    (6, N'Tuition and Fees',         48);
GO

-- Complaints submitted by the students (9 rows)
INSERT INTO Complaint (ComplaintID, Subject, Details, SubmitDate, CloseDate, Status, Priority, StudentID)
VALUES
    (1001, N'Wrong grade recorded in Database midterm',
           N'My midterm paper shows 18 out of 20 but the system recorded 13. I attached the graded sheet.',
           '2026-11-02', '2026-11-06', N'Closed',   N'High',     2503604),
    (1002, N'Lab computer does not switch on',
           N'The computer in lab B-204 has been out of order for two weeks, so we cannot finish the practical tasks.',
           '2026-11-05', '2026-11-09', N'Closed',   N'Medium',   2500754),
    (1003, N'Exam schedule conflict between two courses',
           N'Two final exams are on the same day at the same time: Database Systems and Operating Systems.',
           '2026-11-10', NULL,         N'In Progress', N'High',  2500756),
    (1004, N'Library closed before the announced time',
           N'The library closed at 4 PM although the announced closing time is 6 PM during the exam period.',
           '2026-11-12', '2026-11-15', N'Resolved', N'Low',      2500721),
    (1005, N'Air conditioning is broken in Building C',
           N'The air conditioning of the second floor lecture hall has not been working since the beginning of November.',
           '2026-11-18', NULL,         N'Assigned', N'Medium',   2500133),
    (1006, N'Tuition installment payment is not registered',
           N'I paid the second installment on 20 November and I have the receipt, but the system still shows it as unpaid.',
           '2026-11-22', '2026-11-27', N'Resolved', N'Critical', 2502922),
    (1007, N'Academic advisor does not reply to messages',
           N'I have sent three messages to my academic advisor about my graduation plan and received no answer.',
           '2026-11-25', NULL,         N'In Progress', N'Medium', 2503610),
    (1008, N'Transcript request is delayed',
           N'I requested an official transcript 10 days ago and paid the fees, but it is not ready yet.',
           '2026-12-01', NULL,         N'New',      N'High',     2501105),
    (1009, N'Duplicate charge on the student card',
           N'The same cafeteria payment was charged twice on my student card on 4 December.',
           '2026-12-05', '2026-12-06', N'Rejected', N'Low',      2502480);
GO

-- Categories of each complaint (M:N resolved, 12 rows)
INSERT INTO ComplaintCategory (ComplaintID, CategoryID, TagDate)
VALUES
    (1001, 3, '2026-11-02'),
    (1001, 2, '2026-11-02'),
    (1002, 4, '2026-11-05'),
    (1003, 2, '2026-11-10'),
    (1003, 1, '2026-11-10'),
    (1004, 5, '2026-11-12'),
    (1005, 4, '2026-11-18'),
    (1006, 6, '2026-11-22'),
    (1007, 1, '2026-11-25'),
    (1008, 2, '2026-12-01'),
    (1009, 6, '2026-12-05'),
    (1009, 3, '2026-12-05');
GO

-- Staff assigned to each complaint (M:N resolved, 10 rows)
INSERT INTO ComplaintAssignment (ComplaintID, EmpID, AssignDate, WorkRole)
VALUES
    (1001, 1, '2026-11-02', N'Handler'),
    (1001, 3, '2026-11-03', N'Reviewer'),
    (1002, 2, '2026-11-05', N'Handler'),
    (1003, 1, '2026-11-10', N'Handler'),
    (1004, 2, '2026-11-12', N'Handler'),
    (1005, 4, '2026-11-18', N'Handler'),
    (1006, 6, '2026-11-22', N'Handler'),
    (1007, 3, '2026-11-25', N'Handler'),
    (1007, 1, '2026-11-26', N'Escalation Officer'),
    (1009, 6, '2026-12-05', N'Handler');
GO

-- Files attached to the complaints (weak entity, 8 rows)
INSERT INTO ComplaintAttachment (ComplaintID, AttachNo, FileName, FileType, FileSizeKB, UploadDate)
VALUES
    (1001, 1, N'midterm_graded_sheet.jpg', 'JPG',  845, '2026-11-02'),
    (1001, 2, N'grade_report.pdf',         'PDF',  220, '2026-11-02'),
    (1002, 1, N'lab_pc_photo.jpg',         'JPG', 1024, '2026-11-05'),
    (1003, 1, N'exam_schedule.png',        'PNG',  310, '2026-11-10'),
    (1005, 1, N'ac_photo.jpg',             'JPG',  780, '2026-11-18'),
    (1006, 1, N'payment_receipt.pdf',      'PDF',  455, '2026-11-22'),
    (1007, 1, N'email_thread.pdf',         'PDF', 1320, '2026-11-25'),
    (1009, 1, N'card_statement.pdf',       'PDF',  640, '2026-12-05');
GO

-- Feedback written by the student after the complaint was answered (5 rows)
INSERT INTO Feedback (FeedbackID, ComplaintID, Rating, Comments, FeedbackDate)
VALUES
    (1, 1001, 5, N'The grade was corrected in two days. Thank you.',           '2026-11-06'),
    (2, 1002, 4, N'The computer was fixed, but it took a long time.',          '2026-11-09'),
    (3, 1004, 3, N'The working hours were restored, the answer was average.',  '2026-11-15'),
    (4, 1006, 5, N'Very fast, the payment appeared on the same day.',          '2026-11-27'),
    (5, 1009, 2, N'The request was rejected without a clear explanation.',     '2026-12-07');
GO

-- -------------------------------------------------------------------------------------
-- UPDATE statement 1
-- Any complaint that is still open and was submitted before 23 November 2026 is
-- escalated to level 2 and its priority is raised to High.
-- -------------------------------------------------------------------------------------
UPDATE Complaint
SET EscalationLevel = 2,
    Priority        = N'High'
WHERE Status IN (N'New', N'Assigned', N'In Progress')
  AND SubmitDate < '2026-11-23';
GO

-- -------------------------------------------------------------------------------------
-- UPDATE statement 2
-- Complaint 1004 was resolved and the student accepted the solution, so it is now
-- closed and the closing date is stamped on the row.
-- -------------------------------------------------------------------------------------
UPDATE Complaint
SET Status    = N'Closed',
    CloseDate = '2026-11-20'
WHERE ComplaintID = 1004
  AND Status      = N'Resolved';
GO

-- -------------------------------------------------------------------------------------
-- DELETE statement 1
-- The guardian phone number of student 2502480 is no longer used, so the row is
-- removed from the multivalued-attribute table.
-- -------------------------------------------------------------------------------------
DELETE FROM StudentPhone
WHERE StudentID = 2502480
  AND PhoneType = N'Home';
GO

-- -------------------------------------------------------------------------------------
-- DELETE statement 2
-- Complaint 1009 was tagged with the category Grade Objection by mistake; the tag is
-- removed while the complaint itself stays in the database.
-- -------------------------------------------------------------------------------------
DELETE FROM ComplaintCategory
WHERE ComplaintID = 1009
  AND CategoryID  = 3;
GO

-- =====================================================================================
-- PHASE 4.3 - QUERIES AND DATA RETRIEVAL (18 SELECT statements)
-- Every query starts with a comment that explains its goal, the SQL features it uses
-- and what the result means during the discussion.
-- =====================================================================================

-- -------------------------------------------------------------------------------------
-- Query 1  -  Filtering with AND / OR
-- Goal : list the students of the Computer Science department (DeptID = 1) who are
--        either in level 3 or higher, or who have a GPA above 3.50.
-- Features : SELECT, WHERE, AND, OR, ORDER BY.
-- -------------------------------------------------------------------------------------
SELECT  StudentID,
        FirstName + N' ' + LastName AS StudentName,
        Level,
        GPA
FROM    Student
WHERE   DeptID = 1
  AND   (Level >= 3 OR GPA > 3.50)
ORDER BY GPA DESC;

-- -------------------------------------------------------------------------------------
-- Query 2  -  Range of dates with BETWEEN
-- Goal : show every complaint submitted during November 2026, oldest first.
-- Features : WHERE, BETWEEN, ORDER BY.
-- -------------------------------------------------------------------------------------
SELECT  ComplaintID,
        Subject,
        SubmitDate,
        Status,
        Priority
FROM    Complaint
WHERE   SubmitDate BETWEEN '2026-11-01' AND '2026-11-30'
ORDER BY SubmitDate;

-- -------------------------------------------------------------------------------------
-- Query 3  -  Membership test with IN
-- Goal : list the complaints that are still waiting for work (New or Assigned) and
--        that are urgent (High or Critical), so the officer knows what to do first.
-- Features : WHERE, IN (two lists), AND.
-- -------------------------------------------------------------------------------------
SELECT  ComplaintID,
        Subject,
        Status,
        Priority,
        SubmitDate
FROM    Complaint
WHERE   Status   IN (N'New', N'Assigned')
  AND   Priority IN (N'High', N'Critical')
ORDER BY SubmitDate;

-- -------------------------------------------------------------------------------------
-- Query 4  -  Pattern matching with LIKE
-- Goal : search the complaints whose subject or details mention an exam or a grade,
--        which is how the office groups the exam-period complaints.
-- Features : WHERE, LIKE with %, OR.
-- -------------------------------------------------------------------------------------
SELECT  ComplaintID,
        Subject,
        LEFT(Details, 60) AS DetailsPreview
FROM    Complaint
WHERE   Subject LIKE N'%exam%'
   OR   Details LIKE N'%grade%';

-- -------------------------------------------------------------------------------------
-- Query 5  -  Sorting the result with ORDER BY
-- Goal : list all the complaints ordered by real urgency: Critical first, then High,
--        Medium and Low, and inside the same priority the oldest complaint first.
-- Features : ORDER BY, CASE expression, ASC / DESC.
-- -------------------------------------------------------------------------------------
SELECT  ComplaintID,
        Subject,
        Priority,
        Status,
        SubmitDate
FROM    Complaint
ORDER BY CASE Priority
             WHEN N'Critical' THEN 1
             WHEN N'High'     THEN 2
             WHEN N'Medium'   THEN 3
             ELSE 4
         END ASC,
         SubmitDate ASC;

-- -------------------------------------------------------------------------------------
-- Query 6  -  Removing duplicates with DISTINCT
-- Goal : find the different job titles that exist in the complaint office, without
--        repeating a title for every employee.
-- Features : SELECT DISTINCT, ORDER BY.
-- -------------------------------------------------------------------------------------
SELECT DISTINCT JobTitle
FROM   Employee
ORDER BY JobTitle;

-- -------------------------------------------------------------------------------------
-- Query 7  -  Restricting the number of rows with TOP
-- Goal : show the three students with the highest GPA (honour list).
-- Features : TOP (3), ORDER BY, computed column with +.
-- -------------------------------------------------------------------------------------
SELECT TOP (3)
        StudentID,
        FirstName + N' ' + LastName AS StudentName,
        GPA,
        Level
FROM    Student
WHERE   GPA IS NOT NULL
ORDER BY GPA DESC;

-- -------------------------------------------------------------------------------------
-- Query 8  -  Aggregate functions with GROUP BY and HAVING
-- Goal : count how many complaints each status contains, and keep only the statuses
--        that hold more than one complaint.
-- Features : COUNT(*), GROUP BY, HAVING, ORDER BY.
-- -------------------------------------------------------------------------------------
SELECT  Status,
        COUNT(*) AS ComplaintCount
FROM    Complaint
GROUP BY Status
HAVING  COUNT(*) > 1
ORDER BY ComplaintCount DESC;

-- -------------------------------------------------------------------------------------
-- Query 9  -  COUNT, AVG, MAX and MIN over the whole table
-- Goal : summarise the life of a complaint: how many complaints exist, and the
--        average, maximum and minimum number of days needed to close one.
--        The days are calculated with DATEDIFF, which is also how the derived
--        attribute DaysOpen of the ERD is produced; open complaints count up to today.
-- Features : COUNT, AVG, MAX, MIN, DATEDIFF, ISNULL, GETDATE, derived attribute.
-- -------------------------------------------------------------------------------------
SELECT  COUNT(*) AS TotalComplaints,
        AVG(CAST(DATEDIFF(DAY, SubmitDate, ISNULL(CloseDate, CAST(GETDATE() AS DATE))) AS DECIMAL(6,2))) AS AvgDaysOpen,
        MAX(DATEDIFF(DAY, SubmitDate, ISNULL(CloseDate, CAST(GETDATE() AS DATE)))) AS MaxDaysOpen,
        MIN(DATEDIFF(DAY, SubmitDate, ISNULL(CloseDate, CAST(GETDATE() AS DATE)))) AS MinDaysOpen
FROM    Complaint;

-- -------------------------------------------------------------------------------------
-- Query 10 -  SUM and AVG with GROUP BY and HAVING
-- Goal : show, for every department, how many employees it has and what its monthly
--        salaries cost, keeping only the departments whose salary total is above
--        25,000 EGP.
-- Features : INNER JOIN, COUNT, SUM, AVG, GROUP BY, HAVING.
-- -------------------------------------------------------------------------------------
SELECT  d.DeptName,
        COUNT(e.EmpID)  AS EmployeeCount,
        SUM(e.Salary)   AS TotalSalary,
        AVG(e.Salary)   AS AvgSalary
FROM    Department d
        INNER JOIN Employee e ON e.DeptID = d.DeptID
GROUP BY d.DeptName
HAVING  SUM(e.Salary) > 25000
ORDER BY TotalSalary DESC;

-- -------------------------------------------------------------------------------------
-- Query 11 -  INNER JOIN of three tables
-- Goal : print every complaint together with the name of the student who submitted it
--        and the department that student belongs to.
-- Features : INNER JOIN of three tables, computed column, ORDER BY.
-- -------------------------------------------------------------------------------------
SELECT  c.ComplaintID,
        c.Subject,
        s.FirstName + N' ' + s.LastName AS StudentName,
        d.DeptName,
        c.Status,
        c.SubmitDate
FROM    Complaint c
        INNER JOIN Student    s ON s.StudentID = c.StudentID
        INNER JOIN Department d ON d.DeptID    = s.DeptID
ORDER BY c.SubmitDate;

-- -------------------------------------------------------------------------------------
-- Query 12 -  LEFT JOIN to keep the rows without a match
-- Goal : list every category with the number of complaints it holds, including the
--        categories that have never been used (they must appear with zero).
-- Features : LEFT JOIN, COUNT, GROUP BY, ORDER BY.
-- -------------------------------------------------------------------------------------
SELECT  cat.CategoryID,
        cat.CategoryName,
        cat.SLAHours,
        COUNT(cc.ComplaintID) AS ComplaintCount
FROM    Category cat
        LEFT JOIN ComplaintCategory cc ON cc.CategoryID = cat.CategoryID
GROUP BY cat.CategoryID, cat.CategoryName, cat.SLAHours
ORDER BY ComplaintCount ASC, cat.CategoryName;

-- -------------------------------------------------------------------------------------
-- Query 13 -  LEFT JOIN with IS NULL to find the missing links
-- Goal : find the complaints that are not assigned to any employee yet, because those
--        are the ones that can break the promised response time.
-- Features : LEFT JOIN, IS NULL, WHERE.
-- -------------------------------------------------------------------------------------
SELECT  c.ComplaintID,
        c.Subject,
        c.Status,
        c.SubmitDate
FROM    Complaint c
        LEFT JOIN ComplaintAssignment ca ON ca.ComplaintID = c.ComplaintID
WHERE   ca.ComplaintID IS NULL;

-- -------------------------------------------------------------------------------------
-- Query 14 -  Subquery with IN
-- Goal : list the students who submitted at least one Critical complaint.
-- Features : subquery in the WHERE clause with IN, computed column.
-- -------------------------------------------------------------------------------------
SELECT  StudentID,
        FirstName + N' ' + LastName AS StudentName,
        Email
FROM    Student
WHERE   StudentID IN (SELECT StudentID
                      FROM   Complaint
                      WHERE  Priority = N'Critical');

-- -------------------------------------------------------------------------------------
-- Query 15 -  Subquery compared with an aggregate
-- Goal : show the complaints that stayed open longer than the average of all the
--        complaints, which are the slow cases the office has to explain.
-- Features : subquery returning a single value (AVG) used in a comparison, DATEDIFF.
-- -------------------------------------------------------------------------------------
SELECT  ComplaintID,
        Subject,
        Status,
        DATEDIFF(DAY, SubmitDate, ISNULL(CloseDate, CAST(GETDATE() AS DATE))) AS DaysOpen
FROM    Complaint
WHERE   DATEDIFF(DAY, SubmitDate, ISNULL(CloseDate, CAST(GETDATE() AS DATE)))
        > (SELECT AVG(CAST(DATEDIFF(DAY, SubmitDate, ISNULL(CloseDate, CAST(GETDATE() AS DATE))) AS DECIMAL(6,2)))
           FROM   Complaint)
ORDER BY DaysOpen DESC;

-- -------------------------------------------------------------------------------------
-- Query 16 -  Correlated subquery with NOT EXISTS
-- Goal : find the students who have never submitted a complaint, because the office
--        uses this list to check that every student knows about the service.
-- Features : correlated subquery, NOT EXISTS, table alias.
-- -------------------------------------------------------------------------------------
SELECT  s.StudentID,
        s.FirstName + N' ' + s.LastName AS StudentName,
        s.Email
FROM    Student s
WHERE   NOT EXISTS (SELECT 1
                    FROM   Complaint c
                    WHERE  c.StudentID = s.StudentID);

-- -------------------------------------------------------------------------------------
-- Query 17 -  Subquery in the FROM clause (derived table)
-- Goal : count the complaints per department and show the department name next to it.
--        The counting is done inside the subquery, the department name is joined outside.
-- Features : subquery in FROM, INNER JOIN, GROUP BY inside the subquery, ORDER BY.
-- -------------------------------------------------------------------------------------
SELECT  d.DeptName,
        t.ComplaintCount
FROM    Department d
        INNER JOIN (SELECT   s.DeptID,
                             COUNT(*) AS ComplaintCount
                    FROM     Complaint c
                             INNER JOIN Student s ON s.StudentID = c.StudentID
                    GROUP BY s.DeptID) AS t ON t.DeptID = d.DeptID
ORDER BY t.ComplaintCount DESC;

-- -------------------------------------------------------------------------------------
-- Query 18 -  TOP with GROUP BY
-- Goal : show the three students who submitted the most complaints, with the number
--        of complaints and the average rating they gave to the answers they received.
-- Features : TOP (3), INNER JOIN, LEFT JOIN, COUNT, AVG, GROUP BY, ORDER BY.
-- -------------------------------------------------------------------------------------
SELECT TOP (3)
        s.StudentID,
        s.FirstName + N' ' + s.LastName AS StudentName,
        COUNT(c.ComplaintID)  AS Complaints,
        AVG(CAST(f.Rating AS DECIMAL(3,2))) AS AvgRating
FROM    Student s
        INNER JOIN Complaint c ON c.StudentID = s.StudentID
        LEFT  JOIN Feedback  f ON f.ComplaintID = c.ComplaintID
GROUP BY s.StudentID, s.FirstName, s.LastName
ORDER BY COUNT(c.ComplaintID) DESC, s.StudentID;

-- =====================================================================================
-- END OF SCRIPT
-- The database UniversityComplaintDB now exists with 10 tables, 92 rows of data and
-- the 18 queries above.  Use the README file for the steps that create the .bak file.
-- =====================================================================================
