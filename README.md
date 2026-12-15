=====================================================================================
 DATABASE SYSTEMS - PRACTICAL LAB PROJECT
 Group        : Khaliha Ala Allah
 Project      : Student Complaint Management System
 Instructor   : Eng. Khalid Mohamed
 DBMS         : Microsoft SQL Server (SQL Server 2017 or later) + SSMS
=====================================================================================

FILES IN THIS ZIP
-----------------
  Database_Project_Report_Khaliha_Ala_Allah.pdf    the report (PDF)
  Database_Project_Report_Khaliha_Ala_Allah.docx   the same report in Word
  ERD.png                                          the Chen ERD (large image)
  RelationalSchema.png                             the relational schema (large image)
  Project.sql                                      the whole SQL script
  README.txt                                       this file
  UniversityComplaintDB.bak                        the database backup (made with the steps below)


1. HOW TO RUN Project.sql  (about 2 minutes)
---------------------------------------------
  1. Open SQL Server Management Studio (SSMS) and connect to the local server
     (for example "localhost", "(localdb)\MSSQLLocalDB" or ".\SQLEXPRESS" -
     use the instance name that appears in the Connect window).
  2. File > Open > File... and choose Project.sql from this folder.
  3. Do NOT select a database in the toolbar. The script starts with USE master and
     creates its own database, so it can run from any database context.
  4. Press Execute (F5), or the Execute button, to run the WHOLE file in one go.
     The script is written to run top to bottom without errors: it creates the
     database, the 10 tables and their constraints, then inserts the data, then runs
     the UPDATE and DELETE statements, then the 18 queries.
  5. Read the Messages tab. You should see "Commands completed successfully."
     and 18 result grids in the Results tab (one per query).
  6. In Object Explorer press Refresh. The database UniversityComplaintDB now
     appears with 10 tables:
        dbo.Department            dbo.Complaint
        dbo.Student               dbo.ComplaintCategory
        dbo.StudentPhone          dbo.ComplaintAssignment
        dbo.Employee              dbo.ComplaintAttachment
        dbo.Category              dbo.Feedback

  Note: the first lines of the script DROP the database UniversityComplaintDB if it
  already exists, so the script can be executed again as many times as you want and
  always gives the same result. Do not run it on a database you want to keep.

  Optional check after the run (copy in a new query window, press F5):
        USE UniversityComplaintDB;
        SELECT 'Department' AS TableName, COUNT(*) AS Rows FROM Department
        UNION ALL SELECT 'Student', COUNT(*) FROM Student
        UNION ALL SELECT 'StudentPhone', COUNT(*) FROM StudentPhone
        UNION ALL SELECT 'Employee', COUNT(*) FROM Employee
        UNION ALL SELECT 'Category', COUNT(*) FROM Category
        UNION ALL SELECT 'Complaint', COUNT(*) FROM Complaint
        UNION ALL SELECT 'ComplaintCategory', COUNT(*) FROM ComplaintCategory
        UNION ALL SELECT 'ComplaintAssignment', COUNT(*) FROM ComplaintAssignment
        UNION ALL SELECT 'ComplaintAttachment', COUNT(*) FROM ComplaintAttachment
        UNION ALL SELECT 'Feedback', COUNT(*) FROM Feedback;


2. HOW TO CREATE THE .bak FILE  (about 1 minute)
------------------------------------------------
  1. In Object Explorer, right click on the database UniversityComplaintDB.
  2. Choose Tasks > Back Up...
  3. In "Destination", remove the default file if you want, then press Add...
     and choose a folder you can write to, for example:
        C:\Program Files\Microsoft SQL Server\MSSQL15.MSSQLSERVER\MSSQL\Backup\UniversityComplaintDB.bak
     or simply C:\Users\<your name>\Desktop\UniversityComplaintDB.bak
     The file name must end with .bak.
  4. Press OK, then OK again. Wait for "The backup set on file 1 is valid" and
     "BACKUP DATABASE successfully processed ... pages".
  5. Copy the .bak file into this folder, next to Project.sql, and zip the folder again.

  If SSMS says "Cannot open backup device ... Access is denied", the folder is not
  writable by the SQL Server service: use the default Backup folder suggested by SSMS
  (step 3) or your Desktop instead.


3. WHAT IS INSIDE Project.sql
-----------------------------
  Phase 4.1  DDL
             - DROP / CREATE DATABASE UniversityComplaintDB, USE
             - 10 CREATE TABLE statements in dependency order with PRIMARY KEY,
               FOREIGN KEY, NOT NULL, UNIQUE, CHECK and DEFAULT constraints
             - ALTER TABLE: adds Complaint.EscalationLevel with a DEFAULT and a CHECK
  Phase 4.2  DML
             - INSERT: 6 departments, 10 students, 10 phone numbers, 6 employees,
               6 categories, 9 complaints, 12 category tags, 10 assignments,
               8 attachments, 5 feedbacks (81 rows in total)
             - UPDATE 1: escalate the complaints that are still open since 23/11/2026
             - UPDATE 2: move complaint 1004 from Resolved to Closed
             - DELETE 1: remove an unused guardian phone number
             - DELETE 2: remove a wrong category tag of complaint 1009
  Phase 4.3  QUERIES
             - 18 SELECT statements, each one preceded by a comment that explains
               its goal and the SQL features it uses (WHERE with AND/OR, BETWEEN,
               IN, LIKE, ORDER BY, DISTINCT, TOP, COUNT/SUM/AVG/MAX/MIN with
               GROUP BY and HAVING, INNER JOIN, LEFT JOIN, subqueries)


4. IF SOMETHING GOES WRONG
--------------------------
  - "Database 'UniversityComplaintDB' is currently in use": close the other query
    windows connected to that database and run the script again. The script already
    runs ALTER DATABASE ... SET SINGLE_USER WITH ROLLBACK IMMEDIATE before the DROP.
  - "Cannot drop database because it is currently in use": same reason as above.
  - Errors about GO: the script must be executed from a query window (F5). Do not
    paste it into a single-statement tool that does not understand GO.
  - The script must be executed with a login that can create databases
    (for example the Windows account that installed the local instance).
=====================================================================================
