-- =============================================
-- Seed Email Templates
-- =============================================
-- This script seeds the initial email templates into the EmailTemplates table.
-- Run this after the EF Core migration creates the table.
-- To modify a template, update the HtmlBody below and re-run this script.
-- Placeholders use {{PropertyName}} syntax and are replaced at runtime.
-- Available global placeholder: {{AppCoverUrl}} (auto-injected by EmailService)
-- =============================================

-- 1. Welcome Email (Id = 1)
IF NOT EXISTS (SELECT 1 FROM EmailTemplates WHERE Id = 1)
BEGIN
    SET IDENTITY_INSERT EmailTemplates ON;
    INSERT INTO EmailTemplates (Id, [Type], [Subject], HtmlBody, CreatedBy, CreatedOn, IsDeleted)
    VALUES (
        1,
        1, -- WelcomeEmail
        N'Welcome to Greyboard LMS!',
        N'<div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;">
    <div style="text-align: center; padding: 20px; background-color: #1a1a2e;">
        <img src="{{AppCoverUrl}}" alt="Greyboard LMS" style="max-width: 200px; height: auto;" />
    </div>
    <div style="padding: 30px;">
        <h1 style="color: #1a1a2e; margin-bottom: 20px;">Welcome, {{UserName}}!</h1>
        <p style="color: #333; font-size: 16px; line-height: 1.6;">Thank you for joining Greyboard LMS. We are excited to have you on board.</p>
        <p style="color: #333; font-size: 16px; line-height: 1.6;">Start exploring your courses and learning materials today.</p>
    </div>
    <div style="text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;">
        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>
    </div>
</div>',
        N'System',
        '2026-01-01T00:00:00',
        0
    );
    SET IDENTITY_INSERT EmailTemplates OFF;
END

-- 2. Email Confirmation (Id = 2)
IF NOT EXISTS (SELECT 1 FROM EmailTemplates WHERE Id = 2)
BEGIN
    SET IDENTITY_INSERT EmailTemplates ON;
    INSERT INTO EmailTemplates (Id, [Type], [Subject], HtmlBody, CreatedBy, CreatedOn, IsDeleted)
    VALUES (
        2,
        2, -- EmailConfirmation
        N'Confirm your Greyboard account',
        N'<div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;">
    <div style="text-align: center; padding: 20px; background-color: #1a1a2e;">
        <img src="{{AppCoverUrl}}" alt="Greyboard LMS" style="max-width: 200px; height: auto;" />
    </div>
    <div style="padding: 30px;">
        <h1 style="color: #1a1a2e; margin-bottom: 20px;">Confirm Your Email</h1>
        <p style="color: #333; font-size: 16px; line-height: 1.6;">Hi {{UserName}},</p>
        <p style="color: #333; font-size: 16px; line-height: 1.6;">Thank you for registering with Greyboard LMS. Please click the button below to confirm your email address.</p>
        <div style="text-align: center; margin: 30px 0;">
            <a href="{{ConfirmationLink}}" style="background-color: #4CAF50; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-size: 16px; font-weight: bold;">Confirm Email</a>
        </div>
        <p style="color: #888; font-size: 14px;">If you did not create an account, please ignore this email.</p>
        <p style="color: #888; font-size: 12px;">If the button does not work, copy and paste this link: {{ConfirmationLink}}</p>
    </div>
    <div style="text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;">
        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>
    </div>
</div>',
        N'System',
        '2026-01-01T00:00:00',
        0
    );
    SET IDENTITY_INSERT EmailTemplates OFF;
END

-- 3. Password Reset (Id = 3)
IF NOT EXISTS (SELECT 1 FROM EmailTemplates WHERE Id = 3)
BEGIN
    SET IDENTITY_INSERT EmailTemplates ON;
    INSERT INTO EmailTemplates (Id, [Type], [Subject], HtmlBody, CreatedBy, CreatedOn, IsDeleted)
    VALUES (
        3,
        3, -- PasswordReset
        N'Reset your Greyboard password',
        N'<div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;">
    <div style="text-align: center; padding: 20px; background-color: #1a1a2e;">
        <img src="{{AppCoverUrl}}" alt="Greyboard LMS" style="max-width: 200px; height: auto;" />
    </div>
    <div style="padding: 30px;">
        <h1 style="color: #1a1a2e; margin-bottom: 20px;">Password Reset</h1>
        <p style="color: #333; font-size: 16px; line-height: 1.6;">We received a request to reset the password for your Greyboard account.</p>
        <div style="text-align: center; margin: 30px 0;">
            <a href="{{ResetLink}}" style="background-color: #e74c3c; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-size: 16px; font-weight: bold;">Reset Password</a>
        </div>
        <p style="color: #888; font-size: 14px;">If you did not request a password reset, please ignore this email.</p>
        <p style="color: #888; font-size: 12px;">This link will expire in 24 hours.</p>
    </div>
    <div style="text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;">
        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>
    </div>
</div>',
        N'System',
        '2026-01-01T00:00:00',
        0
    );
    SET IDENTITY_INSERT EmailTemplates OFF;
