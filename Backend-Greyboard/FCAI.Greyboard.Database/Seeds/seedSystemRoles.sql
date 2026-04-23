IF NOT EXISTS (SELECT 1 FROM AspNetRoles WHERE NormalizedName = 'ADMIN')
INSERT INTO AspNetRoles (Id, Name, NormalizedName, ConcurrencyStamp)
VALUES (NEWID(), 'Admin', 'ADMIN', NEWID());

IF NOT EXISTS (SELECT 1 FROM AspNetRoles WHERE NormalizedName = 'USER')
INSERT INTO AspNetRoles (Id, Name, NormalizedName, ConcurrencyStamp)
VALUES (NEWID(), 'User', 'USER', NEWID());

IF NOT EXISTS (SELECT 1 FROM AspNetRoles WHERE NormalizedName = 'INSTRUCTOR')
INSERT INTO AspNetRoles (Id, Name, NormalizedName, ConcurrencyStamp)
VALUES (NEWID(), 'Instructor', 'INSTRUCTOR', NEWID());

IF NOT EXISTS (SELECT 1 FROM AspNetRoles WHERE NormalizedName = 'STUDENT')
INSERT INTO AspNetRoles (Id, Name, NormalizedName, ConcurrencyStamp)
VALUES (NEWID(), 'Student', 'STUDENT', NEWID());

IF NOT EXISTS (SELECT 1 FROM AspNetRoles WHERE NormalizedName = 'TEACHINGASSISTANT')
INSERT INTO AspNetRoles (Id, Name, NormalizedName, ConcurrencyStamp)
VALUES (NEWID(), 'TeachingAssistant', 'TEACHINGASSISTANT', NEWID());