END

-- 4. Assignment Notification (Id = 4)
IF NOT EXISTS (SELECT 1 FROM EmailTemplates WHERE Id = 4)
BEGIN
    SET IDENTITY_INSERT EmailTemplates ON;
    INSERT INTO EmailTemplates (Id, [Type], [Subject], HtmlBody, CreatedBy, CreatedOn, IsDeleted)
    VALUES (
        4,
        4, -- AssignmentNotification
        N'New Assignment: {{AssignmentTitle}}',
        N'<div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;">
    <div style="text-align: center; padding: 20px; background-color: #1a1a2e;">
        <img src="{{AppCoverUrl}}" alt="Greyboard LMS" style="max-width: 200px; height: auto;" />
    </div>
    <div style="padding: 30px;">
        <h1 style="color: #1a1a2e; margin-bottom: 20px;">New Assignment</h1>
        <p style="color: #333; font-size: 16px; line-height: 1.6;">A new assignment has been posted:</p>
        <div style="background-color: #f9f9f9; padding: 20px; border-radius: 8px; border-left: 4px solid #3498db; margin: 20px 0;">
            <h2 style="color: #1a1a2e; margin: 0 0 10px 0;">{{AssignmentTitle}}</h2>
            <p style="color: #666; margin: 0;"><strong>Due Date:</strong> {{DueDate}}</p>
        </div>
        <p style="color: #333; font-size: 16px; line-height: 1.6;">Log in to your Greyboard account to view the full details.</p>
    </div>
    <div style="text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;">
        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>
    </div>
</div>',
        N'System',
        '2026-01-01T00:00:00',
        0
    );
    SET IDENTITY_INSERT EmailTemplates OFF;
END

-- 5. Email Change (Id = 5)
IF NOT EXISTS (SELECT 1 FROM EmailTemplates WHERE Id = 5)
BEGIN
    SET IDENTITY_INSERT EmailTemplates ON;
    INSERT INTO EmailTemplates (Id, [Type], [Subject], HtmlBody, CreatedBy, CreatedOn, IsDeleted)
    VALUES (
        5,
        5, -- EmailChange
        N'Confirm your new email address',
        N'<div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;">
    <div style="text-align: center; padding: 20px; background-color: #1a1a2e;">
        <img src="{{AppCoverUrl}}" alt="Greyboard LMS" style="max-width: 200px; height: auto;" />
    </div>
    <div style="padding: 30px;">
        <h1 style="color: #1a1a2e; margin-bottom: 20px;">Confirm Email Change</h1>
        <p style="color: #333; font-size: 16px; line-height: 1.6;">Hi {{UserName}},</p>
        <p style="color: #333; font-size: 16px; line-height: 1.6;">We received a request to change your email address to <strong>{{NewEmail}}</strong>. Please click the button below to confirm this change.</p>
        <div style="text-align: center; margin: 30px 0;">
            <a href="{{ConfirmationLink}}" style="background-color: #3498db; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-size: 16px; font-weight: bold;">Confirm New Email</a>
        </div>
        <p style="color: #888; font-size: 14px;">If you did not request this change, please ignore this email. Your current email address will remain unchanged.</p>
        <p style="color: #888; font-size: 12px;">If the button does not work, copy and paste this link: {{ConfirmationLink}}</p>
    </div>
    <div style="text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;">
        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>
    </div>
</div>',
        N'System',
        '2026-01-01T00:00:00',
        0
    );
    SET IDENTITY_INSERT EmailTemplates OFF;
END

-- Update Email Confirmation template (Id = 2) to include 6-digit OTP alongside the web link
UPDATE EmailTemplates
SET HtmlBody = N'<div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;">
    <div style="text-align: center; padding: 20px; background-color: #1a1a2e;">
        <img src="{{AppCoverUrl}}" alt="Greyboard LMS" style="max-width: 200px; height: auto;" />
    </div>
    <div style="padding: 30px;">
        <h1 style="color: #1a1a2e; margin-bottom: 20px;">Confirm Your Email</h1>
        <p style="color: #333; font-size: 16px; line-height: 1.6;">Hi {{UserName}},</p>
        <p style="color: #333; font-size: 16px; line-height: 1.6;">Thank you for registering with Greyboard LMS. Enter the verification code below in the app or click the button to confirm your email address.</p>
        <div style="text-align: center; margin: 24px 0;">
            <div style="display: inline-block; background-color: #f4f6f8; border: 1px solid #d0d7de; border-radius: 8px; padding: 14px 28px; font-size: 28px; font-weight: bold; letter-spacing: 8px; color: #1a1a2e;">{{Otp}}</div>
            <p style="color: #666; font-size: 12px; margin-top: 8px;">This 6-digit code expires in {{OtpExpirationMinutes}} minutes.</p>
        </div>
        <div style="text-align: center; margin: 24px 0;">
            <a href="{{ConfirmationLink}}" style="background-color: #4CAF50; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-size: 16px; font-weight: bold;">Confirm Email</a>
        </div>
        <p style="color: #888; font-size: 14px;">If you did not create an account, please ignore this email.</p>
        <p style="color: #888; font-size: 12px;">If the button does not work, copy and paste this link: {{ConfirmationLink}}</p>
    </div>
    <div style="text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;">
        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>
    </div>
</div>'
WHERE Id = 2;

-- Update Password Reset template (Id = 3) with improved body + 6-digit OTP
UPDATE EmailTemplates
SET HtmlBody = N'<div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;">
    <div style="text-align: center; padding: 20px; background-color: #1a1a2e;">
        <img src="{{AppCoverUrl}}" alt="Greyboard LMS" style="max-width: 200px; height: auto;" />
    </div>
    <div style="padding: 30px;">
        <h1 style="color: #1a1a2e; margin-bottom: 20px;">Password Reset</h1>
        <p style="color: #333; font-size: 16px; line-height: 1.6;">Hi {{UserName}},</p>
        <p style="color: #333; font-size: 16px; line-height: 1.6;">We received a request to reset the password for your Greyboard account. Enter the verification code below in the app or click the button to choose a new password.</p>
        <div style="text-align: center; margin: 24px 0;">
            <div style="display: inline-block; background-color: #f4f6f8; border: 1px solid #d0d7de; border-radius: 8px; padding: 14px 28px; font-size: 28px; font-weight: bold; letter-spacing: 8px; color: #1a1a2e;">{{Otp}}</div>
            <p style="color: #666; font-size: 12px; margin-top: 8px;">This 6-digit code expires in {{OtpExpirationMinutes}} minutes.</p>
        </div>
        <div style="text-align: center; margin: 24px 0;">
            <a href="{{ResetLink}}" style="background-color: #e74c3c; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-size: 16px; font-weight: bold;">Reset Password</a>
        </div>
        <p style="color: #888; font-size: 14px;">If you did not request a password reset, please ignore this email.</p>
        <p style="color: #888; font-size: 12px;">If the button does not work, copy and paste this link: {{ResetLink}}</p>
        <p style="color: #888; font-size: 12px;">This link will expire in 24 hours.</p>
    </div>
    <div style="text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;">
        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>
    </div>
</div>'
WHERE Id = 3;

-- Repair any single-brace placeholders in templates 1, 4, 5 if previously seeded via ExecuteSqlRawAsync
UPDATE EmailTemplates
SET HtmlBody = REPLACE(REPLACE(HtmlBody, N'{AppCoverUrl}', N'{{AppCoverUrl}}'), N'{UserName}', N'{{UserName}}')
WHERE Id = 1 AND HtmlBody LIKE N'%{UserName}%' AND HtmlBody NOT LIKE N'%{{UserName}}%';

UPDATE EmailTemplates
SET [Subject] = REPLACE([Subject], N'{AssignmentTitle}', N'{{AssignmentTitle}}'),
    HtmlBody = REPLACE(REPLACE(REPLACE(HtmlBody, N'{AppCoverUrl}', N'{{AppCoverUrl}}'), N'{AssignmentTitle}', N'{{AssignmentTitle}}'), N'{DueDate}', N'{{DueDate}}')
WHERE Id = 4 AND HtmlBody LIKE N'%{AssignmentTitle}%' AND HtmlBody NOT LIKE N'%{{AssignmentTitle}}%';

UPDATE EmailTemplates
SET HtmlBody = REPLACE(REPLACE(REPLACE(REPLACE(HtmlBody, N'{AppCoverUrl}', N'{{AppCoverUrl}}'), N'{UserName}', N'{{UserName}}'), N'{NewEmail}', N'{{NewEmail}}'), N'{ConfirmationLink}', N'{{ConfirmationLink}}')
WHERE Id = 5 AND HtmlBody LIKE N'%{ConfirmationLink}%' AND HtmlBody NOT LIKE N'%{{ConfirmationLink}}%';
